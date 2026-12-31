
-- Table for subscription plans (admin-managed)
CREATE TABLE public.subscription_plans (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  slug text NOT NULL UNIQUE,
  tagline text,
  color text NOT NULL DEFAULT '#22c55e',
  icon_emoji text DEFAULT '🟢',
  price_monthly numeric NOT NULL DEFAULT 0,
  price_yearly numeric NOT NULL DEFAULT 0,
  vat_pct numeric NOT NULL DEFAULT 22,
  features jsonb NOT NULL DEFAULT '[]'::jsonb,
  highlights jsonb NOT NULL DEFAULT '[]'::jsonb,
  sort_order integer NOT NULL DEFAULT 0,
  is_popular boolean NOT NULL DEFAULT false,
  is_active boolean NOT NULL DEFAULT true,
  max_products integer,
  max_team_members integer,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.subscription_plans ENABLE ROW LEVEL SECURITY;

-- Everyone can read active plans (public pricing page)
CREATE POLICY "Anyone can view active plans" ON public.subscription_plans
  FOR SELECT TO authenticated USING (is_active = true);

-- Admins can do everything
CREATE POLICY "Admins can manage all plans" ON public.subscription_plans
  FOR ALL TO authenticated
  USING (is_admin_or_manager(auth.uid()))
  WITH CHECK (is_admin_or_manager(auth.uid()));

-- Seed the 4 plans
INSERT INTO public.subscription_plans (name, slug, tagline, color, icon_emoji, price_monthly, price_yearly, sort_order, is_popular, max_products, max_team_members, features, highlights) VALUES
('Essential', 'essential', 'Per il venditore singolo che parte', '#22c55e', '🟢', 19, 190, 1, false, 50, 1,
 '[
   {"text":"CRM Clienti e Fornitori","included":true},
   {"text":"Catalogo prodotti (fino a 50)","included":true},
   {"text":"Agenda appuntamenti","included":true},
   {"text":"Gestione ordini base","included":true},
   {"text":"Calcolo provvigioni automatico","included":true},
   {"text":"Dashboard personale","included":true},
   {"text":"Supporto email (48h)","included":true},
   {"text":"Traduzione lingue","included":false,"detail":"solo italiano"},
   {"text":"AI Coach","included":false},
   {"text":"AI Responder","included":false}
 ]'::jsonb,
 '["CRM + Catalogo + Ordini","Dashboard personale","Provvigioni automatiche"]'::jsonb),

('Pro', 'pro', 'Per il venditore professionista che vuole l''AI', '#3b82f6', '🔵', 49, 490, 2, true, null, 1,
 '[
   {"text":"Tutto del piano Essential","included":true},
   {"text":"Traduzione in 10 lingue (testo e chat)","included":true},
   {"text":"AI Coach base (suggerimenti obiezioni)","included":true},
   {"text":"AI Responder base (risposte automatiche)","included":true},
   {"text":"Catalogo prodotti illimitato","included":true},
   {"text":"Report avanzati","included":true},
   {"text":"Supporto priority (24h)","included":true},
   {"text":"Traduzione vocale","included":false},
   {"text":"Sleep mode","included":false},
   {"text":"Personalizzazione AI","included":false}
 ]'::jsonb,
 '["AI Coach + AI Responder","10 lingue","Report avanzati"]'::jsonb),

('Business', 'business', 'Per team di vendita e reti strutturate', '#a855f7', '🟣', 149, 1490, 3, false, null, 10,
 '[
   {"text":"Tutto del piano Pro","included":true},
   {"text":"Traduzione tutte le lingue (testo + vocale)","included":true},
   {"text":"AI Coach avanzato (coaching personalizzato)","included":true},
   {"text":"AI Responder pro (risposte contestuali)","included":true},
   {"text":"Sleep mode (AI lavora H24)","included":true},
   {"text":"Gestione team (fino a 10 utenti)","included":true},
   {"text":"Dashboard manager con KPI","included":true},
   {"text":"Report export (PDF/Excel)","included":true},
   {"text":"Supporto priority (12h)","included":true},
   {"text":"White-label","included":false}
 ]'::jsonb,
 '["Sleep mode H24","Team fino a 10","Traduzione vocale"]'::jsonb),

('Enterprise', 'enterprise', 'Per grandi aziende e franchising', '#f97316', '🟠', 499, 4990, 4, false, null, null,
 '[
   {"text":"Tutto del piano Business","included":true},
   {"text":"Traduzione simultanea real-time","included":true},
   {"text":"AI Coach executive (analisi predittiva)","included":true},
   {"text":"AI Responder enterprise (multi-canale)","included":true},
   {"text":"White-label (brand personalizzato)","included":true},
   {"text":"Utenti illimitati","included":true},
   {"text":"API per integrazioni custom","included":true},
   {"text":"Account manager dedicato","included":true},
   {"text":"Formazione inclusa","included":true},
   {"text":"Supporto 24/7","included":true}
 ]'::jsonb,
 '["White-label","Utenti illimitati","Supporto 24/7"]'::jsonb);
