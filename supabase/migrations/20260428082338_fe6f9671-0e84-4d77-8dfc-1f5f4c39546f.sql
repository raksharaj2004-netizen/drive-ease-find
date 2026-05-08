CREATE POLICY "Users can choose driver or owner role"
ON public.user_roles FOR INSERT TO authenticated
WITH CHECK (auth.uid() = user_id AND role IN ('driver', 'owner'));

CREATE POLICY "Users can remove their own driver or owner role"
ON public.user_roles FOR DELETE TO authenticated
USING (auth.uid() = user_id AND role IN ('driver', 'owner'));