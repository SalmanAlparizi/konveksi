<script lang="ts">
  import { currentPage } from '../stores/navigation';

  function navigate(page: string) {
    currentPage.set(page);
  }
</script>

<nav class="bottom-nav">
  <button 
    class="nav-item" 
    class:active={$currentPage === 'home'}
    on:click={() => navigate('home')}
  >
    <span class="nav-icon">🏠</span>
    <span class="nav-label">Beranda</span>
  </button>

  <button 
    class="nav-item" 
    class:active={$currentPage === 'orders'}
    on:click={() => navigate('orders')}
  >
    <span class="nav-icon">📦</span>
    <span class="nav-label">Pesanan</span>
  </button>

  <button 
    class="nav-item" 
    class:active={$currentPage === 'settings'}
    on:click={() => navigate('settings')}
  >
    <span class="nav-icon">👤</span>
    <span class="nav-label">Profil</span>
  </button>
</nav>

<style>
  .bottom-nav {
    position: fixed;
    bottom: 0;
    left: 0;
    right: 0;
    background: white;
    display: flex;
    justify-content: space-around;
    padding: 0.5rem 0;
    box-shadow: 0 -2px 10px rgba(0, 0, 0, 0.1);
    z-index: 100;
    border-top: 1px solid #e0e0e0;
  }

  .nav-item {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 0.25rem;
    padding: 0.5rem 1.5rem;
    background: none;
    border: none;
    cursor: pointer;
    color: #7f8c8d;
    transition: all 0.3s;
    border-radius: 8px;
  }

  .nav-item:hover {
    background: #f8f9fa;
  }

  .nav-item.active {
    color: #3498db;
  }

  .nav-icon {
    font-size: 1.5rem;
  }

  .nav-label {
    font-size: 0.75rem;
    font-weight: 500;
  }

  @media (min-width: 769px) {
    .bottom-nav {
      display: none;
    }
  }
</style>
