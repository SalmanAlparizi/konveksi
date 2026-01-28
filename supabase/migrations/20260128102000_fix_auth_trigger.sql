-- Fix the handle_new_user trigger to handle edge cases better
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
  user_email text;
  user_name text;
BEGIN
  -- Get email, handle null case
  user_email := COALESCE(NEW.email, 'no-email@example.com');
  
  -- Get full name from metadata, fallback to email or default
  user_name := COALESCE(
    NEW.raw_user_meta_data->>'full_name',
    NEW.raw_user_meta_data->>'name',
    split_part(user_email, '@', 1),
    'User'
  );
  
  -- Insert profile with pelanggan role by default
  INSERT INTO profiles (id, email, full_name, role)
  VALUES (
    NEW.id,
    user_email,
    user_name,
    'pelanggan'
  );
  
  RETURN NEW;
EXCEPTION
  WHEN OTHERS THEN
    -- Log error but don't fail user creation
    RAISE WARNING 'Error creating profile for user %: %', NEW.id, SQLERRM;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
