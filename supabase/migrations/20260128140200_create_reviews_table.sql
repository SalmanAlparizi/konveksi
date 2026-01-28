/*
  # Create Reviews Table
  
  ## Overview
  Table untuk menyimpan ulasan pelanggan terhadap toko konveksi.
  Digunakan untuk menampilkan rating dan review di halaman toko.
  
  ## New Table: `reviews`
  - `id` (uuid, primary key)
  - `store_id` (uuid, references stores)
  - `user_id` (uuid, references profiles) - pelanggan yang memberi ulasan
  - `order_id` (uuid, references orders) - pesanan terkait (optional, akan di-add setelah orders table)
  - `rating` (integer) - rating 1-5
  - `comment` (text) - komentar ulasan
  - `created_at` (timestamptz)
  - `updated_at` (timestamptz)
  
  ## Security (RLS)
  - Everyone can read reviews from active stores
  - Users can create reviews for stores they've ordered from
  - Users can update/delete their own reviews
  - Admin can manage all reviews
*/

-- Create reviews table
CREATE TABLE IF NOT EXISTS reviews (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id uuid NOT NULL REFERENCES stores(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  rating integer NOT NULL CHECK (rating >= 1 AND rating <= 5),
  comment text DEFAULT '',
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  -- Ensure one review per user per store
  UNIQUE(store_id, user_id)
);

ALTER TABLE reviews ENABLE ROW LEVEL SECURITY;

-- RLS Policies for reviews

-- Anyone can read reviews from active stores
CREATE POLICY "Anyone can read reviews"
  ON reviews FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM stores 
      WHERE stores.id = store_id 
      AND stores.is_active = true
    )
  );

-- Public can also read reviews (for non-logged in users)
CREATE POLICY "Public can read reviews"
  ON reviews FOR SELECT
  TO anon
  USING (
    EXISTS (
      SELECT 1 FROM stores 
      WHERE stores.id = store_id 
      AND stores.is_active = true
    )
  );

-- Users can create reviews (will add order check later)
CREATE POLICY "Users can create reviews"
  ON reviews FOR INSERT
  TO authenticated
  WITH CHECK (
    auth.uid() = user_id
    AND EXISTS (
      SELECT 1 FROM stores 
      WHERE stores.id = store_id 
      AND stores.is_active = true
    )
  );

-- Users can update their own reviews
CREATE POLICY "Users can update own reviews"
  ON reviews FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Users can delete their own reviews
CREATE POLICY "Users can delete own reviews"
  ON reviews FOR DELETE
  TO authenticated
  USING (auth.uid() = user_id);

-- Admin can read all reviews
CREATE POLICY "Admin can read all reviews"
  ON reviews FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

-- Admin can manage all reviews
CREATE POLICY "Admin can update all reviews"
  ON reviews FOR UPDATE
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

CREATE POLICY "Admin can delete all reviews"
  ON reviews FOR DELETE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

-- Add updated_at trigger
DROP TRIGGER IF EXISTS update_reviews_updated_at ON reviews;
CREATE TRIGGER update_reviews_updated_at
  BEFORE UPDATE ON reviews
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- Create indexes for faster queries
CREATE INDEX IF NOT EXISTS idx_reviews_store_id ON reviews(store_id);
CREATE INDEX IF NOT EXISTS idx_reviews_user_id ON reviews(user_id);
CREATE INDEX IF NOT EXISTS idx_reviews_rating ON reviews(rating);

-- Add rating statistics columns to stores table
ALTER TABLE stores ADD COLUMN IF NOT EXISTS rating_avg numeric DEFAULT 0;
ALTER TABLE stores ADD COLUMN IF NOT EXISTS rating_count integer DEFAULT 0;
ALTER TABLE stores ADD COLUMN IF NOT EXISTS orders_completed integer DEFAULT 0;

-- Function to update store rating statistics
CREATE OR REPLACE FUNCTION update_store_rating()
RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    UPDATE stores SET
      rating_avg = COALESCE((SELECT AVG(rating)::numeric(3,2) FROM reviews WHERE store_id = OLD.store_id), 0),
      rating_count = (SELECT COUNT(*) FROM reviews WHERE store_id = OLD.store_id)
    WHERE id = OLD.store_id;
    RETURN OLD;
  ELSE
    UPDATE stores SET
      rating_avg = COALESCE((SELECT AVG(rating)::numeric(3,2) FROM reviews WHERE store_id = NEW.store_id), 0),
      rating_count = (SELECT COUNT(*) FROM reviews WHERE store_id = NEW.store_id)
    WHERE id = NEW.store_id;
    RETURN NEW;
  END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to auto-update store rating on review changes
DROP TRIGGER IF EXISTS update_store_rating_trigger ON reviews;
CREATE TRIGGER update_store_rating_trigger
  AFTER INSERT OR UPDATE OR DELETE ON reviews
  FOR EACH ROW EXECUTE FUNCTION update_store_rating();
