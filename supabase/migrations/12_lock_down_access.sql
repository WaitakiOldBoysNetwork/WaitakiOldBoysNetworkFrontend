-- =============================================================================
-- Migration 12: Lock Down Contact Details, Record Claiming and Photos
-- =============================================================================
-- Release this together with the matching app version: the app reads other
-- members through member_profiles and checks logins through account_status().
-- Safe to re-run. Run it again after re-running any older migration, because
-- 01, 04, 06, 08, 09 and 11 bring back the rules and signup code replaced here.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Contact details: own row only, everyone else through a masked view
-- -----------------------------------------------------------------------------
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS share_email_on_profile boolean;

-- A member's row must carry their id in BOTH columns. Matching only one let a member
-- point the other at someone else, whose next save then landed in both rows.
-- Repair older rows first: a row whose id is a login belongs to that login...
UPDATE public.profiles
SET user_id = id
WHERE user_id IS DISTINCT FROM id
  AND id IN (SELECT id FROM auth.users);

-- ...and imported records linked by older versions may still have their import id.
UPDATE public.profiles p
SET id = p.user_id
WHERE p.id IN (
  SELECT DISTINCT ON (user_id) id FROM public.profiles
  WHERE user_id IS NOT NULL
  ORDER BY user_id, (id = user_id) DESC, created_at
)
  AND p.id <> p.user_id;

-- Until now the app could only keep this choice in the login metadata.
-- Runs after the repair above, because it finds the login through user_id.
UPDATE public.profiles p
SET share_email_on_profile = (u.raw_user_meta_data->>'share_email_on_profile')::boolean
FROM auth.users u
WHERE u.id = p.user_id
  AND p.share_email_on_profile IS NULL
  AND u.raw_user_meta_data->>'share_email_on_profile' IN ('true', 'false');

DROP POLICY IF EXISTS "Profiles are readable by everyone" ON public.profiles;
DROP POLICY IF EXISTS "Users can read their own profile" ON public.profiles;
CREATE POLICY "Users can read their own profile"
  ON public.profiles FOR SELECT TO authenticated
  USING (auth.uid() = id AND auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert their own profile" ON public.profiles;
CREATE POLICY "Users can insert their own profile"
  ON public.profiles FOR INSERT TO authenticated
  WITH CHECK (auth.uid() = id AND auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update their own profile" ON public.profiles;
CREATE POLICY "Users can update their own profile"
  ON public.profiles FOR UPDATE TO authenticated
  USING (auth.uid() = id AND auth.uid() = user_id)
  WITH CHECK (auth.uid() = id AND auth.uid() = user_id);

-- Runs with its owner's rights on purpose: it is the only way to see other members.
DROP VIEW IF EXISTS public.member_profiles;
CREATE VIEW public.member_profiles AS
SELECT
  id, user_id, first_name, last_name, headline, grad_year, city, avatar_url,
  banner_url, house, industry, company, bio, open_to_helping, looking_for, age,
  created_at, updated_at, share_phone_on_profile, share_email_on_profile,
  "Name", "Year left School", "Region", "What are you up to", "House",
  "Industry", "Company / Organisation", "Short Bio", "Full Bio",
  "Profile Photo", "Banner Photo", "Open to helping", "Looking for",
  CASE WHEN user_id = auth.uid()
         OR COALESCE(share_email_on_profile, share_phone_on_profile)
       THEN email END AS email,
  CASE WHEN user_id = auth.uid() OR share_phone_on_profile
       THEN phone END AS phone
FROM public.profiles
-- Hides spare copies of a member's row: saves no longer reach them, so their
-- sharing choices go stale.
WHERE user_id IS NULL OR user_id = id;

-- Supabase grants new views to everyone by default, including writes.
REVOKE ALL ON public.member_profiles FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.member_profiles TO authenticated;

DROP POLICY IF EXISTS "Posts are readable by authenticated users" ON public.posts;
CREATE POLICY "Posts are readable by authenticated users"
  ON public.posts FOR SELECT TO authenticated USING (true);

DROP POLICY IF EXISTS "Likes are readable by everyone" ON public.post_likes;
DROP POLICY IF EXISTS "Likes are readable by authenticated users" ON public.post_likes;
CREATE POLICY "Likes are readable by authenticated users"
  ON public.post_likes FOR SELECT TO authenticated USING (true);

DROP POLICY IF EXISTS "Comments are readable by everyone" ON public.post_comments;
DROP POLICY IF EXISTS "Comments are readable by authenticated users" ON public.post_comments;
CREATE POLICY "Comments are readable by authenticated users"
  ON public.post_comments FOR SELECT TO authenticated USING (true);

-- Login screen lookup: answers two yes/no questions and nothing else.
-- Phone numbers match on digits, so 021..., +64 21... and (021) ... are equal.
-- A login without a profile is waiting for email confirmation. It counts as a
-- finished account, so the app offers login instead of a second signup.
CREATE OR REPLACE FUNCTION public.account_status(identifier text)
RETURNS jsonb
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $$
  SELECT jsonb_build_object(
    'has_account', count(*) > 0,
    'onboarded', COALESCE(bool_or(
      p.id IS NULL
      OR COALESCE(p.is_onboarded, false)
      OR (COALESCE(p.first_name, '') <> '' AND (
        COALESCE(p.house, '') <> ''
        OR (p.age IS NOT NULL AND COALESCE(p.phone, '') <> '')
      ))
    ), false)
  )
  FROM auth.users u
  LEFT JOIN public.profiles p ON p.user_id = u.id
  WHERE CASE WHEN identifier LIKE '%@%'
    THEN lower(u.email) = lower(trim(identifier))
    ELSE length(regexp_replace(identifier, '\D', '', 'g')) >= 7
      AND regexp_replace(regexp_replace(
          COALESCE(p.phone, u.raw_user_meta_data->>'phone'), '\D', '', 'g'), '^(64|0)', '')
        = regexp_replace(regexp_replace(identifier, '\D', '', 'g'), '^(64|0)', '')
  END;
$$;

REVOKE ALL ON FUNCTION public.account_status(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.account_status(text) TO anon, authenticated;

-- -----------------------------------------------------------------------------
-- 2. Record claiming: only by an email address that has been confirmed
-- -----------------------------------------------------------------------------
-- The profile is now created when the account is confirmed, not at signup.
-- "Confirm email" must be ON in Supabase (Authentication > Sign In / Providers);
-- when it is off, Supabase marks every address as confirmed without checking.
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  m jsonb := COALESCE(NEW.raw_user_meta_data, '{}'::jsonb);
  v_first_name text := COALESCE(m->>'first_name', '');
  v_last_name text := COALESCE(m->>'last_name', '');
  v_phone text := NULLIF(TRIM(m->>'phone'), '');
  v_avatar text := public.generate_initials_avatar_url(v_first_name, v_last_name);
BEGIN
  IF NEW.email_confirmed_at IS NULL AND NEW.phone_confirmed_at IS NULL THEN
    RETURN NEW;
  END IF;

  IF EXISTS (SELECT 1 FROM profiles WHERE id = NEW.id OR user_id = NEW.id) THEN
    RETURN NEW;
  END IF;

  -- 1. Link the oldest unclaimed imported record with this confirmed email
  IF NEW.email_confirmed_at IS NOT NULL THEN
    UPDATE profiles p
    SET id                     = NEW.id,
        user_id                = NEW.id,
        first_name             = COALESCE(NULLIF(v_first_name, ''), p.first_name, ''),
        last_name              = COALESCE(NULLIF(v_last_name, ''), p.last_name, ''),
        grad_year              = COALESCE((m->>'grad_year')::int, p.grad_year),
        age                    = COALESCE((m->>'age')::int, p.age),
        house                  = COALESCE(NULLIF(m->>'house', ''), p.house),
        city                   = COALESCE(NULLIF(m->>'city', ''), p.city),
        headline               = COALESCE(NULLIF(m->>'headline', ''), p.headline),
        industry               = COALESCE(NULLIF(m->>'industry', ''), p.industry),
        company                = COALESCE(NULLIF(m->>'company', ''), p.company),
        phone                  = COALESCE(v_phone, p.phone),
        share_phone_on_profile = COALESCE((m->>'share_phone_on_profile')::boolean, false),
        is_onboarded           = COALESCE((m->>'is_onboarded')::boolean, false),
        avatar_url             = COALESCE(NULLIF(p.avatar_url, ''), v_avatar),
        email                  = NEW.email
    WHERE p.id = (
      SELECT p2.id FROM profiles p2
      WHERE p2.user_id IS NULL
        AND LOWER(NEW.email) IN (LOWER(p2.email), LOWER(p2."Email"))
      ORDER BY p2.created_at
      LIMIT 1
    );
    IF FOUND THEN
      RETURN NEW;
    END IF;
  END IF;

  -- 2. Otherwise create a new profile (the sync trigger fills the legacy columns)
  INSERT INTO profiles (
    id, user_id, first_name, last_name, grad_year, age, house, city, headline,
    industry, company, phone, share_phone_on_profile, is_onboarded, avatar_url, email
  ) VALUES (
    NEW.id, NEW.id, v_first_name, v_last_name, (m->>'grad_year')::int,
    (m->>'age')::int, m->>'house', m->>'city', m->>'headline', m->>'industry',
    m->>'company', v_phone,
    COALESCE((m->>'share_phone_on_profile')::boolean, false),
    COALESCE((m->>'is_onboarded')::boolean, false),
    v_avatar, NEW.email
  );
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT OR UPDATE OF email_confirmed_at, phone_confirmed_at ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- -----------------------------------------------------------------------------
-- 3. Photos: only members can list them, and only change or delete their own
-- -----------------------------------------------------------------------------
-- Photos still load by direct link, because the bucket itself is public.
DROP POLICY IF EXISTS "Public can view media bucket" ON storage.objects;
DROP POLICY IF EXISTS "Authenticated users can list media" ON storage.objects;
CREATE POLICY "Authenticated users can list media"
  ON storage.objects FOR SELECT TO authenticated
  USING (bucket_id = 'media');

DROP POLICY IF EXISTS "Authenticated users can update media" ON storage.objects;
CREATE POLICY "Authenticated users can update media"
  ON storage.objects FOR UPDATE TO authenticated
  USING (bucket_id = 'media' AND owner_id = auth.uid()::text)
  WITH CHECK (bucket_id = 'media' AND owner_id = auth.uid()::text);

DROP POLICY IF EXISTS "Authenticated users can delete media" ON storage.objects;
CREATE POLICY "Authenticated users can delete media"
  ON storage.objects FOR DELETE TO authenticated
  USING (bucket_id = 'media' AND owner_id = auth.uid()::text);
