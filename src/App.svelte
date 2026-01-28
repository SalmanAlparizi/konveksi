<script lang="ts">
  import { onMount } from "svelte";
  import { authStore } from "./lib/stores/auth";
  import { currentPage } from "./lib/stores/navigation";

  import Sidebar from "./lib/components/Sidebar.svelte";
  import Header from "./lib/components/Header.svelte";
  import BottomNav from "./lib/components/BottomNav.svelte";
  import Toast from "./lib/components/Toast.svelte";
  import Home from "./lib/pages/Home.svelte";
  import Login from "./lib/pages/Login.svelte";
  import Register from "./lib/pages/Register.svelte";
  import AdminDashboard from "./lib/pages/AdminDashboard.svelte";
  import StoreDashboard from "./lib/pages/StoreDashboard.svelte";
  import StoreDetail from "./lib/pages/StoreDetail.svelte";
  import ProfileSettings from "./lib/pages/ProfileSettings.svelte";
  import MyOrders from "./lib/pages/MyOrders.svelte";

  let storeId = "";

  $: {
    if ($currentPage.startsWith("store-")) {
      storeId = $currentPage.replace("store-", "");
    }
  }

  $: isCustomer = $authStore.profile?.role === "pelanggan";
  $: showBottomNav =
    $authStore.user &&
    isCustomer &&
    !["login", "register"].includes($currentPage);

  // Role-Based Access Control & Redirection
  $: {
    if (!$authStore.loading) {
      const role = $authStore.profile?.role;
      const page = $currentPage;
      const isPublicPage =
        ["home", "login", "register"].includes(page) ||
        page.startsWith("store-");

      // 1. Guest Handling
      if (!$authStore.user) {
        if (!isPublicPage) {
          currentPage.set("login");
        }
      }
      // 2. Authenticated User Handling
      else if ($authStore.profile) {
        // Redirect from login/register to their dashboard
        if (page === "login" || page === "register") {
          if (role === "admin") currentPage.set("admin");
          else if (role === "toko") currentPage.set("toko");
          else currentPage.set("home");
        }

        // Strict Guards for Dashboards
        if (page === "admin" && role !== "admin") {
          currentPage.set("home");
        }

        if (page === "toko" && role !== "toko" && role !== "admin") {
          currentPage.set("home");
        }
      }
    }
  }

  onMount(() => {
    authStore.initialize();
  });
</script>

<Toast />

<div class="app-layout" class:has-bottom-nav={showBottomNav}>
  {#if !$authStore.loading}
    <Sidebar />

    <div class="main-wrapper">
      <Header />

      <main class="main-content">
        {#if $currentPage === "login"}
          <Login />
        {:else if $currentPage === "register"}
          <Register />
        {:else if $currentPage === "home"}
          <Home />
        {:else if $currentPage === "admin"}
          <AdminDashboard />
        {:else if $currentPage === "toko"}
          <StoreDashboard />
        {:else if $currentPage === "settings"}
          <ProfileSettings />
        {:else if $currentPage === "orders"}
          <MyOrders />
        {:else if $currentPage.startsWith("store-")}
          <StoreDetail {storeId} />
        {:else}
          <Home />
        {/if}
      </main>
    </div>

    {#if showBottomNav}
      <div class="mobile-bottom-nav">
        <BottomNav />
      </div>
    {/if}
  {:else}
    <div class="loading-screen">
      <div class="spinner"></div>
      <p>Memuat...</p>
    </div>
  {/if}
</div>

<style>
  :global(*) {
    box-sizing: border-box;
  }

  :global(body) {
    margin: 0;
    font-family:
      "Inter",
      -apple-system,
      BlinkMacSystemFont,
      "Segoe UI",
      "Roboto",
      "Oxygen",
      "Ubuntu",
      "Cantarell",
      "Fira Sans",
      "Droid Sans",
      "Helvetica Neue",
      sans-serif;
    background: #f8f9fa;
    color: #2c3e50;
  }

  .app-layout {
    display: flex;
    min-height: 100vh;
  }

  .main-wrapper {
    flex: 1;
    display: flex;
    flex-direction: column;
    margin-left: 260px; /* Width of sidebar */
    transition: margin-left 0.3s ease;
  }

  .main-content {
    flex: 1;
    padding-bottom: 2rem;
  }

  .loading-screen {
    flex: 1;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    min-height: 100vh;
    gap: 1rem;
  }

  .spinner {
    width: 50px;
    height: 50px;
    border: 4px solid #f3f3f3;
    border-top: 4px solid #3498db;
    border-radius: 50%;
    animation: spin 1s linear infinite;
  }

  @keyframes spin {
    0% {
      transform: rotate(0deg);
    }
    100% {
      transform: rotate(360deg);
    }
  }

  .loading-screen p {
    color: #7f8c8d;
    font-size: 1.1rem;
  }

  .mobile-bottom-nav {
    display: none;
  }

  @media (max-width: 768px) {
    .main-wrapper {
      margin-left: 0;
    }

    .app-layout.has-bottom-nav {
      padding-bottom: 70px;
    }

    .mobile-bottom-nav {
      display: block;
    }
  }
</style>
