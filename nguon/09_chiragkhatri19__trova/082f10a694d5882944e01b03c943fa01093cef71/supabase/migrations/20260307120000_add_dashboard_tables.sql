-- Dashboard-specific tables for Trova

-- Markets table for tracking localized market status
CREATE TABLE IF NOT EXISTS markets (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  project_id   uuid REFERENCES projects(id) ON DELETE CASCADE,
  locale       text NOT NULL,
  flag         text,
  name         text NOT NULL,
  route        text NOT NULL,
  status       text DEFAULT 'pending',
  pages        integer DEFAULT 0,
  impressions  text DEFAULT '—',
  quality      integer DEFAULT 0,
  coverage     integer DEFAULT 0,
  strings      integer DEFAULT 0,
  created_at   timestamptz DEFAULT now(),
  UNIQUE(project_id, locale)
);

ALTER TABLE markets ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view markets of own projects"
  ON markets FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = markets.project_id
      AND projects.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can insert markets to own projects"
  ON markets FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = markets.project_id
      AND projects.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can update markets of own projects"
  ON markets FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = markets.project_id
      AND projects.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can delete markets of own projects"
  ON markets FOR DELETE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = markets.project_id
      AND projects.user_id = auth.uid()
    )
  );

-- Activity table for tracking events
CREATE TABLE IF NOT EXISTS activity (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  project_id uuid REFERENCES projects(id) ON DELETE CASCADE,
  event      text NOT NULL,
  type       text,
  locale     text,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE activity ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view activity of own projects"
  ON activity FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = activity.project_id
      AND projects.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can insert activity to own projects"
  ON activity FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = activity.project_id
      AND projects.user_id = auth.uid()
    )
  );

-- SEO checks table
CREATE TABLE IF NOT EXISTS seo_checks (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  project_id uuid REFERENCES projects(id) ON DELETE CASCADE,
  label      text NOT NULL,
  status     text,
  detail     text,
  updated_at timestamptz DEFAULT now(),
  UNIQUE(project_id, label)
);

ALTER TABLE seo_checks ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view seo_checks of own projects"
  ON seo_checks FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = seo_checks.project_id
      AND projects.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can insert seo_checks to own projects"
  ON seo_checks FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = seo_checks.project_id
      AND projects.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can update seo_checks of own projects"
  ON seo_checks FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = seo_checks.project_id
      AND projects.user_id = auth.uid()
    )
  );

-- Enable realtime for key tables
ALTER PUBLICATION supabase_realtime ADD TABLE markets;
ALTER PUBLICATION supabase_realtime ADD TABLE activity;
ALTER PUBLICATION supabase_realtime ADD TABLE seo_checks;

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_markets_project_id ON markets(project_id);
CREATE INDEX IF NOT EXISTS idx_activity_project_id ON activity(project_id);
CREATE INDEX IF NOT EXISTS idx_seo_checks_project_id ON seo_checks(project_id);
