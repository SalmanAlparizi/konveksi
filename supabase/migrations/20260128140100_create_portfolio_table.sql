/*
  # Create Portfolio Table
  
  ## Overview
  Table untuk menyimpan foto-foto hasil produksi/portofolio toko konveksi.
  Digunakan untuk menampilkan galeri hasil kerja di halaman toko.
  
  ## New Table: `portfolios`
  - `id` (uuid, primary key)
  - `store_id` (uuid, references stores)
  - `title` (text) - judul/caption foto
  - `description` (text) - deskripsi hasil produksi
  - `image_url` (text) - URL gambar
  - `is_featured` (boolean) - tandai sebagai unggulan
  - `created_at` (timestamptz)
  - `updated_at` (timestamptz)
  
  ## Security (RLS)
  - Everyone can read portfolios from active stores
  - Store owners can manage their own portfolios
  - Admin can manage all portfolios
*/

-- Create portfolios table
CREATE TABLE IF NOT EXISTS portfolios (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id uuid NOT NULL REFERENCES stores(id) ON DELETE CASCADE,
  title text NOT NULL,
  description text DEFAULT '',
  image_url text NOT NULL,
  is_featured boolean DEFAULT false,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE portfolios ENABLE ROW LEVEL SECURITY;

-- RLS Policies for portfolios

-- Anyone can read portfolios from active stores
CREATE POLICY "Anyone can read portfolios"
  ON portfolios FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM stores 
      WHERE stores.id = store_id 
      AND stores.is_active = true
    )
  );

-- Public can also read portfolios (for non-logged in users)
CREATE POLICY "Public can read portfolios"
  ON portfolios FOR SELECT
  TO anon
  USING (
    EXISTS (
      SELECT 1 FROM stores 
      WHERE stores.id = store_id 
      AND stores.is_active = true
    )
  );

-- Store owners can create portfolios
CREATE POLICY "Store owners can create portfolios"
  ON portfolios FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM stores
      WHERE stores.id = store_id
      AND stores.owner_id = auth.uid()
    )
  );

-- Store owners can update own portfolios
CREATE POLICY "Store owners can update own portfolios"
  ON portfolios FOR UPDATE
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

-- Store owners can delete own portfolios
CREATE POLICY "Store owners can delete own portfolios"
  ON portfolios FOR DELETE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM stores
      WHERE stores.id = store_id
      AND stores.owner_id = auth.uid()
    )
  );

-- Admin can read all portfolios
CREATE POLICY "Admin can read all portfolios"
  ON portfolios FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

-- Admin can manage all portfolios
CREATE POLICY "Admin can update all portfolios"
  ON portfolios FOR UPDATE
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
DROP TRIGGER IF EXISTS update_portfolios_updated_at ON portfolios;
CREATE TRIGGER update_portfolios_updated_at
  BEFORE UPDATE ON portfolios
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- Create indexes for faster queries
CREATE INDEX IF NOT EXISTS idx_portfolios_store_id ON portfolios(store_id);
CREATE INDEX IF NOT EXISTS idx_portfolios_is_featured ON portfolios(is_featured);
