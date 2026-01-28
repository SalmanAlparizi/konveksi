<script lang="ts">
  import { authStore } from '../stores/auth';
  import { currentPage } from '../stores/navigation';

  let email = '';
  let password = '';
  let fullName = '';
  let loading = false;
  let error = '';
  let success = false;

  async function handleRegister() {
    if (!email || !password || !fullName) {
      error = 'Semua field harus diisi';
      return;
    }

    if (password.length < 6) {
      error = 'Password minimal 6 karakter';
      return;
    }

    loading = true;
    error = '';

    // Always register as 'pelanggan', users can upgrade later
    const { error: signUpError } = await authStore.signUp(email, password, fullName, 'pelanggan');

    if (signUpError) {
      error = signUpError.message;
      loading = false;
    } else {
      success = true;
      loading = false;
      setTimeout(() => {
        currentPage.set('home');
      }, 1500);
    }
  }

  async function handleGoogleRegister() {
    const { error: googleError } = await authStore.signInWithGoogle();
    if (googleError) {
      error = googleError.message;
    }
  }
</script>

<div class="auth-container">
  <div class="auth-card">
    <h2>Daftar</h2>
    <p class="subtitle">Buat akun baru</p>

    {#if error}
      <div class="error-message">{error}</div>
    {/if}

    {#if success}
      <div class="success-message">
        Registrasi berhasil! Mengalihkan...
      </div>
    {/if}

    <button type="button" class="btn-google" on:click={handleGoogleRegister}>
      <svg width="18" height="18" viewBox="0 0 18 18" xmlns="http://www.w3.org/2000/svg">
        <path d="M17.64 9.2c0-.637-.057-1.251-.164-1.84H9v3.481h4.844c-.209 1.125-.843 2.078-1.796 2.717v2.258h2.908c1.702-1.567 2.684-3.874 2.684-6.615z" fill="#4285F4"/>
        <path d="M9.003 18c2.43 0 4.467-.806 5.956-2.184l-2.908-2.258c-.806.54-1.837.86-3.048.86-2.344 0-4.328-1.584-5.036-3.711H.957v2.332C2.438 15.983 5.482 18 9.003 18z" fill="#34A853"/>
        <path d="M3.964 10.71c-.18-.54-.282-1.117-.282-1.71s.102-1.17.282-1.71V4.958H.957C.347 6.173 0 7.548 0 9.001c0 1.452.348 2.827.957 4.041l3.007-2.332z" fill="#FBBC05"/>
        <path d="M9.003 3.58c1.321 0 2.508.454 3.44 1.345l2.582-2.58C13.464.891 11.426 0 9.003 0 5.482 0 2.438 2.017.957 4.958L3.964 7.29c.708-2.127 2.692-3.71 5.036-3.71z" fill="#EA4335"/>
      </svg>
      Daftar dengan Google
    </button>

    <div class="divider">
      <span>atau</span>
    </div>

    <form on:submit|preventDefault={handleRegister}>
      <div class="form-group">
        <label for="fullName">Nama Lengkap</label>
        <input
          id="fullName"
          type="text"
          bind:value={fullName}
          placeholder="John Doe"
          required
        />
      </div>

      <div class="form-group">
        <label for="email">Email</label>
        <input
          id="email"
          type="email"
          bind:value={email}
          placeholder="email@example.com"
          required
        />
      </div>

      <div class="form-group">
        <label for="password">Password</label>
        <input
          id="password"
          type="password"
          bind:value={password}
          placeholder="Minimal 6 karakter"
          required
        />
      </div>

      <div class="info-note">
        <p>💡 Semua pengguna baru terdaftar sebagai Pelanggan. Anda dapat upgrade ke Pemilik Toko setelah mendaftar melalui menu Pengaturan.</p>
      </div>

      <button type="submit" class="btn-primary" disabled={loading || success}>
        {loading ? 'Memproses...' : success ? 'Berhasil!' : 'Daftar'}
      </button>
    </form>

    <p class="auth-link">
      Sudah punya akun?
      <button on:click={() => currentPage.set('login')}>Masuk di sini</button>
    </p>
  </div>
</div>

<style>
  .auth-container {
    min-height: calc(100vh - 80px);
    display: flex;
    align-items: center;
    justify-content: center;
    padding: 2rem;
    background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  }

  .auth-card {
    background: white;
    padding: 3rem;
    border-radius: 12px;
    box-shadow: 0 10px 40px rgba(0, 0, 0, 0.2);
    width: 100%;
    max-width: 400px;
  }

  h2 {
    margin: 0 0 0.5rem 0;
    color: #2c3e50;
    font-size: 2rem;
  }

  .subtitle {
    color: #7f8c8d;
    margin: 0 0 2rem 0;
  }

  .error-message {
    background: #fee;
    color: #c33;
    padding: 0.75rem;
    border-radius: 6px;
    margin-bottom: 1rem;
    font-size: 0.9rem;
  }

  .success-message {
    background: #dff0d8;
    color: #3c763d;
    padding: 0.75rem;
    border-radius: 6px;
    margin-bottom: 1rem;
    font-size: 0.9rem;
  }

  .form-group {
    margin-bottom: 1.5rem;
  }

  label {
    display: block;
    margin-bottom: 0.5rem;
    color: #2c3e50;
    font-weight: 500;
  }

  input,
  select {
    width: 100%;
    padding: 0.75rem;
    border: 2px solid #e0e0e0;
    border-radius: 6px;
    font-size: 1rem;
    transition: border-color 0.3s;
    box-sizing: border-box;
  }

  input:focus,
  select:focus {
    outline: none;
    border-color: #3498db;
  }

  .btn-primary {
    width: 100%;
    padding: 0.875rem;
    background: #3498db;
    color: white;
    border: none;
    border-radius: 6px;
    font-size: 1rem;
    font-weight: 600;
    cursor: pointer;
    transition: all 0.3s;
  }

  .btn-primary:hover:not(:disabled) {
    background: #2980b9;
    transform: translateY(-2px);
    box-shadow: 0 4px 12px rgba(52, 152, 219, 0.3);
  }

  .btn-primary:disabled {
    opacity: 0.6;
    cursor: not-allowed;
  }

  .btn-google {
    width: 100%;
    padding: 0.875rem;
    background: white;
    color: #444;
    border: 2px solid #e0e0e0;
    border-radius: 6px;
    font-size: 1rem;
    font-weight: 600;
    cursor: pointer;
    transition: all 0.3s;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 0.75rem;
  }

  .btn-google:hover {
    background: #f8f9fa;
    border-color: #d0d0d0;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.1);
  }

  .divider {
    display: flex;
    align-items: center;
    text-align: center;
    margin: 1.5rem 0;
    color: #7f8c8d;
  }

  .divider::before,
  .divider::after {
    content: '';
    flex: 1;
    border-bottom: 1px solid #e0e0e0;
  }

  .divider span {
    padding: 0 1rem;
    font-size: 0.9rem;
  }

  .info-note {
    background: #e3f2fd;
    border-left: 4px solid #2196f3;
    padding: 1rem;
    border-radius: 4px;
    margin-bottom: 1.5rem;
  }

  .info-note p {
    margin: 0;
    color: #1976d2;
    font-size: 0.9rem;
    line-height: 1.5;
  }

  .auth-link {
    margin-top: 1.5rem;
    text-align: center;
    color: #7f8c8d;
  }

  .auth-link button {
    background: none;
    border: none;
    color: #3498db;
    cursor: pointer;
    font-weight: 600;
    padding: 0;
    margin-left: 0.25rem;
  }

  .auth-link button:hover {
    text-decoration: underline;
  }

  @media (max-width: 480px) {
    .auth-card {
      padding: 2rem 1.5rem;
    }
  }
</style>
