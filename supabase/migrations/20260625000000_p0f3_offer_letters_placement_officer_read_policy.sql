-- ---------------------------------------------------------------------------
-- P0F3: Allow placement officers to read placement offers
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS offer_letters_read_placement_officer ON public.offer_letters;
CREATE POLICY offer_letters_read_placement_officer
  ON public.offer_letters
  FOR SELECT
  USING (
    offer_source = 'placement_admin'
    AND public.fc_is_placement_admin()
  );
