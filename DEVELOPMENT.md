# Dokumentasi Pengembangan - Platform Konveksi Multi Store

## Deskripsi Project

Platform website profile toko konveksi dengan sistem multi toko yang mendukung 3 role pengguna:
- **Admin**: Mengelola platform, melihat semua pengguna dan toko
- **Toko**: Pemilik toko yang dapat mengelola profil toko dan produk
- **Pelanggan**: Pengguna yang dapat melihat dan browse toko serta produk

## Tech Stack

- **Frontend**: Svelte + TypeScript + Vite
- **Backend**: Supabase (PostgreSQL + Authentication)
- **Styling**: CSS (Native)

## Struktur Database

### Tables

1. **profiles** - Extends auth.users
   - `id` (uuid) - Primary key, references auth.users
   - `email` (text) - Email pengguna
   - `full_name` (text) - Nama lengkap
   - `role` (text) - Role: admin | toko | pelanggan
   - `phone` (text) - Nomor telepon (optional)
   - `created_at`, `updated_at` (timestamptz)

2. **stores** - Data toko
   - `id` (uuid) - Primary key
   - `owner_id` (uuid) - References profiles
   - `name` (text) - Nama toko
   - `description` (text) - Deskripsi toko
   - `address` (text) - Alamat
   - `phone` (text) - Telepon
   - `logo_url` (text) - URL logo (optional)
   - `is_active` (boolean) - Status aktif/nonaktif
   - `created_at`, `updated_at` (timestamptz)

3. **products** - Produk dari toko
   - `id` (uuid) - Primary key
   - `store_id` (uuid) - References stores
   - `name` (text) - Nama produk
   - `description` (text) - Deskripsi
   - `price` (numeric) - Harga
   - `image_url` (text) - URL gambar (optional)
   - `category` (text) - Kategori: kaos | kemeja | jaket | celana | seragam | lainnya
   - `is_available` (boolean) - Status tersedia
   - `created_at`, `updated_at` (timestamptz)

### Row Level Security (RLS)

Semua tabel sudah dilindungi dengan RLS policies:
- Profiles: Users dapat read/update profile sendiri, admin dapat read semua
- Stores: Semua user dapat read toko aktif, owner dapat CRUD toko sendiri, admin full access
- Products: Semua user dapat read produk tersedia, owner dapat CRUD produk toko sendiri

## Struktur Project

```
src/
├── lib/
│   ├── components/
│   │   └── Header.svelte          # Header dengan navigation
│   ├── pages/
│   │   ├── Home.svelte            # Landing page dengan list toko
│   │   ├── Login.svelte           # Halaman login
│   │   ├── Register.svelte        # Halaman registrasi
│   │   ├── AdminDashboard.svelte  # Dashboard admin
│   │   ├── StoreDashboard.svelte  # Dashboard pemilik toko
│   │   └── StoreDetail.svelte     # Detail toko & produk
│   ├── stores/
│   │   ├── auth.ts                # Authentication store
│   │   └── navigation.ts          # Navigation state
│   ├── supabase.ts                # Supabase client config
│   └── database.types.ts          # TypeScript types untuk database
├── App.svelte                     # Main app dengan routing
└── main.ts                        # Entry point
```

## Fitur yang Sudah Diimplementasikan

### Authentication
- ✅ Registrasi dengan pilihan role (Toko/Pelanggan)
- ✅ Login dengan email & password
- ✅ Logout
- ✅ Auto profile creation saat registrasi
- ✅ Session management

### Dashboard Admin
- ✅ Statistik platform (total users, stores, dll)
- ✅ View semua pengguna dengan role
- ✅ View semua toko
- ✅ Toggle status aktif/nonaktif toko

### Dashboard Toko
- ✅ Create/Update profile toko
- ✅ CRUD produk (Create, Read, Update, Delete)
- ✅ Filter produk by category
- ✅ View status toko

### Halaman Pelanggan
- ✅ Browse semua toko aktif
- ✅ View detail toko
- ✅ Browse produk per toko
- ✅ Filter produk by category

## Fitur yang Bisa Dikembangkan

### 1. Upload Gambar
**Priority: HIGH**

Saat ini `logo_url` dan `image_url` hanya menyimpan text URL. Perlu implementasi:

```typescript
// Gunakan Supabase Storage
import { supabase } from './lib/supabase';

async function uploadImage(file: File, bucket: string) {
  const fileExt = file.name.split('.').pop();
  const fileName = `${Math.random()}.${fileExt}`;
  const { data, error } = await supabase.storage
    .from(bucket)
    .upload(fileName, file);

  if (error) throw error;

  const { data: { publicUrl } } = supabase.storage
    .from(bucket)
    .getPublicUrl(fileName);

  return publicUrl;
}
```

**Setup yang diperlukan:**
1. Buat storage buckets di Supabase:
   - `store-logos` untuk logo toko
   - `product-images` untuk gambar produk
2. Set public access untuk buckets
3. Tambahkan input file di form toko & produk
4. Integrate upload function sebelum save data

### 2. Keranjang Belanja (Shopping Cart)
**Priority: HIGH**

Buat sistem keranjang untuk pelanggan:

**Database Migration:**
```sql
CREATE TABLE cart_items (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid REFERENCES profiles(id),
  product_id uuid REFERENCES products(id),
  quantity integer DEFAULT 1 CHECK (quantity > 0),
  created_at timestamptz DEFAULT now()
);

-- RLS Policies
-- Users can only see their own cart items
```

**Components:**
- `CartButton.svelte` - Button di header dengan badge jumlah item
- `CartSidebar.svelte` - Sidebar untuk view cart
- `CartStore.ts` - State management untuk cart

### 3. Sistem Pemesanan (Orders)
**Priority: HIGH**

**Database Migration:**
```sql
CREATE TABLE orders (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  customer_id uuid REFERENCES profiles(id),
  store_id uuid REFERENCES stores(id),
  total_amount numeric NOT NULL,
  status text CHECK (status IN ('pending', 'processing', 'completed', 'cancelled')),
  notes text,
  created_at timestamptz DEFAULT now()
);

CREATE TABLE order_items (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  order_id uuid REFERENCES orders(id),
  product_id uuid REFERENCES products(id),
  quantity integer NOT NULL,
  price numeric NOT NULL,
  subtotal numeric NOT NULL
);
```

**Fitur:**
- Checkout dari cart
- View orders untuk pelanggan
- Manage orders untuk pemilik toko
- Update status order

### 4. Rating & Review
**Priority: MEDIUM**

**Database Migration:**
```sql
CREATE TABLE reviews (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  store_id uuid REFERENCES stores(id),
  user_id uuid REFERENCES profiles(id),
  rating integer CHECK (rating >= 1 AND rating <= 5),
  comment text,
  created_at timestamptz DEFAULT now(),
  UNIQUE(store_id, user_id)
);
```

**Fitur:**
- Pelanggan dapat beri rating & review setelah order completed
- Display average rating di store card
- View semua reviews di store detail page

### 5. Search & Filter
**Priority: MEDIUM**

**Implementasi:**
- Search bar di Home untuk cari toko by nama
- Filter toko by kategori produk
- Filter produk by price range
- Sort produk (price, name, newest)

```typescript
// Example search implementation
async function searchStores(query: string) {
  const { data } = await supabase
    .from('stores')
    .select('*')
    .ilike('name', `%${query}%`)
    .eq('is_active', true);
  return data;
}
```

### 6. Notifications
**Priority: MEDIUM**

**Database Migration:**
```sql
CREATE TABLE notifications (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid REFERENCES profiles(id),
  title text NOT NULL,
  message text NOT NULL,
  type text CHECK (type IN ('order', 'system', 'promo')),
  is_read boolean DEFAULT false,
  created_at timestamptz DEFAULT now()
);
```

**Use Cases:**
- Notif untuk pemilik toko saat ada order baru
- Notif untuk pelanggan saat status order berubah
- Notif promo dari admin

### 7. Dashboard Analytics
**Priority: LOW**

Untuk pemilik toko:
- Chart penjualan per bulan
- Top selling products
- Revenue statistics
- Customer analytics

Gunakan library charting seperti Chart.js atau Recharts

### 8. Chat/Messaging
**Priority: LOW**

Komunikasi antara pelanggan dan pemilik toko:
- Real-time chat menggunakan Supabase Realtime
- Chat history
- Notification untuk message baru

### 9. User Profile Management
**Priority: MEDIUM**

**Tambahan fields di profiles table:**
```sql
ALTER TABLE profiles ADD COLUMN avatar_url text;
ALTER TABLE profiles ADD COLUMN bio text;
ALTER TABLE profiles ADD COLUMN address text;
```

**Fitur:**
- Edit profile page
- Upload avatar
- Manage delivery addresses

### 10. Multi-image untuk Products
**Priority: MEDIUM**

**Database Migration:**
```sql
CREATE TABLE product_images (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  product_id uuid REFERENCES products(id),
  image_url text NOT NULL,
  is_primary boolean DEFAULT false,
  display_order integer DEFAULT 0,
  created_at timestamptz DEFAULT now()
);
```

### 11. Stock Management
**Priority: HIGH**

**Database Migration:**
```sql
ALTER TABLE products ADD COLUMN stock integer DEFAULT 0;
ALTER TABLE products ADD COLUMN min_order integer DEFAULT 1;
ALTER TABLE products ADD COLUMN max_order integer;
```

**Fitur:**
- Track stock availability
- Auto update stock saat order
- Low stock alerts untuk pemilik toko

### 12. Promo & Discount
**Priority: MEDIUM**

**Database Migration:**
```sql
CREATE TABLE promotions (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  store_id uuid REFERENCES stores(id),
  code text UNIQUE NOT NULL,
  discount_type text CHECK (discount_type IN ('percentage', 'fixed')),
  discount_value numeric NOT NULL,
  min_purchase numeric,
  max_discount numeric,
  valid_from timestamptz NOT NULL,
  valid_until timestamptz NOT NULL,
  is_active boolean DEFAULT true,
  usage_limit integer,
  usage_count integer DEFAULT 0
);
```

### 13. Wishlist/Favorites
**Priority: LOW**

**Database Migration:**
```sql
CREATE TABLE wishlists (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid REFERENCES profiles(id),
  product_id uuid REFERENCES products(id),
  created_at timestamptz DEFAULT now(),
  UNIQUE(user_id, product_id)
);
```

### 14. Custom Product Orders
**Priority: MEDIUM**

Untuk konveksi, perlu fitur custom order:

**Database Migration:**
```sql
CREATE TABLE custom_orders (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  customer_id uuid REFERENCES profiles(id),
  store_id uuid REFERENCES stores(id),
  product_type text NOT NULL,
  quantity integer NOT NULL,
  description text,
  design_url text,
  size_chart jsonb,
  status text,
  estimated_price numeric,
  created_at timestamptz DEFAULT now()
);
```

### 15. Email Notifications
**Priority: HIGH**

Setup Supabase Edge Functions untuk kirim email:
- Welcome email saat registrasi
- Order confirmation
- Order status updates
- Password reset

## Environment Variables

File `.env` sudah include:
```
VITE_SUPABASE_URL=your_supabase_url
VITE_SUPABASE_ANON_KEY=your_supabase_anon_key
```

## Setup Development

### 1. Install Dependencies
```bash
npm install
```

### 2. Supabase Setup
Database migration sudah dijalankan. Jika perlu reset atau tambah migration baru, gunakan Supabase dashboard.

### 3. Create Admin User
Saat ini tidak ada UI untuk create admin. Gunakan Supabase SQL Editor:

```sql
-- Cara 1: Update existing user
UPDATE profiles
SET role = 'admin'
WHERE email = 'your-email@example.com';

-- Cara 2: Insert manual (setelah user signup)
-- User harus signup dulu via UI, baru update rolenya
```

### 4. Run Development Server
```bash
npm run dev
```

### 5. Build for Production
```bash
npm run build
```

## Best Practices

### Security
1. Selalu gunakan RLS policies, jangan bypass dengan service key di client
2. Validate input di frontend dan backend
3. Sanitize user input
4. Jangan expose sensitive data

### Performance
1. Gunakan lazy loading untuk images
2. Implement pagination untuk list panjang
3. Gunakan Supabase realtime hanya jika perlu
4. Cache data yang jarang berubah

### Code Quality
1. Follow TypeScript strict mode
2. Gunakan TypeScript types dari `database.types.ts`
3. Extract reusable components
4. Keep components small dan focused
5. Add loading states untuk async operations
6. Handle errors gracefully

### UI/UX
1. Responsive design untuk mobile
2. Loading indicators untuk async actions
3. Confirmation dialogs untuk destructive actions
4. Toast notifications untuk feedback
5. Accessible forms dengan proper labels

## Troubleshooting

### Authentication Issues
- Cek Supabase auth settings di dashboard
- Pastikan email confirmation disabled (untuk development)
- Verify RLS policies tidak terlalu restrictive

### RLS Issues
- Test policies di Supabase SQL Editor dengan `auth.uid()`
- Pastikan user sudah login saat test
- Check logs di Supabase dashboard

### Build Issues
- Clear `node_modules` dan reinstall
- Check TypeScript errors dengan `npm run check`
- Verify all imports correct

## Deployment

### Vercel (Recommended)
```bash
# Install Vercel CLI
npm i -g vercel

# Deploy
vercel
```

### Netlify
```bash
# Install Netlify CLI
npm i -g netlify-cli

# Build
npm run build

# Deploy
netlify deploy --prod --dir=dist
```

### Environment Variables di Production
Jangan lupa set environment variables:
- `VITE_SUPABASE_URL`
- `VITE_SUPABASE_ANON_KEY`

## Kontak & Support

Untuk pertanyaan atau bantuan pengembangan, silakan buat issue atau hubungi tim development.

---

**Version**: 1.0.0
**Last Updated**: 2024
