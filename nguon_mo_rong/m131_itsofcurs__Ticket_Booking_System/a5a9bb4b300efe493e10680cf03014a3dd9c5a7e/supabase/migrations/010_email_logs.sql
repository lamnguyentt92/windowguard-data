-- ============================================================
-- Migration 010: Email Logs
-- Every email attempt (sent or failed) is logged here.
-- Email failures never affect booking/offer state.
-- ============================================================

CREATE TABLE IF NOT EXISTS email_logs (
  id              UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  recipient_email TEXT          NOT NULL,
  email_type      TEXT          NOT NULL,  -- 'booking_confirmation' | 'waitlist_offer' | 'cancellation'
  related_id      UUID,                    -- booking_id or offer_id
  status          email_status  NOT NULL DEFAULT 'sent',
  resend_id       TEXT,                    -- Resend message ID for tracking
  error_message   TEXT,
  created_at      TIMESTAMPTZ   NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_email_logs_recipient ON email_logs(recipient_email);
CREATE INDEX IF NOT EXISTS idx_email_logs_type      ON email_logs(email_type);
CREATE INDEX IF NOT EXISTS idx_email_logs_related   ON email_logs(related_id) WHERE related_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_email_logs_status    ON email_logs(status);
