<script lang="ts">
  import { onMount } from 'svelte';
  import { supabase } from '../supabase';
  import { authStore } from '../stores/auth';
  import { currentPage } from '../stores/navigation';

  let upgrading = false;
  let success = false;
  let error = '';
  let editing = false;
  let saving = false;

  let profileForm = {
    full_name: '',
    phone: '',
  };

  // Order stats
  let orderStats = {
    total: 0,
    completed: 0,
    pending: 0,
  };

  onMount(async () => {
    if ($authStore.profile) {
      profileForm = {
        full_name: $authStore.profile.full_name,
        phone: $authStore.profile.phone || '',
      };
    }
    await loadOrderStats();
  });

  async function loadOrderStats() {
    if (!$authStore.user) return;

    const { data } = await supabase
      .from('orders')
      .select('status')
      .eq('customer_id', $authStore.user.id);

    if (data) {
      orderStats = {
        total: data.length,
        completed: data.filter(o => o.status === 'completed').length,
        pending: data.filter(o => o.status === 'pending' || o.status === 'processing' || o.status === 'accepted').length,
      };
    }
  }

  async function saveProfile() {
    if (!$authStore.user) return;

    saving = true;
    error = '';

    const { error: updateError } = await supabase
      .from('profiles')
      .update({
        full_name: profileForm.full_name,
        phone: profileForm.phone || null,
      })
      .eq('id', $authStore.user.id);

    saving = false;

    if (updateError) {
      error = 'Gagal menyimpan profil. Silakan coba lagi.';
    } else {
      // Refresh auth store
      await authStore.initialize();
      editing = false;
      success = true;
      setTimeout(() => {
        success = false;
      }, 3000);
    }
  }

  async function handleUpgrade() {
    if (!confirm('Apakah Anda yakin ingin menjadi pemilik toko? Anda akan mendapatkan akses untuk membuat dan mengelola toko.')) {
      return;
    }

    upgrading = true;
    error = '';

    const { error: upgradeError } = await authStore.upgradeToToko();

    if (upgradeError) {
      error = upgradeError.message;
      upgrading = false;
    } else {
      success = true;
      upgrading = false;
      setTimeout(() => {
        currentPage.set('toko');
      }, 2000);
    }
  }

  async function handleLogout() {
    await authStore.signOut();
    currentPage.set('login');
  }
</script>

<div class="profile-page">
  <div class="container">
    <div class="page-header">
      <h1>Profil Saya</h1>
    </div>

    {#if $authStore.profile}
      <!-- Profile Card -->
      <div class="profile-card">
        <div class="profile-header">
          <div class="avatar">
            <span>👤</span>
          </div>
          <div class="profile-title">
            <h2>{$authStore.profile.full_name}</h2>
            <span class="badge badge-{$authStore.profile.role}">
              {$authStore.profile.role === 'admin' ? 'Admin' : 
               $authStore.profile.role === 'toko' ? 'Pemilik Toko' : 'Pelanggan'}
            </span>
          </div>
        </div>

        {#if editing}
          <form class="edit-form" on:submit|preventDefault={saveProfile}>
            <div class="form-group">
              <label for="fullName">Nama Lengkap</label>
              <input 
                id="fullName" 
                type="text" 
                bind:value={profileForm.full_name} 
                required 
              />
            </div>

            <div class="form-group">
              <label for="email">Email</label>
              <input 
                id="email" 
                type="email" 
                value={$authStore.profile.email} 
                disabled 
              />
              <span class="help-text">Email tidak dapat diubah</span>
            </div>

            <div class="form-group">
              <label for="phone">No. Telepon</label>
              <input 
                id="phone" 
                type="tel" 
                bind:value={profileForm.phone} 
                placeholder="08xxxxxxxxxx"
              />
            </div>

            {#if error}
              <div class="error-message">{error}</div>
            {/if}

            <div class="form-actions">
              <button type="button" class="btn-secondary" on:click={() => editing = false}>
                Batal
              </button>
              <button type="submit" class="btn-primary" disabled={saving}>
                {saving ? 'Menyimpan...' : 'Simpan'}
              </button>
            </div>
          </form>
        {:else}
          <div class="profile-info">
            <div class="info-row">
              <span class="info-label">📧 Email</span>
              <span class="info-value">{$authStore.profile.email}</span>
            </div>
            <div class="info-row">
              <span class="info-label">📞 Telepon</span>
              <span class="info-value">{$authStore.profile.phone || 'Belum diisi'}</span>
            </div>
            <div class="info-row">
              <span class="info-label">📅 Bergabung</span>
              <span class="info-value">
                {new Date($authStore.profile.created_at).toLocaleDateString('id-ID', {
                  year: 'numeric',
                  month: 'long',
                  day: 'numeric',
                })}
              </span>
            </div>
          </div>

          {#if success}
            <div class="success-message">✅ Profil berhasil diperbarui!</div>
          {/if}

          <button class="btn-edit" on:click={() => editing = true}>
            ✏️ Edit Profil
          </button>
        {/if}
      </div>

      <!-- Order Stats (for customers) -->
      {#if $authStore.profile.role === 'pelanggan'}
        <div class="stats-card">
          <h3>Riwayat Pesanan</h3>
          <div class="stats-grid">
            <div class="stat-item" on:click={() => currentPage.set('orders')} role="button" tabindex="0" on:keydown>
              <span class="stat-value">{orderStats.total}</span>
              <span class="stat-label">Total Pesanan</span>
            </div>
            <div class="stat-item" on:click={() => currentPage.set('orders')} role="button" tabindex="0" on:keydown>
              <span class="stat-value">{orderStats.pending}</span>
              <span class="stat-label">Dalam Proses</span>
            </div>
            <div class="stat-item" on:click={() => currentPage.set('orders')} role="button" tabindex="0" on:keydown>
              <span class="stat-value">{orderStats.completed}</span>
              <span class="stat-label">Selesai</span>
            </div>
          </div>
          <button class="btn-view-orders" on:click={() => currentPage.set('orders')}>
            Lihat Semua Pesanan →
          </button>
        </div>

        <!-- Upgrade Section -->
        <div class="upgrade-card">
          <div class="upgrade-icon">🏪</div>
          <h3>Ingin Berjualan?</h3>
          <p>Upgrade akun Anda untuk membuat dan mengelola toko konveksi Anda sendiri.</p>

          {#if error && upgrading}
            <div class="error-message">{error}</div>
          {/if}

          <button 
            class="btn-upgrade" 
            on:click={handleUpgrade}
            disabled={upgrading}
          >
            {upgrading ? 'Memproses...' : 'Upgrade ke Pemilik Toko'}
          </button>
        </div>
      {/if}

      <!-- Quick Actions -->
      <div class="actions-card">
        <h3>Lainnya</h3>
        
        {#if $authStore.profile.role === 'toko'}
          <button class="action-item" on:click={() => currentPage.set('toko')}>
            <span class="action-icon">🏪</span>
            <span class="action-text">Dashboard Toko</span>
            <span class="action-arrow">→</span>
          </button>
        {/if}

        {#if $authStore.profile.role === 'admin'}
          <button class="action-item" on:click={() => currentPage.set('admin')}>
            <span class="action-icon">⚙️</span>
            <span class="action-text">Dashboard Admin</span>
            <span class="action-arrow">→</span>
          </button>
        {/if}

        <button class="action-item logout" on:click={handleLogout}>
          <span class="action-icon">🚪</span>
          <span class="action-text">Keluar</span>
          <span class="action-arrow">→</span>
        </button>
      </div>
    {/if}
  </div>
</div>

<style>
  .profile-page {
    min-height: calc(100vh - 80px);
    background: #f8f9fa;
    padding-bottom: 100px;
  }

  .container {
    max-width: 600px;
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

  /* Profile Card */
  .profile-card {
    background: white;
    border-radius: 12px;
    overflow: hidden;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.05);
    margin-bottom: 1.5rem;
  }

  .profile-header {
    display: flex;
    align-items: center;
    gap: 1rem;
    padding: 2rem;
    background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
    color: white;
  }

  .avatar {
    width: 70px;
    height: 70px;
    border-radius: 50%;
    background: white;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 2rem;
  }

  .profile-title h2 {
    margin: 0 0 0.5rem 0;
    font-size: 1.25rem;
  }

  .badge {
    display: inline-block;
    padding: 0.25rem 0.75rem;
    border-radius: 20px;
    font-size: 0.75rem;
    font-weight: 500;
  }

  .badge-admin {
    background: rgba(231, 76, 60, 0.9);
    color: white;
  }

  .badge-toko {
    background: rgba(52, 152, 219, 0.9);
    color: white;
  }

  .badge-pelanggan {
    background: rgba(255, 255, 255, 0.2);
    color: white;
  }

  .profile-info {
    padding: 1.5rem;
  }

  .info-row {
    display: flex;
    justify-content: space-between;
    padding: 1rem 0;
    border-bottom: 1px solid #f0f0f0;
  }

  .info-row:last-child {
    border-bottom: none;
  }

  .info-label {
    color: #7f8c8d;
  }

  .info-value {
    color: #2c3e50;
    font-weight: 500;
  }

  .btn-edit {
    width: calc(100% - 3rem);
    margin: 0 1.5rem 1.5rem;
    padding: 0.75rem;
    background: #f8f9fa;
    border: 1px solid #e0e0e0;
    border-radius: 8px;
    font-size: 1rem;
    cursor: pointer;
    transition: all 0.3s;
  }

  .btn-edit:hover {
    background: #e0e0e0;
  }

  /* Edit Form */
  .edit-form {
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

  .form-group input {
    width: 100%;
    padding: 0.75rem;
    border: 1px solid #e0e0e0;
    border-radius: 8px;
    font-size: 1rem;
  }

  .form-group input:focus {
    outline: none;
    border-color: #3498db;
  }

  .form-group input:disabled {
    background: #f8f9fa;
    color: #7f8c8d;
  }

  .help-text {
    font-size: 0.8rem;
    color: #95a5a6;
    margin-top: 0.25rem;
  }

  .form-actions {
    display: flex;
    gap: 1rem;
  }

  .btn-primary {
    flex: 1;
    padding: 0.75rem;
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
    flex: 1;
    padding: 0.75rem;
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

  .error-message {
    background: #ffebee;
    color: #c62828;
    padding: 0.75rem;
    border-radius: 8px;
    margin-bottom: 1rem;
    font-size: 0.9rem;
  }

  .success-message {
    background: #e8f5e9;
    color: #2e7d32;
    padding: 0.75rem;
    border-radius: 8px;
    margin: 0 1.5rem 1rem;
    font-size: 0.9rem;
    text-align: center;
  }

  /* Stats Card */
  .stats-card {
    background: white;
    border-radius: 12px;
    padding: 1.5rem;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.05);
    margin-bottom: 1.5rem;
  }

  .stats-card h3 {
    margin: 0 0 1rem 0;
    color: #2c3e50;
    font-size: 1rem;
  }

  .stats-grid {
    display: grid;
    grid-template-columns: repeat(3, 1fr);
    gap: 1rem;
    margin-bottom: 1rem;
  }

  .stat-item {
    text-align: center;
    padding: 1rem;
    background: #f8f9fa;
    border-radius: 8px;
    cursor: pointer;
    transition: all 0.3s;
  }

  .stat-item:hover {
    background: #ebf5fb;
  }

  .stat-value {
    display: block;
    font-size: 1.5rem;
    font-weight: 700;
    color: #2c3e50;
  }

  .stat-label {
    font-size: 0.75rem;
    color: #7f8c8d;
  }

  .btn-view-orders {
    width: 100%;
    padding: 0.75rem;
    background: transparent;
    border: 1px solid #3498db;
    color: #3498db;
    border-radius: 8px;
    font-size: 0.9rem;
    cursor: pointer;
    transition: all 0.3s;
  }

  .btn-view-orders:hover {
    background: #ebf5fb;
  }

  /* Upgrade Card */
  .upgrade-card {
    background: linear-gradient(135deg, #667eea15 0%, #764ba215 100%);
    border: 2px solid #667eea;
    border-radius: 12px;
    padding: 2rem;
    text-align: center;
    margin-bottom: 1.5rem;
  }

  .upgrade-icon {
    font-size: 3rem;
    margin-bottom: 1rem;
  }

  .upgrade-card h3 {
    margin: 0 0 0.5rem 0;
    color: #2c3e50;
  }

  .upgrade-card p {
    color: #7f8c8d;
    margin: 0 0 1.5rem 0;
    line-height: 1.6;
  }

  .btn-upgrade {
    width: 100%;
    padding: 0.875rem;
    background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
    color: white;
    border: none;
    border-radius: 8px;
    font-size: 1rem;
    font-weight: 600;
    cursor: pointer;
    transition: all 0.3s;
  }

  .btn-upgrade:hover:not(:disabled) {
    transform: translateY(-2px);
    box-shadow: 0 4px 12px rgba(102, 126, 234, 0.4);
  }

  .btn-upgrade:disabled {
    opacity: 0.6;
    cursor: not-allowed;
  }

  /* Actions Card */
  .actions-card {
    background: white;
    border-radius: 12px;
    padding: 1.5rem;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.05);
  }

  .actions-card h3 {
    margin: 0 0 1rem 0;
    color: #2c3e50;
    font-size: 1rem;
  }

  .action-item {
    display: flex;
    align-items: center;
    width: 100%;
    padding: 1rem;
    background: transparent;
    border: none;
    border-bottom: 1px solid #f0f0f0;
    cursor: pointer;
    transition: all 0.3s;
    text-align: left;
  }

  .action-item:last-child {
    border-bottom: none;
  }

  .action-item:hover {
    background: #f8f9fa;
  }

  .action-item.logout:hover {
    background: #ffebee;
  }

  .action-icon {
    font-size: 1.25rem;
    margin-right: 1rem;
  }

  .action-text {
    flex: 1;
    color: #2c3e50;
    font-size: 1rem;
  }

  .action-item.logout .action-text {
    color: #e74c3c;
  }

  .action-arrow {
    color: #95a5a6;
  }

  /* Responsive */
  @media (max-width: 768px) {
    .container {
      padding: 1rem;
    }

    .profile-header {
      flex-direction: column;
      text-align: center;
    }

    .stats-grid {
      grid-template-columns: 1fr;
    }
  }
</style>
