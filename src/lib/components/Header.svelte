<script lang="ts">
  import { authStore } from "../stores/auth";
  import { currentPage } from "../stores/navigation";
  import { toggleSidebar } from "../stores/ui";

  async function handleSignOut() {
    await authStore.signOut();
    currentPage.set("login");
  }
</script>

<header>
  <div class="container">
    <div class="left-section">
      <!-- Sidebar Toggle -->
      <button class="sidebar-toggle" on:click={toggleSidebar}> ☰ </button>

      <div
        class="logo"
        on:click={() => currentPage.set("home")}
        on:keydown
        role="button"
        tabindex="0"
      >
        <span class="logo-icon">🏭</span>
        <h1>Konveksi</h1>
      </div>
    </div>

    <div class="right-section">
      {#if $authStore.user}
        <div class="user-menu">
          <button
            class="user-btn"
            class:active={$currentPage === "settings"}
            on:click={() => currentPage.set("settings")}
          >
            <span class="user-avatar">👤</span>
            <span class="user-name">{$authStore.profile?.full_name}</span>
          </button>
          <button class="btn-logout" on:click={handleSignOut}> Keluar </button>
        </div>
      {:else}
        <div class="auth-btns">
          <button on:click={() => currentPage.set("login")}>Masuk</button>
          <button
            class="btn-primary"
            on:click={() => currentPage.set("register")}
          >
            Daftar
          </button>
        </div>
      {/if}
    </div>
  </div>
</header>

<style>
  header {
    background: white;
    color: #2c3e50;
    padding: 0.75rem 0;
    box-shadow: 0 2px 10px rgba(0, 0, 0, 0.05);
    position: sticky;
    top: 0;
    z-index: 100;
  }

  .container {
    max-width: 1400px;
    margin: 0 auto;
    padding: 0 2rem;
    display: flex;
    justify-content: space-between;
    align-items: center;
  }

  .left-section {
    display: flex;
    align-items: center;
    gap: 1rem;
  }

  .sidebar-toggle {
    background: transparent;
    border: none;
    font-size: 1.5rem;
    cursor: pointer;
    color: #2c3e50;
    padding: 0.5rem;
    display: flex;
    align-items: center;
    justify-content: center;
    border-radius: 8px;
    transition: background 0.2s;
  }

  .sidebar-toggle:hover {
    background: #f8f9fa;
  }

  .logo {
    display: flex;
    align-items: center;
    gap: 0.5rem;
    cursor: pointer;
    transition: transform 0.2s;
  }

  .logo-icon {
    font-size: 1.5rem;
  }

  .logo h1 {
    margin: 0;
    font-size: 1.1rem;
    font-weight: 700;
    color: #2c3e50;
  }

  .right-section {
    display: flex;
    align-items: center;
    gap: 1rem;
  }

  .user-menu,
  .auth-btns {
    display: flex;
    gap: 0.75rem;
    align-items: center;
  }

  .user-btn {
    display: flex;
    align-items: center;
    gap: 0.5rem;
    background: #f8f9fa;
    border: 1px solid #e0e0e0;
    color: #2c3e50;
    padding: 0.4rem 0.75rem;
    border-radius: 20px;
    cursor: pointer;
    font-size: 0.85rem;
    font-weight: 500;
    transition: all 0.3s;
  }

  .user-btn:hover {
    background: #edf2f7;
    border-color: #cbd5e0;
  }

  .user-name {
    max-width: 120px;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }

  button {
    background: transparent;
    border: 1px solid #e0e0e0;
    color: #2c3e50;
    padding: 0.5rem 1rem;
    border-radius: 8px;
    cursor: pointer;
    font-size: 0.9rem;
    font-weight: 500;
    transition: all 0.2s;
  }

  button:hover {
    background: #f8f9fa;
  }

  .btn-primary {
    background: #3498db;
    border-color: #3498db;
    color: white;
  }

  .btn-primary:hover {
    background: #2980b9;
    border-color: #2980b9;
  }

  .btn-logout {
    background: transparent;
    border: 1px solid rgba(231, 76, 60, 0.2);
    color: #e74c3c;
    padding: 0.4rem 0.75rem;
    font-size: 0.85rem;
  }

  .btn-logout:hover {
    background: rgba(231, 76, 60, 0.05);
    border-color: #e74c3c;
  }

  @media (max-width: 768px) {
    .container {
      padding: 0 1rem;
    }

    .user-name {
      display: none;
    }

    .logo h1 {
      display: none;
    }
  }
</style>
