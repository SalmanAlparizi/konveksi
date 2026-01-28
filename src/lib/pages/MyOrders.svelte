<script lang="ts">
  import { onMount } from 'svelte';
  import { supabase } from '../supabase';
  import { authStore } from '../stores/auth';
  import { currentPage } from '../stores/navigation';
  import type { Order, OrderStatus, Service, Store } from '../database.types';

  interface OrderWithDetails extends Order {
    services: Pick<Service, 'name'> | null;
    stores: Pick<Store, 'id' | 'name' | 'phone'>;
  }

  let orders: OrderWithDetails[] = [];
  let loading = true;
  let activeFilter: 'all' | OrderStatus = 'all';
  let showReviewModal = false;
  let selectedOrder: OrderWithDetails | null = null;
  let reviewForm = {
    rating: 5,
    comment: '',
  };
  let reviewLoading = false;
  let reviewError = '';
  let reviewSuccess = false;

  $: filteredOrders = activeFilter === 'all' 
    ? orders 
    : orders.filter(o => o.status === activeFilter);

  $: pendingCount = orders.filter(o => o.status === 'pending').length;
  $: processingCount = orders.filter(o => o.status === 'processing' || o.status === 'accepted').length;
  $: completedCount = orders.filter(o => o.status === 'completed').length;

  onMount(async () => {
    await loadOrders();
  });

  async function loadOrders() {
    if (!$authStore.user) return;

    loading = true;

    const { data } = await supabase
      .from('orders')
      .select('*, services(name), stores(id, name, phone)')
      .eq('customer_id', $authStore.user.id)
      .order('created_at', { ascending: false });

    if (data) {
      orders = data as OrderWithDetails[];
    }

    loading = false;
  }

  async function cancelOrder(orderId: string) {
    if (!confirm('Batalkan pesanan ini?')) return;

    const { error } = await supabase
      .from('orders')
      .update({ status: 'cancelled' })
      .eq('id', orderId);

    if (!error) {
      await loadOrders();
    }
  }

  function openReviewModal(order: OrderWithDetails) {
    selectedOrder = order;
    reviewForm = { rating: 5, comment: '' };
    reviewError = '';
    reviewSuccess = false;
    showReviewModal = true;
  }

  function closeReviewModal() {
    showReviewModal = false;
    selectedOrder = null;
  }

  async function submitReview() {
    if (!$authStore.user || !selectedOrder) return;

    reviewLoading = true;
    reviewError = '';

    // Check if review already exists
    const { data: existingReview } = await supabase
      .from('reviews')
      .select('id')
      .eq('store_id', selectedOrder.store_id)
      .eq('user_id', $authStore.user.id)
      .maybeSingle();

    if (existingReview) {
      reviewError = 'Anda sudah memberikan ulasan untuk toko ini.';
      reviewLoading = false;
      return;
    }

    const { error } = await supabase.from('reviews').insert({
      store_id: selectedOrder.store_id,
      user_id: $authStore.user.id,
      order_id: selectedOrder.id,
      rating: reviewForm.rating,
      comment: reviewForm.comment,
    });

    reviewLoading = false;

    if (error) {
      reviewError = 'Gagal mengirim ulasan. Silakan coba lagi.';
    } else {
      reviewSuccess = true;
      setTimeout(() => {
        closeReviewModal();
      }, 2000);
    }
  }

  function formatDate(dateStr: string) {
    return new Date(dateStr).toLocaleDateString('id-ID', {
      year: 'numeric',
      month: 'long',
      day: 'numeric',
    });
  }

  function formatPrice(price: number) {
    return new Intl.NumberFormat('id-ID', {
      style: 'currency',
      currency: 'IDR',
      minimumFractionDigits: 0,
    }).format(price);
  }

  function getStatusInfo(status: OrderStatus) {
    const info: Record<OrderStatus, { label: string; color: string; icon: string; step: number }> = {
      pending: { label: 'Menunggu Konfirmasi', color: '#f39c12', icon: '⏳', step: 1 },
      accepted: { label: 'Diterima', color: '#3498db', icon: '✓', step: 2 },
      processing: { label: 'Sedang Diproses', color: '#9b59b6', icon: '⚙️', step: 3 },
      completed: { label: 'Selesai', color: '#2ecc71', icon: '✅', step: 4 },
      rejected: { label: 'Ditolak', color: '#e74c3c', icon: '✕', step: 0 },
      cancelled: { label: 'Dibatalkan', color: '#95a5a6', icon: '⊘', step: 0 },
    };
    return info[status];
  }

  function viewStore(storeId: string) {
    currentPage.set(`store-${storeId}`);
  }
</script>

<div class="my-orders">
  <div class="container">
    <div class="page-header">
      <h1>Pesanan Saya</h1>
    </div>

    <!-- Stats Summary -->
    <div class="stats-summary">
      <div class="stat-item" class:active={activeFilter === 'pending'} on:click={() => activeFilter = 'pending'} role="button" tabindex="0" on:keydown>
        <span class="stat-icon">⏳</span>
        <span class="stat-value">{pendingCount}</span>
        <span class="stat-label">Menunggu</span>
      </div>
      <div class="stat-item" class:active={activeFilter === 'processing'} on:click={() => activeFilter = 'processing'} role="button" tabindex="0" on:keydown>
        <span class="stat-icon">⚙️</span>
        <span class="stat-value">{processingCount}</span>
        <span class="stat-label">Diproses</span>
      </div>
      <div class="stat-item" class:active={activeFilter === 'completed'} on:click={() => activeFilter = 'completed'} role="button" tabindex="0" on:keydown>
        <span class="stat-icon">✅</span>
        <span class="stat-value">{completedCount}</span>
        <span class="stat-label">Selesai</span>
      </div>
    </div>

    <!-- Filter Tabs -->
    <div class="filter-tabs">
      <button class:active={activeFilter === 'all'} on:click={() => activeFilter = 'all'}>
        Semua
      </button>
      <button class:active={activeFilter === 'pending'} on:click={() => activeFilter = 'pending'}>
        Menunggu
      </button>
      <button class:active={activeFilter === 'accepted'} on:click={() => activeFilter = 'accepted'}>
        Diterima
      </button>
      <button class:active={activeFilter === 'processing'} on:click={() => activeFilter = 'processing'}>
        Diproses
      </button>
      <button class:active={activeFilter === 'completed'} on:click={() => activeFilter = 'completed'}>
        Selesai
      </button>
    </div>

    {#if loading}
      <!-- Loading Skeleton -->
      <div class="orders-list">
        {#each [1, 2, 3] as _}
          <div class="order-card skeleton-card">
            <div class="skeleton skeleton-header"></div>
            <div class="skeleton skeleton-text"></div>
            <div class="skeleton skeleton-text short"></div>
            <div class="skeleton skeleton-progress"></div>
          </div>
        {/each}
      </div>
    {:else if filteredOrders.length === 0}
      <div class="empty-state">
        <div class="empty-icon">📦</div>
        <h3>Belum ada pesanan</h3>
        <p>
          {#if activeFilter === 'all'}
            Anda belum memiliki pesanan. Mulai pesan dari toko konveksi favorit Anda!
          {:else}
            Tidak ada pesanan dengan status ini.
          {/if}
        </p>
        {#if activeFilter === 'all'}
          <button class="btn-primary" on:click={() => currentPage.set('home')}>
            Cari Konveksi
          </button>
        {/if}
      </div>
    {:else}
      <div class="orders-list">
        {#each filteredOrders as order}
          {@const statusInfo = getStatusInfo(order.status)}
          <div class="order-card">
            <div class="order-header">
              <div class="store-info" on:click={() => viewStore(order.stores.id)} role="button" tabindex="0" on:keydown>
                <span class="store-icon">🏪</span>
                <div>
                  <h3>{order.stores.name}</h3>
                  <span class="order-date">{formatDate(order.created_at)}</span>
                </div>
              </div>
              <span class="status-badge" style="background: {statusInfo.color}">
                {statusInfo.icon} {statusInfo.label}
              </span>
            </div>

            <div class="order-body">
              <div class="order-service">
                <span class="service-name">{order.services?.name || 'Layanan'}</span>
                <span class="service-qty">× {order.quantity} pcs</span>
              </div>

              {#if order.notes}
                <div class="order-notes">
                  <span class="notes-label">Catatan:</span>
                  <p>{order.notes}</p>
                </div>
              {/if}

              <div class="order-meta">
                {#if order.deadline}
                  <span class="meta-item">
                    <span class="meta-icon">📅</span>
                    Deadline: {formatDate(order.deadline)}
                  </span>
                {/if}
                {#if order.total_price > 0}
                  <span class="meta-item price">
                    <span class="meta-icon">💰</span>
                    {formatPrice(order.total_price)}
                  </span>
                {/if}
              </div>

              <!-- Progress Indicator -->
              {#if statusInfo.step > 0}
                <div class="progress-indicator">
                  <div class="progress-step" class:completed={statusInfo.step >= 1} class:active={statusInfo.step === 1}>
                    <span class="step-dot"></span>
                    <span class="step-label">Menunggu</span>
                  </div>
                  <div class="progress-line" class:completed={statusInfo.step >= 2}></div>
                  <div class="progress-step" class:completed={statusInfo.step >= 2} class:active={statusInfo.step === 2}>
                    <span class="step-dot"></span>
                    <span class="step-label">Diterima</span>
                  </div>
                  <div class="progress-line" class:completed={statusInfo.step >= 3}></div>
                  <div class="progress-step" class:completed={statusInfo.step >= 3} class:active={statusInfo.step === 3}>
                    <span class="step-dot"></span>
                    <span class="step-label">Diproses</span>
                  </div>
                  <div class="progress-line" class:completed={statusInfo.step >= 4}></div>
                  <div class="progress-step" class:completed={statusInfo.step >= 4} class:active={statusInfo.step === 4}>
                    <span class="step-dot"></span>
                    <span class="step-label">Selesai</span>
                  </div>
                </div>
              {/if}
            </div>

            <div class="order-footer">
              <div class="order-actions">
                {#if order.status === 'pending'}
                  <button class="btn-cancel" on:click={() => cancelOrder(order.id)}>
                    Batalkan
                  </button>
                {/if}
                
                {#if order.stores.phone}
                  <button class="btn-chat" on:click={() => window.open(`https://wa.me/${order.stores.phone.replace(/\D/g, '')}`, '_blank')}>
                    💬 Chat Toko
                  </button>
                {/if}

                {#if order.status === 'completed'}
                  <button class="btn-review" on:click={() => openReviewModal(order)}>
                    ⭐ Beri Ulasan
                  </button>
                {/if}

                <button class="btn-detail" on:click={() => viewStore(order.stores.id)}>
                  Lihat Toko
                </button>
              </div>
            </div>
          </div>
        {/each}
      </div>
    {/if}
  </div>
</div>

<!-- Review Modal -->
{#if showReviewModal && selectedOrder}
  <div class="modal-overlay" on:click={closeReviewModal} role="button" tabindex="0" on:keydown>
    <div class="modal" on:click|stopPropagation role="dialog" on:keydown>
      <div class="modal-header">
        <h2>Beri Ulasan</h2>
        <button class="modal-close" on:click={closeReviewModal}>×</button>
      </div>

      {#if reviewSuccess}
        <div class="review-success">
          <div class="success-icon">✅</div>
          <h3>Terima Kasih!</h3>
          <p>Ulasan Anda telah berhasil dikirim.</p>
        </div>
      {:else}
        <form on:submit|preventDefault={submitReview}>
          <div class="review-store">
            <span class="store-icon">🏪</span>
            <span class="store-name">{selectedOrder.stores.name}</span>
          </div>

          <div class="form-group">
            <label>Rating</label>
            <div class="rating-input">
              {#each [1, 2, 3, 4, 5] as star}
                <button 
                  type="button"
                  class="star-btn"
                  class:active={reviewForm.rating >= star}
                  on:click={() => reviewForm.rating = star}
                >
                  {reviewForm.rating >= star ? '★' : '☆'}
                </button>
              {/each}
            </div>
          </div>

          <div class="form-group">
            <label for="comment">Komentar (opsional)</label>
            <textarea
              id="comment"
              bind:value={reviewForm.comment}
              rows="4"
              placeholder="Bagikan pengalaman Anda dengan toko ini..."
            ></textarea>
          </div>

          {#if reviewError}
            <div class="error-message">{reviewError}</div>
          {/if}

          <div class="modal-actions">
            <button type="button" class="btn-secondary" on:click={closeReviewModal}>
              Batal
            </button>
            <button type="submit" class="btn-primary" disabled={reviewLoading}>
              {reviewLoading ? 'Mengirim...' : 'Kirim Ulasan'}
            </button>
          </div>
        </form>
      {/if}
    </div>
  </div>
{/if}

<style>
  .my-orders {
    min-height: calc(100vh - 80px);
    background: #f8f9fa;
    padding-bottom: 100px;
  }

  .container {
    max-width: 800px;
    margin: 0 auto;
    padding: 2rem;
  }

  .page-header {
    margin-bottom: 2rem;
  }

  .page-header h1 {
    margin: 0;
    color: #2c3e50;
    font-size: 1.75rem;
  }

  /* Stats Summary */
  .stats-summary {
    display: flex;
    gap: 1rem;
    margin-bottom: 1.5rem;
  }

  .stat-item {
    flex: 1;
    background: white;
    border-radius: 12px;
    padding: 1rem;
    text-align: center;
    cursor: pointer;
    transition: all 0.3s;
    border: 2px solid transparent;
  }

  .stat-item:hover {
    border-color: #3498db;
  }

  .stat-item.active {
    border-color: #3498db;
    background: #ebf5fb;
  }

  .stat-icon {
    font-size: 1.5rem;
    display: block;
    margin-bottom: 0.5rem;
  }

  .stat-value {
    font-size: 1.5rem;
    font-weight: 700;
    color: #2c3e50;
    display: block;
  }

  .stat-label {
    font-size: 0.8rem;
    color: #7f8c8d;
  }

  /* Filter Tabs */
  .filter-tabs {
    display: flex;
    gap: 0.5rem;
    margin-bottom: 1.5rem;
    overflow-x: auto;
    padding-bottom: 0.5rem;
  }

  .filter-tabs button {
    padding: 0.5rem 1rem;
    border: 1px solid #e0e0e0;
    background: white;
    border-radius: 20px;
    cursor: pointer;
    font-size: 0.9rem;
    white-space: nowrap;
    transition: all 0.3s;
  }

  .filter-tabs button:hover {
    border-color: #3498db;
    color: #3498db;
  }

  .filter-tabs button.active {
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
    0% { background-position: 200% 0; }
    100% { background-position: -200% 0; }
  }

  .skeleton-card {
    padding: 1.5rem;
    margin-bottom: 1rem;
  }

  .skeleton-header {
    height: 24px;
    width: 60%;
    margin-bottom: 1rem;
  }

  .skeleton-text {
    height: 16px;
    margin-bottom: 0.5rem;
  }

  .skeleton-text.short {
    width: 40%;
  }

  .skeleton-progress {
    height: 40px;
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
    margin: 0 0 2rem 0;
  }

  /* Orders List */
  .orders-list {
    display: flex;
    flex-direction: column;
    gap: 1rem;
  }

  .order-card {
    background: white;
    border-radius: 12px;
    overflow: hidden;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.05);
  }

  .order-header {
    display: flex;
    justify-content: space-between;
    align-items: flex-start;
    padding: 1.25rem;
    background: #f8f9fa;
    gap: 1rem;
  }

  .store-info {
    display: flex;
    align-items: center;
    gap: 0.75rem;
    cursor: pointer;
  }

  .store-info:hover h3 {
    color: #3498db;
  }

  .store-icon {
    font-size: 2rem;
  }

  .store-info h3 {
    margin: 0;
    color: #2c3e50;
    font-size: 1rem;
    transition: color 0.3s;
  }

  .order-date {
    font-size: 0.85rem;
    color: #95a5a6;
  }

  .status-badge {
    padding: 0.35rem 0.75rem;
    border-radius: 20px;
    font-size: 0.8rem;
    color: white;
    font-weight: 500;
    white-space: nowrap;
  }

  .order-body {
    padding: 1.25rem;
  }

  .order-service {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: 1rem;
  }

  .service-name {
    font-weight: 600;
    color: #2c3e50;
  }

  .service-qty {
    color: #7f8c8d;
  }

  .order-notes {
    background: #f8f9fa;
    padding: 0.75rem;
    border-radius: 8px;
    margin-bottom: 1rem;
  }

  .notes-label {
    font-size: 0.85rem;
    color: #7f8c8d;
    display: block;
    margin-bottom: 0.25rem;
  }

  .order-notes p {
    margin: 0;
    color: #2c3e50;
    font-size: 0.9rem;
  }

  .order-meta {
    display: flex;
    gap: 1.5rem;
    flex-wrap: wrap;
    margin-bottom: 1rem;
  }

  .meta-item {
    display: flex;
    align-items: center;
    gap: 0.5rem;
    font-size: 0.9rem;
    color: #7f8c8d;
  }

  .meta-item.price {
    color: #2ecc71;
    font-weight: 600;
  }

  .meta-icon {
    font-size: 1rem;
  }

  /* Progress Indicator */
  .progress-indicator {
    display: flex;
    align-items: center;
    padding: 1rem 0;
  }

  .progress-step {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 0.5rem;
  }

  .step-dot {
    width: 24px;
    height: 24px;
    border-radius: 50%;
    background: #e0e0e0;
    display: flex;
    align-items: center;
    justify-content: center;
    transition: all 0.3s;
  }

  .progress-step.completed .step-dot {
    background: #2ecc71;
  }

  .progress-step.active .step-dot {
    background: #3498db;
    box-shadow: 0 0 0 4px rgba(52, 152, 219, 0.2);
  }

  .step-label {
    font-size: 0.7rem;
    color: #95a5a6;
    text-align: center;
  }

  .progress-step.completed .step-label,
  .progress-step.active .step-label {
    color: #2c3e50;
  }

  .progress-line {
    flex: 1;
    height: 3px;
    background: #e0e0e0;
    margin: 0 0.25rem;
    margin-bottom: 1.5rem;
  }

  .progress-line.completed {
    background: #2ecc71;
  }

  .order-footer {
    padding: 1rem 1.25rem;
    border-top: 1px solid #f0f0f0;
  }

  .order-actions {
    display: flex;
    gap: 0.5rem;
    flex-wrap: wrap;
  }

  .order-actions button {
    padding: 0.5rem 1rem;
    border-radius: 6px;
    font-size: 0.85rem;
    cursor: pointer;
    transition: all 0.3s;
  }

  .btn-cancel {
    background: white;
    border: 1px solid #e74c3c;
    color: #e74c3c;
  }

  .btn-cancel:hover {
    background: #ffebee;
  }

  .btn-chat {
    background: white;
    border: 1px solid #2ecc71;
    color: #2ecc71;
  }

  .btn-chat:hover {
    background: #e8f5e9;
  }

  .btn-review {
    background: #f1c40f;
    border: none;
    color: #2c3e50;
  }

  .btn-review:hover {
    background: #f39c12;
  }

  .btn-detail {
    background: #3498db;
    border: none;
    color: white;
  }

  .btn-detail:hover {
    background: #2980b9;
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
    max-width: 450px;
    max-height: 90vh;
    overflow-y: auto;
  }

  .modal-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 1.25rem;
    border-bottom: 1px solid #e0e0e0;
  }

  .modal-header h2 {
    margin: 0;
    color: #2c3e50;
    font-size: 1.25rem;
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
    padding: 1.25rem;
  }

  .review-store {
    display: flex;
    align-items: center;
    gap: 0.75rem;
    padding: 1rem;
    background: #f8f9fa;
    border-radius: 8px;
    margin-bottom: 1.5rem;
  }

  .review-store .store-icon {
    font-size: 1.5rem;
  }

  .review-store .store-name {
    font-weight: 600;
    color: #2c3e50;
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

  .rating-input {
    display: flex;
    gap: 0.5rem;
  }

  .star-btn {
    background: none;
    border: none;
    font-size: 2rem;
    cursor: pointer;
    color: #e0e0e0;
    padding: 0;
    transition: all 0.2s;
  }

  .star-btn.active {
    color: #f1c40f;
  }

  .star-btn:hover {
    transform: scale(1.1);
  }

  .form-group textarea {
    width: 100%;
    padding: 0.75rem;
    border: 1px solid #e0e0e0;
    border-radius: 8px;
    font-size: 1rem;
    resize: vertical;
    font-family: inherit;
  }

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

  .review-success {
    text-align: center;
    padding: 3rem;
  }

  .success-icon {
    font-size: 4rem;
    margin-bottom: 1rem;
  }

  .review-success h3 {
    color: #2ecc71;
    margin: 0 0 0.5rem 0;
  }

  .review-success p {
    color: #7f8c8d;
    margin: 0;
  }

  /* Responsive */
  @media (max-width: 768px) {
    .container {
      padding: 1rem;
    }

    .stats-summary {
      gap: 0.5rem;
    }

    .stat-item {
      padding: 0.75rem 0.5rem;
    }

    .stat-icon {
      font-size: 1.25rem;
    }

    .stat-value {
      font-size: 1.25rem;
    }

    .order-header {
      flex-direction: column;
    }

    .progress-indicator {
      overflow-x: auto;
    }

    .step-label {
      font-size: 0.65rem;
    }

    .order-actions {
      justify-content: stretch;
    }

    .order-actions button {
      flex: 1;
      min-width: calc(50% - 0.25rem);
    }
  }
</style>
