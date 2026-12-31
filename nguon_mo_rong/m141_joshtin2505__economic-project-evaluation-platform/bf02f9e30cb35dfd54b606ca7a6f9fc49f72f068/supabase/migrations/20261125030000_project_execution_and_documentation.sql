-- ============================================================
-- Migration: Project Execution Milestones, Chronological Journal & Storage
-- Phase 3: Enables long-term project execution tracking and evidence archiving
-- ============================================================

-- 1. Project Milestones by Lifecycle Phase
CREATE TABLE IF NOT EXISTS "public"."project_milestones" (
    "id" UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    "project_id" UUID NOT NULL REFERENCES "public"."projects"("id") ON DELETE CASCADE,
    "phase" TEXT DEFAULT 'inversion' NOT NULL
        CHECK ("phase" IN ('preinversion', 'inversion', 'operacion', 'liquidacion')),
    "title" TEXT NOT NULL,
    "description" TEXT DEFAULT '',
    "due_date" DATE,
    "completed_at" TIMESTAMPTZ,
    "status" TEXT DEFAULT 'pending' NOT NULL
        CHECK ("status" IN ('pending', 'in_progress', 'completed', 'blocked')),
    "owner_name" TEXT DEFAULT '',
    "created_at" TIMESTAMPTZ DEFAULT now() NOT NULL,
    "updated_at" TIMESTAMPTZ DEFAULT now() NOT NULL
);

ALTER TABLE "public"."project_milestones" OWNER TO "postgres";
CREATE INDEX IF NOT EXISTS "idx_project_milestones_project_id"
    ON "public"."project_milestones"("project_id");
CREATE INDEX IF NOT EXISTS "idx_project_milestones_phase"
    ON "public"."project_milestones"("project_id", "phase");

CREATE OR REPLACE TRIGGER "project_milestones_set_updated_at"
    BEFORE UPDATE ON "public"."project_milestones"
    FOR EACH ROW EXECUTE FUNCTION "public"."set_updated_at"();

-- 2. Chronological Project Journal Entries (Bitácora Viva)
CREATE TABLE IF NOT EXISTS "public"."project_journal_entries" (
    "id" UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    "project_id" UUID NOT NULL REFERENCES "public"."projects"("id") ON DELETE CASCADE,
    "phase" TEXT DEFAULT 'inversion' NOT NULL
        CHECK ("phase" IN ('preinversion', 'inversion', 'operacion', 'liquidacion')),
    "entry_type" TEXT DEFAULT 'decision' NOT NULL
        CHECK ("entry_type" IN ('decision', 'progress', 'incident', 'minute', 'lesson')),
    "period" INTEGER,
    "title" TEXT NOT NULL,
    "content" TEXT NOT NULL,
    "author_name" TEXT DEFAULT '',
    "created_by" UUID REFERENCES "auth"."users"("id") ON DELETE SET NULL,
    "entry_date" DATE DEFAULT CURRENT_DATE NOT NULL,
    "created_at" TIMESTAMPTZ DEFAULT now() NOT NULL
);

ALTER TABLE "public"."project_journal_entries" OWNER TO "postgres";
CREATE INDEX IF NOT EXISTS "idx_project_journal_project_id"
    ON "public"."project_journal_entries"("project_id", "entry_date" DESC);

-- 3. Project Attachments (Metadata linked to Supabase Storage)
CREATE TABLE IF NOT EXISTS "public"."project_attachments" (
    "id" UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    "project_id" UUID NOT NULL REFERENCES "public"."projects"("id") ON DELETE CASCADE,
    "journal_entry_id" UUID REFERENCES "public"."project_journal_entries"("id") ON DELETE CASCADE,
    "file_name" TEXT NOT NULL,
    "storage_path" TEXT NOT NULL,
    "mime_type" TEXT DEFAULT '',
    "size_bytes" BIGINT DEFAULT 0 NOT NULL CHECK ("size_bytes" >= 0),
    "uploaded_by" UUID REFERENCES "auth"."users"("id") ON DELETE SET NULL,
    "created_at" TIMESTAMPTZ DEFAULT now() NOT NULL
);

ALTER TABLE "public"."project_attachments" OWNER TO "postgres";
CREATE INDEX IF NOT EXISTS "idx_project_attachments_project_id"
    ON "public"."project_attachments"("project_id");
CREATE INDEX IF NOT EXISTS "idx_project_attachments_journal_id"
    ON "public"."project_attachments"("journal_entry_id");

-- 4. Enable Row Level Security
ALTER TABLE "public"."project_milestones" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "public"."project_journal_entries" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "public"."project_attachments" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Tenant viewers can read project milestones"
    ON "public"."project_milestones" FOR SELECT
    USING (public.user_can_access_project("project_id", 'viewer'));

CREATE POLICY "Tenant editors can manage project milestones"
    ON "public"."project_milestones" FOR ALL
    USING (public.user_can_access_project("project_id", 'editor'))
    WITH CHECK (public.user_can_access_project("project_id", 'editor'));

CREATE POLICY "Tenant viewers can read project journal entries"
    ON "public"."project_journal_entries" FOR SELECT
    USING (public.user_can_access_project("project_id", 'viewer'));

CREATE POLICY "Tenant editors can manage project journal entries"
    ON "public"."project_journal_entries" FOR ALL
    USING (public.user_can_access_project("project_id", 'editor'))
    WITH CHECK (public.user_can_access_project("project_id", 'editor'));

CREATE POLICY "Tenant viewers can read project attachments"
    ON "public"."project_attachments" FOR SELECT
    USING (public.user_can_access_project("project_id", 'viewer'));

CREATE POLICY "Tenant editors can manage project attachments"
    ON "public"."project_attachments" FOR ALL
    USING (public.user_can_access_project("project_id", 'editor'))
    WITH CHECK (public.user_can_access_project("project_id", 'editor'));

GRANT ALL ON TABLE "public"."project_milestones" TO "anon", "authenticated", "service_role";
GRANT ALL ON TABLE "public"."project_journal_entries" TO "anon", "authenticated", "service_role";
GRANT ALL ON TABLE "public"."project_attachments" TO "anon", "authenticated", "service_role";

-- 5. Provision Private Supabase Storage Bucket: project-documents
INSERT INTO "storage"."buckets" ("id", "name", "public", "file_size_limit")
VALUES ('project-documents', 'project-documents', false, 20971520)
ON CONFLICT ("id") DO NOTHING;

-- Storage RLS: folder path format "<project_id>/<filename>"
DROP POLICY IF EXISTS "Tenant viewers can download project documents" ON "storage"."objects";
CREATE POLICY "Tenant viewers can download project documents"
    ON "storage"."objects" FOR SELECT
    TO authenticated
    USING (
        "bucket_id" = 'project-documents'
        AND (storage.foldername("name"))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        AND public.user_can_access_project(((storage.foldername("name"))[1])::uuid, 'viewer')
    );

DROP POLICY IF EXISTS "Tenant editors can upload project documents" ON "storage"."objects";
CREATE POLICY "Tenant editors can upload project documents"
    ON "storage"."objects" FOR INSERT
    TO authenticated
    WITH CHECK (
        "bucket_id" = 'project-documents'
        AND (storage.foldername("name"))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        AND public.user_can_access_project(((storage.foldername("name"))[1])::uuid, 'editor')
    );

DROP POLICY IF EXISTS "Tenant editors can delete project documents" ON "storage"."objects";
CREATE POLICY "Tenant editors can delete project documents"
    ON "storage"."objects" FOR DELETE
    TO authenticated
    USING (
        "bucket_id" = 'project-documents'
        AND (storage.foldername("name"))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        AND public.user_can_access_project(((storage.foldername("name"))[1])::uuid, 'editor')
    );
