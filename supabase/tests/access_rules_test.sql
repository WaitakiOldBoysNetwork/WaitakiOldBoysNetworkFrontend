-- Checks who can read, claim and delete what. Run the whole file after the
-- migrations, on a test project. It stops with an error if a rule is broken,
-- and rolls back everything it creates.
BEGIN;

-- Lets the delete check below reach the policy (Supabase blocks SQL deletes here).
SELECT set_config('storage.allow_delete_query', 'true', true);

INSERT INTO public.profiles (id, first_name, email, phone, company) VALUES
  ('00000000-0000-4000-8000-0000000000f1', 'Imported', 'victim@example.test', '021 555 0001', 'Wool Co'),
  ('00000000-0000-4000-8000-0000000000f2', 'Imported', 'other@example.test', '021 555 0002', 'Farm Co');

-- A: signs up with the imported email, not confirmed yet, hides everything.
INSERT INTO auth.users (id, email, raw_user_meta_data) VALUES
  ('00000000-0000-4000-8000-00000000000a', 'victim@example.test',
   '{"first_name":"Ann","phone":"021 555 0003","is_onboarded":true}');

DO $$ BEGIN
  ASSERT (SELECT user_id IS NULL FROM public.profiles WHERE email = 'victim@example.test'),
    'an unconfirmed email must not claim an imported record';
  ASSERT public.account_status('victim@example.test') = '{"has_account":true,"onboarded":true}'
     AND public.account_status('0215550003') = '{"has_account":true,"onboarded":true}',
    'a signup waiting for confirmation must lead to login, not to a second signup';
END $$;

UPDATE auth.users SET email_confirmed_at = now()
WHERE id = '00000000-0000-4000-8000-00000000000a';

DO $$ BEGIN
  ASSERT (SELECT user_id = '00000000-0000-4000-8000-00000000000a' AND company = 'Wool Co'
          FROM public.profiles WHERE email = 'victim@example.test'),
    'a confirmed email claims the imported record and keeps its details';
END $$;

-- B: confirmed, but types the phone number of the second imported record.
INSERT INTO auth.users (id, email, email_confirmed_at, raw_user_meta_data) VALUES
  ('00000000-0000-4000-8000-00000000000b', 'b@example.test', now(),
   '{"first_name":"Bob","phone":"021 555 0002","share_phone_on_profile":true}');
UPDATE public.profiles SET share_email_on_profile = false
WHERE user_id = '00000000-0000-4000-8000-00000000000b';

DO $$ BEGIN
  ASSERT (SELECT user_id IS NULL FROM public.profiles WHERE email = 'other@example.test'),
    'a phone number must not claim an imported record';
END $$;

-- A spare copy of A's row from an older version, still sharing everything.
INSERT INTO public.profiles (user_id, first_name, email, phone, share_phone_on_profile) VALUES
  ('00000000-0000-4000-8000-00000000000a', 'Copy', 'victim@example.test', '021 555 0003', true);

INSERT INTO storage.objects (bucket_id, name, owner_id) VALUES
  ('media', 'avatars/access-test-a.jpg', '00000000-0000-4000-8000-00000000000a'),
  ('media', 'avatars/access-test-b.jpg', '00000000-0000-4000-8000-00000000000b');
INSERT INTO public.posts (author_id, content)
VALUES ('00000000-0000-4000-8000-00000000000a', 'access test');

-- Not signed in -----------------------------------------------------------------
SET LOCAL ROLE anon;
DO $$ BEGIN
  ASSERT NOT EXISTS (SELECT 1 FROM public.profiles), 'visitors must not read profiles';
  ASSERT NOT EXISTS (SELECT 1 FROM public.posts), 'visitors must not read posts';
  ASSERT NOT EXISTS (SELECT 1 FROM storage.objects), 'visitors must not list photos';
  BEGIN
    PERFORM 1 FROM public.member_profiles;
    RAISE EXCEPTION 'visitors must not read member_profiles';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  ASSERT public.account_status('VICTIM@example.test') = '{"has_account":true,"onboarded":true}',
    'login lookup finds an account by email';
  ASSERT (public.account_status('+64 21 555 0003')->>'has_account')::boolean,
    'login lookup finds an account by phone in another format';
  ASSERT NOT (public.account_status('other@example.test')->>'has_account')::boolean,
    'an imported record is not an account';
  ASSERT NOT (public.account_status('%@%.%')->>'has_account')::boolean,
    'wildcards must not match';
END $$;
RESET ROLE;

-- Signed in as B ----------------------------------------------------------------
SELECT set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-8000-00000000000b","role":"authenticated"}', true);
SET LOCAL ROLE authenticated;
DO $$ DECLARE n int; BEGIN
  ASSERT (SELECT count(*) FROM public.profiles) = 1, 'members read only their own profiles row';
  ASSERT NOT EXISTS (SELECT 1 FROM public.member_profiles WHERE first_name = 'Copy'),
    'spare copies of a profile must stay hidden';
  ASSERT (SELECT email IS NULL AND phone IS NULL AND company = 'Wool Co'
          FROM public.member_profiles WHERE user_id = '00000000-0000-4000-8000-00000000000a'),
    'other members are visible without unshared contact details';
  ASSERT (SELECT email IS NOT NULL AND phone IS NOT NULL
          FROM public.member_profiles WHERE user_id = '00000000-0000-4000-8000-00000000000b'),
    'members see their own contact details';
  BEGIN
    UPDATE public.member_profiles SET first_name = 'Hacked';
    RAISE EXCEPTION 'the view must be read-only';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  -- Each of these would mix B's row up with A's, or plant a fake imported record.
  BEGIN
    UPDATE public.profiles SET user_id = '00000000-0000-4000-8000-00000000000a';
    RAISE EXCEPTION 'members must not point their row at someone else (user_id)';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    UPDATE public.profiles SET id = '00000000-0000-4000-8000-0000000000ff';
    RAISE EXCEPTION 'members must not point their row at someone else (id)';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    UPDATE public.profiles SET user_id = NULL, email = 'other@example.test';
    RAISE EXCEPTION 'members must not plant an unclaimed record';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    INSERT INTO public.profiles (id, user_id) VALUES
      (gen_random_uuid(), '00000000-0000-4000-8000-00000000000b');
    RAISE EXCEPTION 'members must not add a second profile';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  UPDATE public.profiles SET first_name = 'Bobby', user_id = '00000000-0000-4000-8000-00000000000b';
  GET DIAGNOSTICS n = ROW_COUNT;
  ASSERT n = 1, 'members can still save their own profile';

  UPDATE storage.objects SET name = name WHERE name = 'avatars/access-test-a.jpg';
  GET DIAGNOSTICS n = ROW_COUNT;
  ASSERT n = 0, 'members must not change photos of others';
  DELETE FROM storage.objects WHERE name LIKE 'avatars/access-test-%';
  GET DIAGNOSTICS n = ROW_COUNT;
  ASSERT n = 1, 'members delete their own photos and no others';
END $$;
RESET ROLE;

-- Signed in as A: B shares the phone number but not the email -------------------
SELECT set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-8000-00000000000a","role":"authenticated"}', true);
SET LOCAL ROLE authenticated;
DO $$ BEGIN
  ASSERT (SELECT email IS NULL AND phone = '021 555 0002'
          FROM public.member_profiles WHERE user_id = '00000000-0000-4000-8000-00000000000b'),
    'the email and phone choices are separate';
END $$;
RESET ROLE;

ROLLBACK;
