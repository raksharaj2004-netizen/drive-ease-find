REVOKE EXECUTE ON FUNCTION public.has_role(UUID, public.app_role) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.has_role(UUID, public.app_role) FROM anon;
REVOKE EXECUTE ON FUNCTION public.has_role(UUID, public.app_role) FROM authenticated;

UPDATE storage.buckets
SET public = false
WHERE id = 'parking-photos';

DROP POLICY IF EXISTS "Parking photos are publicly accessible" ON storage.objects;

CREATE POLICY "Signed in users can view parking photos"
ON storage.objects FOR SELECT TO authenticated
USING (bucket_id = 'parking-photos');