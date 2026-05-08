UPDATE storage.buckets SET public = true WHERE id = 'parking-photos';

-- Public can read parking photos
DROP POLICY IF EXISTS "Public can view parking photos" ON storage.objects;
CREATE POLICY "Public can view parking photos"
ON storage.objects FOR SELECT
USING (bucket_id = 'parking-photos');

-- Demo helper: any signed-in user can claim admin (DEMO ONLY).
CREATE OR REPLACE FUNCTION public.claim_admin_role()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Must be signed in';
  END IF;
  INSERT INTO public.user_roles (user_id, role)
  VALUES (auth.uid(), 'admin')
  ON CONFLICT (user_id, role) DO NOTHING;
END;
$$;

GRANT EXECUTE ON FUNCTION public.claim_admin_role() TO authenticated;