-- FIX: Prevent duplicate briefs from cron race conditions.
-- If two cron invocations fire simultaneously, both might pass the
-- "existing brief?" check before either has written. This constraint
-- makes the second INSERT fail cleanly instead of creating ghost duplicates.
--
-- The error is caught and logged in runBriefTrigger() — no user-visible impact.

ALTER TABLE briefs
  ADD CONSTRAINT briefs_meeting_id_unique UNIQUE (meeting_id);
