-- Public booking foundation. Existing records are preserved; default hours are inserted only when absent.
CREATE TABLE IF NOT EXISTS public.business_hours (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  weekday smallint NOT NULL CHECK (weekday BETWEEN 1 AND 7), opens_at time NOT NULL DEFAULT '09:00',
  closes_at time NOT NULL DEFAULT '18:00', is_open boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT business_hours_user_weekday_key UNIQUE(user_id, weekday),
  CONSTRAINT business_hours_valid_range CHECK (closes_at > opens_at)
);
ALTER TABLE public.business_hours ENABLE ROW LEVEL SECURITY;
CREATE POLICY business_hours_select_own ON public.business_hours FOR SELECT TO authenticated USING ((select auth.uid())=user_id);
CREATE POLICY business_hours_insert_own ON public.business_hours FOR INSERT TO authenticated WITH CHECK ((select auth.uid())=user_id);
CREATE POLICY business_hours_update_own ON public.business_hours FOR UPDATE TO authenticated USING ((select auth.uid())=user_id) WITH CHECK ((select auth.uid())=user_id);
CREATE POLICY business_hours_delete_own ON public.business_hours FOR DELETE TO authenticated USING ((select auth.uid())=user_id);
GRANT SELECT,INSERT,UPDATE,DELETE ON public.business_hours TO authenticated;
ALTER TABLE public.appointments DROP CONSTRAINT IF EXISTS appointments_status_check;
ALTER TABLE public.appointments ADD CONSTRAINT appointments_status_check CHECK (status=ANY(ARRAY['pending','scheduled','confirmed','completed','cancelled','no_show']));
ALTER TABLE public.appointments ADD COLUMN IF NOT EXISTS customer_phone text;
CREATE INDEX IF NOT EXISTS appointments_user_start_active_idx ON public.appointments(user_id,starts_at) WHERE status NOT IN ('cancelled','no_show');
INSERT INTO public.business_hours(user_id,weekday,opens_at,closes_at,is_open)
SELECT u.id,d.weekday,'09:00'::time,'18:00'::time,d.weekday BETWEEN 1 AND 6 FROM auth.users u CROSS JOIN generate_series(1,7) d(weekday)
ON CONFLICT(user_id,weekday) DO NOTHING;
CREATE OR REPLACE FUNCTION public.public_booking_profile(p_slug text) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
SELECT jsonb_build_object('slug',bp.slug,'headline',bp.headline,'bio',bp.bio,'address',bp.address,'theme',bp.theme,'business_name',COALESCE(pr.business_name,bp.headline),
'services',COALESCE((SELECT jsonb_agg(jsonb_build_object('id',s.id,'name',s.name,'description',s.description,'price',s.price,'duration_minutes',s.duration_minutes) ORDER BY s.name) FROM public.services s WHERE s.user_id=bp.user_id AND s.active),'[]'::jsonb),
'hours',COALESCE((SELECT jsonb_agg(jsonb_build_object('weekday',h.weekday,'opens_at',h.opens_at,'closes_at',h.closes_at,'is_open',h.is_open) ORDER BY h.weekday) FROM public.business_hours h WHERE h.user_id=bp.user_id),'[]'::jsonb))
FROM public.business_pages bp LEFT JOIN public.profiles pr ON pr.id=bp.user_id WHERE bp.slug=p_slug AND bp.published=true LIMIT 1; $$;
CREATE OR REPLACE FUNCTION public.public_booking_slots(p_slug text,p_service_id uuid,p_date date)
RETURNS TABLE(slot_start timestamptz) LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE v_user uuid; v_duration integer; v_open time; v_close time; v_start timestamptz; v_end timestamptz;
BEGIN
SELECT bp.user_id INTO v_user FROM public.business_pages bp WHERE bp.slug=p_slug AND bp.published=true;
IF v_user IS NULL OR p_date<(now() AT TIME ZONE 'America/Sao_Paulo')::date OR p_date>(now() AT TIME ZONE 'America/Sao_Paulo')::date+60 THEN RETURN; END IF;
SELECT s.duration_minutes INTO v_duration FROM public.services s WHERE s.id=p_service_id AND s.user_id=v_user AND s.active;
IF v_duration IS NULL THEN RETURN; END IF;
SELECT h.opens_at,h.closes_at INTO v_open,v_close FROM public.business_hours h WHERE h.user_id=v_user AND h.weekday=extract(isodow from p_date)::int AND h.is_open;
IF v_open IS NULL THEN RETURN; END IF;
FOR v_start IN SELECT (p_date+v_open+(n*interval '30 minutes')) AT TIME ZONE 'America/Sao_Paulo' FROM generate_series(0,greatest(0,floor(extract(epoch from(v_close-v_open))/1800)::int-1)) n LOOP
v_end:=v_start+make_interval(mins=>v_duration);
IF v_start>now() AND (v_end AT TIME ZONE 'America/Sao_Paulo')::time<=v_close AND NOT EXISTS(SELECT 1 FROM public.appointments a WHERE a.user_id=v_user AND a.status NOT IN('cancelled','no_show') AND a.starts_at<v_end AND COALESCE(a.ends_at,a.starts_at)>v_start) THEN slot_start:=v_start; RETURN NEXT; END IF;
END LOOP; END; $$;
CREATE OR REPLACE FUNCTION public.public_request_appointment(p_slug text,p_service_id uuid,p_date date,p_time time,p_client_name text,p_customer_phone text)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_user uuid; v_service public.services%ROWTYPE; v_open time; v_close time; v_start timestamptz; v_end timestamptz; v_id uuid; v_phone text;
BEGIN
SELECT bp.user_id INTO v_user FROM public.business_pages bp WHERE bp.slug=p_slug AND bp.published;
IF v_user IS NULL THEN RAISE EXCEPTION 'Página não encontrada ou indisponível'; END IF;
IF length(trim(COALESCE(p_client_name,''))) NOT BETWEEN 2 AND 100 THEN RAISE EXCEPTION 'Informe seu nome completo'; END IF;
v_phone:=regexp_replace(COALESCE(p_customer_phone,''),'[^0-9]','','g');
IF length(v_phone) NOT BETWEEN 10 AND 13 THEN RAISE EXCEPTION 'Informe um WhatsApp válido com DDD'; END IF;
IF p_date<(now() AT TIME ZONE 'America/Sao_Paulo')::date OR p_date>(now() AT TIME ZONE 'America/Sao_Paulo')::date+60 THEN RAISE EXCEPTION 'Escolha uma data nos próximos 60 dias'; END IF;
SELECT * INTO v_service FROM public.services s WHERE s.id=p_service_id AND s.user_id=v_user AND s.active;
IF v_service.id IS NULL THEN RAISE EXCEPTION 'Serviço indisponível'; END IF;
SELECT h.opens_at,h.closes_at INTO v_open,v_close FROM public.business_hours h WHERE h.user_id=v_user AND h.weekday=extract(isodow from p_date)::int AND h.is_open;
IF v_open IS NULL OR p_time<v_open OR p_time>=v_close THEN RAISE EXCEPTION 'Horário fora do expediente'; END IF;
v_start:=(p_date+p_time) AT TIME ZONE 'America/Sao_Paulo'; v_end:=v_start+make_interval(mins=>v_service.duration_minutes);
IF v_start<=now() OR (v_end AT TIME ZONE 'America/Sao_Paulo')::time>v_close THEN RAISE EXCEPTION 'Horário indisponível'; END IF;
PERFORM pg_advisory_xact_lock(hashtextextended(v_user::text,0));
IF EXISTS(SELECT 1 FROM public.appointments a WHERE a.user_id=v_user AND a.status NOT IN('cancelled','no_show') AND a.starts_at<v_end AND COALESCE(a.ends_at,a.starts_at)>v_start) THEN RAISE EXCEPTION 'Este horário acabou de ser reservado. Escolha outro.'; END IF;
IF (SELECT count(*) FROM public.appointments a WHERE a.user_id=v_user AND a.created_at>now()-interval '24 hours' AND a.customer_phone=v_phone)>=5 THEN RAISE EXCEPTION 'Limite de solicitações atingido. Tente novamente mais tarde'; END IF;
INSERT INTO public.appointments(user_id,client_name,service_id,service_name,starts_at,ends_at,price,status,customer_phone) VALUES(v_user,trim(p_client_name),v_service.id,v_service.name,v_start,v_end,v_service.price,'pending',v_phone) RETURNING id INTO v_id;
RETURN v_id; END; $$;
REVOKE ALL ON FUNCTION public.public_booking_profile(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.public_booking_slots(text,uuid,date) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.public_request_appointment(text,uuid,date,time,text,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.public_booking_profile(text) TO anon,authenticated;
GRANT EXECUTE ON FUNCTION public.public_booking_slots(text,uuid,date) TO anon,authenticated;
GRANT EXECUTE ON FUNCTION public.public_request_appointment(text,uuid,date,time,text,text) TO anon,authenticated;
