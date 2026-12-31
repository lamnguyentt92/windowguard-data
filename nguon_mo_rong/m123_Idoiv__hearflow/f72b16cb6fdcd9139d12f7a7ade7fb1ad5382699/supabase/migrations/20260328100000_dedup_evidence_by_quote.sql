-- Migration: Deduplicate evidence rows that share the same source and evidence quote
--
-- Problem: The AI may extract multiple insights from the same transcript that cite the
-- identical verbatim quote but with different content descriptions. Each gets a
-- unique content_hash, so the DB ON CONFLICT clause doesn't catch them. After
-- clustering, the same quote appears multiple times under one insight.
--
-- This migration:
-- 1. Removes duplicate evidence rows (keeps highest confidence per source+quote)
-- 2. Adds a partial unique index on normalized evidence_quote per source to prevent future dupes

-- ============================================================================
-- Phase 1: Clean up existing duplicate evidence (call-sourced)
-- ============================================================================

-- Delete duplicate call-sourced evidence, keeping the row with highest confidence_score
-- (or most recent created_at as tiebreaker)
DELETE FROM evidence
WHERE id IN (
  SELECT id FROM (
    SELECT
      id,
      ROW_NUMBER() OVER (
        PARTITION BY company_id, call_id, lower(trim(regexp_replace(evidence_quote, '\s+', ' ', 'g')))
        ORDER BY confidence_score DESC NULLS LAST, created_at ASC
      ) AS rn
    FROM evidence
    WHERE call_id IS NOT NULL
      AND evidence_quote IS NOT NULL
  ) ranked
  WHERE rn > 1
);

-- Delete duplicate form-sourced evidence
DELETE FROM evidence
WHERE id IN (
  SELECT id FROM (
    SELECT
      id,
      ROW_NUMBER() OVER (
        PARTITION BY company_id, form_submission_id, lower(trim(regexp_replace(evidence_quote, '\s+', ' ', 'g')))
        ORDER BY confidence_score DESC NULLS LAST, created_at ASC
      ) AS rn
    FROM evidence
    WHERE form_submission_id IS NOT NULL
      AND evidence_quote IS NOT NULL
  ) ranked
  WHERE rn > 1
);

-- Delete duplicate sheet-sourced evidence
DELETE FROM evidence
WHERE id IN (
  SELECT id FROM (
    SELECT
      id,
      ROW_NUMBER() OVER (
        PARTITION BY company_id, sheet_submission_id, lower(trim(regexp_replace(evidence_quote, '\s+', ' ', 'g')))
        ORDER BY confidence_score DESC NULLS LAST, created_at ASC
      ) AS rn
    FROM evidence
    WHERE sheet_submission_id IS NOT NULL
      AND evidence_quote IS NOT NULL
  ) ranked
  WHERE rn > 1
);

-- Delete duplicate CSV-sourced evidence
DELETE FROM evidence
WHERE id IN (
  SELECT id FROM (
    SELECT
      id,
      ROW_NUMBER() OVER (
        PARTITION BY company_id, csv_submission_id, lower(trim(regexp_replace(evidence_quote, '\s+', ' ', 'g')))
        ORDER BY confidence_score DESC NULLS LAST, created_at ASC
      ) AS rn
    FROM evidence
    WHERE csv_submission_id IS NOT NULL
      AND evidence_quote IS NOT NULL
  ) ranked
  WHERE rn > 1
);

-- ============================================================================
-- Phase 2: Update insight cluster frequency counts after removing duplicates
-- ============================================================================

-- Recompute evidence_count for all insight clusters that may have been affected
UPDATE insights SET
  evidence_count = sub.cnt,
  updated_at = NOW()
FROM (
  SELECT insight_id, COUNT(*) AS cnt
  FROM evidence
  WHERE insight_id IS NOT NULL
  GROUP BY insight_id
) sub
WHERE insights.id = sub.insight_id
  AND insights.evidence_count != sub.cnt;

-- ============================================================================
-- Phase 3: Add preventive unique indexes on normalized evidence_quote per source
-- ============================================================================

-- Helper function: normalize evidence quote for deduplication index
-- Lowercases, trims, and collapses whitespace
CREATE OR REPLACE FUNCTION normalize_evidence_quote(quote text)
RETURNS text
LANGUAGE sql
IMMUTABLE
PARALLEL SAFE
AS $$
  SELECT lower(trim(regexp_replace(quote, '\s+', ' ', 'g')));
$$;

-- Partial unique index for call-sourced evidence (prevents same quote from same call)
CREATE UNIQUE INDEX IF NOT EXISTS idx_evidence_call_quote_dedup
  ON evidence(company_id, call_id, normalize_evidence_quote(evidence_quote))
  WHERE call_id IS NOT NULL AND evidence_quote IS NOT NULL;

-- Partial unique index for form-sourced evidence
CREATE UNIQUE INDEX IF NOT EXISTS idx_evidence_form_quote_dedup
  ON evidence(company_id, form_submission_id, normalize_evidence_quote(evidence_quote))
  WHERE form_submission_id IS NOT NULL AND evidence_quote IS NOT NULL;

-- Partial unique index for sheet-sourced evidence
CREATE UNIQUE INDEX IF NOT EXISTS idx_evidence_sheet_quote_dedup
  ON evidence(company_id, sheet_submission_id, normalize_evidence_quote(evidence_quote))
  WHERE sheet_submission_id IS NOT NULL AND evidence_quote IS NOT NULL;

-- Partial unique index for CSV-sourced evidence
CREATE UNIQUE INDEX IF NOT EXISTS idx_evidence_csv_quote_dedup
  ON evidence(company_id, csv_submission_id, normalize_evidence_quote(evidence_quote))
  WHERE csv_submission_id IS NOT NULL AND evidence_quote IS NOT NULL;
