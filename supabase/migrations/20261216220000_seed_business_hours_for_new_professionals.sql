CREATE OR REPLACE FUNCTION private.seed_default_business_hours() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$ BEGIN INSERT INTO public.business_hours(user_id,weekday,opens_at,closes_at,is_open) SELECT NEW.id,d.weekday,'09:00'::time,'18:00'::time,d.weekday BETWEEN 1 AND 6 FROM generate_series(1,7) d(weekday) ON CONFLICT(user_id,weekday) DO NOTHING; RETURN NEW; END; $$;
REVOKE ALL ON FUNCTION private.seed_default_business_hours() FROM PUBLIC;
DROP TRIGGER IF EXISTS on_auth_user_seed_business_hours ON auth.users;
CREATE TRIGGER on_auth_user_seed_business_hours AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION private.seed_default_business_hours();
