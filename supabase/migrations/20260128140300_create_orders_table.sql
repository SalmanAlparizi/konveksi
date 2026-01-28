/*
  # Create Orders Table
  
  ## Overview
  Table untuk menyimpan pesanan pelanggan ke toko konveksi.
  Mengikuti alur pemesanan dari tokoui.md.
  
  ## New Table: `orders`
  - `id` (uuid, primary key)
  - `store_id` (uuid, references stores)
  - `customer_id` (uuid, references profiles) - pelanggan yang memesan
  - `service_id` (uuid, references services) - layanan yang dipesan (optional)
  - `status` (text) - status pesanan
  - `quantity` (integer) - jumlah pesanan
  - `notes` (text) - catatan desain/spesifikasi
  - `deadline` (date) - deadline yang diinginkan
  - `total_price` (numeric) - total harga (bisa diisi setelah konfirmasi)
  - `created_at` (timestamptz)
  - `updated_at` (timestamptz)
  
  ## Order Status Flow:
  - pending: Menunggu Konfirmasi
  - accepted: Diterima
  - processing: Diproses
  - completed: Selesai
  - rejected: Ditolak
  - cancelled: Dibatalkan
  
  ## Security (RLS)
  - Customers can read their own orders
  - Store owners can read orders for their store
  - Customers can create orders
  - Store owners can update order status
  - Admin can manage all orders
*/

-- Create order status enum type
DO $$ BEGIN
  CREATE TYPE order_status AS ENUM ('pending', 'accepted', 'processing', 'completed', 'rejected', 'cancelled');
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- Create orders table
CREATE TABLE IF NOT EXISTS orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id uuid NOT NULL REFERENCES stores(id) ON DELETE CASCADE,
  customer_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  service_id uuid REFERENCES services(id) ON DELETE SET NULL,
  status order_status NOT NULL DEFAULT 'pending',
  quantity integer NOT NULL DEFAULT 1 CHECK (quantity > 0),
  notes text DEFAULT '',
  deadline date,
  total_price numeric DEFAULT 0 CHECK (total_price >= 0),
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE orders ENABLE ROW LEVEL SECURITY;

-- RLS Policies for orders

-- Customers can read their own orders
CREATE POLICY "Customers can read own orders"
  ON orders FOR SELECT
  TO authenticated
  USING (auth.uid() = customer_id);

-- Store owners can read orders for their store
CREATE POLICY "Store owners can read store orders"
  ON orders FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM stores
      WHERE stores.id = store_id
      AND stores.owner_id = auth.uid()
    )
  );

-- Customers can create orders
CREATE POLICY "Customers can create orders"
  ON orders FOR INSERT
  TO authenticated
  WITH CHECK (
    auth.uid() = customer_id
    AND EXISTS (
      SELECT 1 FROM stores 
      WHERE stores.id = store_id 
      AND stores.is_active = true
    )
  );

-- Store owners can update order status
CREATE POLICY "Store owners can update orders"
  ON orders FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM stores
      WHERE stores.id = store_id
      AND stores.owner_id = auth.uid()
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM stores
      WHERE stores.id = store_id
      AND stores.owner_id = auth.uid()
    )
  );

-- Customers can update their own pending orders (cancel)
CREATE POLICY "Customers can update own pending orders"
  ON orders FOR UPDATE
  TO authenticated
  USING (
    auth.uid() = customer_id 
    AND status = 'pending'
  )
  WITH CHECK (
    auth.uid() = customer_id
  );

-- Admin can read all orders
CREATE POLICY "Admin can read all orders"
  ON orders FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

-- Admin can manage all orders
CREATE POLICY "Admin can update all orders"
  ON orders FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

-- Add updated_at trigger
DROP TRIGGER IF EXISTS update_orders_updated_at ON orders;
CREATE TRIGGER update_orders_updated_at
  BEFORE UPDATE ON orders
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- Create indexes for faster queries
CREATE INDEX IF NOT EXISTS idx_orders_store_id ON orders(store_id);
CREATE INDEX IF NOT EXISTS idx_orders_customer_id ON orders(customer_id);
CREATE INDEX IF NOT EXISTS idx_orders_service_id ON orders(service_id);
CREATE INDEX IF NOT EXISTS idx_orders_status ON orders(status);
CREATE INDEX IF NOT EXISTS idx_orders_deadline ON orders(deadline);
CREATE INDEX IF NOT EXISTS idx_orders_created_at ON orders(created_at);

-- Function to update store completed orders count
CREATE OR REPLACE FUNCTION update_store_orders_completed()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.status = 'completed' AND (OLD.status IS NULL OR OLD.status != 'completed') THEN
    UPDATE stores SET
      orders_completed = orders_completed + 1
    WHERE id = NEW.store_id;
  ELSIF OLD.status = 'completed' AND NEW.status != 'completed' THEN
    UPDATE stores SET
      orders_completed = GREATEST(orders_completed - 1, 0)
    WHERE id = NEW.store_id;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to auto-update store completed orders
DROP TRIGGER IF EXISTS update_store_orders_completed_trigger ON orders;
CREATE TRIGGER update_store_orders_completed_trigger
  AFTER UPDATE ON orders
  FOR EACH ROW EXECUTE FUNCTION update_store_orders_completed();

-- Add order_id reference to reviews table (for verified purchases)
ALTER TABLE reviews ADD COLUMN IF NOT EXISTS order_id uuid REFERENCES orders(id) ON DELETE SET NULL;
CREATE INDEX IF NOT EXISTS idx_reviews_order_id ON reviews(order_id);
