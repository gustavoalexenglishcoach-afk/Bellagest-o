CREATE OR REPLACE FUNCTION public.public_request_appointment(p_slug text,p_service_id uuid,p_date date,p_time time,p_client_name text,p_customer_phone text)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE
  v_user uuid; v_service public.services%ROWTYPE; v_open time; v_close time;
  v_start timestamptz; v_end timestamptz; v_id uuid; v_phone text; v_client_id uuid;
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
  v_start:=(p_date+p_time) AT TIME ZONE 'America/Sao_Paulo';
  v_end:=v_start+make_interval(mins=>v_service.duration_minutes);
  IF v_start<=now() OR (v_end AT TIME ZONE 'America/Sao_Paulo')::time>v_close THEN RAISE EXCEPTION 'Horário indisponível'; END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended(v_user::text,0));
  IF EXISTS(SELECT 1 FROM public.appointments a WHERE a.user_id=v_user AND a.status NOT IN('cancelled','no_show') AND a.starts_at<v_end AND COALESCE(a.ends_at,a.starts_at)>v_start) THEN RAISE EXCEPTION 'Este horário acabou de ser reservado. Escolha outro.'; END IF;
  IF (SELECT count(*) FROM public.appointments a WHERE a.user_id=v_user AND a.created_at>now()-interval '24 hours' AND a.customer_phone=v_phone)>=5 THEN RAISE EXCEPTION 'Limite de solicitações atingido. Tente novamente mais tarde'; END IF;
  SELECT c.id INTO v_client_id FROM public.clients c WHERE c.user_id=v_user AND regexp_replace(COALESCE(c.phone,''),'[^0-9]','','g')=v_phone LIMIT 1;
  IF v_client_id IS NULL THEN INSERT INTO public.clients(user_id,name,phone) VALUES(v_user,trim(p_client_name),v_phone) RETURNING id INTO v_client_id; END IF;
  INSERT INTO public.appointments(user_id,client_id,client_name,service_id,service_name,starts_at,ends_at,price,status,customer_phone)
  VALUES(v_user,v_client_id,trim(p_client_name),v_service.id,v_service.name,v_start,v_end,v_service.price,'pending',v_phone) RETURNING id INTO v_id;
  INSERT INTO public.notifications(user_id,title,body,notification_type,data)
  VALUES(v_user,'Novo agendamento!','' || trim(p_client_name) || ' solicitou ' || v_service.name || ' para ' || to_char(v_start AT TIME ZONE 'America/Sao_Paulo','DD/MM/YYYY HH24:MI') || '.', 'booking_request', jsonb_build_object('appointment_id',v_id,'client_id',v_client_id));
  RETURN v_id;
END;
$$;
REVOKE ALL ON FUNCTION public.public_request_appointment(text,uuid,date,time,text,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.public_request_appointment(text,uuid,date,time,text,text) TO anon,authenticated;