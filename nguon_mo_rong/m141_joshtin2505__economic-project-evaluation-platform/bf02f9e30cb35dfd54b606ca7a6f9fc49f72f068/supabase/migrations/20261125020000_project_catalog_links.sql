-- ============================================================
-- Migration: Project <-> Catalog Links (Operations to Investment Bridge)
-- Phase 2: Stores the operational assumptions that feed a project's cash flows
-- ============================================================

CREATE TABLE IF NOT EXISTS "public"."project_catalog_links" (
    "id" UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    "project_id" UUID NOT NULL REFERENCES "public"."projects"("id") ON DELETE CASCADE,
    "catalog_item_id" UUID REFERENCES "public"."catalog_items"("id") ON DELETE SET NULL,
    "item_name" TEXT NOT NULL,
    "link_mode" TEXT DEFAULT 'catalog_projection' NOT NULL
        CHECK ("link_mode" IN ('catalog_projection', 'incremental_improvement')),
    "net_sale_price" NUMERIC DEFAULT 0 NOT NULL CHECK ("net_sale_price" >= 0),
    "current_unit_variable_cost" NUMERIC DEFAULT 0 NOT NULL CHECK ("current_unit_variable_cost" >= 0),
    "improved_unit_variable_cost" NUMERIC DEFAULT 0 NOT NULL CHECK ("improved_unit_variable_cost" >= 0),
    "base_monthly_units" NUMERIC DEFAULT 0 NOT NULL CHECK ("base_monthly_units" >= 0),
    "additional_monthly_units" NUMERIC DEFAULT 0 NOT NULL CHECK ("additional_monthly_units" >= 0),
    "growth_percent_per_period" NUMERIC DEFAULT 0 NOT NULL,
    "metadata" JSONB DEFAULT '{}'::jsonb NOT NULL,
    "created_at" TIMESTAMPTZ DEFAULT now() NOT NULL
);

ALTER TABLE "public"."project_catalog_links" OWNER TO "postgres";

CREATE INDEX IF NOT EXISTS "idx_project_catalog_links_project_id"
    ON "public"."project_catalog_links"("project_id");
CREATE INDEX IF NOT EXISTS "idx_project_catalog_links_catalog_item_id"
    ON "public"."project_catalog_links"("catalog_item_id");

ALTER TABLE "public"."project_catalog_links" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Tenant viewers can read project catalog links"
    ON "public"."project_catalog_links" FOR SELECT
    USING (public.user_can_access_project("project_id", 'viewer'));

CREATE POLICY "Tenant editors can manage project catalog links"
    ON "public"."project_catalog_links" FOR ALL
    USING (public.user_can_access_project("project_id", 'editor'))
    WITH CHECK (public.user_can_access_project("project_id", 'editor'));

GRANT ALL ON TABLE "public"."project_catalog_links" TO "anon", "authenticated", "service_role";
