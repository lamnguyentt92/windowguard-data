-- Create transaction type enum
CREATE TYPE public.transaction_type AS ENUM (
  'deposit',
  'withdrawal',
  'wager_entry',
  'wager_payout',
  'bonus',
  'refund',
  'adjustment'
);

-- Create transaction status enum
CREATE TYPE public.transaction_status AS ENUM (
  'pending',
  'completed',
  'failed',
  'cancelled'
);

-- Create withdrawal status enum
CREATE TYPE public.withdrawal_status AS ENUM (
  'pending',
  'under_review',
  'approved',
  'processing',
  'completed',
  'rejected',
  'cancelled'
);

-- Create payment method enum
CREATE TYPE public.payment_method AS ENUM (
  'bank_transfer',
  'paypal',
  'crypto',
  'card',
  'other'
);

-- Player Wallets table
CREATE TABLE public.player_wallets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id TEXT UNIQUE NOT NULL,
  balance_tokens INTEGER NOT NULL DEFAULT 0,
  pending_withdrawal_tokens INTEGER NOT NULL DEFAULT 0,
  lifetime_deposits INTEGER NOT NULL DEFAULT 0,
  lifetime_withdrawals INTEGER NOT NULL DEFAULT 0,
  lifetime_wagered INTEGER NOT NULL DEFAULT 0,
  lifetime_winnings INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  CONSTRAINT positive_balance CHECK (balance_tokens >= 0),
  CONSTRAINT positive_pending CHECK (pending_withdrawal_tokens >= 0)
);

ALTER TABLE public.player_wallets ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Admins and moderators can view all wallets"
  ON public.player_wallets FOR SELECT
  TO authenticated
  USING (public.has_role(auth.uid(), 'admin') OR public.has_role(auth.uid(), 'moderator'));

CREATE POLICY "Admins and moderators can update wallets"
  ON public.player_wallets FOR UPDATE
  TO authenticated
  USING (public.has_role(auth.uid(), 'admin') OR public.has_role(auth.uid(), 'moderator'));

-- Transactions table
CREATE TABLE public.transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id TEXT NOT NULL,
  transaction_type public.transaction_type NOT NULL,
  amount_tokens INTEGER NOT NULL,
  status public.transaction_status DEFAULT 'pending',
  reference_id TEXT,
  description TEXT,
  metadata JSONB,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  completed_at TIMESTAMP WITH TIME ZONE
);

ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Admins and moderators can view all transactions"
  ON public.transactions FOR SELECT
  TO authenticated
  USING (public.has_role(auth.uid(), 'admin') OR public.has_role(auth.uid(), 'moderator'));

CREATE POLICY "Admins and moderators can insert transactions"
  ON public.transactions FOR INSERT
  TO authenticated
  WITH CHECK (public.has_role(auth.uid(), 'admin') OR public.has_role(auth.uid(), 'moderator'));

-- Withdrawal Requests table
CREATE TABLE public.withdrawal_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id TEXT NOT NULL,
  amount_tokens INTEGER NOT NULL,
  amount_usd DECIMAL(10, 2),
  status public.withdrawal_status DEFAULT 'pending',
  payment_method public.payment_method NOT NULL,
  payment_details JSONB,
  notes TEXT,
  reviewer_id UUID REFERENCES auth.users(id),
  review_notes TEXT,
  rejection_reason TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  reviewed_at TIMESTAMP WITH TIME ZONE,
  completed_at TIMESTAMP WITH TIME ZONE,
  CONSTRAINT positive_amount CHECK (amount_tokens > 0)
);

ALTER TABLE public.withdrawal_requests ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Admins and moderators can view all withdrawal requests"
  ON public.withdrawal_requests FOR SELECT
  TO authenticated
  USING (public.has_role(auth.uid(), 'admin') OR public.has_role(auth.uid(), 'moderator'));

CREATE POLICY "Admins and moderators can update withdrawal requests"
  ON public.withdrawal_requests FOR UPDATE
  TO authenticated
  USING (public.has_role(auth.uid(), 'admin') OR public.has_role(auth.uid(), 'moderator'));

-- Withdrawal audit log
CREATE TABLE public.withdrawal_audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  withdrawal_request_id UUID REFERENCES public.withdrawal_requests(id) ON DELETE CASCADE NOT NULL,
  action TEXT NOT NULL,
  performed_by UUID REFERENCES auth.users(id) NOT NULL,
  old_status public.withdrawal_status,
  new_status public.withdrawal_status,
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

ALTER TABLE public.withdrawal_audit_log ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Admins and moderators can view withdrawal audit log"
  ON public.withdrawal_audit_log FOR SELECT
  TO authenticated
  USING (public.has_role(auth.uid(), 'admin') OR public.has_role(auth.uid(), 'moderator'));

-- Trigger for player_wallets updated_at
CREATE TRIGGER update_player_wallets_updated_at
  BEFORE UPDATE ON public.player_wallets
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

-- Trigger for withdrawal_requests updated_at
CREATE TRIGGER update_withdrawal_requests_updated_at
  BEFORE UPDATE ON public.withdrawal_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

-- Trigger function to log withdrawal status changes
CREATE OR REPLACE FUNCTION public.log_withdrawal_status_change()
RETURNS TRIGGER AS $$
BEGIN
  IF OLD.status IS DISTINCT FROM NEW.status THEN
    INSERT INTO public.withdrawal_audit_log (
      withdrawal_request_id,
      action,
      performed_by,
      old_status,
      new_status,
      notes
    ) VALUES (
      NEW.id,
      'status_change',
      NEW.reviewer_id,
      OLD.status,
      NEW.status,
      NEW.review_notes
    );
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER withdrawal_status_change_trigger
  AFTER UPDATE ON public.withdrawal_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.log_withdrawal_status_change();

-- Create indexes for performance
CREATE INDEX idx_player_wallets_player_id ON public.player_wallets(player_id);
CREATE INDEX idx_transactions_player_id ON public.transactions(player_id);
CREATE INDEX idx_transactions_type ON public.transactions(transaction_type);
CREATE INDEX idx_transactions_status ON public.transactions(status);
CREATE INDEX idx_transactions_created_at ON public.transactions(created_at DESC);
CREATE INDEX idx_withdrawal_requests_player_id ON public.withdrawal_requests(player_id);
CREATE INDEX idx_withdrawal_requests_status ON public.withdrawal_requests(status);
CREATE INDEX idx_withdrawal_requests_created_at ON public.withdrawal_requests(created_at DESC);