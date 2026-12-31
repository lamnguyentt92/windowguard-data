-- ============================================================
-- Migration: Operations Costing, BOM Recipes, Fixed Overhead & Snapshots
-- Phase 1: Absorbs and expands rentability-calculator into EconoLab
-- ============================================================

-- 1. Extend tenants with default hourly labor rate
ALTER TABLE "public"."tenants"
    ADD COLUMN IF NOT EXISTS "default_hourly_labor_rate" NUMERIC DEFAULT 0 NOT NULL;

-- 2. Raw Materials / Inputs Catalog (for BOM recipes)
CREATE TABLE IF NOT EXISTS "public"."materials" (
    "id" UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    "tenant_id" UUID NOT NULL REFERENCES "public"."tenants"("id") ON DELETE CASCADE,
    "name" TEXT NOT NULL,
    "unit" TEXT DEFAULT 'und' NOT NULL,
    "unit_cost" NUMERIC DEFAULT 0 NOT NULL CHECK ("unit_cost" >= 0),
    "supplier" TEXT DEFAULT '',
    "account_code" TEXT DEFAULT '',
    "is_active" BOOLEAN DEFAULT true NOT NULL,
    "created_at" TIMESTAMPTZ DEFAULT now() NOT NULL,
    "updated_at" TIMESTAMPTZ DEFAULT now() NOT NULL
);

ALTER TABLE "public"."materials" OWNER TO "postgres";
CREATE INDEX IF NOT EXISTS "idx_materials_tenant_id" ON "public"."materials"("tenant_id");

CREATE OR REPLACE TRIGGER "materials_set_updated_at"
    BEFORE UPDATE ON "public"."materials"
    FOR EACH ROW EXECUTE FUNCTION "public"."set_updated_at"();

-- 3. Catalog Items (Manufactured Products, Resale Goods, Services)
CREATE TABLE IF NOT EXISTS "public"."catalog_items" (
    "id" UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    "tenant_id" UUID NOT NULL REFERENCES "public"."tenants"("id") ON DELETE CASCADE,
    "name" TEXT NOT NULL,
    "sku" TEXT DEFAULT '',
    "item_type" TEXT DEFAULT 'manufactured' NOT NULL
        CHECK ("item_type" IN ('manufactured', 'resale', 'service')),
    "costing_mode" TEXT DEFAULT 'quick' NOT NULL
        CHECK ("costing_mode" IN ('quick', 'bom')),
    "direct_input_cost" NUMERIC DEFAULT 0 NOT NULL CHECK ("direct_input_cost" >= 0),
    "waste_percent" NUMERIC DEFAULT 0 NOT NULL CHECK ("waste_percent" >= 0),
    "units_per_hour" NUMERIC,
    "hours_per_unit" NUMERIC,
    "custom_hourly_labor_rate" NUMERIC,
    "packaging_shipping_per_unit" NUMERIC DEFAULT 0 NOT NULL CHECK ("packaging_shipping_per_unit" >= 0),
    "sales_commission_percent" NUMERIC DEFAULT 0 NOT NULL CHECK ("sales_commission_percent" >= 0 AND "sales_commission_percent" < 100),
    "use_target_margin_pricing" BOOLEAN DEFAULT false NOT NULL,
    "target_margin_percent" NUMERIC DEFAULT 30 NOT NULL CHECK ("target_margin_percent" >= 0 AND "target_margin_percent" < 100),
    "sale_price_input" NUMERIC DEFAULT 0 NOT NULL CHECK ("sale_price_input" >= 0),
    "price_includes_vat" BOOLEAN DEFAULT false NOT NULL,
    "vat_rate_percent" NUMERIC DEFAULT 0 NOT NULL CHECK ("vat_rate_percent" >= 0),
    "monthly_units" NUMERIC DEFAULT 0 NOT NULL CHECK ("monthly_units" >= 0),
    "account_code" TEXT DEFAULT '',
    "is_active" BOOLEAN DEFAULT true NOT NULL,
    "created_at" TIMESTAMPTZ DEFAULT now() NOT NULL,
    "updated_at" TIMESTAMPTZ DEFAULT now() NOT NULL
);

ALTER TABLE "public"."catalog_items" OWNER TO "postgres";
CREATE INDEX IF NOT EXISTS "idx_catalog_items_tenant_id" ON "public"."catalog_items"("tenant_id");

CREATE OR REPLACE TRIGGER "catalog_items_set_updated_at"
    BEFORE UPDATE ON "public"."catalog_items"
    FOR EACH ROW EXECUTE FUNCTION "public"."set_updated_at"();

-- 4. Bill of Materials Lines (BOM Recipes)
CREATE TABLE IF NOT EXISTS "public"."bom_lines" (
    "id" UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    "catalog_item_id" UUID NOT NULL REFERENCES "public"."catalog_items"("id") ON DELETE CASCADE,
    "material_id" UUID REFERENCES "public"."materials"("id") ON DELETE SET NULL,
    "name" TEXT NOT NULL,
    "quantity_per_unit" NUMERIC NOT NULL CHECK ("quantity_per_unit" >= 0),
    "unit_cost_override" NUMERIC CHECK ("unit_cost_override" IS NULL OR "unit_cost_override" >= 0),
    "waste_percent" NUMERIC DEFAULT 0 NOT NULL CHECK ("waste_percent" >= 0),
    "created_at" TIMESTAMPTZ DEFAULT now() NOT NULL
);

ALTER TABLE "public"."bom_lines" OWNER TO "postgres";
CREATE INDEX IF NOT EXISTS "idx_bom_lines_catalog_item_id" ON "public"."bom_lines"("catalog_item_id");
CREATE INDEX IF NOT EXISTS "idx_bom_lines_material_id" ON "public"."bom_lines"("material_id");

-- 5. Monthly Fixed Overhead Costs
CREATE TABLE IF NOT EXISTS "public"."fixed_overhead_costs" (
    "id" UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    "tenant_id" UUID NOT NULL REFERENCES "public"."tenants"("id") ON DELETE CASCADE,
    "name" TEXT NOT NULL,
    "category" TEXT DEFAULT 'general' NOT NULL,
    "amount" NUMERIC DEFAULT 0 NOT NULL CHECK ("amount" >= 0),
    "account_code" TEXT DEFAULT '',
    "created_at" TIMESTAMPTZ DEFAULT now() NOT NULL,
    "updated_at" TIMESTAMPTZ DEFAULT now() NOT NULL
);

ALTER TABLE "public"."fixed_overhead_costs" OWNER TO "postgres";
CREATE INDEX IF NOT EXISTS "idx_fixed_overhead_tenant_id" ON "public"."fixed_overhead_costs"("tenant_id");

CREATE OR REPLACE TRIGGER "fixed_overhead_set_updated_at"
    BEFORE UPDATE ON "public"."fixed_overhead_costs"
    FOR EACH ROW EXECUTE FUNCTION "public"."set_updated_at"();

-- 6. Historical Costing & Margin Snapshots
CREATE TABLE IF NOT EXISTS "public"."item_cost_snapshots" (
    "id" UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    "tenant_id" UUID NOT NULL REFERENCES "public"."tenants"("id") ON DELETE CASCADE,
    "label" TEXT DEFAULT 'snapshot' NOT NULL,
    "snapshot_payload" JSONB NOT NULL,
    "summary_metrics" JSONB NOT NULL,
    "created_by" UUID REFERENCES "auth"."users"("id") ON DELETE SET NULL,
    "created_at" TIMESTAMPTZ DEFAULT now() NOT NULL
);

ALTER TABLE "public"."item_cost_snapshots" OWNER TO "postgres";
CREATE INDEX IF NOT EXISTS "idx_item_cost_snapshots_tenant_id" ON "public"."item_cost_snapshots"("tenant_id");

-- 7. Row Level Security (Multi-Tenant via user_has_tenant_role)
ALTER TABLE "public"."materials" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "public"."catalog_items" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "public"."bom_lines" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "public"."fixed_overhead_costs" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "public"."item_cost_snapshots" ENABLE ROW LEVEL SECURITY;

-- materials RLS
CREATE POLICY "Tenant viewers can read materials"
    ON "public"."materials" FOR SELECT
    USING (public.user_has_tenant_role("tenant_id", 'viewer'));

CREATE POLICY "Tenant editors can manage materials"
    ON "public"."materials" FOR ALL
    USING (public.user_has_tenant_role("tenant_id", 'editor'))
    WITH CHECK (public.user_has_tenant_role("tenant_id", 'editor'));

-- catalog_items RLS
CREATE POLICY "Tenant viewers can read catalog items"
    ON "public"."catalog_items" FOR SELECT
    USING (public.user_has_tenant_role("tenant_id", 'viewer'));

CREATE POLICY "Tenant editors can manage catalog items"
    ON "public"."catalog_items" FOR ALL
    USING (public.user_has_tenant_role("tenant_id", 'editor'))
    WITH CHECK (public.user_has_tenant_role("tenant_id", 'editor'));

-- bom_lines RLS (cascade through catalog_items -> tenant_id)
CREATE POLICY "Tenant viewers can read bom lines"
    ON "public"."bom_lines" FOR SELECT
    USING (EXISTS (
        SELECT 1 FROM "public"."catalog_items" ci
        WHERE ci."id" = "bom_lines"."catalog_item_id"
          AND public.user_has_tenant_role(ci."tenant_id", 'viewer')
    ));

CREATE POLICY "Tenant editors can manage bom lines"
    ON "public"."bom_lines" FOR ALL
    USING (EXISTS (
        SELECT 1 FROM "public"."catalog_items" ci
        WHERE ci."id" = "bom_lines"."catalog_item_id"
          AND public.user_has_tenant_role(ci."tenant_id", 'editor')
    ))
    WITH CHECK (EXISTS (
        SELECT 1 FROM "public"."catalog_items" ci
        WHERE ci."id" = "bom_lines"."catalog_item_id"
          AND public.user_has_tenant_role(ci."tenant_id", 'editor')
    ));

-- fixed_overhead_costs RLS
CREATE POLICY "Tenant viewers can read fixed overhead costs"
    ON "public"."fixed_overhead_costs" FOR SELECT
    USING (public.user_has_tenant_role("tenant_id", 'viewer'));

CREATE POLICY "Tenant editors can manage fixed overhead costs"
    ON "public"."fixed_overhead_costs" FOR ALL
    USING (public.user_has_tenant_role("tenant_id", 'editor'))
    WITH CHECK (public.user_has_tenant_role("tenant_id", 'editor'));

-- item_cost_snapshots RLS
CREATE POLICY "Tenant viewers can read item cost snapshots"
    ON "public"."item_cost_snapshots" FOR SELECT
    USING (public.user_has_tenant_role("tenant_id", 'viewer'));

CREATE POLICY "Tenant editors can create item cost snapshots"
    ON "public"."item_cost_snapshots" FOR INSERT
    WITH CHECK (public.user_has_tenant_role("tenant_id", 'editor'));

CREATE POLICY "Tenant admins can delete item cost snapshots"
    ON "public"."item_cost_snapshots" FOR DELETE
    USING (public.user_has_tenant_role("tenant_id", 'admin'));

-- Grants
GRANT ALL ON TABLE "public"."materials" TO "anon", "authenticated", "service_role";
GRANT ALL ON TABLE "public"."catalog_items" TO "anon", "authenticated", "service_role";
GRANT ALL ON TABLE "public"."bom_lines" TO "anon", "authenticated", "service_role";
GRANT ALL ON TABLE "public"."fixed_overhead_costs" TO "anon", "authenticated", "service_role";
GRANT ALL ON TABLE "public"."item_cost_snapshots" TO "anon", "authenticated", "service_role";
