CREATE FUNCTION public.log_team() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
  -- dấu ; trong thân hàm; không phải chỗ cắt câu
  INSERT INTO public.audit_log (team_id, action) VALUES (NEW.id, 'team; created');
  RETURN NEW;
END $$;
CREATE TRIGGER teams_log AFTER INSERT ON public.teams FOR EACH ROW EXECUTE FUNCTION public.log_team();

CREATE FUNCTION public.welcome_contact() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
  PERFORM net.http_post(
    url := 'https://abcdefghijklmnopqrst.supabase.co/functions/v1/welcome',
    headers := '{"Authorization": "Bearer eyJhbGciOiJIUzI1NiJ9.eyJyb2xlIjoiZGVtbyJ9.ZmFrZXNpZ25hdHVyZQ"}'::jsonb,
    body := jsonb_build_object('email', NEW.email));
  RETURN NEW;
END $$;
CREATE TRIGGER contacts_welcome AFTER INSERT ON public.contacts FOR EACH ROW EXECUTE FUNCTION public.welcome_contact();

CREATE FUNCTION public.announce_status() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  PERFORM pg_notify('message_status', NEW.id::text);
  RETURN NEW;
END $$;
CREATE TRIGGER messages_status_notify AFTER UPDATE OF status ON public.messages
  FOR EACH ROW EXECUTE FUNCTION public.announce_status();

CREATE FUNCTION public.plan_reminder() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
  PERFORM cron.schedule('remind_' || NEW.id, '0 8 * * *', 'SELECT 1');
  RETURN NEW;
END $$;
CREATE TRIGGER bookings_reminder AFTER INSERT OR UPDATE OF starts_at ON public.bookings
  FOR EACH ROW EXECUTE FUNCTION public.plan_reminder();
