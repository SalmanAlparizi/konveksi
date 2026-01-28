# UI/UX Halaman Toko (Konveksi)

Dokumen ini menjelaskan **desain UI/UX halaman toko konveksi**, lengkap dengan **fitur** dan **alur pengguna**, untuk aplikasi marketplace konveksi (mirip ShopeeFood versi konveksi).

---

## 1. Tujuan Halaman Toko

Halaman toko berfungsi sebagai:

* Etalase digital konveksi
* Sumber informasi kepercayaan (profil, rating, portofolio)
* Titik awal interaksi & pemesanan pelanggan

Fokus UX:

* Mudah dipahami
* Cepat menemukan layanan
* Meyakinkan calon pelanggan

---

## 2. Struktur Halaman Toko (Customer View)

### 2.1 Header Toko

**Komponen UI:**

* Logo toko (bulat / persegi)
* Nama toko
* Badge status:

  * ✔ Terverifikasi
  * 📍 Kota
* Rating ⭐ (angka + jumlah ulasan)

**UX Notes:**

* Nama & rating harus terlihat tanpa scroll
* Badge verifikasi meningkatkan trust

---

### 2.2 Informasi Singkat

**Konten:**

* Deskripsi singkat (2–3 baris)
* Estimasi pengerjaan umum
* Minimum order

**Interaksi:**

* Tombol `Lihat Detail` (expand)

---

### 2.3 Tab Navigasi

Menggunakan **tab horizontal**:

* **Layanan** (default)
* **Portofolio**
* **Ulasan**
* **Tentang Toko**

UX:

* Sticky tab saat scroll
* Animasi transisi halus

---

### 2.4 Tab Layanan

**Card layanan berulang:**

* Nama layanan
* Harga mulai
* Estimasi hari
* Tombol `Pesan`

**UX Flow:**

1. User scroll layanan
2. Klik `Pesan`
3. Modal / halaman order

---

### 2.5 Tab Portofolio

**Grid foto hasil produksi:**

* Thumbnail image
* Klik → preview besar

UX:

* Lazy load image
* Fokus visual (kepercayaan kualitas)

---

### 2.6 Tab Ulasan

**Isi:**

* Rating rata-rata
* Daftar ulasan pelanggan

  * Nama
  * Rating
  * Komentar

UX:

* Sort by terbaru / tertinggi

---

### 2.7 Tab Tentang Toko

**Informasi lengkap:**

* Alamat
* Jam operasional
* Kontak
* Kebijakan toko

---

## 3. CTA (Call To Action)

CTA utama:

* `Pesan Sekarang`

CTA sekunder:

* `Chat Toko`

UX:

* Sticky button di mobile
* Warna kontras

---

## 4. Alur Pemesanan (Customer Flow)

1. User buka halaman toko
2. Lihat layanan
3. Klik `Pesan`
4. Isi form order:

   * Jenis produk
   * Jumlah
   * Catatan desain
   * Deadline
5. Submit order
6. Status: `Menunggu Konfirmasi`
7. Chat / diskusi
8. Order diproses
9. Order selesai
10. Beri ulasan

---

## 5. Halaman Toko (Owner View)

### 5.1 Dashboard Toko

**Menu:**

* Profil Toko
* Layanan
* Pesanan Masuk
* Portofolio
* Ulasan

---

### 5.2 Kelola Profil Toko

Form:

* Nama toko
* Deskripsi
* Alamat
* Logo

UX:

* Auto-save
* Preview langsung

---

### 5.3 Kelola Layanan

**Fitur:**

* Tambah layanan
* Edit harga
* Aktif / nonaktif layanan

---

### 5.4 Kelola Pesanan

**Status:**

* Pending
* Diterima
* Diproses
* Selesai
* Ditolak

UX:

* Status badge warna
* Quick action button

---

## 6. Alur Owner (Owner Flow)

1. Login
2. Masuk dashboard
3. Lengkapi profil toko
4. Tambah layanan
5. Terima pesanan
6. Update status
7. Selesaikan pesanan

---

## 7. UX Khusus Mobile

* Bottom navigation
* Sticky CTA
* Card satu kolom
* Optimasi thumb reach

---

## 8. State & Feedback UI

* Loading skeleton
* Empty state (belum ada layanan)
* Error state (gagal load)
* Success toast

---

## 9. Value UX yang Dicapai

✔ Trust tinggi
✔ Alur jelas
✔ Minim kebingungan
✔ Cocok untuk UMKM

---

## 10. UX Operasional Khusus Multi-Toko (Fokus Membantu Owner)

Bagian ini menekankan UI/UX agar **pemilik toko konveksi terbantu secara operasional**, bukan hanya tampilan.

---

## 10.1 Dashboard Utama Toko (Owner Home)

**Tujuan UX:**

* Owner langsung tahu kondisi toko tanpa klik banyak

**Komponen Utama:**

* Ringkasan kartu (cards):

  * Pesanan Baru (hari ini)
  * Pesanan Diproses
  * Pesanan Selesai
  * Rating rata-rata
* Notifikasi cepat:

  * Pesanan masuk
  * Chat baru

**UX Notes:**

* Angka besar & kontras
* Klik kartu → langsung ke halaman detail

---

## 10.2 Manajemen Pesanan (Pusat Operasional)

### Tampilan List Pesanan

**Filter cepat:**

* Semua
* Pending
* Diproses
* Deadline dekat

**Card Pesanan berisi:**

* Nama pelanggan
* Layanan
* Jumlah
* Deadline
* Status badge warna

**Aksi Cepat:**

* Terima
* Tolak
* Chat
* Update status

**UX Penting:**

* Minim modal
* Update status 1 klik

---

## 10.3 Detail Pesanan (Owner View)

**Isi:**

* Informasi pelanggan
* Spesifikasi pesanan
* Catatan desain
* File referensi
* Timeline status

**Aksi:**

* Ubah status
* Kirim pesan
* Upload progres (opsional)

---

## 10.4 Manajemen Layanan

**Tampilan tabel / card:**

* Nama layanan
* Harga
* Estimasi
* Status aktif

**Aksi:**

* Edit cepat (inline)
* Aktif / nonaktif

**UX:**

* Owner bisa menonaktifkan layanan saat overload

---

## 10.5 Manajemen Portofolio

**Fungsi operasional:**

* Upload hasil produksi terbaru
* Tandai sebagai unggulan

**UX:**

* Drag & drop
* Preview otomatis

---

## 11. UX Halaman Toko – Sisi User (Customer-Focused)

## 11.1 Tujuan UX Sisi User

* Mudah membandingkan toko
* Cepat pesan
* Minim kebingungan

---

## 11.2 Halaman Toko (Customer View – Final)

### Struktur Utama

1. Header toko
2. Ringkasan keunggulan
3. Tab layanan / portofolio / ulasan
4. CTA pesan

---

## 11.3 UX Kepercayaan (Trust Factors)

**Elemen penting:**

* Badge terverifikasi
* Jumlah pesanan selesai
* Rating & ulasan asli
* Foto hasil produksi nyata

---

## 11.4 UX Pemesanan (Customer)

**Flow Singkat:**

1. Klik layanan
2. Isi detail pesanan
3. Kirim
4. Menunggu konfirmasi

**UX Notes:**

* Form sederhana
* Progress indicator

---

## 11.5 UX Multi-Toko (Customer)

**Fitur penting:**

* Bandingkan harga
* Filter kota
* Sort by rating / jarak

---

## 12. UX State Penting (Multi-Toko)

* Toko sedang penuh → badge "Sedang Penuh"
* Toko offline → disable tombol pesan
* Layanan nonaktif → disembunyikan

---

## 13. Dampak UX terhadap Operasional

✔ Mengurangi chat bolak-balik
✔ Owner fokus produksi
✔ User cepat mengambil keputusan
✔ Platform scalable untuk banyak toko

---
