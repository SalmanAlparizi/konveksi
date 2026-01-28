<script lang="ts">
  import { onMount } from 'svelte';
  import { supabase } from '../supabase';

  interface Profile {
    id: string;
    email: string;
    full_name: string;
    role: string;
    created_at: string;
  }

  interface Store {
    id: string;
    name: string;
    owner_id: string;
    is_active: boolean;
    created_at: string;
  }

  let profiles: Profile[] = [];
  let stores: Store[] = [];
  let loading = true;
  let activeTab: 'users' | 'stores' = 'users';

  let stats = {
    totalUsers: 0,
    totalStores: 0,
    activeStores: 0,
    adminCount: 0,
    tokoCount: 0,
    pelangganCount: 0,
  };

  onMount(async () => {
    await loadData();
  });

  async function loadData() {
    loading = true;

    const [profilesResult, storesResult] = await Promise.all([
      supabase.from('profiles').select('*').order('created_at', { ascending: false }),
      supabase.from('stores').select('*').order('created_at', { ascending: false }),
    ]);

    if (profilesResult.data) {
      profiles = profilesResult.data;
      stats.totalUsers = profiles.length;
      stats.adminCount = profiles.filter((p) => p.role === 'admin').length;
      stats.tokoCount = profiles.filter((p) => p.role === 'toko').length;
      stats.pelangganCount = profiles.filter((p) => p.role === 'pelanggan').length;
    }

    if (storesResult.data) {
      stores = storesResult.data;
      stats.totalStores = stores.length;
      stats.activeStores = stores.filter((s) => s.is_active).length;
    }

    loading = false;
  }

  async function toggleStoreStatus(storeId: string, currentStatus: boolean) {
    const { error } = await supabase
      .from('stores')
      .update({ is_active: !currentStatus })
      .eq('id', storeId);

    if (!error) {
      await loadData();
    }
  }

  function formatDate(dateString: string) {
    return new Date(dateString).toLocaleDateString('id-ID', {
      year: 'numeric',
      month: 'short',
      day: 'numeric',
    });
  }
</script>

<div class="dashboard">
  <div class="header">
    <h1>Dashboard Admin</h1>
    <p>Kelola pengguna dan toko</p>
  </div>

  <div class="stats-grid">
    <div class="stat-card">
      <h3>{stats.totalUsers}</h3>
      <p>Total Pengguna</p>
    </div>
    <div class="stat-card">
      <h3>{stats.totalStores}</h3>
      <p>Total Toko</p>
    </div>
    <div class="stat-card">
      <h3>{stats.activeStores}</h3>
      <p>Toko Aktif</p>
    </div>
    <div class="stat-card">
      <h3>{stats.tokoCount}</h3>
      <p>Pemilik Toko</p>
    </div>
  </div>

  <div class="tabs">
    <button
      class:active={activeTab === 'users'}
      on:click={() => (activeTab = 'users')}
    >
      Pengguna
    </button>
    <button
      class:active={activeTab === 'stores'}
      on:click={() => (activeTab = 'stores')}
    >
      Toko
    </button>
  </div>

  {#if loading}
    <div class="loading">Memuat data...</div>
  {:else if activeTab === 'users'}
    <div class="content-section">
      <h2>Daftar Pengguna</h2>
      <div class="table-container">
        <table>
          <thead>
            <tr>
              <th>Nama</th>
              <th>Email</th>
              <th>Role</th>
              <th>Tanggal Daftar</th>
            </tr>
          </thead>
          <tbody>
            {#each profiles as profile}
              <tr>
                <td>{profile.full_name}</td>
                <td>{profile.email}</td>
                <td>
                  <span class="badge badge-{profile.role}">
                    {profile.role}
                  </span>
                </td>
                <td>{formatDate(profile.created_at)}</td>
              </tr>
            {/each}
          </tbody>
        </table>
      </div>
    </div>
  {:else if activeTab === 'stores'}
    <div class="content-section">
      <h2>Daftar Toko</h2>
      <div class="table-container">
        <table>
          <thead>
            <tr>
              <th>Nama Toko</th>
              <th>Status</th>
              <th>Tanggal Dibuat</th>
              <th>Aksi</th>
            </tr>
          </thead>
          <tbody>
            {#each stores as store}
              <tr>
                <td>{store.name}</td>
                <td>
                  <span class="badge {store.is_active ? 'badge-active' : 'badge-inactive'}">
                    {store.is_active ? 'Aktif' : 'Nonaktif'}
                  </span>
                </td>
                <td>{formatDate(store.created_at)}</td>
                <td>
                  <button
                    class="btn-small"
                    on:click={() => toggleStoreStatus(store.id, store.is_active)}
                  >
                    {store.is_active ? 'Nonaktifkan' : 'Aktifkan'}
                  </button>
                </td>
              </tr>
            {/each}
          </tbody>
        </table>
      </div>
    </div>
  {/if}
</div>

<style>
  .dashboard {
    max-width: 1200px;
    margin: 0 auto;
    padding: 2rem;
  }

  .header {
    margin-bottom: 2rem;
  }

  .header h1 {
    margin: 0 0 0.5rem 0;
    color: #2c3e50;
  }

  .header p {
    margin: 0;
    color: #7f8c8d;
  }

  .stats-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
    gap: 1.5rem;
    margin-bottom: 2rem;
  }

  .stat-card {
    background: white;
    padding: 1.5rem;
    border-radius: 8px;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.1);
    text-align: center;
  }

  .stat-card h3 {
    margin: 0;
    font-size: 2rem;
    color: #3498db;
  }

  .stat-card p {
    margin: 0.5rem 0 0 0;
    color: #7f8c8d;
  }

  .tabs {
    display: flex;
    gap: 1rem;
    margin-bottom: 2rem;
    border-bottom: 2px solid #e0e0e0;
  }

  .tabs button {
    background: none;
    border: none;
    padding: 1rem 2rem;
    cursor: pointer;
    color: #7f8c8d;
    font-weight: 600;
    transition: all 0.3s;
    border-bottom: 3px solid transparent;
  }

  .tabs button:hover {
    color: #3498db;
  }

  .tabs button.active {
    color: #3498db;
    border-bottom-color: #3498db;
  }

  .content-section {
    background: white;
    padding: 2rem;
    border-radius: 8px;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.1);
  }

  .content-section h2 {
    margin: 0 0 1.5rem 0;
    color: #2c3e50;
  }

  .table-container {
    overflow-x: auto;
  }

  table {
    width: 100%;
    border-collapse: collapse;
  }

  thead {
    background: #f8f9fa;
  }

  th {
    padding: 1rem;
    text-align: left;
    font-weight: 600;
    color: #2c3e50;
  }

  td {
    padding: 1rem;
    border-top: 1px solid #e0e0e0;
  }

  .badge {
    display: inline-block;
    padding: 0.25rem 0.75rem;
    border-radius: 12px;
    font-size: 0.85rem;
    font-weight: 600;
  }

  .badge-admin {
    background: #e74c3c;
    color: white;
  }

  .badge-toko {
    background: #3498db;
    color: white;
  }

  .badge-pelanggan {
    background: #95a5a6;
    color: white;
  }

  .badge-active {
    background: #2ecc71;
    color: white;
  }

  .badge-inactive {
    background: #e74c3c;
    color: white;
  }

  .btn-small {
    padding: 0.5rem 1rem;
    background: #3498db;
    color: white;
    border: none;
    border-radius: 4px;
    cursor: pointer;
    font-size: 0.85rem;
    transition: all 0.3s;
  }

  .btn-small:hover {
    background: #2980b9;
  }

  .loading {
    text-align: center;
    padding: 3rem;
    color: #7f8c8d;
  }

  @media (max-width: 768px) {
    .dashboard {
      padding: 1rem;
    }

    .stats-grid {
      grid-template-columns: repeat(2, 1fr);
    }

    table {
      font-size: 0.9rem;
    }

    th,
    td {
      padding: 0.75rem 0.5rem;
    }
  }
</style>
