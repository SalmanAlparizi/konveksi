-- ==========================================
-- COMPREHENSIVE ROLE FIX & USER SYNC (Aggressive)
-- ==========================================

-- 1. Create ENUM type for user roles if not exists
DO $$ 
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'user_role') THEN
    CREATE TYPE user_role AS ENUM ('admin', 'toko', 'pelanggan');
  END IF;
END $$;

-- 2. Drop EVERY dependent object first
-- Triggers and Functions
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP TRIGGER IF EXISTS update_profiles_updated_at ON profiles;

-- Profiles Policies
DROP POLICY IF EXISTS "Admin can read all profiles" ON profiles;
DROP POLICY IF EXISTS "Users can read own profile" ON profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON profiles;

-- Stores Policies
DROP POLICY IF EXISTS "Store owners can create stores" ON stores;
DROP POLICY IF EXISTS "Admin can read all stores" ON stores;
DROP POLICY IF EXISTS "Admin can update all stores" ON stores;
DROP POLICY IF EXISTS "Anyone can read active stores" ON stores;
DROP POLICY IF EXISTS "Store owners can update own stores" ON stores;

-- Products Policies
DROP POLICY IF EXISTS "Admin can read all products" ON products;
DROP POLICY IF EXISTS "Anyone can read available products" ON products;
DROP POLICY IF EXISTS "Store owners can create products" ON products;
DROP POLICY IF EXISTS "Store owners can update own products" ON products;
DROP POLICY IF EXISTS "Store owners can delete own products" ON products;

-- Check Constraints
-- Find and drop all check constraints on profiles table that might reference role
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN (
        SELECT conname 
        FROM pg_constraint 
        WHERE conrelid = 'public.profiles'::regclass 
        AND contype = 'c'
    ) LOOP
        EXECUTE 'ALTER TABLE public.profiles DROP CONSTRAINT ' || quote_ident(r.conname);
    END LOOP;
END $$;

-- 3. Convert profiles.role to ENUM
-- Drop default first
ALTER TABLE public.profiles ALTER COLUMN role DROP DEFAULT;

-- Perform the conversion with explicit casting
-- Using 'USING role::user_role' is correct for converting text to enum
ALTER TABLE public.profiles 
  ALTER COLUMN role TYPE user_role USING role::user_role;

-- Set new default with ENUM
ALTER TABLE public.profiles ALTER COLUMN role SET DEFAULT 'pelanggan'::user_role;

-- 4. Recreate ALL policies with ENUM compatibility
-- Profiles
CREATE POLICY "Users can read own profile"
  ON profiles FOR SELECT
  TO authenticated
  USING (auth.uid() = id);

CREATE POLICY "Users can update own profile"
  ON profiles FOR UPDATE
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Admin can read all profiles"
  ON profiles FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'::user_role
    )
  );

-- Stores
CREATE POLICY "Anyone can read active stores"
  ON stores FOR SELECT
  TO authenticated
  USING (is_active = true);

CREATE POLICY "Store owners can create stores"
  ON stores FOR INSERT
  TO authenticated
  WITH CHECK (
    auth.uid() = owner_id
    AND EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role IN ('toko'::user_role, 'admin'::user_role)
    )
  );

CREATE POLICY "Store owners can update own stores"
  ON stores FOR UPDATE
  TO authenticated
  USING (auth.uid() = owner_id)
  WITH CHECK (auth.uid() = owner_id);

CREATE POLICY "Admin can read all stores"
  ON stores FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'::user_role
    )
  );

CREATE POLICY "Admin can update all stores"
  ON stores FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'::user_role
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'::user_role
    )
  );

-- Products
CREATE POLICY "Anyone can read available products"
  ON products FOR SELECT
  TO authenticated
  USING (is_available = true);

CREATE POLICY "Store owners can create products"
  ON products FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM stores
      WHERE stores.id = store_id
      AND stores.owner_id = auth.uid()
    )
  );

CREATE POLICY "Store owners can update own products"
  ON products FOR UPDATE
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

CREATE POLICY "Store owners can delete own products"
  ON products FOR DELETE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM stores
      WHERE stores.id = store_id
      AND stores.owner_id = auth.uid()
    )
  );

CREATE POLICY "Admin can read all products"
  ON products FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'::user_role
    )
  );

-- 5. Fix handle_new_user trigger function
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
  user_email text;
  user_name text;
BEGIN
  user_email := COALESCE(NEW.email, 'no-email@example.com');
  user_name := COALESCE(
    NEW.raw_user_meta_data->>'full_name',
    NEW.raw_user_meta_data->>'name',
    split_part(user_email, '@', 1),
    'User'
  );
  
  INSERT INTO public.profiles (id, email, full_name, role)
  VALUES (
    NEW.id,
    user_email,
    user_name,
    'pelanggan'::user_role
  );
  
  RETURN NEW;
EXCEPTION
  WHEN OTHERS THEN
    RAISE WARNING 'Error creating profile for user %: %', NEW.id, SQLERRM;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 6. Ensure trigger is properly linked
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 7. Sync Existing Users (Double check)
INSERT INTO public.profiles (id, email, full_name, role)
SELECT 
  u.id,
  COALESCE(u.email, 'no-email@example.com'),
  COALESCE(
    u.raw_user_meta_data->>'full_name',
    u.raw_user_meta_data->>'name',
    split_part(COALESCE(u.email, 'user'), '@', 1),
    'User'
  ),
  'pelanggan'::user_role
FROM auth.users u
WHERE NOT EXISTS (
  SELECT 1 FROM public.profiles p WHERE p.id = u.id
)
ON CONFLICT (id) DO NOTHING;

-- 8. Recreate update_updated_at function and triggers just to be clean
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS update_profiles_updated_at ON profiles;
CREATE TRIGGER update_profiles_updated_at
  BEFORE UPDATE ON profiles
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();
