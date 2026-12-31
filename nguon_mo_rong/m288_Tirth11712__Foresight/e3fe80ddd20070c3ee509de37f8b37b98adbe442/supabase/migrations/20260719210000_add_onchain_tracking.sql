-- Add on-chain tracking to markets
ALTER TABLE public.markets ADD COLUMN IF NOT EXISTS onchain_id INTEGER;
ALTER TABLE public.markets ADD COLUMN IF NOT EXISTS onchain_tx_hash TEXT;
ALTER TABLE public.markets ADD COLUMN IF NOT EXISTS last_synced_at TIMESTAMPTZ;

-- Add on-chain tracking to trades
ALTER TABLE public.trades ADD COLUMN IF NOT EXISTS onchain_tx_hash TEXT;
ALTER TABLE public.trades ADD COLUMN IF NOT EXISTS onchain_synced BOOLEAN NOT NULL DEFAULT false;

-- Add encrypted balance and eERC public key to profiles
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS eerc_public_key TEXT;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS encrypted_balance TEXT;

-- Index for synced status
CREATE INDEX IF NOT EXISTS trades_onchain_synced_idx ON public.trades(onchain_synced) WHERE onchain_synced = false;
