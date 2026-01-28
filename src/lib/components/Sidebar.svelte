<script lang="ts">
    import { authStore } from "../stores/auth";
    import { currentPage } from "../stores/navigation";
    import { sidebarOpen, closeSidebar } from "../stores/ui";

    function navigate(page: string) {
        currentPage.set(page);
        closeSidebar();
    }

    $: role = $authStore.profile?.role;

    const menuItems = {
        admin: [
            { id: "admin", label: "📊 Dashboard", icon: "📊" },
            { id: "home", label: "🛍️ Marketplace", icon: "🛍️" },
            { id: "settings", label: "⚙️ Pengaturan", icon: "⚙️" },
        ],
        toko: [
            { id: "toko", label: "🏪 Dashboard Toko", icon: "🏪" },
            { id: "home", label: "🛍️ Marketplace", icon: "🛍️" },
            { id: "settings", label: "⚙️ Pengaturan", icon: "⚙️" },
        ],
        pelanggan: [
            { id: "home", label: "🏠 Beranda", icon: "🏠" },
            { id: "orders", label: "📦 Pesanan Saya", icon: "📦" },
            { id: "settings", label: "👤 Profil", icon: "👤" },
        ],
    };

    $: currentMenu = role ? menuItems[role] : menuItems.pelanggan;
</script>

<!-- Backdrop for mobile -->
{#if $sidebarOpen}
    <div class="sidebar-backdrop" on:click={closeSidebar} on:keydown></div>
{/if}

<aside class:open={$sidebarOpen}>
    <div class="sidebar-header">
        <span class="logo-icon">🏭</span>
        <span class="logo-text">Konveksi</span>
    </div>

    <nav class="sidebar-nav">
        {#each currentMenu as item}
            <button
                class:active={$currentPage === item.id}
                on:click={() => navigate(item.id)}
            >
                <span class="item-icon">{item.icon}</span>
                <span class="item-label">{item.label.replace(/.\s/, "")}</span>
            </button>
        {/each}
    </nav>

    <div class="sidebar-footer">
        {#if $authStore.user}
            <div class="user-info">
                <div class="avatar">👤</div>
                <div class="details">
                    <span class="name">{$authStore.profile?.full_name}</span>
                    <span class="role">{role}</span>
                </div>
            </div>
        {/if}
    </div>
</aside>

<style>
    aside {
        width: 260px;
        height: 100vh;
        background: #2c3e50;
        color: white;
        display: flex;
        flex-direction: column;
        position: fixed;
        top: 0;
        left: 0;
        z-index: 1000;
        transition: transform 0.3s ease;
        box-shadow: 2px 0 10px rgba(0, 0, 0, 0.1);
    }

    .sidebar-header {
        padding: 2rem 1.5rem;
        display: flex;
        align-items: center;
        gap: 0.75rem;
        border-bottom: 1px solid rgba(255, 255, 255, 0.1);
    }

    .logo-icon {
        font-size: 1.5rem;
    }

    .logo-text {
        font-size: 1.25rem;
        font-weight: 700;
        letter-spacing: 0.5px;
    }

    .sidebar-nav {
        flex: 1;
        padding: 1.5rem 1rem;
        display: flex;
        flex-direction: column;
        gap: 0.5rem;
    }

    button {
        display: flex;
        align-items: center;
        gap: 1rem;
        padding: 0.75rem 1rem;
        background: transparent;
        border: none;
        color: rgba(255, 255, 255, 0.7);
        border-radius: 8px;
        cursor: pointer;
        font-size: 0.95rem;
        font-weight: 500;
        transition: all 0.2s;
        text-align: left;
        width: 100%;
    }

    button:hover {
        background: rgba(255, 255, 255, 0.1);
        color: white;
    }

    button.active {
        background: #3498db;
        color: white;
        box-shadow: 0 4px 12px rgba(52, 152, 219, 0.3);
    }

    .item-icon {
        font-size: 1.1rem;
        width: 20px;
        display: flex;
        justify-content: center;
    }

    .sidebar-footer {
        padding: 1.5rem;
        border-top: 1px solid rgba(255, 255, 255, 0.1);
        background: rgba(0, 0, 0, 0.1);
    }

    .user-info {
        display: flex;
        align-items: center;
        gap: 0.75rem;
    }

    .avatar {
        width: 36px;
        height: 36px;
        background: rgba(255, 255, 255, 0.1);
        border-radius: 50%;
        display: flex;
        align-items: center;
        justify-content: center;
    }

    .details {
        display: flex;
        flex-direction: column;
        min-width: 0;
    }

    .name {
        font-size: 0.9rem;
        font-weight: 600;
        white-space: nowrap;
        overflow: hidden;
        text-overflow: ellipsis;
    }

    .role {
        font-size: 0.75rem;
        text-transform: capitalize;
        opacity: 0.6;
    }

    .sidebar-backdrop {
        display: none;
        position: fixed;
        top: 0;
        left: 0;
        width: 100vw;
        height: 100vh;
        background: rgba(0, 0, 0, 0.5);
        z-index: 999;
        backdrop-filter: blur(2px);
    }

    @media (max-width: 768px) {
        aside {
            transform: translateX(-100%);
        }

        aside.open {
            transform: translateX(0);
        }

        .sidebar-backdrop {
            display: block;
        }
    }
</style>
