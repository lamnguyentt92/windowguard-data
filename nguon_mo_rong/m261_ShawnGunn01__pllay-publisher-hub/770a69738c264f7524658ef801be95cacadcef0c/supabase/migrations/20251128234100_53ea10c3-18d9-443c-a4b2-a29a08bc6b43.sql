-- Create notifications table
CREATE TABLE public.notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  type TEXT NOT NULL CHECK (type IN ('KYC_EVENT', 'WEBHOOK_FAILURE', 'API_HEALTH', 'COMPLIANCE_EVENT', 'SYSTEM')),
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  severity TEXT NOT NULL DEFAULT 'INFO' CHECK (severity IN ('INFO', 'WARN', 'ERROR')),
  is_read BOOLEAN NOT NULL DEFAULT false,
  recipient_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  publisher_id UUID REFERENCES public.publishers(id) ON DELETE CASCADE,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

-- Users can view their own notifications or global notifications (null recipient_id)
CREATE POLICY "Users can view own notifications"
  ON public.notifications
  FOR SELECT
  USING (
    recipient_id = auth.uid() OR 
    recipient_id IS NULL OR
    has_role(auth.uid(), 'super_admin'::app_role)
  );

-- Users can mark their own notifications as read
CREATE POLICY "Users can update own notifications"
  ON public.notifications
  FOR UPDATE
  USING (recipient_id = auth.uid())
  WITH CHECK (recipient_id = auth.uid());

-- Admins and moderators can insert notifications
CREATE POLICY "Admins can insert notifications"
  ON public.notifications
  FOR INSERT
  WITH CHECK (
    has_role(auth.uid(), 'admin'::app_role) OR 
    has_role(auth.uid(), 'moderator'::app_role)
  );

-- Admins can delete notifications
CREATE POLICY "Admins can delete notifications"
  ON public.notifications
  FOR DELETE
  USING (
    has_role(auth.uid(), 'admin'::app_role) OR 
    recipient_id = auth.uid()
  );

-- Create indexes for performance
CREATE INDEX idx_notifications_recipient_id ON public.notifications(recipient_id);
CREATE INDEX idx_notifications_created_at ON public.notifications(created_at DESC);
CREATE INDEX idx_notifications_is_read ON public.notifications(is_read) WHERE is_read = false;
CREATE INDEX idx_notifications_publisher_id ON public.notifications(publisher_id);