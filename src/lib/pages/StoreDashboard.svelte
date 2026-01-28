<script lang="ts">
  import { onMount } from 'svelte';
  import { supabase } from '../supabase';
  import { authStore } from '../stores/auth';
  import type { Store, Service, Portfolio, Order, OrderStatus, Profile } from '../database.types';

  interface OrderWithCustomer extends Order {
    profiles: Pick<Profile, 'full_name' | 'phone'>;
    services: Pick<Service, 'name'> | null;
  }

  let store: Store | null = null;
  let services: Service[] = [];
  let portfolios: Portfolio[] = [];
  let orders: OrderWithCustomer[] = [];
  let loading = true;
  
  // Dashboard stats
  let todayOrders = 0;
  let processingOrders = 0;
  let completedOrders = 0;

  // Active section
  let activeSection: 'dashboard' | 'profil' | 'layanan' | 'pesanan' | 'portofolio' | 'ulasan' = 'dashboard';

  // Order filter
  let orderFilter: 'all' | OrderStatus = 'all';

  // Forms
  let showStoreForm = false;
  let showServiceForm = false;
  let showPortfolioForm = false;

  let storeForm = {
    name: '',
    description: '',
    address: '',
    phone: '',
  };

  let serviceForm = {
    id: '',
    name: '',
    description: '',
    price_start: 0,
    estimation_days: 7,
    min_order: 1,
    is_active: true,
  };

  let portfolioForm = {
    id: '',
    title: '',
    description: '',
    image_url: '',
    is_featured: false,
  };

  let editingService = false;
  let editingPortfolio = false;

  $: filteredOrders = orderFilter === 'all' 
    ? orders 
    : orders.filter(o => o.status === orderFilter);

  onMount(async () => {
    await loadData();
  });

  async function loadData() {
    if (!$authStore.user) return;

    loading = true;

    // Load store data
    const { data: storeData } = await supabase
      .from('stores')
      .select('*')
      .eq('owner_id', $authStore.user.id)
      .maybeSingle();

    if (storeData) {
      store = storeData;
      storeForm = {
        name: storeData.name,
        description: storeData.description,
        address: storeData.address,
        phone: storeData.phone,
      };

      // Load services
      const { data: servicesData } = await supabase
        .from('services')
        .select('*')
        .eq('store_id', storeData.id)
        .order('created_at', { ascending: false });

      if (servicesData) {
        services = servicesData;
      }

      // Load portfolios
      const { data: portfoliosData } = await supabase
        .from('portfolios')
        .select('*')
        .eq('store_id', storeData.id)
        .order('created_at', { ascending: false });

      if (portfoliosData) {
        portfolios = portfoliosData;
      }

      // Load orders
      const { data: ordersData } = await supabase
        .from('orders')
        .select('*, profiles(full_name, phone), services(name)')
        .eq('store_id', storeData.id)
        .order('created_at', { ascending: false });

      if (ordersData) {
        orders = ordersData as OrderWithCustomer[];
        
        // Calculate stats
        const today = new Date().toISOString().split('T')[0];
        todayOrders = orders.filter(o => o.created_at.startsWith(today)).length;
        processingOrders = orders.filter(o => o.status === 'processing' || o.status === 'accepted').length;
        completedOrders = orders.filter(o => o.status === 'completed').length;
      }
    }

    loading = false;
  }

  async function saveStore() {
    if (!$authStore.user) return;

    if (store) {
      const { error } = await supabase
        .from('stores')
        .update(storeForm)
        .eq('id', store.id);

      if (!error) {
        showStoreForm = false;
        await loadData();
      }
    } else {
      const { error } = await supabase.from('stores').insert({
        owner_id: $authStore.user.id,
        ...storeForm,
      });

      if (!error) {
        showStoreForm = false;
        await loadData();
      }
    }
  }

  async function saveService() {
    if (!store) return;

    if (editingService && serviceForm.id) {
      const { error } = await supabase
        .from('services')
        .update({
          name: serviceForm.name,
          description: serviceForm.description,
          price_start: serviceForm.price_start,
          estimation_days: serviceForm.estimation_days,
          min_order: serviceForm.min_order,
          is_active: serviceForm.is_active,
        })
        .eq('id', serviceForm.id);

      if (!error) {
        resetServiceForm();
        await loadData();
      }
    } else {
      const { error } = await supabase.from('services').insert({
        store_id: store.id,
        name: serviceForm.name,
        description: serviceForm.description,
        price_start: serviceForm.price_start,
        estimation_days: serviceForm.estimation_days,
        min_order: serviceForm.min_order,
        is_active: serviceForm.is_active,
      });

      if (!error) {
        resetServiceForm();
        await loadData();
      }
    }
  }

  function editService(service: Service) {
    serviceForm = {
      id: service.id,
      name: service.name,
      description: service.description,
      price_start: service.price_start,
      estimation_days: service.estimation_days,
      min_order: service.min_order,
      is_active: service.is_active,
    };
    editingService = true;
    showServiceForm = true;
  }

  async function toggleServiceActive(service: Service) {
    const { error } = await supabase
      .from('services')
      .update({ is_active: !service.is_active })
      .eq('id', service.id);

    if (!error) {
      await loadData();
    }
  }

  async function deleteService(serviceId: string) {
    if (!confirm('Hapus layanan ini?')) return;

    const { error } = await supabase.from('services').delete().eq('id', serviceId);

    if (!error) {
      await loadData();
    }
  }

  function resetServiceForm() {
    serviceForm = {
      id: '',
      name: '',
      description: '',
      price_start: 0,
      estimation_days: 7,
      min_order: 1,
      is_active: true,
    };
    editingService = false;
    showServiceForm = false;
  }

  async function savePortfolio() {
    if (!store) return;

    if (editingPortfolio && portfolioForm.id) {
      const { error } = await supabase
        .from('portfolios')
        .update({
          title: portfolioForm.title,
          description: portfolioForm.description,
          image_url: portfolioForm.image_url,
          is_featured: portfolioForm.is_featured,
        })
        .eq('id', portfolioForm.id);

      if (!error) {
        resetPortfolioForm();
        await loadData();
      }
    } else {
      const { error } = await supabase.from('portfolios').insert({
        store_id: store.id,
        title: portfolioForm.title,
        description: portfolioForm.description,
        image_url: portfolioForm.image_url,
        is_featured: portfolioForm.is_featured,
      });

      if (!error) {
        resetPortfolioForm();
        await loadData();
      }
    }
  }

  function editPortfolio(portfolio: Portfolio) {
    portfolioForm = {
      id: portfolio.id,
      title: portfolio.title,
      description: portfolio.description,
      image_url: portfolio.image_url,
      is_featured: portfolio.is_featured,
    };
    editingPortfolio = true;
    showPortfolioForm = true;
  }

  async function deletePortfolio(portfolioId: string) {
    if (!confirm('Hapus foto portofolio ini?')) return;

    const { error } = await supabase.from('portfolios').delete().eq('id', portfolioId);

    if (!error) {
      await loadData();
    }
  }

  function resetPortfolioForm() {
    portfolioForm = {
      id: '',
      title: '',
      description: '',
      image_url: '',
      is_featured: false,
    };
    editingPortfolio = false;
    showPortfolioForm = false;
  }

  async function updateOrderStatus(orderId: string, newStatus: OrderStatus) {
    const { error } = await supabase
      .from('orders')
      .update({ status: newStatus })
      .eq('id', orderId);

    if (!error) {
      await loadData();
    }
  }

  function formatPrice(price: number) {
    return new Intl.NumberFormat('id-ID', {
      style: 'currency',
      currency: 'IDR',
      minimumFractionDigits: 0,
    }).format(price);
  }

  function formatDate(dateStr: string) {
    return new Date(dateStr).toLocaleDateString('id-ID', {
      year: 'numeric',
      month: 'short',
      day: 'numeric',
    });
  }

  function getStatusColor(status: OrderStatus) {
    const colors: Record<OrderStatus, string> = {
      pending: '#f39c12',
      accepted: '#3498db',
      processing: '#9b59b6',
      completed: '#2ecc71',
      rejected: '#e74c3c',
      cancelled: '#95a5a6',
    };
    return colors[status];
  }

  function getStatusLabel(status: OrderStatus) {
    const labels: Record<OrderStatus, string> = {
      pending: 'Menunggu',
      accepted: 'Diterima',
      processing: 'Diproses',
      completed: 'Selesai',
      rejected: 'Ditolak',
      cancelled: 'Dibatalkan',
    };
    return labels[status];
  }
</script>

<div class="dashboard">
  {#if loading}
    <div class="loading">
      <div class="spinner"></div>
      <p>Memuat data...</p>
    </div>
  {:else if !store}
    <div class="empty-state">
      <div class="empty-icon">🏪</div>
      <h2>Belum Ada Toko</h2>
      <p>Buat toko Anda untuk mulai menerima pesanan konveksi</p>
      <button class="btn-primary" on:click={() => (showStoreForm = true)}>
        Buat Toko Sekarang
      </button>
    </div>
  {:else}
    <div class="dashboard-layout">
      <!-- Sidebar Navigation -->
      <aside class="sidebar">
        <div class="store-preview">
          <div class="store-logo">
            {#if store.logo_url}
              <img src={store.logo_url} alt={store.name} />
            {:else}
              <span>🏪</span>
            {/if}
          </div>
          <h3>{store.name}</h3>
          <span class="store-status" class:active={store.is_active}>
            {store.is_active ? '● Aktif' : '○ Nonaktif'}
          </span>
        </div>

        <nav class="sidebar-nav">
          <button 
            class:active={activeSection === 'dashboard'}
            on:click={() => activeSection = 'dashboard'}
          >
            📊 Dashboard
          </button>
          <button 
            class:active={activeSection === 'pesanan'}
            on:click={() => activeSection = 'pesanan'}
          >
            📦 Pesanan
            {#if orders.filter(o => o.status === 'pending').length > 0}
              <span class="badge">{orders.filter(o => o.status === 'pending').length}</span>
            {/if}
          </button>
          <button 
            class:active={activeSection === 'layanan'}
            on:click={() => activeSection = 'layanan'}
          >
            🛠️ Layanan
          </button>
          <button 
            class:active={activeSection === 'portofolio'}
            on:click={() => activeSection = 'portofolio'}
          >
            📷 Portofolio
          </button>
          <button 
            class:active={activeSection === 'profil'}
            on:click={() => activeSection = 'profil'}
          >
            ⚙️ Profil Toko
          </button>
        </nav>
      </aside>

      <!-- Main Content -->
      <main class="main-content">
        {#if activeSection === 'dashboard'}
          <div class="section-header">
            <h1>Dashboard</h1>
          </div>

          <!-- Stats Cards -->
          <div class="stats-grid">
            <div class="stat-card" on:click={() => { activeSection = 'pesanan'; orderFilter = 'pending'; }}>
              <div class="stat-icon pending">📥</div>
              <div class="stat-info">
                <span class="stat-value">{orders.filter(o => o.status === 'pending').length}</span>
                <span class="stat-label">Pesanan Baru</span>
              </div>
            </div>
            <div class="stat-card" on:click={() => { activeSection = 'pesanan'; orderFilter = 'processing'; }}>
              <div class="stat-icon processing">⚙️</div>
              <div class="stat-info">
                <span class="stat-value">{processingOrders}</span>
                <span class="stat-label">Sedang Diproses</span>
              </div>
            </div>
            <div class="stat-card">
              <div class="stat-icon completed">✅</div>
              <div class="stat-info">
                <span class="stat-value">{completedOrders}</span>
                <span class="stat-label">Selesai</span>
              </div>
            </div>
            <div class="stat-card">
              <div class="stat-icon rating">⭐</div>
              <div class="stat-info">
                <span class="stat-value">{(store.rating_avg || 0).toFixed(1)}</span>
                <span class="stat-label">Rating ({store.rating_count || 0})</span>
              </div>
            </div>
          </div>

          <!-- Recent Orders -->
          <div class="recent-section">
            <div class="section-header">
              <h2>Pesanan Terbaru</h2>
              <button class="btn-link" on:click={() => activeSection = 'pesanan'}>
                Lihat Semua →
              </button>
            </div>
            
            {#if orders.length === 0}
              <div class="empty-mini">
                <p>Belum ada pesanan masuk</p>
              </div>
            {:else}
              <div class="orders-list">
                {#each orders.slice(0, 5) as order}
                  <div class="order-item">
                    <div class="order-info">
                      <span class="customer-name">{order.profiles?.full_name || 'Pelanggan'}</span>
                      <span class="order-service">{order.services?.name || 'Layanan'} × {order.quantity}</span>
                    </div>
                    <div class="order-meta">
                      <span class="order-date">{formatDate(order.created_at)}</span>
                      <span class="status-badge" style="background: {getStatusColor(order.status)}">
                        {getStatusLabel(order.status)}
                      </span>
                    </div>
                  </div>
                {/each}
              </div>
            {/if}
          </div>

        {:else if activeSection === 'pesanan'}
          <div class="section-header">
            <h1>Kelola Pesanan</h1>
          </div>

          <!-- Order Filters -->
          <div class="filter-tabs">
            <button class:active={orderFilter === 'all'} on:click={() => orderFilter = 'all'}>
              Semua ({orders.length})
            </button>
            <button class:active={orderFilter === 'pending'} on:click={() => orderFilter = 'pending'}>
              Pending ({orders.filter(o => o.status === 'pending').length})
            </button>
            <button class:active={orderFilter === 'processing'} on:click={() => orderFilter = 'processing'}>
              Diproses ({orders.filter(o => o.status === 'processing').length})
            </button>
            <button class:active={orderFilter === 'completed'} on:click={() => orderFilter = 'completed'}>
              Selesai ({orders.filter(o => o.status === 'completed').length})
            </button>
          </div>

          {#if filteredOrders.length === 0}
            <div class="empty-state-mini">
              <p>Tidak ada pesanan dengan status ini</p>
            </div>
          {:else}
            <div class="orders-grid">
              {#each filteredOrders as order}
                <div class="order-card">
                  <div class="order-card-header">
                    <div class="customer-info">
                      <span class="customer-avatar">👤</span>
                      <div>
                        <h4>{order.profiles?.full_name || 'Pelanggan'}</h4>
                        <span class="customer-phone">{order.profiles?.phone || '-'}</span>
                      </div>
                    </div>
                    <span class="status-badge" style="background: {getStatusColor(order.status)}">
                      {getStatusLabel(order.status)}
                    </span>
                  </div>

                  <div class="order-card-body">
                    <div class="order-detail">
                      <span class="label">Layanan:</span>
                      <span class="value">{order.services?.name || '-'}</span>
                    </div>
                    <div class="order-detail">
                      <span class="label">Jumlah:</span>
                      <span class="value">{order.quantity} pcs</span>
                    </div>
                    <div class="order-detail">
                      <span class="label">Deadline:</span>
                      <span class="value">{order.deadline ? formatDate(order.deadline) : '-'}</span>
                    </div>
                    {#if order.notes}
                      <div class="order-notes">
                        <span class="label">Catatan:</span>
                        <p>{order.notes}</p>
                      </div>
                    {/if}
                  </div>

                  <div class="order-card-footer">
                    <span class="order-date">Dibuat: {formatDate(order.created_at)}</span>
                    
                    <div class="order-actions">
                      {#if order.status === 'pending'}
                        <button class="btn-accept" on:click={() => updateOrderStatus(order.id, 'accepted')}>
                          ✓ Terima
                        </button>
                        <button class="btn-reject" on:click={() => updateOrderStatus(order.id, 'rejected')}>
                          ✕ Tolak
                        </button>
                      {:else if order.status === 'accepted'}
                        <button class="btn-process" on:click={() => updateOrderStatus(order.id, 'processing')}>
                          ⚙️ Proses
                        </button>
                      {:else if order.status === 'processing'}
                        <button class="btn-complete" on:click={() => updateOrderStatus(order.id, 'completed')}>
                          ✓ Selesai
                        </button>
                      {/if}
                    </div>
                  </div>
                </div>
              {/each}
            </div>
          {/if}

        {:else if activeSection === 'layanan'}
          <div class="section-header">
            <h1>Kelola Layanan</h1>
            <button class="btn-primary" on:click={() => (showServiceForm = true)}>
              + Tambah Layanan
            </button>
          </div>

          {#if services.length === 0}
            <div class="empty-state-mini">
              <div class="empty-icon">🛠️</div>
              <h3>Belum ada layanan</h3>
              <p>Tambahkan layanan konveksi yang Anda tawarkan</p>
            </div>
          {:else}
            <div class="services-table">
              <div class="table-header">
                <span>Layanan</span>
                <span>Harga Mulai</span>
                <span>Estimasi</span>
                <span>Min. Order</span>
                <span>Status</span>
                <span>Aksi</span>
              </div>
              {#each services as service}
                <div class="table-row">
                  <div class="service-name">
                    <strong>{service.name}</strong>
                    <span class="service-desc">{service.description || '-'}</span>
                  </div>
                  <span>{formatPrice(service.price_start)}</span>
                  <span>{service.estimation_days} hari</span>
                  <span>{service.min_order} pcs</span>
                  <span>
                    <button 
                      class="toggle-btn" 
                      class:active={service.is_active}
                      on:click={() => toggleServiceActive(service)}
                    >
                      {service.is_active ? 'Aktif' : 'Nonaktif'}
                    </button>
                  </span>
                  <div class="row-actions">
                    <button class="btn-edit" on:click={() => editService(service)}>Edit</button>
                    <button class="btn-delete" on:click={() => deleteService(service.id)}>Hapus</button>
                  </div>
                </div>
              {/each}
            </div>
          {/if}

        {:else if activeSection === 'portofolio'}
          <div class="section-header">
            <h1>Kelola Portofolio</h1>
            <button class="btn-primary" on:click={() => (showPortfolioForm = true)}>
              + Tambah Foto
            </button>
          </div>

          {#if portfolios.length === 0}
            <div class="empty-state-mini">
              <div class="empty-icon">📷</div>
              <h3>Belum ada portofolio</h3>
              <p>Upload foto hasil produksi untuk menarik pelanggan</p>
            </div>
          {:else}
            <div class="portfolio-grid">
              {#each portfolios as portfolio}
                <div class="portfolio-card" class:featured={portfolio.is_featured}>
                  {#if portfolio.is_featured}
                    <span class="featured-badge">⭐ Unggulan</span>
                  {/if}
                  <img src={portfolio.image_url} alt={portfolio.title} />
                  <div class="portfolio-info">
                    <h4>{portfolio.title}</h4>
                    {#if portfolio.description}
                      <p>{portfolio.description}</p>
                    {/if}
                  </div>
                  <div class="portfolio-actions">
                    <button on:click={() => editPortfolio(portfolio)}>Edit</button>
                    <button class="btn-delete" on:click={() => deletePortfolio(portfolio.id)}>Hapus</button>
                  </div>
                </div>
              {/each}
            </div>
          {/if}

        {:else if activeSection === 'profil'}
          <div class="section-header">
            <h1>Profil Toko</h1>
            <button class="btn-secondary" on:click={() => (showStoreForm = true)}>
              Edit Profil
            </button>
          </div>

          <div class="profile-card">
            <div class="profile-header">
              <div class="profile-logo">
                {#if store.logo_url}
                  <img src={store.logo_url} alt={store.name} />
                {:else}
                  <span>🏪</span>
                {/if}
              </div>
              <div class="profile-title">
                <h2>{store.name}</h2>
                <span class="profile-status" class:active={store.is_active}>
                  {store.is_active ? '● Toko Aktif' : '○ Toko Nonaktif'}
                </span>
              </div>
            </div>

            <div class="profile-details">
              <div class="detail-row">
                <span class="detail-label">📍 Alamat</span>
                <span class="detail-value">{store.address || 'Belum diisi'}</span>
              </div>
              <div class="detail-row">
                <span class="detail-label">📞 Telepon</span>
                <span class="detail-value">{store.phone || 'Belum diisi'}</span>
              </div>
              <div class="detail-row">
                <span class="detail-label">📝 Deskripsi</span>
                <span class="detail-value">{store.description || 'Belum diisi'}</span>
              </div>
              <div class="detail-row">
                <span class="detail-label">📅 Bergabung</span>
                <span class="detail-value">{formatDate(store.created_at)}</span>
              </div>
            </div>

            <div class="profile-stats">
              <div class="profile-stat">
                <span class="stat-value">{store.rating_avg?.toFixed(1) || '0.0'}</span>
                <span class="stat-label">Rating</span>
              </div>
              <div class="profile-stat">
                <span class="stat-value">{store.rating_count || 0}</span>
                <span class="stat-label">Ulasan</span>
              </div>
              <div class="profile-stat">
                <span class="stat-value">{store.orders_completed || 0}</span>
                <span class="stat-label">Pesanan Selesai</span>
              </div>
            </div>
          </div>
        {/if}
      </main>
    </div>
  {/if}
</div>

<!-- Store Form Modal -->
{#if showStoreForm}
  <div class="modal-overlay" on:click={() => (showStoreForm = false)} on:keydown>
    <div class="modal" on:click|stopPropagation on:keydown>
      <div class="modal-header">
        <h2>{store ? 'Edit Toko' : 'Buat Toko'}</h2>
        <button class="modal-close" on:click={() => (showStoreForm = false)}>×</button>
      </div>
      <form on:submit|preventDefault={saveStore}>
        <div class="form-group">
          <label for="name">Nama Toko *</label>
          <input id="name" type="text" bind:value={storeForm.name} required />
        </div>

        <div class="form-group">
          <label for="description">Deskripsi</label>
          <textarea id="description" bind:value={storeForm.description} rows="3" 
            placeholder="Ceritakan tentang toko konveksi Anda"></textarea>
        </div>

        <div class="form-group">
          <label for="address">Alamat</label>
          <input id="address" type="text" bind:value={storeForm.address} 
            placeholder="Alamat lengkap toko" />
        </div>

        <div class="form-group">
          <label for="phone">Telepon / WhatsApp</label>
          <input id="phone" type="tel" bind:value={storeForm.phone} 
            placeholder="08xxxxxxxxxx" />
        </div>

        <div class="modal-actions">
          <button type="button" class="btn-secondary" on:click={() => (showStoreForm = false)}>
            Batal
          </button>
          <button type="submit" class="btn-primary">Simpan</button>
        </div>
      </form>
    </div>
  </div>
{/if}

<!-- Service Form Modal -->
{#if showServiceForm}
  <div class="modal-overlay" on:click={resetServiceForm} on:keydown>
    <div class="modal" on:click|stopPropagation on:keydown>
      <div class="modal-header">
        <h2>{editingService ? 'Edit Layanan' : 'Tambah Layanan'}</h2>
        <button class="modal-close" on:click={resetServiceForm}>×</button>
      </div>
      <form on:submit|preventDefault={saveService}>
        <div class="form-group">
          <label for="serviceName">Nama Layanan *</label>
          <input id="serviceName" type="text" bind:value={serviceForm.name} required 
            placeholder="Contoh: Jahit Kaos Custom" />
        </div>

        <div class="form-group">
          <label for="serviceDescription">Deskripsi</label>
          <textarea id="serviceDescription" bind:value={serviceForm.description} rows="3"
            placeholder="Jelaskan detail layanan"></textarea>
        </div>

        <div class="form-row">
          <div class="form-group">
            <label for="priceStart">Harga Mulai (Rp) *</label>
            <input id="priceStart" type="number" bind:value={serviceForm.price_start} 
              min="0" required />
          </div>

          <div class="form-group">
            <label for="estimationDays">Estimasi (hari) *</label>
            <input id="estimationDays" type="number" bind:value={serviceForm.estimation_days} 
              min="1" required />
          </div>
        </div>

        <div class="form-row">
          <div class="form-group">
            <label for="minOrder">Minimum Order (pcs) *</label>
            <input id="minOrder" type="number" bind:value={serviceForm.min_order} 
              min="1" required />
          </div>

          <div class="form-group">
            <label for="isActive">Status</label>
            <select id="isActive" bind:value={serviceForm.is_active}>
              <option value={true}>Aktif</option>
              <option value={false}>Nonaktif</option>
            </select>
          </div>
        </div>

        <div class="modal-actions">
          <button type="button" class="btn-secondary" on:click={resetServiceForm}>
            Batal
          </button>
          <button type="submit" class="btn-primary">Simpan</button>
        </div>
      </form>
    </div>
  </div>
{/if}

<!-- Portfolio Form Modal -->
{#if showPortfolioForm}
  <div class="modal-overlay" on:click={resetPortfolioForm} on:keydown>
    <div class="modal" on:click|stopPropagation on:keydown>
      <div class="modal-header">
        <h2>{editingPortfolio ? 'Edit Portofolio' : 'Tambah Portofolio'}</h2>
        <button class="modal-close" on:click={resetPortfolioForm}>×</button>
      </div>
      <form on:submit|preventDefault={savePortfolio}>
        <div class="form-group">
          <label for="portfolioTitle">Judul *</label>
          <input id="portfolioTitle" type="text" bind:value={portfolioForm.title} required 
            placeholder="Contoh: Kaos Komunitas ABC" />
        </div>

        <div class="form-group">
          <label for="portfolioDescription">Deskripsi</label>
          <textarea id="portfolioDescription" bind:value={portfolioForm.description} rows="2"
            placeholder="Deskripsi singkat"></textarea>
        </div>

        <div class="form-group">
          <label for="imageUrl">URL Gambar *</label>
          <input id="imageUrl" type="url" bind:value={portfolioForm.image_url} required 
            placeholder="https://..." />
          {#if portfolioForm.image_url}
            <div class="image-preview">
              <img src={portfolioForm.image_url} alt="Preview" />
            </div>
          {/if}
        </div>

        <div class="form-group checkbox-group">
          <label>
            <input type="checkbox" bind:checked={portfolioForm.is_featured} />
            Tandai sebagai unggulan
          </label>
        </div>

        <div class="modal-actions">
          <button type="button" class="btn-secondary" on:click={resetPortfolioForm}>
            Batal
          </button>
          <button type="submit" class="btn-primary">Simpan</button>
        </div>
      </form>
    </div>
  </div>
{/if}

<style>
  .dashboard {
    min-height: calc(100vh - 80px);
    background: #f8f9fa;
  }

  .loading {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 4rem;
    gap: 1rem;
  }

  .spinner {
    width: 40px;
    height: 40px;
    border: 3px solid #e0e0e0;
    border-top-color: #3498db;
    border-radius: 50%;
    animation: spin 1s linear infinite;
  }

  @keyframes spin {
    to { transform: rotate(360deg); }
  }

  .empty-state {
    text-align: center;
    padding: 4rem 2rem;
    max-width: 500px;
    margin: 0 auto;
  }

  .empty-icon {
    font-size: 5rem;
    margin-bottom: 1rem;
  }

  .empty-state h2 {
    color: #2c3e50;
    margin-bottom: 0.5rem;
  }

  .empty-state p {
    color: #7f8c8d;
    margin-bottom: 2rem;
  }

  /* Dashboard Layout */
  .dashboard-layout {
    display: flex;
    min-height: calc(100vh - 80px);
  }

  /* Sidebar */
  .sidebar {
    width: 260px;
    background: white;
    border-right: 1px solid #e0e0e0;
    padding: 1.5rem;
    position: sticky;
    top: 80px;
    height: calc(100vh - 80px);
    overflow-y: auto;
  }

  .store-preview {
    text-align: center;
    padding-bottom: 1.5rem;
    border-bottom: 1px solid #e0e0e0;
    margin-bottom: 1.5rem;
  }

  .store-logo {
    width: 80px;
    height: 80px;
    border-radius: 50%;
    background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
    display: flex;
    align-items: center;
    justify-content: center;
    margin: 0 auto 1rem;
    overflow: hidden;
  }

  .store-logo img {
    width: 100%;
    height: 100%;
    object-fit: cover;
  }

  .store-logo span {
    font-size: 2.5rem;
  }

  .store-preview h3 {
    margin: 0 0 0.5rem 0;
    color: #2c3e50;
  }

  .store-status {
    font-size: 0.85rem;
    color: #95a5a6;
  }

  .store-status.active {
    color: #2ecc71;
  }

  .sidebar-nav {
    display: flex;
    flex-direction: column;
    gap: 0.5rem;
  }

  .sidebar-nav button {
    display: flex;
    align-items: center;
    gap: 0.75rem;
    padding: 0.75rem 1rem;
    border: none;
    background: transparent;
    border-radius: 8px;
    cursor: pointer;
    font-size: 0.95rem;
    color: #7f8c8d;
    transition: all 0.3s;
    text-align: left;
  }

  .sidebar-nav button:hover {
    background: #f8f9fa;
    color: #2c3e50;
  }

  .sidebar-nav button.active {
    background: #ebf5fb;
    color: #3498db;
    font-weight: 500;
  }

  .sidebar-nav .badge {
    background: #e74c3c;
    color: white;
    padding: 0.15rem 0.5rem;
    border-radius: 10px;
    font-size: 0.75rem;
    margin-left: auto;
  }

  /* Main Content */
  .main-content {
    flex: 1;
    padding: 2rem;
    max-width: 1200px;
  }

  .section-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: 2rem;
  }

  .section-header h1 {
    margin: 0;
    color: #2c3e50;
    font-size: 1.75rem;
  }

  .section-header h2 {
    margin: 0;
    color: #2c3e50;
    font-size: 1.25rem;
  }

  /* Stats Grid */
  .stats-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
    gap: 1.5rem;
    margin-bottom: 2rem;
  }

  .stat-card {
    background: white;
    border-radius: 12px;
    padding: 1.5rem;
    display: flex;
    align-items: center;
    gap: 1rem;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.05);
    cursor: pointer;
    transition: all 0.3s;
  }

  .stat-card:hover {
    transform: translateY(-2px);
    box-shadow: 0 4px 12px rgba(0, 0, 0, 0.1);
  }

  .stat-icon {
    width: 50px;
    height: 50px;
    border-radius: 12px;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 1.5rem;
  }

  .stat-icon.pending { background: #fff3cd; }
  .stat-icon.processing { background: #e8daef; }
  .stat-icon.completed { background: #d4edda; }
  .stat-icon.rating { background: #fff3cd; }

  .stat-info {
    display: flex;
    flex-direction: column;
  }

  .stat-value {
    font-size: 1.75rem;
    font-weight: 700;
    color: #2c3e50;
  }

  .stat-label {
    font-size: 0.85rem;
    color: #7f8c8d;
  }

  /* Recent Section */
  .recent-section {
    background: white;
    border-radius: 12px;
    padding: 1.5rem;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.05);
  }

  .btn-link {
    background: none;
    border: none;
    color: #3498db;
    cursor: pointer;
    font-size: 0.9rem;
  }

  .btn-link:hover {
    text-decoration: underline;
  }

  .empty-mini {
    text-align: center;
    padding: 2rem;
    color: #7f8c8d;
  }

  .orders-list {
    display: flex;
    flex-direction: column;
  }

  .order-item {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 1rem 0;
    border-bottom: 1px solid #f0f0f0;
  }

  .order-item:last-child {
    border-bottom: none;
  }

  .order-info {
    display: flex;
    flex-direction: column;
    gap: 0.25rem;
  }

  .customer-name {
    font-weight: 500;
    color: #2c3e50;
  }

  .order-service {
    font-size: 0.85rem;
    color: #7f8c8d;
  }

  .order-meta {
    display: flex;
    align-items: center;
    gap: 1rem;
  }

  .order-date {
    font-size: 0.85rem;
    color: #95a5a6;
  }

  .status-badge {
    padding: 0.25rem 0.75rem;
    border-radius: 20px;
    font-size: 0.75rem;
    color: white;
    font-weight: 500;
  }

  /* Filter Tabs */
  .filter-tabs {
    display: flex;
    gap: 0.5rem;
    margin-bottom: 1.5rem;
    flex-wrap: wrap;
  }

  .filter-tabs button {
    padding: 0.5rem 1rem;
    border: 1px solid #e0e0e0;
    background: white;
    border-radius: 20px;
    cursor: pointer;
    font-size: 0.9rem;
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

  /* Orders Grid */
  .orders-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(350px, 1fr));
    gap: 1.5rem;
  }

  .order-card {
    background: white;
    border-radius: 12px;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.05);
    overflow: hidden;
  }

  .order-card-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 1rem 1.5rem;
    background: #f8f9fa;
  }

  .customer-info {
    display: flex;
    align-items: center;
    gap: 0.75rem;
  }

  .customer-avatar {
    font-size: 1.5rem;
  }

  .customer-info h4 {
    margin: 0;
    color: #2c3e50;
    font-size: 1rem;
  }

  .customer-phone {
    font-size: 0.85rem;
    color: #7f8c8d;
  }

  .order-card-body {
    padding: 1.5rem;
  }

  .order-detail {
    display: flex;
    justify-content: space-between;
    margin-bottom: 0.75rem;
  }

  .order-detail .label {
    color: #7f8c8d;
  }

  .order-detail .value {
    color: #2c3e50;
    font-weight: 500;
  }

  .order-notes {
    margin-top: 1rem;
    padding-top: 1rem;
    border-top: 1px solid #f0f0f0;
  }

  .order-notes .label {
    display: block;
    color: #7f8c8d;
    margin-bottom: 0.5rem;
  }

  .order-notes p {
    margin: 0;
    color: #2c3e50;
    font-size: 0.9rem;
    line-height: 1.5;
  }

  .order-card-footer {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 1rem 1.5rem;
    border-top: 1px solid #f0f0f0;
  }

  .order-actions {
    display: flex;
    gap: 0.5rem;
  }

  .btn-accept {
    padding: 0.5rem 1rem;
    background: #2ecc71;
    color: white;
    border: none;
    border-radius: 6px;
    cursor: pointer;
    font-size: 0.85rem;
  }

  .btn-accept:hover {
    background: #27ae60;
  }

  .btn-reject {
    padding: 0.5rem 1rem;
    background: #e74c3c;
    color: white;
    border: none;
    border-radius: 6px;
    cursor: pointer;
    font-size: 0.85rem;
  }

  .btn-reject:hover {
    background: #c0392b;
  }

  .btn-process {
    padding: 0.5rem 1rem;
    background: #9b59b6;
    color: white;
    border: none;
    border-radius: 6px;
    cursor: pointer;
    font-size: 0.85rem;
  }

  .btn-process:hover {
    background: #8e44ad;
  }

  .btn-complete {
    padding: 0.5rem 1rem;
    background: #2ecc71;
    color: white;
    border: none;
    border-radius: 6px;
    cursor: pointer;
    font-size: 0.85rem;
  }

  .btn-complete:hover {
    background: #27ae60;
  }

  /* Services Table */
  .services-table {
    background: white;
    border-radius: 12px;
    overflow: hidden;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.05);
  }

  .table-header {
    display: grid;
    grid-template-columns: 2fr 1fr 1fr 1fr 1fr 1fr;
    gap: 1rem;
    padding: 1rem 1.5rem;
    background: #f8f9fa;
    font-weight: 600;
    color: #7f8c8d;
    font-size: 0.85rem;
  }

  .table-row {
    display: grid;
    grid-template-columns: 2fr 1fr 1fr 1fr 1fr 1fr;
    gap: 1rem;
    padding: 1rem 1.5rem;
    border-bottom: 1px solid #f0f0f0;
    align-items: center;
  }

  .table-row:last-child {
    border-bottom: none;
  }

  .service-name strong {
    display: block;
    color: #2c3e50;
  }

  .service-desc {
    font-size: 0.85rem;
    color: #7f8c8d;
  }

  .toggle-btn {
    padding: 0.25rem 0.75rem;
    border: none;
    border-radius: 20px;
    font-size: 0.8rem;
    cursor: pointer;
    background: #ffebee;
    color: #c62828;
  }

  .toggle-btn.active {
    background: #e8f5e9;
    color: #2e7d32;
  }

  .row-actions {
    display: flex;
    gap: 0.5rem;
  }

  .btn-edit {
    padding: 0.25rem 0.75rem;
    background: #3498db;
    color: white;
    border: none;
    border-radius: 4px;
    cursor: pointer;
    font-size: 0.8rem;
  }

  .btn-edit:hover {
    background: #2980b9;
  }

  .btn-delete {
    padding: 0.25rem 0.75rem;
    background: #e74c3c;
    color: white;
    border: none;
    border-radius: 4px;
    cursor: pointer;
    font-size: 0.8rem;
  }

  .btn-delete:hover {
    background: #c0392b;
  }

  /* Portfolio Grid */
  .portfolio-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(250px, 1fr));
    gap: 1.5rem;
  }

  .portfolio-card {
    background: white;
    border-radius: 12px;
    overflow: hidden;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.05);
    position: relative;
  }

  .portfolio-card.featured {
    border: 2px solid #f1c40f;
  }

  .featured-badge {
    position: absolute;
    top: 0.75rem;
    left: 0.75rem;
    background: rgba(241, 196, 15, 0.9);
    color: #2c3e50;
    padding: 0.25rem 0.75rem;
    border-radius: 20px;
    font-size: 0.75rem;
    font-weight: 500;
    z-index: 1;
  }

  .portfolio-card img {
    width: 100%;
    height: 200px;
    object-fit: cover;
  }

  .portfolio-info {
    padding: 1rem;
  }

  .portfolio-info h4 {
    margin: 0 0 0.5rem 0;
    color: #2c3e50;
  }

  .portfolio-info p {
    margin: 0;
    color: #7f8c8d;
    font-size: 0.9rem;
  }

  .portfolio-actions {
    display: flex;
    gap: 0.5rem;
    padding: 0 1rem 1rem;
  }

  .portfolio-actions button {
    flex: 1;
    padding: 0.5rem;
    border: none;
    border-radius: 6px;
    cursor: pointer;
    font-size: 0.85rem;
    background: #3498db;
    color: white;
  }

  .portfolio-actions button:hover {
    background: #2980b9;
  }

  .portfolio-actions .btn-delete {
    background: #e74c3c;
  }

  .portfolio-actions .btn-delete:hover {
    background: #c0392b;
  }

  /* Profile Card */
  .profile-card {
    background: white;
    border-radius: 12px;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.05);
    overflow: hidden;
  }

  .profile-header {
    display: flex;
    align-items: center;
    gap: 1.5rem;
    padding: 2rem;
    background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
    color: white;
  }

  .profile-logo {
    width: 100px;
    height: 100px;
    border-radius: 50%;
    background: white;
    display: flex;
    align-items: center;
    justify-content: center;
    overflow: hidden;
  }

  .profile-logo img {
    width: 100%;
    height: 100%;
    object-fit: cover;
  }

  .profile-logo span {
    font-size: 3rem;
  }

  .profile-title h2 {
    margin: 0 0 0.5rem 0;
  }

  .profile-status {
    opacity: 0.9;
  }

  .profile-status.active {
    color: #2ecc71;
  }

  .profile-details {
    padding: 2rem;
  }

  .detail-row {
    display: flex;
    padding: 1rem 0;
    border-bottom: 1px solid #f0f0f0;
  }

  .detail-row:last-child {
    border-bottom: none;
  }

  .detail-label {
    min-width: 150px;
    color: #7f8c8d;
  }

  .detail-value {
    color: #2c3e50;
  }

  .profile-stats {
    display: grid;
    grid-template-columns: repeat(3, 1fr);
    border-top: 1px solid #f0f0f0;
  }

  .profile-stat {
    text-align: center;
    padding: 1.5rem;
    border-right: 1px solid #f0f0f0;
  }

  .profile-stat:last-child {
    border-right: none;
  }

  .profile-stat .stat-value {
    display: block;
    font-size: 1.5rem;
    font-weight: 700;
    color: #2c3e50;
  }

  .profile-stat .stat-label {
    font-size: 0.85rem;
    color: #7f8c8d;
  }

  /* Empty State Mini */
  .empty-state-mini {
    text-align: center;
    padding: 3rem;
    background: white;
    border-radius: 12px;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.05);
  }

  .empty-state-mini .empty-icon {
    font-size: 3rem;
    margin-bottom: 1rem;
  }

  .empty-state-mini h3 {
    color: #2c3e50;
    margin: 0 0 0.5rem 0;
  }

  .empty-state-mini p {
    color: #7f8c8d;
    margin: 0;
  }

  /* Buttons */
  .btn-primary {
    padding: 0.75rem 1.5rem;
    background: #3498db;
    color: white;
    border: none;
    border-radius: 8px;
    cursor: pointer;
    font-size: 1rem;
    font-weight: 500;
    transition: all 0.3s;
  }

  .btn-primary:hover {
    background: #2980b9;
  }

  .btn-secondary {
    padding: 0.75rem 1.5rem;
    background: white;
    color: #7f8c8d;
    border: 1px solid #e0e0e0;
    border-radius: 8px;
    cursor: pointer;
    font-size: 1rem;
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
  .form-group textarea,
  .form-group select {
    width: 100%;
    padding: 0.75rem;
    border: 1px solid #e0e0e0;
    border-radius: 8px;
    font-size: 1rem;
    transition: border-color 0.3s;
    box-sizing: border-box;
  }

  .form-group input:focus,
  .form-group textarea:focus,
  .form-group select:focus {
    outline: none;
    border-color: #3498db;
  }

  .form-row {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 1rem;
  }

  .checkbox-group label {
    display: flex;
    align-items: center;
    gap: 0.5rem;
    cursor: pointer;
  }

  .checkbox-group input[type="checkbox"] {
    width: auto;
  }

  .image-preview {
    margin-top: 1rem;
    border-radius: 8px;
    overflow: hidden;
  }

  .image-preview img {
    width: 100%;
    max-height: 200px;
    object-fit: cover;
  }

  .modal-actions {
    display: flex;
    gap: 1rem;
    justify-content: flex-end;
    margin-top: 1rem;
  }

  /* Responsive */
  @media (max-width: 1024px) {
    .dashboard-layout {
      flex-direction: column;
    }

    .sidebar {
      width: 100%;
      position: static;
      height: auto;
      border-right: none;
      border-bottom: 1px solid #e0e0e0;
    }

    .sidebar-nav {
      flex-direction: row;
      flex-wrap: wrap;
      justify-content: center;
    }

    .store-preview {
      display: none;
    }
  }

  @media (max-width: 768px) {
    .main-content {
      padding: 1rem;
    }

    .section-header {
      flex-direction: column;
      gap: 1rem;
      align-items: flex-start;
    }

    .stats-grid {
      grid-template-columns: repeat(2, 1fr);
    }

    .table-header,
    .table-row {
      grid-template-columns: 1fr;
      gap: 0.5rem;
    }

    .table-header {
      display: none;
    }

    .table-row {
      padding: 1.5rem;
      border: 1px solid #e0e0e0;
      border-radius: 8px;
      margin-bottom: 1rem;
    }

    .orders-grid {
      grid-template-columns: 1fr;
    }

    .form-row {
      grid-template-columns: 1fr;
    }

    .profile-header {
      flex-direction: column;
      text-align: center;
    }

    .profile-stats {
      grid-template-columns: 1fr;
    }

    .profile-stat {
      border-right: none;
      border-bottom: 1px solid #f0f0f0;
    }

    .profile-stat:last-child {
      border-bottom: none;
    }
  }
</style>
