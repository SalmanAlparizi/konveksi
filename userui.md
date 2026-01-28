# UI/UX Pengguna (Customer)

Dokumen ini berfokus khusus pada **UI/UX sisi pengguna (customer)** dalam aplikasi marketplace konveksi. Bagian ini **dipisahkan** dari owner dan admin agar jelas peran, alur, dan kebutuhannya.

---

## 1. Tujuan UX Pengguna

Tujuan utama UX user:

* Mudah menemukan konveksi yang sesuai
* Cepat memahami layanan
* Aman & yakin saat memesan
* Minim kebingungan

Prinsip UX:

* Sederhana
* Transparan
* Berbasis kepercayaan

---

## 2. Entry Point Pengguna

### 2.1 Landing Page

**Fungsi:**

* Menarik user baru
* Menjelaskan value aplikasi

**Komponen UI:**

* Hero section (tagline + CTA)
* Search bar konveksi
* Kategori layanan
* Konveksi populer

**CTA utama:**

* `Cari Konveksi`
* `Daftar`

---

## 3. Beranda User (Home)

### 3.1 Struktur Beranda

**Komponen:**

* Search bar (sticky)
* Filter cepat:

  * Kota
  * Jenis layanan
  * Rating
* Daftar toko konveksi (card)

**Card Konveksi:**

* Logo
* Nama toko
* Kota
* Rating
* Badge verifikasi

UX:

* Scroll vertikal
* Lazy loading

---

## 4. Pencarian & Filter

### 4.1 Search Experience

**Fitur:**

* Search by nama toko
* Search by jenis produk

### 4.2 Filter

**Opsi:**

* Kota
* Harga (range)
* Estimasi waktu
* Rating

UX:

* Bottom sheet (mobile)
* Multi-select

---

## 5. Halaman Detail Toko (Customer View)

> Halaman ini mengarah ke dokumen **UI/UX Halaman Toko**, namun dirangkum ulang dari sisi user.

**Elemen utama:**

* Header toko
* Tab layanan / portofolio / ulasan
* CTA pesan

UX:

* Fokus konversi

---

## 6. Alur Pemesanan User (User Order Flow)

### 6.1 Flow Utama

1. User memilih toko
2. Memilih layanan
3. Klik `Pesan`
4. Mengisi form pesanan
5. Mengirim pesanan

---

### 6.2 Form Pemesanan

**Field utama:**

* Jenis produk
* Jumlah
* Ukuran (opsional)
* Catatan desain
* Deadline

UX:

* Validasi real-time
* Estimasi harga tampil

---

## 7. Status Pesanan (User Side)

### 7.1 Halaman Pesanan Saya

**List pesanan:**

* Nama toko
* Layanan
* Status
* Deadline

**Status:**

* Menunggu konfirmasi
* Diproses
* Selesai
* Ditolak

UX:

* Progress indicator

---

## 8. Chat dengan Toko

**Fitur:**

* Chat realtime
* Kirim teks & gambar

UX:

* Mirip aplikasi chat umum
* Notifikasi pesan baru

---

## 9. Review & Rating

### 9.1 Memberi Ulasan

**Syarat:**

* Pesanan selesai

**Komponen:**

* Rating bintang
* Komentar

UX:

* Simple & cepat

---

## 10. Profil Pengguna

### 10.1 Halaman Profil

**Data:**

* Nama
* Email
* No HP
* Alamat

**Aksi:**

* Edit profil
* Logout

---

## 11. UX Mobile First

* Bottom navigation:

  * Home
  * Pesanan
  * Profil
* One-hand usage
* CTA besar

---

## 12. UX State Penting

* Loading skeleton
* Empty state (belum ada pesanan)
* Error state
* Success feedback

---

## 13. UX Kepercayaan (Trust & Safety)

* Badge verifikasi toko
* Rating transparan
* Riwayat pesanan

---

## 14. Alur User Lengkap (End-to-End)

1. Buka aplikasi
2. Cari konveksi
3. Lihat detail toko
4. Pesan layanan
5. Chat & konfirmasi
6. Pesanan selesai
7. Beri ulasan

---

## 15. Dampak UX bagi Pengguna

✔ Mudah mencari konveksi
✔ Cepat pesan
✔ Minim kesalahan
✔ Nyaman di mobile
