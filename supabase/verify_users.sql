-- ==========================================
-- VERIFICATION SCRIPT: Auth Users & Profiles
-- ==========================================

-- 1. Check total users in Auth vs Profiles
SELECT 
  (SELECT COUNT(*) FROM auth.users) as total_auth_users,
  (SELECT COUNT(*) FROM profiles) as total_profiles,
  (SELECT COUNT(*) FROM auth.users) - (SELECT COUNT(*) FROM profiles) as missing_profiles;

-- 2. List all users with their roles
SELECT 
  p.email,
  p.full_name,
  p.role,
  p.created_at,
  CASE 
    WHEN p.role = 'admin' THEN '🔴 Admin'
    WHEN p.role = 'toko' THEN '🔵 Pemilik Toko'
    WHEN p.role = 'pelanggan' THEN '⚪ Pelanggan'
  END as role_display
FROM profiles p
ORDER BY p.created_at DESC;

-- 3. Find any users in Auth but NOT in Profiles (should be empty)
SELECT 
  u.id,
  u.email,
  u.created_at,
  '❌ MISSING PROFILE' as status
FROM auth.users u
LEFT JOIN profiles p ON p.id = u.id
WHERE p.id IS NULL;

-- 4. Count users by role
SELECT 
  role,
  COUNT(*) as count,
  CASE 
    WHEN role = 'admin' THEN '🔴'
    WHEN role = 'toko' THEN '🔵'
    WHEN role = 'pelanggan' THEN '⚪'
  END as icon
FROM profiles
GROUP BY role
ORDER BY 
  CASE role
    WHEN 'admin' THEN 1
    WHEN 'toko' THEN 2
    WHEN 'pelanggan' THEN 3
  END;

-- 5. Verify ENUM type is working
SELECT 
  column_name,
  data_type,
  udt_name
FROM information_schema.columns
WHERE table_name = 'profiles' 
  AND column_name = 'role';
