<script lang="ts">
  import { onMount } from "svelte";
  import { supabase } from "../supabase";
  import { currentPage } from "../stores/navigation";
  import type { Store } from "../database.types";

  interface StoreWithStats extends Store {
    serviceCount: number;
  }

  let stores: StoreWithStats[] = [];
  let loading = true;
  let searchQuery = "";
  let sortBy: "rating" | "orders" | "newest" = "rating";

  let filterKota = "";
  let minRating = 0;
  let maxPrice = 1000000; // Default max filter
  let cities: string[] = [];

  $: filteredStores = stores
    .filter((store) => {
      const matchesSearch =
        store.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
        store.address.toLowerCase().includes(searchQuery.toLowerCase());
      const matchesKota =
        !filterKota ||
        (store.address &&
          store.address.toLowerCase().includes(filterKota.toLowerCase()));
      const matchesRating = (store.rating_avg || 0) >= minRating;
      return matchesSearch && matchesKota && matchesRating;
    })
    .sort((a, b) => {
      if (sortBy === "rating") return (b.rating_avg || 0) - (a.rating_avg || 0);
      if (sortBy === "orders")
        return (b.orders_completed || 0) - (a.orders_completed || 0);
      return (
        new Date(b.created_at).getTime() - new Date(a.created_at).getTime()
      );
    });

  onMount(async () => {
    await loadStores();
  });

  async function loadStores() {
    loading = true;

    const { data: storesData } = await supabase
      .from("stores")
      .select("*")
      .eq("is_active", true)
      .order("rating_avg", { ascending: false });

    if (storesData) {
      const data = storesData as any[];
      // Extract unique cities
      cities = data
        .map((s) => s.address?.split(",")[0]?.trim())
        .filter((v, i, a) => v && a.indexOf(v) === i) as string[];

      const storesWithCount = await Promise.all(
        data.map(async (store) => {
          const { count } = await supabase
            .from("services")
            .select("*", { count: "exact", head: true })
            .eq("store_id", store.id)
            .eq("is_active", true);

          return {
            ...store,
            serviceCount: count || 0,
          };
        }),
      );

      stores = storesWithCount;
    }

    loading = false;
  }

  function viewStore(storeId: string) {
    currentPage.set(`store-${storeId}`);
  }

  function renderStars(rating: number) {
    return "★".repeat(Math.round(rating)) + "☆".repeat(5 - Math.round(rating));
  }
</script>

<div class="home">
  <!-- Hero Section -->
  <section class="hero">
    <div class="hero-content">
      <h1>Temukan Konveksi Terbaik</h1>
      <p>
        Platform marketplace konveksi terpercaya untuk kebutuhan produksi
        pakaian Anda
      </p>

      <!-- Search & Filters -->
      <div class="search-section">
        <div class="search-container">
          <input
            type="text"
            placeholder="Cari toko atau produk..."
            bind:value={searchQuery}
            class="search-input"
          />
          <button class="search-btn">🔍</button>
        </div>

        <div class="filters-container">
          <div class="filter-group">
            <label for="kota">📍 Kota</label>
            <select id="kota" bind:value={filterKota}>
              <option value="">Semua Kota</option>
              {#each cities as city}
                <option value={city}>{city}</option>
              {/each}
            </select>
          </div>

          <div class="filter-group">
            <label for="rating">⭐ Rating</label>
            <select id="rating" bind:value={minRating}>
              <option value={0}>Semua Rating</option>
              <option value={4}>4.0 +</option>
              <option value={3}>3.0 +</option>
            </select>
          </div>

          <div class="filter-group">
            <label for="price">💰 Harga Maks</label>
            <div class="price-input">
              <span>Rp</span>
              <input
                type="number"
                id="price"
                bind:value={maxPrice}
                step="50000"
              />
            </div>
          </div>
        </div>
      </div>

      <!-- Quick Stats -->
      <div class="hero-stats">
        <div class="hero-stat">
          <span class="stat-number">{stores.length}</span>
          <span class="stat-label">Toko Aktif</span>
        </div>
        <div class="hero-stat">
          <span class="stat-number"
            >{stores.reduce(
              (acc, s) => acc + (s.orders_completed || 0),
              0,
            )}</span
          >
          <span class="stat-label">Pesanan Selesai</span>
        </div>
        <div class="hero-stat">
          <span class="stat-number"
            >{stores.reduce((acc, s) => acc + s.serviceCount, 0)}</span
          >
          <span class="stat-label">Layanan Tersedia</span>
        </div>
      </div>
    </div>
  </section>

  <!-- Stores Section -->
  <section class="stores-section">
    <div class="container">
      <div class="section-header">
        <h2>Toko Konveksi</h2>
        <div class="sort-options">
          <span>Urutkan:</span>
          <button
            class:active={sortBy === "rating"}
            on:click={() => (sortBy = "rating")}
          >
            ⭐ Rating
          </button>
          <button
            class:active={sortBy === "orders"}
            on:click={() => (sortBy = "orders")}
          >
            📦 Pesanan
          </button>
          <button
            class:active={sortBy === "newest"}
            on:click={() => (sortBy = "newest")}
          >
            🆕 Terbaru
          </button>
        </div>
      </div>

      {#if loading}
        <!-- Loading Skeleton -->
        <div class="stores-grid">
          {#each [1, 2, 3, 4, 5, 6] as _}
            <div class="store-card skeleton-card">
              <div class="skeleton skeleton-header"></div>
              <div class="skeleton skeleton-text"></div>
              <div class="skeleton skeleton-text short"></div>
              <div class="skeleton skeleton-button"></div>
            </div>
          {/each}
        </div>
      {:else if filteredStores.length === 0}
        <div class="empty-state">
          <div class="empty-icon">🏪</div>
          <h3>Tidak ada toko ditemukan</h3>
          <p>Coba ubah kata kunci pencarian Anda</p>
        </div>
      {:else}
        <div class="stores-grid">
          {#each filteredStores as store}
            <div
              class="store-card"
              on:click={() => viewStore(store.id)}
              on:keydown
              role="button"
              tabindex="0"
            >
              <!-- Store Logo -->
              <div class="store-logo-container">
                {#if store.logo_url}
                  <img
                    src={store.logo_url}
                    alt={store.name}
                    class="store-logo"
                  />
                {:else}
                  <div class="store-logo-placeholder">🏪</div>
                {/if}
                {#if store.is_active}
                  <span class="verified-badge" title="Terverifikasi">✔</span>
                {/if}
              </div>

              <!-- Store Info -->
              <div class="store-content">
                <h3>{store.name}</h3>

                <!-- Rating & Stats -->
                <div class="store-rating">
                  <span class="stars">{renderStars(store.rating_avg || 0)}</span
                  >
                  <span class="rating-value"
                    >{(store.rating_avg || 0).toFixed(1)}</span
                  >
                  <span class="rating-count"
                    >({store.rating_count || 0} ulasan)</span
                  >
                </div>

                <p class="store-description">
                  {store.description || "Toko konveksi terpercaya"}
                </p>

                <!-- Store Meta -->
                <div class="store-meta">
                  <span class="meta-item">
                    <span class="meta-icon">📍</span>
                    {store.address || "Lokasi tidak tersedia"}
                  </span>
                </div>

                <!-- Store Stats -->
                <div class="store-stats">
                  <div class="stat-item">
                    <span class="stat-value">{store.serviceCount}</span>
                    <span class="stat-label">Layanan</span>
                  </div>
                  <div class="stat-item">
                    <span class="stat-value">{store.orders_completed || 0}</span
                    >
                    <span class="stat-label">Pesanan</span>
                  </div>
                </div>

                <button class="view-button">
                  Lihat Toko
                  <span class="arrow">→</span>
                </button>
              </div>
            </div>
          {/each}
        </div>
      {/if}
    </div>
  </section>

  <!-- Features Section -->
  <section class="features-section">
    <div class="container">
      <h2>Mengapa Memilih Kami?</h2>
      <div class="features-grid">
        <div class="feature-card">
          <div class="feature-icon">🏆</div>
          <h3>Toko Terverifikasi</h3>
          <p>
            Semua toko telah melalui proses verifikasi untuk menjamin kualitas
          </p>
        </div>
        <div class="feature-card">
          <div class="feature-icon">💬</div>
          <h3>Komunikasi Mudah</h3>
          <p>Chat langsung dengan pemilik toko untuk diskusi pesanan</p>
        </div>
        <div class="feature-card">
          <div class="feature-icon">⭐</div>
          <h3>Ulasan Transparan</h3>
          <p>Lihat ulasan asli dari pelanggan sebelumnya</p>
        </div>
        <div class="feature-card">
          <div class="feature-icon">🚀</div>
          <h3>Proses Cepat</h3>
          <p>Sistem pemesanan yang efisien dan mudah digunakan</p>
        </div>
      </div>
    </div>
  </section>
</div>

<style>
  .home {
    min-height: calc(100vh - 80px);
  }

  /* Hero Section */
  .hero {
    background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
    color: white;
    padding: 4rem 2rem;
    text-align: center;
  }

  .hero-content {
    max-width: 800px;
    margin: 0 auto;
  }

  .hero-content h1 {
    margin: 0 0 1rem 0;
    font-size: 3rem;
    font-weight: 700;
  }

  .hero-content p {
    margin: 0 0 2rem 0;
    font-size: 1.25rem;
    opacity: 0.95;
  }

  /* Search & Filters */
  .search-section {
    max-width: 600px;
    margin: 0 auto 3rem;
  }

  .search-container {
    display: flex;
    background: white;
    border-radius: 50px;
    overflow: hidden;
    box-shadow: 0 4px 20px rgba(0, 0, 0, 0.2);
    margin-bottom: 1.5rem;
  }

  .search-input {
    flex: 1;
    padding: 1.25rem 2rem;
    border: none;
    font-size: 1.1rem;
    outline: none;
    color: #2c3e50;
  }

  .search-btn {
    padding: 0 2rem;
    background: #3498db;
    border: none;
    cursor: pointer;
    font-size: 1.25rem;
    transition: background 0.3s;
  }

  .search-btn:hover {
    background: #2980b9;
  }

  .filters-container {
    display: flex;
    gap: 1.5rem;
    background: rgba(255, 255, 255, 0.15);
    backdrop-filter: blur(10px);
    padding: 1.5rem;
    border-radius: 16px;
    border: 1px solid rgba(255, 255, 255, 0.2);
    flex-wrap: wrap;
    justify-content: center;
  }

  .filter-group {
    display: flex;
    flex-direction: column;
    align-items: flex-start;
    gap: 0.5rem;
  }

  .filter-group label {
    font-size: 0.85rem;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    opacity: 0.9;
  }

  .filter-group select,
  .price-input input {
    background: white;
    border: 1px solid rgba(255, 255, 255, 0.3);
    padding: 0.6rem 1rem;
    border-radius: 8px;
    font-size: 0.95rem;
    color: #2c3e50;
    outline: none;
    min-width: 150px;
  }

  .price-input {
    display: flex;
    align-items: center;
    background: white;
    border-radius: 8px;
    padding-left: 0.75rem;
  }

  .price-input span {
    color: #7f8c8d;
    font-size: 0.9rem;
    font-weight: 600;
  }

  .price-input input {
    border: none;
    min-width: 120px;
  }

  /* Hero Stats */
  .hero-stats {
    display: flex;
    justify-content: center;
    gap: 4rem;
    margin-top: 2rem;
  }

  .hero-stat {
    display: flex;
    flex-direction: column;
    align-items: center;
  }

  .hero-stat .stat-number {
    font-size: 2.5rem;
    font-weight: 800;
    line-height: 1;
    margin-bottom: 0.5rem;
  }

  .hero-stat .stat-label {
    font-size: 0.9rem;
    font-weight: 500;
    text-transform: uppercase;
    letter-spacing: 0.1em;
    opacity: 0.8;
  }

  /* Stores Section */
  .stores-section {
    padding: 4rem 0;
    background: #f8f9fa;
  }

  .container {
    max-width: 1200px;
    margin: 0 auto;
    padding: 0 2rem;
  }

  .section-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: 2rem;
    flex-wrap: wrap;
    gap: 1rem;
  }

  .section-header h2 {
    margin: 0;
    color: #2c3e50;
    font-size: 1.75rem;
  }

  .sort-options {
    display: flex;
    align-items: center;
    gap: 0.5rem;
  }

  .sort-options span {
    color: #7f8c8d;
    font-size: 0.9rem;
  }

  .sort-options button {
    padding: 0.5rem 1rem;
    border: 1px solid #e0e0e0;
    background: white;
    border-radius: 20px;
    cursor: pointer;
    font-size: 0.85rem;
    transition: all 0.3s;
  }

  .sort-options button:hover {
    border-color: #3498db;
    color: #3498db;
  }

  .sort-options button.active {
    background: #3498db;
    color: white;
    border-color: #3498db;
  }

  /* Loading Skeleton */
  .skeleton {
    background: linear-gradient(90deg, #e0e0e0 25%, #f0f0f0 50%, #e0e0e0 75%);
    background-size: 200% 100%;
    animation: shimmer 1.5s infinite;
    border-radius: 8px;
  }

  @keyframes shimmer {
    0% {
      background-position: 200% 0;
    }
    100% {
      background-position: -200% 0;
    }
  }

  .skeleton-card {
    padding: 2rem;
  }

  .skeleton-header {
    height: 80px;
    width: 80px;
    border-radius: 50%;
    margin: 0 auto 1rem;
  }

  .skeleton-text {
    height: 20px;
    margin-bottom: 0.75rem;
  }

  .skeleton-text.short {
    width: 60%;
  }

  .skeleton-button {
    height: 44px;
    margin-top: 1rem;
  }

  /* Empty State */
  .empty-state {
    text-align: center;
    padding: 4rem 2rem;
    background: white;
    border-radius: 12px;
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

  /* Stores Grid */
  .stores-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(340px, 1fr));
    gap: 2rem;
  }

  .store-card {
    background: white;
    border-radius: 16px;
    overflow: hidden;
    box-shadow: 0 2px 12px rgba(0, 0, 0, 0.08);
    transition: all 0.3s;
    cursor: pointer;
  }

  .store-card:hover {
    box-shadow: 0 8px 30px rgba(0, 0, 0, 0.12);
    transform: translateY(-4px);
  }

  .store-logo-container {
    position: relative;
    background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
    padding: 2rem;
    display: flex;
    justify-content: center;
    align-items: center;
  }

  .store-logo {
    width: 80px;
    height: 80px;
    border-radius: 50%;
    object-fit: cover;
    border: 4px solid white;
    box-shadow: 0 4px 12px rgba(0, 0, 0, 0.2);
  }

  .store-logo-placeholder {
    width: 80px;
    height: 80px;
    border-radius: 50%;
    background: white;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 2.5rem;
    box-shadow: 0 4px 12px rgba(0, 0, 0, 0.2);
  }

  .verified-badge {
    position: absolute;
    top: 1rem;
    right: 1rem;
    background: #2ecc71;
    color: white;
    width: 28px;
    height: 28px;
    border-radius: 50%;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 0.9rem;
    box-shadow: 0 2px 8px rgba(46, 204, 113, 0.4);
  }

  .store-content {
    padding: 1.5rem;
  }

  .store-content h3 {
    margin: 0 0 0.5rem 0;
    color: #2c3e50;
    font-size: 1.25rem;
  }

  .store-rating {
    display: flex;
    align-items: center;
    gap: 0.5rem;
    margin-bottom: 0.75rem;
  }

  .stars {
    color: #f1c40f;
    font-size: 1rem;
  }

  .rating-value {
    font-weight: 600;
    color: #2c3e50;
  }

  .rating-count {
    color: #95a5a6;
    font-size: 0.85rem;
  }

  .store-description {
    color: #7f8c8d;
    margin: 0 0 1rem 0;
    line-height: 1.5;
    font-size: 0.9rem;
    display: -webkit-box;
    -webkit-line-clamp: 2;
    -webkit-box-orient: vertical;
    overflow: hidden;
  }

  .store-meta {
    margin-bottom: 1rem;
  }

  .meta-item {
    display: flex;
    align-items: center;
    gap: 0.5rem;
    color: #7f8c8d;
    font-size: 0.85rem;
  }

  .meta-icon {
    font-size: 1rem;
  }

  .store-stats {
    display: flex;
    gap: 2rem;
    padding: 1rem 0;
    border-top: 1px solid #f0f0f0;
    border-bottom: 1px solid #f0f0f0;
    margin-bottom: 1rem;
  }

  .stat-item {
    display: flex;
    flex-direction: column;
  }

  .stat-item .stat-value {
    font-size: 1.25rem;
    font-weight: 700;
    color: #2c3e50;
  }

  .stat-item .stat-label {
    font-size: 0.8rem;
    color: #95a5a6;
  }

  .view-button {
    width: 100%;
    padding: 0.875rem;
    background: #3498db;
    color: white;
    border: none;
    border-radius: 8px;
    font-weight: 600;
    cursor: pointer;
    transition: all 0.3s;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 0.5rem;
  }

  .view-button:hover {
    background: #2980b9;
  }

  .view-button .arrow {
    transition: transform 0.3s;
  }

  .store-card:hover .view-button .arrow {
    transform: translateX(4px);
  }

  /* Features Section */
  .features-section {
    padding: 4rem 0;
    background: white;
  }

  .features-section h2 {
    text-align: center;
    color: #2c3e50;
    margin: 0 0 3rem 0;
    font-size: 2rem;
  }

  .features-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
    gap: 2rem;
  }

  .feature-card {
    text-align: center;
    padding: 2rem;
    border-radius: 12px;
    transition: all 0.3s;
  }

  .feature-card:hover {
    background: #f8f9fa;
  }

  .feature-icon {
    font-size: 3rem;
    margin-bottom: 1rem;
  }

  .feature-card h3 {
    color: #2c3e50;
    margin: 0 0 0.5rem 0;
  }

  .feature-card p {
    color: #7f8c8d;
    margin: 0;
    line-height: 1.6;
  }

  /* Responsive */
  @media (max-width: 768px) {
    .hero-content h1 {
      font-size: 2rem;
    }

    .hero-content p {
      font-size: 1rem;
    }

    .hero-stats {
      gap: 1.5rem;
    }

    .hero-stat .stat-number {
      font-size: 1.5rem;
    }

    .section-header {
      flex-direction: column;
      align-items: flex-start;
    }

    .sort-options {
      flex-wrap: wrap;
    }

    .stores-grid {
      grid-template-columns: 1fr;
    }

    .container {
      padding: 0 1rem;
    }

    .features-grid {
      grid-template-columns: 1fr;
    }
  }
</style>
