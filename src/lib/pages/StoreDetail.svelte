<script lang="ts">
  import { onMount } from 'svelte';
  import { supabase } from '../supabase';
  import { currentPage } from '../stores/navigation';
  import { authStore } from '../stores/auth';
  import type { Store, Service, Portfolio, Review, Profile } from '../database.types';

  export let storeId: string;

  interface ReviewWithUser extends Review {
    profiles: Pick<Profile, 'full_name'>;
  }

  let store: Store | null = null;
  let services: Service[] = [];
  let portfolios: Portfolio[] = [];
  let reviews: ReviewWithUser[] = [];
  let loading = true;
  let activeTab: 'layanan' | 'portofolio' | 'ulasan' | 'tentang' = 'layanan';
  let showOrderModal = false;
  let selectedService: Service | null = null;
  let showDetailExpanded = false;

  // Order form
  let orderForm = {
    quantity: 1,
    notes: '',
    deadline: '',
  };
  let orderLoading = false;
  let orderError = '';
  let orderSuccess = false;

  $: averageRating = store?.rating_avg || 0;
  $: totalReviews = store?.rating_count || 0;
  $: completedOrders = store?.orders_completed || 0;

  onMount(async () => {
    await loadData();
  });

  async function loadData() {
    loading = true;

    // Load store data
    const { data: storeData } = await supabase
      .from('stores')
      .select('*')
      .eq('id', storeId)
      .maybeSingle();

    if (storeData) {
      store = storeData;

      // Load services
      const { data: servicesData } = await supabase
        .from('services')
        .select('*')
        .eq('store_id', storeId)
        .eq('is_active', true)
        .order('created_at', { ascending: false });

      if (servicesData) {
        services = servicesData;
      }

      // Load portfolios
      const { data: portfoliosData } = await supabase
        .from('portfolios')
        .select('*')
        .eq('store_id', storeId)
        .order('is_featured', { ascending: false })
        .order('created_at', { ascending: false });

      if (portfoliosData) {
        portfolios = portfoliosData;
      }

      // Load reviews with user info
      const { data: reviewsData } = await supabase
        .from('reviews')
        .select('*, profiles(full_name)')
        .eq('store_id', storeId)
        .order('created_at', { ascending: false });

      if (reviewsData) {
        reviews = reviewsData as ReviewWithUser[];
      }
    }

    loading = false;
  }

  function formatPrice(price: number) {
    return new Intl.NumberFormat('id-ID', {
      style: 'currency',
      currency: 'IDR',
      minimumFractionDigits: 0,
    }).format(price);
  }

  function openOrderModal(service: Service) {
    if (!$authStore.user) {
      currentPage.set('login');
      return;
    }
    selectedService = service;
    orderForm = {
      quantity: service.min_order,
      notes: '',
      deadline: '',
    };
    orderError = '';
    orderSuccess = false;
    showOrderModal = true;
  }

  function closeOrderModal() {
    showOrderModal = false;
    selectedService = null;
    orderError = '';
    orderSuccess = false;
  }

  async function submitOrder() {
    if (!$authStore.user || !selectedService || !store) return;

    orderLoading = true;
    orderError = '';

    const { error } = await supabase.from('orders').insert({
      store_id: store.id,
      customer_id: $authStore.user.id,
      service_id: selectedService.id,
      quantity: orderForm.quantity,
      notes: orderForm.notes,
      deadline: orderForm.deadline || null,
      status: 'pending',
    });

    orderLoading = false;

    if (error) {
      orderError = 'Gagal membuat pesanan. Silakan coba lagi.';
    } else {
      orderSuccess = true;
      setTimeout(() => {
        closeOrderModal();
      }, 2000);
    }
  }

  function renderStars(rating: number) {
    return '★'.repeat(Math.round(rating)) + '☆'.repeat(5 - Math.round(rating));
  }
</script>

<div class="store-detail">
  {#if loading}
    <!-- Loading Skeleton -->
    <div class="container">
      <div class="skeleton-header">
        <div class="skeleton skeleton-logo"></div>
        <div class="skeleton-info">
          <div class="skeleton skeleton-title"></div>
          <div class="skeleton skeleton-text"></div>
          <div class="skeleton skeleton-text short"></div>
        </div>
      </div>
      <div class="skeleton-tabs">
        <div class="skeleton skeleton-tab"></div>
        <div class="skeleton skeleton-tab"></div>
        <div class="skeleton skeleton-tab"></div>
        <div class="skeleton skeleton-tab"></div>
      </div>
      <div class="skeleton-grid">
        {#each [1, 2, 3] as _}
          <div class="skeleton skeleton-card"></div>
        {/each}
      </div>
    </div>
  {:else if !store}
    <div class="error">
      <div class="error-icon">🏪</div>
      <h2>Toko tidak ditemukan</h2>
      <p>Toko yang Anda cari tidak tersedia atau sudah tidak aktif.</p>
      <button class="btn-primary" on:click={() => currentPage.set('home')}>
        Kembali ke Beranda
      </button>
    </div>
  {:else}
    <div class="container">
      <button class="back-button" on:click={() => currentPage.set('home')}>
        ← Kembali
      </button>

      <!-- Store Header -->
      <div class="store-header">
        <div class="store-header-main">
          <div class="store-logo">
            {#if store.logo_url}
              <img src={store.logo_url} alt={store.name} />
            {:else}
              <span class="logo-placeholder">🏪</span>
            {/if}
          </div>
          <div class="store-info">
            <div class="store-name-row">
              <h1>{store.name}</h1>
              {#if store.is_active}
                <span class="badge verified">✔ Terverifikasi</span>
              {/if}
            </div>
            <div class="store-meta">
              <span class="rating">
                <span class="stars">{renderStars(averageRating)}</span>
                <span class="rating-value">{averageRating.toFixed(1)}</span>
                <span class="rating-count">({totalReviews} ulasan)</span>
              </span>
              <span class="location">📍 {store.address || 'Lokasi tidak tersedia'}</span>
            </div>
            <div class="store-stats">
              <span class="stat">
                <strong>{completedOrders}</strong> pesanan selesai
              </span>
            </div>
          </div>
        </div>

        <!-- Brief Info -->
        <div class="store-brief">
          <p class="description">
            {#if store.description}
              {showDetailExpanded ? store.description : store.description.slice(0, 150)}
              {#if store.description.length > 150}
                <button class="btn-link" on:click={() => (showDetailExpanded = !showDetailExpanded)}>
                  {showDetailExpanded ? 'Sembunyikan' : 'Lihat Detail'}
                </button>
              {/if}
            {:else}
              <span class="no-description">Belum ada deskripsi toko</span>
            {/if}
          </p>
          {#if services.length > 0}
            <div class="quick-info">
              <span>⏱️ Estimasi: {Math.min(...services.map(s => s.estimation_days))}-{Math.max(...services.map(s => s.estimation_days))} hari</span>
              <span>📦 Min. order: {Math.min(...services.map(s => s.min_order))} pcs</span>
            </div>
          {/if}
        </div>
      </div>

      <!-- Tab Navigation -->
      <div class="tab-navigation">
        <button
          class:active={activeTab === 'layanan'}
          on:click={() => (activeTab = 'layanan')}
        >
          Layanan
        </button>
        <button
          class:active={activeTab === 'portofolio'}
          on:click={() => (activeTab = 'portofolio')}
        >
          Portofolio
        </button>
        <button
          class:active={activeTab === 'ulasan'}
          on:click={() => (activeTab = 'ulasan')}
        >
          Ulasan
        </button>
        <button
          class:active={activeTab === 'tentang'}
          on:click={() => (activeTab = 'tentang')}
        >
          Tentang Toko
        </button>
      </div>

      <!-- Tab Content -->
      <div class="tab-content">
        {#if activeTab === 'layanan'}
          <div class="services-section">
            {#if services.length === 0}
              <div class="empty-state">
                <div class="empty-icon">🛠️</div>
                <h3>Belum ada layanan</h3>
                <p>Toko ini belum menambahkan layanan.</p>
              </div>
            {:else}
              <div class="services-grid">
                {#each services as service}
                  <div class="service-card">
                    <div class="service-header">
                      <h3>{service.name}</h3>
                      {#if !service.is_active}
                        <span class="badge inactive">Tidak Tersedia</span>
                      {/if}
                    </div>
                    <p class="service-description">{service.description || 'Tidak ada deskripsi'}</p>
                    <div class="service-details">
                      <div class="detail-item">
                        <span class="label">Harga mulai</span>
                        <span class="value price">{formatPrice(service.price_start)}</span>
                      </div>
                      <div class="detail-item">
                        <span class="label">Estimasi</span>
                        <span class="value">{service.estimation_days} hari</span>
                      </div>
                      <div class="detail-item">
                        <span class="label">Min. order</span>
                        <span class="value">{service.min_order} pcs</span>
                      </div>
                    </div>
                    <button
                      class="btn-order"
                      on:click={() => openOrderModal(service)}
                      disabled={!service.is_active}
                    >
                      Pesan
                    </button>
                  </div>
                {/each}
              </div>
            {/if}
          </div>
        {:else if activeTab === 'portofolio'}
          <div class="portfolio-section">
            {#if portfolios.length === 0}
              <div class="empty-state">
                <div class="empty-icon">📷</div>
                <h3>Belum ada portofolio</h3>
                <p>Toko ini belum menambahkan foto hasil produksi.</p>
              </div>
            {:else}
              <div class="portfolio-grid">
                {#each portfolios as portfolio}
                  <div class="portfolio-item" class:featured={portfolio.is_featured}>
                    {#if portfolio.is_featured}
                      <span class="featured-badge">⭐ Unggulan</span>
                    {/if}
                    <img src={portfolio.image_url} alt={portfolio.title} loading="lazy" />
                    <div class="portfolio-overlay">
                      <h4>{portfolio.title}</h4>
                      {#if portfolio.description}
                        <p>{portfolio.description}</p>
                      {/if}
                    </div>
                  </div>
                {/each}
              </div>
            {/if}
          </div>
        {:else if activeTab === 'ulasan'}
          <div class="reviews-section">
            <div class="reviews-summary">
              <div class="rating-big">
                <span class="rating-number">{averageRating.toFixed(1)}</span>
                <span class="rating-stars">{renderStars(averageRating)}</span>
                <span class="rating-total">{totalReviews} ulasan</span>
              </div>
            </div>

            {#if reviews.length === 0}
              <div class="empty-state">
                <div class="empty-icon">💬</div>
                <h3>Belum ada ulasan</h3>
                <p>Jadilah yang pertama memberikan ulasan!</p>
              </div>
            {:else}
              <div class="reviews-list">
                {#each reviews as review}
                  <div class="review-card">
                    <div class="review-header">
                      <div class="reviewer-info">
                        <span class="reviewer-avatar">👤</span>
                        <span class="reviewer-name">{review.profiles?.full_name || 'Anonim'}</span>
                      </div>
                      <span class="review-date">
                        {new Date(review.created_at).toLocaleDateString('id-ID', {
                          year: 'numeric',
                          month: 'long',
                          day: 'numeric',
                        })}
                      </span>
                    </div>
                    <div class="review-rating">
                      <span class="stars">{renderStars(review.rating)}</span>
                    </div>
                    {#if review.comment}
                      <p class="review-comment">{review.comment}</p>
                    {/if}
                  </div>
                {/each}
              </div>
            {/if}
          </div>
        {:else if activeTab === 'tentang'}
          <div class="about-section">
            <div class="about-card">
              <h3>Informasi Toko</h3>
              <div class="info-list">
                <div class="info-row">
                  <span class="info-label">📍 Alamat</span>
                  <span class="info-value">{store.address || '-'}</span>
                </div>
                <div class="info-row">
                  <span class="info-label">📞 Telepon</span>
                  <span class="info-value">{store.phone || '-'}</span>
                </div>
                <div class="info-row">
                  <span class="info-label">📅 Bergabung</span>
                  <span class="info-value">
                    {new Date(store.created_at).toLocaleDateString('id-ID', {
                      year: 'numeric',
                      month: 'long',
                      day: 'numeric',
                    })}
                  </span>
                </div>
              </div>
            </div>

            {#if store.description}
              <div class="about-card">
                <h3>Tentang Kami</h3>
                <p class="about-description">{store.description}</p>
              </div>
            {/if}
          </div>
        {/if}
      </div>
    </div>

    <!-- Sticky CTA for Mobile -->
    <div class="sticky-cta">
      <button class="btn-chat" on:click={() => window.open(`https://wa.me/${store?.phone?.replace(/\D/g, '')}`, '_blank')}>
        💬 Chat Toko
      </button>
      <button class="btn-order-main" on:click={() => (activeTab = 'layanan')}>
        Pesan Sekarang
      </button>
    </div>
  {/if}
</div>

<!-- Order Modal -->
{#if showOrderModal && selectedService}
  <div class="modal-overlay" on:click={closeOrderModal} on:keydown>
    <div class="modal" on:click|stopPropagation on:keydown>
      <div class="modal-header">
        <h2>Buat Pesanan</h2>
        <button class="modal-close" on:click={closeOrderModal}>×</button>
      </div>

      {#if orderSuccess}
        <div class="order-success">
          <div class="success-icon">✅</div>
          <h3>Pesanan Berhasil!</h3>
          <p>Pesanan Anda sedang menunggu konfirmasi dari toko.</p>
        </div>
      {:else}
        <form on:submit|preventDefault={submitOrder}>
          <div class="service-summary">
            <h3>{selectedService.name}</h3>
            <p class="price">Mulai dari {formatPrice(selectedService.price_start)}</p>
          </div>

          <div class="form-group">
            <label for="quantity">Jumlah (min. {selectedService.min_order} pcs)</label>
            <input
              id="quantity"
              type="number"
              bind:value={orderForm.quantity}
              min={selectedService.min_order}
              required
            />
          </div>

          <div class="form-group">
            <label for="deadline">Deadline (opsional)</label>
            <input
              id="deadline"
              type="date"
              bind:value={orderForm.deadline}
              min={new Date().toISOString().split('T')[0]}
            />
          </div>

          <div class="form-group">
            <label for="notes">Catatan Desain / Spesifikasi</label>
            <textarea
              id="notes"
              bind:value={orderForm.notes}
              rows="4"
              placeholder="Jelaskan detail pesanan Anda (warna, ukuran, desain, dll)"
            ></textarea>
          </div>

          {#if orderError}
            <div class="error-message">{orderError}</div>
          {/if}

          <div class="modal-actions">
            <button type="button" class="btn-secondary" on:click={closeOrderModal}>
              Batal
            </button>
            <button type="submit" class="btn-primary" disabled={orderLoading}>
              {orderLoading ? 'Mengirim...' : 'Kirim Pesanan'}
            </button>
          </div>
        </form>
      {/if}
    </div>
  </div>
{/if}

<style>
  .store-detail {
    min-height: calc(100vh - 80px);
    background: #f8f9fa;
    padding-bottom: 100px;
  }

  .container {
    max-width: 1200px;
    margin: 0 auto;
    padding: 2rem;
  }

  /* Loading Skeleton */
  .skeleton {
    background: linear-gradient(90deg, #e0e0e0 25%, #f0f0f0 50%, #e0e0e0 75%);
    background-size: 200% 100%;
    animation: shimmer 1.5s infinite;
    border-radius: 8px;
  }

  @keyframes shimmer {
    0% { background-position: 200% 0; }
    100% { background-position: -200% 0; }
  }

  .skeleton-header {
    display: flex;
    gap: 1.5rem;
    padding: 2rem;
    background: white;
    border-radius: 12px;
    margin-bottom: 1rem;
  }

  .skeleton-logo {
    width: 100px;
    height: 100px;
    border-radius: 50%;
  }

  .skeleton-info {
    flex: 1;
  }

  .skeleton-title {
    height: 32px;
    width: 60%;
    margin-bottom: 1rem;
  }

  .skeleton-text {
    height: 20px;
    width: 80%;
    margin-bottom: 0.5rem;
  }

  .skeleton-text.short {
    width: 40%;
  }

  .skeleton-tabs {
    display: flex;
    gap: 1rem;
    margin-bottom: 1rem;
  }

  .skeleton-tab {
    height: 40px;
    width: 100px;
  }

  .skeleton-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(280px, 1fr));
    gap: 1.5rem;
  }

  .skeleton-card {
    height: 200px;
  }

  /* Error State */
  .error {
    text-align: center;
    padding: 4rem 2rem;
    background: white;
    border-radius: 12px;
    max-width: 500px;
    margin: 2rem auto;
  }

  .error-icon {
    font-size: 4rem;
    margin-bottom: 1rem;
  }

  .error h2 {
    color: #2c3e50;
    margin-bottom: 0.5rem;
  }

  .error p {
    color: #7f8c8d;
    margin-bottom: 2rem;
  }

  /* Back Button */
  .back-button {
    background: white;
    border: 1px solid #e0e0e0;
    padding: 0.5rem 1rem;
    border-radius: 6px;
    cursor: pointer;
    margin-bottom: 1.5rem;
    transition: all 0.3s;
    font-size: 0.9rem;
  }

  .back-button:hover {
    background: #f8f9fa;
    border-color: #3498db;
    color: #3498db;
  }

  /* Store Header */
  .store-header {
    background: white;
    border-radius: 12px;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.1);
    margin-bottom: 1.5rem;
    overflow: hidden;
  }

  .store-header-main {
    display: flex;
    gap: 1.5rem;
    padding: 2rem;
  }

  .store-logo {
    width: 100px;
    height: 100px;
    border-radius: 50%;
    overflow: hidden;
    background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
  }

  .store-logo img {
    width: 100%;
    height: 100%;
    object-fit: cover;
  }

  .logo-placeholder {
    font-size: 3rem;
  }

  .store-info {
    flex: 1;
  }

  .store-name-row {
    display: flex;
    align-items: center;
    gap: 1rem;
    flex-wrap: wrap;
    margin-bottom: 0.5rem;
  }

  .store-name-row h1 {
    margin: 0;
    color: #2c3e50;
    font-size: 1.75rem;
  }

  .badge {
    padding: 0.25rem 0.75rem;
    border-radius: 20px;
    font-size: 0.8rem;
    font-weight: 500;
  }

  .badge.verified {
    background: #e8f5e9;
    color: #2e7d32;
  }

  .badge.inactive {
    background: #ffebee;
    color: #c62828;
  }

  .store-meta {
    display: flex;
    gap: 1.5rem;
    flex-wrap: wrap;
    margin-bottom: 0.5rem;
    color: #7f8c8d;
    font-size: 0.95rem;
  }

  .rating {
    display: flex;
    align-items: center;
    gap: 0.5rem;
  }

  .stars {
    color: #f1c40f;
  }

  .rating-value {
    font-weight: 600;
    color: #2c3e50;
  }

  .rating-count {
    color: #95a5a6;
  }

  .store-stats {
    color: #7f8c8d;
    font-size: 0.9rem;
  }

  .store-stats .stat strong {
    color: #2c3e50;
  }

  .store-brief {
    padding: 1rem 2rem 2rem;
    border-top: 1px solid #f0f0f0;
  }

  .description {
    color: #7f8c8d;
    line-height: 1.6;
    margin: 0 0 1rem 0;
  }

  .no-description {
    font-style: italic;
    color: #bdc3c7;
  }

  .btn-link {
    background: none;
    border: none;
    color: #3498db;
    cursor: pointer;
    padding: 0;
    font-size: inherit;
  }

  .btn-link:hover {
    text-decoration: underline;
  }

  .quick-info {
    display: flex;
    gap: 2rem;
    flex-wrap: wrap;
    color: #7f8c8d;
    font-size: 0.9rem;
  }

  /* Tab Navigation */
  .tab-navigation {
    display: flex;
    background: white;
    border-radius: 12px;
    padding: 0.5rem;
    margin-bottom: 1.5rem;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.1);
    position: sticky;
    top: 80px;
    z-index: 10;
    overflow-x: auto;
  }

  .tab-navigation button {
    flex: 1;
    padding: 1rem 1.5rem;
    border: none;
    background: transparent;
    cursor: pointer;
    font-size: 0.95rem;
    font-weight: 500;
    color: #7f8c8d;
    border-radius: 8px;
    transition: all 0.3s;
    white-space: nowrap;
  }

  .tab-navigation button:hover {
    color: #3498db;
    background: #f8f9fa;
  }

  .tab-navigation button.active {
    background: #3498db;
    color: white;
  }

  /* Tab Content */
  .tab-content {
    background: white;
    border-radius: 12px;
    padding: 2rem;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.1);
  }

  /* Empty State */
  .empty-state {
    text-align: center;
    padding: 3rem;
  }

  .empty-icon {
    font-size: 4rem;
    margin-bottom: 1rem;
  }

  .empty-state h3 {
    color: #2c3e50;
    margin: 0 0 0.5rem 0;
  }

  .empty-state p {
    color: #7f8c8d;
    margin: 0;
  }

  /* Services Grid */
  .services-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(300px, 1fr));
    gap: 1.5rem;
  }

  .service-card {
    border: 1px solid #e0e0e0;
    border-radius: 12px;
    padding: 1.5rem;
    transition: all 0.3s;
  }

  .service-card:hover {
    box-shadow: 0 4px 12px rgba(0, 0, 0, 0.1);
    transform: translateY(-2px);
  }

  .service-header {
    display: flex;
    justify-content: space-between;
    align-items: flex-start;
    margin-bottom: 0.75rem;
  }

  .service-header h3 {
    margin: 0;
    color: #2c3e50;
    font-size: 1.1rem;
  }

  .service-description {
    color: #7f8c8d;
    font-size: 0.9rem;
    margin: 0 0 1rem 0;
    line-height: 1.5;
  }

  .service-details {
    display: grid;
    grid-template-columns: repeat(3, 1fr);
    gap: 1rem;
    margin-bottom: 1.5rem;
    padding: 1rem;
    background: #f8f9fa;
    border-radius: 8px;
  }

  .detail-item {
    text-align: center;
  }

  .detail-item .label {
    display: block;
    font-size: 0.75rem;
    color: #95a5a6;
    margin-bottom: 0.25rem;
  }

  .detail-item .value {
    font-weight: 600;
    color: #2c3e50;
    font-size: 0.9rem;
  }

  .detail-item .value.price {
    color: #2ecc71;
  }

  .btn-order {
    width: 100%;
    padding: 0.75rem;
    background: #3498db;
    color: white;
    border: none;
    border-radius: 8px;
    font-size: 1rem;
    font-weight: 500;
    cursor: pointer;
    transition: all 0.3s;
  }

  .btn-order:hover:not(:disabled) {
    background: #2980b9;
  }

  .btn-order:disabled {
    background: #bdc3c7;
    cursor: not-allowed;
  }

  /* Portfolio Grid */
  .portfolio-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(250px, 1fr));
    gap: 1rem;
  }

  .portfolio-item {
    position: relative;
    border-radius: 12px;
    overflow: hidden;
    aspect-ratio: 1;
    cursor: pointer;
  }

  .portfolio-item.featured {
    grid-column: span 2;
    grid-row: span 2;
  }

  .portfolio-item img {
    width: 100%;
    height: 100%;
    object-fit: cover;
    transition: transform 0.3s;
  }

  .portfolio-item:hover img {
    transform: scale(1.05);
  }

  .featured-badge {
    position: absolute;
    top: 1rem;
    left: 1rem;
    background: rgba(241, 196, 15, 0.9);
    color: #2c3e50;
    padding: 0.25rem 0.75rem;
    border-radius: 20px;
    font-size: 0.8rem;
    font-weight: 500;
    z-index: 2;
  }

  .portfolio-overlay {
    position: absolute;
    bottom: 0;
    left: 0;
    right: 0;
    background: linear-gradient(transparent, rgba(0, 0, 0, 0.8));
    padding: 2rem 1rem 1rem;
    color: white;
    opacity: 0;
    transition: opacity 0.3s;
  }

  .portfolio-item:hover .portfolio-overlay {
    opacity: 1;
  }

  .portfolio-overlay h4 {
    margin: 0 0 0.25rem 0;
    font-size: 1rem;
  }

  .portfolio-overlay p {
    margin: 0;
    font-size: 0.85rem;
    opacity: 0.9;
  }

  /* Reviews Section */
  .reviews-summary {
    text-align: center;
    padding: 2rem;
    background: #f8f9fa;
    border-radius: 12px;
    margin-bottom: 2rem;
  }

  .rating-big {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 0.5rem;
  }

  .rating-number {
    font-size: 3rem;
    font-weight: 700;
    color: #2c3e50;
  }

  .rating-stars {
    font-size: 1.5rem;
    color: #f1c40f;
  }

  .rating-total {
    color: #7f8c8d;
  }

  .reviews-list {
    display: flex;
    flex-direction: column;
    gap: 1rem;
  }

  .review-card {
    border: 1px solid #e0e0e0;
    border-radius: 12px;
    padding: 1.5rem;
  }

  .review-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: 0.75rem;
  }

  .reviewer-info {
    display: flex;
    align-items: center;
    gap: 0.75rem;
  }

  .reviewer-avatar {
    font-size: 1.5rem;
  }

  .reviewer-name {
    font-weight: 500;
    color: #2c3e50;
  }

  .review-date {
    color: #95a5a6;
    font-size: 0.85rem;
  }

  .review-rating {
    margin-bottom: 0.75rem;
  }

  .review-comment {
    color: #7f8c8d;
    line-height: 1.6;
    margin: 0;
  }

  /* About Section */
  .about-section {
    display: flex;
    flex-direction: column;
    gap: 1.5rem;
  }

  .about-card {
    border: 1px solid #e0e0e0;
    border-radius: 12px;
    padding: 1.5rem;
  }

  .about-card h3 {
    margin: 0 0 1rem 0;
    color: #2c3e50;
  }

  .info-list {
    display: flex;
    flex-direction: column;
    gap: 1rem;
  }

  .info-row {
    display: flex;
    gap: 1rem;
  }

  .info-label {
    min-width: 120px;
    color: #7f8c8d;
  }

  .info-value {
    color: #2c3e50;
  }

  .about-description {
    color: #7f8c8d;
    line-height: 1.8;
    margin: 0;
  }

  /* Sticky CTA */
  .sticky-cta {
    position: fixed;
    bottom: 0;
    left: 0;
    right: 0;
    background: white;
    padding: 1rem 2rem;
    box-shadow: 0 -4px 12px rgba(0, 0, 0, 0.1);
    display: flex;
    gap: 1rem;
    z-index: 100;
  }

  .btn-chat {
    flex: 1;
    padding: 1rem;
    background: white;
    border: 2px solid #3498db;
    color: #3498db;
    border-radius: 8px;
    font-size: 1rem;
    font-weight: 500;
    cursor: pointer;
    transition: all 0.3s;
  }

  .btn-chat:hover {
    background: #ebf5fb;
  }

  .btn-order-main {
    flex: 2;
    padding: 1rem;
    background: #3498db;
    color: white;
    border: none;
    border-radius: 8px;
    font-size: 1rem;
    font-weight: 500;
    cursor: pointer;
    transition: all 0.3s;
  }

  .btn-order-main:hover {
    background: #2980b9;
  }

  /* Modal */
  .modal-overlay {
    position: fixed;
    top: 0;
    left: 0;
    right: 0;
    bottom: 0;
    background: rgba(0, 0, 0, 0.5);
    display: flex;
    align-items: center;
    justify-content: center;
    z-index: 1000;
    padding: 1rem;
  }

  .modal {
    background: white;
    border-radius: 12px;
    width: 100%;
    max-width: 500px;
    max-height: 90vh;
    overflow-y: auto;
  }

  .modal-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 1.5rem;
    border-bottom: 1px solid #e0e0e0;
  }

  .modal-header h2 {
    margin: 0;
    color: #2c3e50;
  }

  .modal-close {
    background: none;
    border: none;
    font-size: 1.5rem;
    cursor: pointer;
    color: #7f8c8d;
    padding: 0;
    line-height: 1;
  }

  .modal-close:hover {
    color: #2c3e50;
  }

  .modal form {
    padding: 1.5rem;
  }

  .service-summary {
    background: #f8f9fa;
    padding: 1rem;
    border-radius: 8px;
    margin-bottom: 1.5rem;
  }

  .service-summary h3 {
    margin: 0 0 0.25rem 0;
    color: #2c3e50;
  }

  .service-summary .price {
    margin: 0;
    color: #2ecc71;
    font-weight: 500;
  }

  .form-group {
    margin-bottom: 1.5rem;
  }

  .form-group label {
    display: block;
    margin-bottom: 0.5rem;
    color: #2c3e50;
    font-weight: 500;
  }

  .form-group input,
  .form-group textarea {
    width: 100%;
    padding: 0.75rem;
    border: 1px solid #e0e0e0;
    border-radius: 8px;
    font-size: 1rem;
    transition: border-color 0.3s;
  }

  .form-group input:focus,
  .form-group textarea:focus {
    outline: none;
    border-color: #3498db;
  }

  .error-message {
    background: #ffebee;
    color: #c62828;
    padding: 0.75rem;
    border-radius: 8px;
    margin-bottom: 1rem;
    font-size: 0.9rem;
  }

  .modal-actions {
    display: flex;
    gap: 1rem;
    justify-content: flex-end;
  }

  .btn-primary {
    padding: 0.75rem 1.5rem;
    background: #3498db;
    color: white;
    border: none;
    border-radius: 8px;
    font-size: 1rem;
    cursor: pointer;
    transition: all 0.3s;
  }

  .btn-primary:hover:not(:disabled) {
    background: #2980b9;
  }

  .btn-primary:disabled {
    background: #bdc3c7;
    cursor: not-allowed;
  }

  .btn-secondary {
    padding: 0.75rem 1.5rem;
    background: white;
    color: #7f8c8d;
    border: 1px solid #e0e0e0;
    border-radius: 8px;
    font-size: 1rem;
    cursor: pointer;
    transition: all 0.3s;
  }

  .btn-secondary:hover {
    background: #f8f9fa;
  }

  .order-success {
    text-align: center;
    padding: 3rem;
  }

  .success-icon {
    font-size: 4rem;
    margin-bottom: 1rem;
  }

  .order-success h3 {
    color: #2ecc71;
    margin: 0 0 0.5rem 0;
  }

  .order-success p {
    color: #7f8c8d;
    margin: 0;
  }

  /* Responsive */
  @media (max-width: 768px) {
    .container {
      padding: 1rem;
    }

    .store-header-main {
      flex-direction: column;
      align-items: center;
      text-align: center;
    }

    .store-name-row {
      justify-content: center;
    }

    .store-meta {
      justify-content: center;
    }

    .quick-info {
      justify-content: center;
    }

    .tab-navigation {
      top: 60px;
    }

    .tab-navigation button {
      padding: 0.75rem 1rem;
      font-size: 0.85rem;
    }

    .services-grid {
      grid-template-columns: 1fr;
    }

    .service-details {
      grid-template-columns: 1fr;
      gap: 0.5rem;
    }

    .detail-item {
      display: flex;
      justify-content: space-between;
      text-align: left;
    }

    .portfolio-item.featured {
      grid-column: span 1;
      grid-row: span 1;
    }

    .portfolio-grid {
      grid-template-columns: repeat(2, 1fr);
    }

    .review-header {
      flex-direction: column;
      align-items: flex-start;
      gap: 0.5rem;
    }

    .info-row {
      flex-direction: column;
      gap: 0.25rem;
    }

    .info-label {
      min-width: auto;
    }

    .sticky-cta {
      padding: 1rem;
    }
  }
</style>
