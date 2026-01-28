# Panduan: Membuat Akun Admin

## Langkah 1: Buat User di Supabase Auth

1. Buka **Supabase Dashboard** → **Authentication** → **Users**
2. Klik **Add User** atau **Invite User**
3. Isi:
   - **Email**: email admin
   - **Password**: password untuk admin
   - **Auto Confirm User**: ✅ Centang ini
4. Klik **Create User** atau **Send Invitation**

> **✅ Setelah ini, trigger otomatis akan membuat profile dengan role 'pelanggan'**

---

## Langkah 2: Ubah Role ke Admin

1. Buka **Supabase Dashboard** → **Table Editor** → **profiles**
2. Cari user yang baru dibuat (berdasarkan email)
3. Klik baris user tersebut untuk edit
4. Ubah kolom `role` dari `'pelanggan'` → `'admin'`
5. Klik **Save**

---

## Langkah 3: Verifikasi

1. Login ke aplikasi dengan email dan password admin
2. Seharusnya otomatis diarahkan ke **Dashboard Admin**
3. Di header, klik **⚙️ Pengaturan** untuk lihat role
4. Role badge harus menunjukkan **Admin** (merah)

---

## Troubleshooting

### Problem: User di Auth tapi tidak ada di Profiles

**Solusi:** Jalankan query ini di SQL Editor:

\`\`\`sql
-- Cek user tanpa profile
SELECT u.id, u.email, u.created_at
FROM auth.users u
LEFT JOIN profiles p ON p.id = u.id
WHERE p.id IS NULL;
\`\`\`

Jika ada hasil, jalankan:

\`\`\`sql
-- Sync manual
INSERT INTO profiles (id, email, full_name, role)
SELECT 
  u.id,
  u.email,
  COALESCE(u.email, 'User'),
  'pelanggan'
FROM auth.users u
WHERE NOT EXISTS (
  SELECT 1 FROM profiles p WHERE p.id = u.id
);
\`\`\`

Lalu ubah role ke admin seperti **Langkah 2**.

---

## Quick Reference

| Role | Dibuat Via | Default Role | Cara Upgrade |
|------|-----------|--------------|--------------|
| Pelanggan | Sign Up (Google/Email) | pelanggan | - |
| Toko | Pelanggan → Settings → Upgrade | pelanggan → toko | Auto via UI |
| Admin | Manual di Dashboard | pelanggan → admin | Manual edit table |
