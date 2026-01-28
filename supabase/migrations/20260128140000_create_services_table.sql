/*
  # Create Services (Layanan) Table
  
  ## Overview
  Table untuk menyimpan layanan konveksi yang ditawarkan oleh setiap toko.
  Berbeda dengan products yang merupakan produk jadi, services adalah layanan custom.
  
  ## New Table: `services`
  - `id` (uuid, primary key)
  - `store_id` (uuid, references stores)
  - `name` (text) - nama layanan (e.g., "Jahit Kaos Custom", "Bordir Logo")
  - `description` (text) - deskripsi layanan
  - `price_start` (numeric) - harga mulai dari
  - `estimation_days` (integer) - estimasi hari pengerjaan
  - `min_order` (integer) - minimum order
  - `is_active` (boolean) - status aktif/nonaktif layanan
  - `created_at` (timestamptz)
  - `updated_at` (timestamptz)
  
  ## Security (RLS)
  - Everyone can read active services from active stores
  - Store owners can manage their own services
  - Admin can manage all services
*/

-- Create services table
CREATE TABLE IF NOT EXISTS services (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id uuid NOT NULL REFERENCES stores(id) ON DELETE CASCADE,
  name text NOT NULL,
  description text DEFAULT '',
  price_start numeric NOT NULL DEFAULT 0 CHECK (price_start >= 0),
  estimation_days integer DEFAULT 7 CHECK (estimation_days > 0),
  min_order integer DEFAULT 1 CHECK (min_order > 0),
  is_active boolean DEFAULT true,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE services ENABLE ROW LEVEL SECURITY;

-- RLS Policies for services

-- Anyone can read active services from active stores
CREATE POLICY "Anyone can read active services"
  ON services FOR SELECT
  TO authenticated
  USING (
    is_active = true 
    AND EXISTS (
      SELECT 1 FROM stores 
      WHERE stores.id = store_id 
      AND stores.is_active = true
    )
  );

-- Store owners can create services
CREATE POLICY "Store owners can create services"
  ON services FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM stores
      WHERE stores.id = store_id
      AND stores.owner_id = auth.uid()
    )
  );

-- Store owners can update own services
CREATE POLICY "Store owners can update own services"
  ON services FOR UPDATE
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

-- Store owners can delete own services
CREATE POLICY "Store owners can delete own services"
  ON services FOR DELETE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM stores
      WHERE stores.id = store_id
      AND stores.owner_id = auth.uid()
    )
  );

-- Admin can read all services
CREATE POLICY "Admin can read all services"
  ON services FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

-- Admin can manage all services
CREATE POLICY "Admin can update all services"
  ON services FOR UPDATE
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
DROP TRIGGER IF EXISTS update_services_updated_at ON services;
CREATE TRIGGER update_services_updated_at
  BEFORE UPDATE ON services
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- Create index for faster queries
CREATE INDEX IF NOT EXISTS idx_services_store_id ON services(store_id);
CREATE INDEX IF NOT EXISTS idx_services_is_active ON services(is_active);
