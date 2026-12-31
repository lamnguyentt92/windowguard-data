-- ============================================================
-- Migration: Multi-Tenant Workspaces (N:M), Regional Fiscal Settings & Periodicity
-- Phase 0 Foundation for EconoLab PyME Suite
-- Non-destructive upgrade: preserves all existing users, tenants, and projects.
-- ============================================================

-- 1. Extend tenants with regional, currency, tax & overhead allocation defaults
ALTER TABLE "public"."tenants"
    ADD COLUMN IF NOT EXISTS "currency_code" TEXT DEFAULT 'COP' NOT NULL,
    ADD COLUMN IF NOT EXISTS "locale_format" TEXT DEFAULT 'es-CO' NOT NULL,
    ADD COLUMN IF NOT EXISTS "country_code" TEXT DEFAULT 'CO' NOT NULL,
    ADD COLUMN IF NOT EXISTS "default_vat_rate" NUMERIC DEFAULT 19 NOT NULL,
    ADD COLUMN IF NOT EXISTS "default_income_tax_rate" NUMERIC DEFAULT 35 NOT NULL,
    ADD COLUMN IF NOT EXISTS "overhead_allocation_method" TEXT DEFAULT 'revenue_share' NOT NULL,
    ADD COLUMN IF NOT EXISTS "created_by" UUID REFERENCES "auth"."users"("id") ON DELETE SET NULL,
    ADD COLUMN IF NOT EXISTS "updated_at" TIMESTAMPTZ DEFAULT now() NOT NULL;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'tenants_overhead_allocation_check'
    ) THEN
        ALTER TABLE "public"."tenants"
            ADD CONSTRAINT "tenants_overhead_allocation_check"
            CHECK ("overhead_allocation_method" IN ('revenue_share', 'labor_hours', 'units'));
    END IF;
END $$;

CREATE OR REPLACE TRIGGER "tenants_set_updated_at"
    BEFORE UPDATE ON "public"."tenants"
    FOR EACH ROW EXECUTE FUNCTION "public"."set_updated_at"();

-- 2. Create tenant_members (N:M relationship User <-> Company with roles)
CREATE TABLE IF NOT EXISTS "public"."tenant_members" (
    "id" UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    "tenant_id" UUID NOT NULL REFERENCES "public"."tenants"("id") ON DELETE CASCADE,
    "user_id" UUID NOT NULL REFERENCES "auth"."users"("id") ON DELETE CASCADE,
    "role" TEXT DEFAULT 'owner' NOT NULL
        CHECK ("role" IN ('owner', 'admin', 'editor', 'viewer')),
    "created_at" TIMESTAMPTZ DEFAULT now() NOT NULL,
    "updated_at" TIMESTAMPTZ DEFAULT now() NOT NULL,
    CONSTRAINT "tenant_members_tenant_user_key" UNIQUE ("tenant_id", "user_id")
);

ALTER TABLE "public"."tenant_members" OWNER TO "postgres";

CREATE INDEX IF NOT EXISTS "idx_tenant_members_user_id" ON "public"."tenant_members"("user_id");
CREATE INDEX IF NOT EXISTS "idx_tenant_members_tenant_id" ON "public"."tenant_members"("tenant_id");

CREATE OR REPLACE TRIGGER "tenant_members_set_updated_at"
    BEFORE UPDATE ON "public"."tenant_members"
    FOR EACH ROW EXECUTE FUNCTION "public"."set_updated_at"();

-- 3. Extend user_profiles with active_tenant_id
ALTER TABLE "public"."user_profiles"
    ADD COLUMN IF NOT EXISTS "active_tenant_id" UUID REFERENCES "public"."tenants"("id") ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS "idx_user_profiles_active_tenant" ON "public"."user_profiles"("active_tenant_id");

-- 4. Extend projects with period_unit, flow_source_mode, and index tenant_id
ALTER TABLE "public"."projects"
    ADD COLUMN IF NOT EXISTS "period_unit" TEXT DEFAULT 'annual' NOT NULL,
    ADD COLUMN IF NOT EXISTS "flow_source_mode" TEXT DEFAULT 'manual' NOT NULL;

ALTER TABLE "public"."projects"
    ALTER COLUMN "tenant_id" DROP DEFAULT;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'projects_period_unit_check'
    ) THEN
        ALTER TABLE "public"."projects"
            ADD CONSTRAINT "projects_period_unit_check"
            CHECK ("period_unit" IN ('monthly', 'quarterly', 'annual'));
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'projects_flow_source_mode_check'
    ) THEN
        ALTER TABLE "public"."projects"
            ADD CONSTRAINT "projects_flow_source_mode_check"
            CHECK ("flow_source_mode" IN ('manual', 'catalog_projection', 'incremental_improvement'));
    END IF;
END $$;

CREATE INDEX IF NOT EXISTS "idx_projects_tenant_id" ON "public"."projects"("tenant_id");
CREATE INDEX IF NOT EXISTS "idx_project_groups_tenant_id" ON "public"."project_groups"("tenant_id");

-- 5. Backfill isolated workspaces for existing users & migrate legacy shared tenant projects
DO $$
DECLARE
    rec RECORD;
    v_new_tenant_id UUID;
    v_legacy_shared_tenant CONSTANT UUID := '53f2fcec-2fa7-4678-a9b8-7f9cf1c38e6e';
BEGIN
    FOR rec IN
        SELECT DISTINCT u.id AS user_id,
               up.company,
               up.display_name,
               up.currency,
               up.number_format,
               up.tenant_id AS existing_tenant_id
        FROM "auth"."users" u
        LEFT JOIN "public"."user_profiles" up ON up.id = u.id
    LOOP
        -- Check if user already has a membership
        SELECT tm.tenant_id INTO v_new_tenant_id
        FROM "public"."tenant_members" tm
        WHERE tm.user_id = rec.user_id
        LIMIT 1;

        IF v_new_tenant_id IS NULL THEN
            -- If user had a dedicated non-shared tenant, reuse it; otherwise create a dedicated company tenant
            IF rec.existing_tenant_id IS NOT NULL AND rec.existing_tenant_id != v_legacy_shared_tenant THEN
                v_new_tenant_id := rec.existing_tenant_id;
            ELSE
                INSERT INTO "public"."tenants" (
                    "name",
                    "slug",
                    "currency_code",
                    "locale_format",
                    "country_code",
                    "created_by"
                )
                VALUES (
                    COALESCE(NULLIF(TRIM(rec.company), ''), NULLIF(TRIM(rec.display_name), ''), 'Mi Empresa'),
                    'empresa-' || SUBSTR(REPLACE(rec.user_id::text, '-', ''), 1, 10) || '-' || SUBSTR(MD5(random()::text), 1, 4),
                    UPPER(COALESCE(NULLIF(TRIM(rec.currency), ''), 'COP')),
                    COALESCE(NULLIF(TRIM(rec.number_format), ''), 'es-CO'),
                    CASE WHEN LOWER(COALESCE(rec.currency, '')) = 'usd' THEN 'US' ELSE 'CO' END,
                    rec.user_id
                )
                RETURNING "id" INTO v_new_tenant_id;
            END IF;

            INSERT INTO "public"."tenant_members" ("tenant_id", "user_id", "role")
            VALUES (v_new_tenant_id, rec.user_id, 'owner')
            ON CONFLICT ("tenant_id", "user_id") DO NOTHING;
        END IF;

        -- Sync user_profiles active_tenant_id
        UPDATE "public"."user_profiles"
        SET "active_tenant_id" = COALESCE("active_tenant_id", v_new_tenant_id),
            "tenant_id" = v_new_tenant_id
        WHERE "id" = rec.user_id;

        -- Assign user's projects that were null or pointing to the legacy shared seed tenant
        UPDATE "public"."projects"
        SET "tenant_id" = v_new_tenant_id
        WHERE "user_id" = rec.user_id
          AND ("tenant_id" IS NULL OR "tenant_id" = v_legacy_shared_tenant);

        UPDATE "public"."project_groups"
        SET "tenant_id" = v_new_tenant_id
        WHERE "user_id" = rec.user_id
          AND ("tenant_id" IS NULL OR "tenant_id" = v_legacy_shared_tenant);
    END LOOP;
END $$;

-- 6. Role-based Tenant Authorization Helpers (SECURITY DEFINER avoids RLS recursion)
CREATE OR REPLACE FUNCTION "public"."tenant_role_rank"("p_role" TEXT)
RETURNS INTEGER
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT CASE "p_role"
        WHEN 'owner' THEN 4
        WHEN 'admin' THEN 3
        WHEN 'editor' THEN 2
        WHEN 'viewer' THEN 1
        ELSE 0
    END;
$$;

CREATE OR REPLACE FUNCTION "public"."user_has_tenant_role"(
    "p_tenant_id" UUID,
    "p_min_role" TEXT DEFAULT 'viewer'
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT CASE
        WHEN p_tenant_id IS NULL THEN FALSE
        ELSE EXISTS (
            SELECT 1
            FROM public.tenant_members tm
            WHERE tm.tenant_id = p_tenant_id
              AND tm.user_id = (SELECT auth.uid())
              AND public.tenant_role_rank(tm.role) >= public.tenant_role_rank(p_min_role)
        )
    END;
$$;

-- Keep legacy helper aligned with tenant_members
CREATE OR REPLACE FUNCTION "public"."user_has_tenant_access"("p_tenant_id" UUID)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT public.user_has_tenant_role(p_tenant_id, 'viewer');
$$;

-- Atomic RPC to create a new company workspace and enroll caller as owner
CREATE OR REPLACE FUNCTION "public"."create_tenant_workspace"(
    "p_name" TEXT,
    "p_currency_code" TEXT DEFAULT 'COP',
    "p_locale_format" TEXT DEFAULT 'es-CO',
    "p_country_code" TEXT DEFAULT 'CO',
    "p_default_vat_rate" NUMERIC DEFAULT 19,
    "p_default_income_tax_rate" NUMERIC DEFAULT 35,
    "p_overhead_allocation_method" TEXT DEFAULT 'revenue_share'
)
RETURNS "public"."tenants"
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_uid UUID := auth.uid();
    v_slug TEXT;
    v_tenant "public"."tenants";
BEGIN
    IF v_uid IS NULL THEN
        RAISE EXCEPTION 'Authentication required to create a workspace';
    END IF;

    v_slug := LOWER(REGEXP_REPLACE(TRIM(COALESCE(p_name, 'empresa')), '[^a-zA-Z0-9]+', '-', 'g'))
              || '-' || SUBSTR(MD5(gen_random_uuid()::text), 1, 6);

    INSERT INTO "public"."tenants" (
        "name",
        "slug",
        "currency_code",
        "locale_format",
        "country_code",
        "default_vat_rate",
        "default_income_tax_rate",
        "overhead_allocation_method",
        "created_by"
    )
    VALUES (
        TRIM(p_name),
        v_slug,
        UPPER(TRIM(p_currency_code)),
        TRIM(p_locale_format),
        UPPER(TRIM(p_country_code)),
        p_default_vat_rate,
        p_default_income_tax_rate,
        p_overhead_allocation_method,
        v_uid
    )
    RETURNING * INTO v_tenant;

    INSERT INTO "public"."tenant_members" ("tenant_id", "user_id", "role")
    VALUES (v_tenant.id, v_uid, 'owner');

    INSERT INTO "public"."user_profiles" ("id", "active_tenant_id", "tenant_id", "company")
    VALUES (v_uid, v_tenant.id, v_tenant.id, TRIM(p_name))
    ON CONFLICT ("id") DO UPDATE
        SET "active_tenant_id" = v_tenant.id,
            "tenant_id" = v_tenant.id;

    RETURN v_tenant;
END $$;

-- 7. Enable & Upgrade RLS Policies for Multi-Tenant Collaboration
ALTER TABLE "public"."tenants" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "public"."tenant_members" ENABLE ROW LEVEL SECURITY;

-- tenants policies
DROP POLICY IF EXISTS "Members can view tenants" ON "public"."tenants";
CREATE POLICY "Members can view tenants"
    ON "public"."tenants" FOR SELECT
    USING (public.user_has_tenant_role("id", 'viewer') OR "created_by" = (SELECT auth.uid()));

DROP POLICY IF EXISTS "Admins can update tenants" ON "public"."tenants";
CREATE POLICY "Admins can update tenants"
    ON "public"."tenants" FOR UPDATE
    USING (public.user_has_tenant_role("id", 'admin'))
    WITH CHECK (public.user_has_tenant_role("id", 'admin'));

DROP POLICY IF EXISTS "Owners can delete tenants" ON "public"."tenants";
CREATE POLICY "Owners can delete tenants"
    ON "public"."tenants" FOR DELETE
    USING (public.user_has_tenant_role("id", 'owner'));

-- tenant_members policies
DROP POLICY IF EXISTS "Members can view workspace roster" ON "public"."tenant_members";
CREATE POLICY "Members can view workspace roster"
    ON "public"."tenant_members" FOR SELECT
    USING (public.user_has_tenant_role("tenant_id", 'viewer') OR "user_id" = (SELECT auth.uid()));

DROP POLICY IF EXISTS "Admins can manage workspace members" ON "public"."tenant_members";
CREATE POLICY "Admins can manage workspace members"
    ON "public"."tenant_members" FOR ALL
    USING (public.user_has_tenant_role("tenant_id", 'admin'))
    WITH CHECK (public.user_has_tenant_role("tenant_id", 'admin'));

-- Upgrade projects RLS to support both tenant membership and owner fallback
DROP POLICY IF EXISTS "Users can read own projects" ON "public"."projects";
CREATE POLICY "Users can read tenant projects"
    ON "public"."projects" FOR SELECT
    USING (
        public.user_has_tenant_role("tenant_id", 'viewer')
        OR ("tenant_id" IS NULL AND "user_id" = (SELECT auth.uid()))
    );

DROP POLICY IF EXISTS "Users can create own projects" ON "public"."projects";
CREATE POLICY "Editors can create tenant projects"
    ON "public"."projects" FOR INSERT
    WITH CHECK (
        public.user_has_tenant_role("tenant_id", 'editor')
        OR ("tenant_id" IS NULL AND "user_id" = (SELECT auth.uid()))
    );

DROP POLICY IF EXISTS "Users can update own projects" ON "public"."projects";
CREATE POLICY "Editors can update tenant projects"
    ON "public"."projects" FOR UPDATE
    USING (
        public.user_has_tenant_role("tenant_id", 'editor')
        OR ("tenant_id" IS NULL AND "user_id" = (SELECT auth.uid()))
    )
    WITH CHECK (
        public.user_has_tenant_role("tenant_id", 'editor')
        OR ("tenant_id" IS NULL AND "user_id" = (SELECT auth.uid()))
    );

DROP POLICY IF EXISTS "Users can delete own projects" ON "public"."projects";
CREATE POLICY "Admins can delete tenant projects"
    ON "public"."projects" FOR DELETE
    USING (
        public.user_has_tenant_role("tenant_id", 'admin')
        OR ("tenant_id" IS NULL AND "user_id" = (SELECT auth.uid()))
    );

-- Helper predicate for project-scoped child tables
CREATE OR REPLACE FUNCTION "public"."user_can_access_project"(
    "p_project_id" UUID,
    "p_min_role" TEXT DEFAULT 'viewer'
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.projects p
        WHERE p.id = p_project_id
          AND (
              public.user_has_tenant_role(p.tenant_id, p_min_role)
              OR (p.tenant_id IS NULL AND p.user_id = (SELECT auth.uid()))
          )
    );
$$;

-- Upgrade child table policies to use user_can_access_project (multi-tenant aware)
-- cash_flows
DROP POLICY IF EXISTS "Users can read own cash flows" ON "public"."cash_flows";
DROP POLICY IF EXISTS "Users can insert own cash flows" ON "public"."cash_flows";
DROP POLICY IF EXISTS "Users can update own cash flows" ON "public"."cash_flows";
DROP POLICY IF EXISTS "Users can delete own cash flows" ON "public"."cash_flows";

CREATE POLICY "Tenant viewers can read cash flows"
    ON "public"."cash_flows" FOR SELECT
    USING (public.user_can_access_project("project_id", 'viewer'));

CREATE POLICY "Tenant editors can manage cash flows"
    ON "public"."cash_flows" FOR ALL
    USING (public.user_can_access_project("project_id", 'editor'))
    WITH CHECK (public.user_can_access_project("project_id", 'editor'));

-- investment_disbursements
DROP POLICY IF EXISTS "Users can read own investment disbursements" ON "public"."investment_disbursements";
DROP POLICY IF EXISTS "Users can insert own investment disbursements" ON "public"."investment_disbursements";
DROP POLICY IF EXISTS "Users can update own investment disbursements" ON "public"."investment_disbursements";
DROP POLICY IF EXISTS "Users can delete own investment disbursements" ON "public"."investment_disbursements";

CREATE POLICY "Tenant viewers can read disbursements"
    ON "public"."investment_disbursements" FOR SELECT
    USING (public.user_can_access_project("project_id", 'viewer'));

CREATE POLICY "Tenant editors can manage disbursements"
    ON "public"."investment_disbursements" FOR ALL
    USING (public.user_can_access_project("project_id", 'editor'))
    WITH CHECK (public.user_can_access_project("project_id", 'editor'));

-- scenarios & scenario_cash_flows & sensitivity_variables
DROP POLICY IF EXISTS "Users can read own scenarios" ON "public"."scenarios";
DROP POLICY IF EXISTS "Users can insert own scenarios" ON "public"."scenarios";
DROP POLICY IF EXISTS "Users can update own scenarios" ON "public"."scenarios";
DROP POLICY IF EXISTS "Users can delete own scenarios" ON "public"."scenarios";

CREATE POLICY "Tenant viewers can read scenarios"
    ON "public"."scenarios" FOR SELECT
    USING (public.user_can_access_project("project_id", 'viewer'));

CREATE POLICY "Tenant editors can manage scenarios"
    ON "public"."scenarios" FOR ALL
    USING (public.user_can_access_project("project_id", 'editor'))
    WITH CHECK (public.user_can_access_project("project_id", 'editor'));

DROP POLICY IF EXISTS "Users can read own scenario cash flows" ON "public"."scenario_cash_flows";
DROP POLICY IF EXISTS "Users can insert own scenario cash flows" ON "public"."scenario_cash_flows";
DROP POLICY IF EXISTS "Users can update own scenario cash flows" ON "public"."scenario_cash_flows";
DROP POLICY IF EXISTS "Users can delete own scenario cash flows" ON "public"."scenario_cash_flows";

CREATE POLICY "Tenant viewers can read scenario cash flows"
    ON "public"."scenario_cash_flows" FOR SELECT
    USING (EXISTS (
        SELECT 1 FROM "public"."scenarios" s
        WHERE s."id" = "scenario_cash_flows"."scenario_id"
          AND public.user_can_access_project(s."project_id", 'viewer')
    ));

CREATE POLICY "Tenant editors can manage scenario cash flows"
    ON "public"."scenario_cash_flows" FOR ALL
    USING (EXISTS (
        SELECT 1 FROM "public"."scenarios" s
        WHERE s."id" = "scenario_cash_flows"."scenario_id"
          AND public.user_can_access_project(s."project_id", 'editor')
    ))
    WITH CHECK (EXISTS (
        SELECT 1 FROM "public"."scenarios" s
        WHERE s."id" = "scenario_cash_flows"."scenario_id"
          AND public.user_can_access_project(s."project_id", 'editor')
    ));

DROP POLICY IF EXISTS "Users can read own sensitivity variables" ON "public"."sensitivity_variables";
DROP POLICY IF EXISTS "Users can insert own sensitivity variables" ON "public"."sensitivity_variables";
DROP POLICY IF EXISTS "Users can update own sensitivity variables" ON "public"."sensitivity_variables";
DROP POLICY IF EXISTS "Users can delete own sensitivity variables" ON "public"."sensitivity_variables";

CREATE POLICY "Tenant viewers can read sensitivity variables"
    ON "public"."sensitivity_variables" FOR SELECT
    USING (public.user_can_access_project("project_id", 'viewer'));

CREATE POLICY "Tenant editors can manage sensitivity variables"
    ON "public"."sensitivity_variables" FOR ALL
    USING (public.user_can_access_project("project_id", 'editor'))
    WITH CHECK (public.user_can_access_project("project_id", 'editor'));

-- project_loans, loan_amortization, project_assets, asset_depreciation
DROP POLICY IF EXISTS "Users can manage own project loans" ON "public"."project_loans";
CREATE POLICY "Tenant viewers can read project loans"
    ON "public"."project_loans" FOR SELECT
    USING (public.user_can_access_project("project_id", 'viewer'));
CREATE POLICY "Tenant editors can manage project loans"
    ON "public"."project_loans" FOR ALL
    USING (public.user_can_access_project("project_id", 'editor'))
    WITH CHECK (public.user_can_access_project("project_id", 'editor'));

DROP POLICY IF EXISTS "Users can manage own loan amortization" ON "public"."loan_amortization";
CREATE POLICY "Tenant viewers can read loan amortization"
    ON "public"."loan_amortization" FOR SELECT
    USING (EXISTS (
        SELECT 1 FROM "public"."project_loans" l
        WHERE l."id" = "loan_amortization"."loan_id"
          AND public.user_can_access_project(l."project_id", 'viewer')
    ));
CREATE POLICY "Tenant editors can manage loan amortization"
    ON "public"."loan_amortization" FOR ALL
    USING (EXISTS (
        SELECT 1 FROM "public"."project_loans" l
        WHERE l."id" = "loan_amortization"."loan_id"
          AND public.user_can_access_project(l."project_id", 'editor')
    ))
    WITH CHECK (EXISTS (
        SELECT 1 FROM "public"."project_loans" l
        WHERE l."id" = "loan_amortization"."loan_id"
          AND public.user_can_access_project(l."project_id", 'editor')
    ));

DROP POLICY IF EXISTS "Users can manage own project assets" ON "public"."project_assets";
CREATE POLICY "Tenant viewers can read project assets"
    ON "public"."project_assets" FOR SELECT
    USING (public.user_can_access_project("project_id", 'viewer'));
CREATE POLICY "Tenant editors can manage project assets"
    ON "public"."project_assets" FOR ALL
    USING (public.user_can_access_project("project_id", 'editor'))
    WITH CHECK (public.user_can_access_project("project_id", 'editor'));

DROP POLICY IF EXISTS "Users can manage own asset depreciation" ON "public"."asset_depreciation";
CREATE POLICY "Tenant viewers can read asset depreciation"
    ON "public"."asset_depreciation" FOR SELECT
    USING (EXISTS (
        SELECT 1 FROM "public"."project_assets" a
        WHERE a."id" = "asset_depreciation"."asset_id"
          AND public.user_can_access_project(a."project_id", 'viewer')
    ));
CREATE POLICY "Tenant editors can manage asset depreciation"
    ON "public"."asset_depreciation" FOR ALL
    USING (EXISTS (
        SELECT 1 FROM "public"."project_assets" a
        WHERE a."id" = "asset_depreciation"."asset_id"
          AND public.user_can_access_project(a."project_id", 'editor')
    ))
    WITH CHECK (EXISTS (
        SELECT 1 FROM "public"."project_assets" a
        WHERE a."id" = "asset_depreciation"."asset_id"
          AND public.user_can_access_project(a."project_id", 'editor')
    ));

-- project_groups, project_group_members, project_snapshots, chart_of_accounts
DROP POLICY IF EXISTS "Users can read own groups" ON "public"."project_groups";
DROP POLICY IF EXISTS "Users can create own groups" ON "public"."project_groups";
DROP POLICY IF EXISTS "Users can update own groups" ON "public"."project_groups";
DROP POLICY IF EXISTS "Users can delete own groups" ON "public"."project_groups";

CREATE POLICY "Tenant viewers can read groups"
    ON "public"."project_groups" FOR SELECT
    USING (public.user_has_tenant_role("tenant_id", 'viewer') OR "user_id" = (SELECT auth.uid()));
CREATE POLICY "Tenant editors can manage groups"
    ON "public"."project_groups" FOR ALL
    USING (public.user_has_tenant_role("tenant_id", 'editor') OR "user_id" = (SELECT auth.uid()))
    WITH CHECK (public.user_has_tenant_role("tenant_id", 'editor') OR "user_id" = (SELECT auth.uid()));

DROP POLICY IF EXISTS "Users can read own snapshots" ON "public"."project_snapshots";
DROP POLICY IF EXISTS "Users can create own snapshots" ON "public"."project_snapshots";
DROP POLICY IF EXISTS "Users can delete own snapshots" ON "public"."project_snapshots";

CREATE POLICY "Tenant viewers can read snapshots"
    ON "public"."project_snapshots" FOR SELECT
    USING (public.user_can_access_project("project_id", 'viewer'));
CREATE POLICY "Tenant editors can manage snapshots"
    ON "public"."project_snapshots" FOR ALL
    USING (public.user_can_access_project("project_id", 'editor'))
    WITH CHECK (public.user_can_access_project("project_id", 'editor'));

DROP POLICY IF EXISTS "Users can manage tenant chart of accounts" ON "public"."chart_of_accounts";
CREATE POLICY "Tenant viewers can read chart of accounts"
    ON "public"."chart_of_accounts" FOR SELECT
    USING (public.user_has_tenant_role("tenant_id", 'viewer'));
CREATE POLICY "Tenant editors can manage chart of accounts"
    ON "public"."chart_of_accounts" FOR ALL
    USING (public.user_has_tenant_role("tenant_id", 'editor'))
    WITH CHECK (public.user_has_tenant_role("tenant_id", 'editor'));

-- Grants
GRANT ALL ON TABLE "public"."tenants" TO "anon", "authenticated", "service_role";
GRANT ALL ON TABLE "public"."tenant_members" TO "anon", "authenticated", "service_role";
GRANT EXECUTE ON FUNCTION "public"."tenant_role_rank"(TEXT) TO "anon", "authenticated", "service_role";
GRANT EXECUTE ON FUNCTION "public"."user_has_tenant_role"(UUID, TEXT) TO "anon", "authenticated", "service_role";
GRANT EXECUTE ON FUNCTION "public"."user_can_access_project"(UUID, TEXT) TO "anon", "authenticated", "service_role";
GRANT EXECUTE ON FUNCTION "public"."create_tenant_workspace"(TEXT, TEXT, TEXT, TEXT, NUMERIC, NUMERIC, TEXT) TO "authenticated", "service_role";
