-- Sync existing auth users to profiles table
-- This will create profiles for any users that exist in auth.users but not in profiles

INSERT INTO profiles (id, email, full_name, role)
SELECT 
  u.id,
  COALESCE(u.email, 'no-email@example.com'),
  COALESCE(
    u.raw_user_meta_data->>'full_name',
    u.raw_user_meta_data->>'name',
    split_part(COALESCE(u.email, 'user'), '@', 1),
    'User'
  ),
  'pelanggan'
FROM auth.users u
WHERE NOT EXISTS (
  SELECT 1 FROM profiles p WHERE p.id = u.id
)
ON CONFLICT (id) DO NOTHING;
