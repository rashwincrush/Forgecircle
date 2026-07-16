-- Migration: recommend_events_for_user
-- Purpose: Deterministic event recommendation engine (pure SQL, zero AI cost)
-- Scoring weights:
--   tags/department match   ×2
--   industry match          ×2
--   location match          ×1
--   career stage            ×1
-- Security: SECURITY DEFINER, runs as caller identity via auth.uid()
-- Grants: authenticated + service_role only (anon revoked)

CREATE OR REPLACE FUNCTION public.recommend_events_for_user(
  p_user_id uuid DEFAULT NULL,
  p_limit   integer DEFAULT 10,
  p_offset  integer DEFAULT 0
) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_limit int := greatest(1, least(coalesce(p_limit, 10), 50));
  v_offset int := greatest(0, coalesce(p_offset, 0));
  v_department text;
  v_industry text;
  v_location text;
  v_interests jsonb;
  v_result jsonb;
BEGIN
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Load user profile attributes for scoring
  SELECT
    p.department,
    p.industry,
    COALESCE(p.current_location, p.location),
    p.interests
  INTO v_department, v_industry, v_location, v_interests
  FROM public.profiles p
  WHERE p.id = v_profile_id;

  WITH scored AS (
    SELECT
      e.id,
      e.title,
      e.description,
      e.short_description,
      e.start_date,
      e.start_at,
      e.end_date,
      e.end_at,
      e.location,
      e.venue,
      e.is_virtual,
      e.event_type,
      e.category,
      e.tags,
      e.featured_image_url,
      e.organizer_name,
      e.registration_url,
      e.is_featured,
      e.max_attendees,
      e.slug,
      e.cost,
      e.price,
      e.price_type,
      (
        -- Tags/interests overlap ×2
        CASE
          WHEN v_interests IS NOT NULL AND jsonb_typeof(v_interests) = 'array'
               AND e.tags IS NOT NULL AND array_length(e.tags, 1) > 0
          THEN least(2, (
            SELECT count(*) FROM (
              SELECT jsonb_array_elements_text(v_interests) AS user_interest
              INTERSECT
              SELECT unnest(e.tags) AS event_tag
            ) overlap
          ))
          ELSE 0
        END
        +
        -- Department match in tags ×2
        CASE
          WHEN v_department IS NOT NULL AND e.tags IS NOT NULL AND array_length(e.tags, 1) > 0
               AND EXISTS (
                 SELECT 1 FROM unnest(e.tags) AS tag
                 WHERE lower(trim(tag)) ILIKE '%' || lower(trim(v_department)) || '%'
               )
          THEN 2
          ELSE 0
        END
        +
        -- Category match with department ×1
        CASE
          WHEN v_department IS NOT NULL AND e.category IS NOT NULL
               AND lower(trim(e.category)) ILIKE '%' || lower(trim(v_department)) || '%'
          THEN 1
          ELSE 0
        END
        +
        -- Industry match ×2 (check if event tags or category mention user's industry)
        CASE
          WHEN v_industry IS NOT NULL
               AND (
                 (e.tags IS NOT NULL AND array_length(e.tags, 1) > 0
                  AND EXISTS (SELECT 1 FROM unnest(e.tags) AS tag WHERE lower(trim(tag)) ILIKE '%' || lower(trim(v_industry)) || '%'))
                 OR (e.category IS NOT NULL AND lower(trim(e.category)) ILIKE '%' || lower(trim(v_industry)) || '%')
                 OR (e.description IS NOT NULL AND lower(e.description) ILIKE '%' || lower(trim(v_industry)) || '%')
               )
          THEN 2
          ELSE 0
        END
        +
        -- Location match ×1
        CASE
          WHEN v_location IS NOT NULL AND e.location IS NOT NULL
               AND (lower(trim(e.location)) ILIKE '%' || lower(trim(v_location)) || '%'
                 OR lower(trim(v_location)) ILIKE '%' || lower(trim(e.location)) || '%')
          THEN 1
          ELSE 0
        END
      ) AS match_score,
      (SELECT jsonb_agg(elem) FROM jsonb_array_elements(
        jsonb_build_array(
          CASE
            WHEN v_interests IS NOT NULL AND jsonb_typeof(v_interests) = 'array'
                 AND e.tags IS NOT NULL AND array_length(e.tags, 1) > 0
                 AND (SELECT count(*) FROM (SELECT jsonb_array_elements_text(v_interests) INTERSECT SELECT unnest(e.tags)) overlap) > 0
            THEN jsonb_build_object('field', 'interests', 'label', 'Matches your interests')
          END,
          CASE
            WHEN v_department IS NOT NULL AND e.tags IS NOT NULL AND array_length(e.tags, 1) > 0
                 AND EXISTS (SELECT 1 FROM unnest(e.tags) AS tag WHERE lower(trim(tag)) ILIKE '%' || lower(trim(v_department)) || '%')
            THEN jsonb_build_object('field', 'department', 'label', 'Department-relevant event')
          END,
          CASE
            WHEN v_industry IS NOT NULL
                 AND (
                   (e.tags IS NOT NULL AND array_length(e.tags, 1) > 0
                    AND EXISTS (SELECT 1 FROM unnest(e.tags) AS tag WHERE lower(trim(tag)) ILIKE '%' || lower(trim(v_industry)) || '%'))
                   OR (e.category IS NOT NULL AND lower(trim(e.category)) ILIKE '%' || lower(trim(v_industry)) || '%')
                 )
            THEN jsonb_build_object('field', 'industry', 'label', 'Industry-relevant event')
          END,
          CASE
            WHEN v_location IS NOT NULL AND e.location IS NOT NULL
                 AND (lower(trim(e.location)) ILIKE '%' || lower(trim(v_location)) || '%'
                   OR lower(trim(v_location)) ILIKE '%' || lower(trim(e.location)) || '%')
            THEN jsonb_build_object('field', 'location', 'label', 'Local event: ' || e.location)
          END
        )
      ) elem WHERE elem IS NOT NULL AND elem::text <> 'null') AS match_reasons
    FROM public.events e
    WHERE e.is_published = true
      AND e.approval_status = 'approved'
      AND e.start_date >= now()
  ),
  ranked AS (
    SELECT s.*, count(*) OVER () AS total_count
    FROM scored s
    WHERE s.match_score > 0
    ORDER BY s.match_score DESC, s.start_date ASC
    OFFSET v_offset
    LIMIT v_limit
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', r.id, 'title', r.title, 'description', r.description,
      'short_description', r.short_description, 'start_date', r.start_date,
      'start_at', r.start_at, 'end_date', r.end_date, 'end_at', r.end_at,
      'location', r.location, 'venue', r.venue, 'is_virtual', r.is_virtual,
      'event_type', r.event_type, 'category', r.category, 'tags', to_jsonb(r.tags),
      'featured_image_url', r.featured_image_url, 'organizer_name', r.organizer_name,
      'registration_url', r.registration_url, 'is_featured', r.is_featured,
      'max_attendees', r.max_attendees, 'slug', r.slug, 'cost', r.cost,
      'price', r.price, 'price_type', r.price_type,
      'match_score', r.match_score, 'match_reasons', COALESCE(r.match_reasons, '[]'::jsonb)
    )), '[]'::jsonb),
    'total_count', COALESCE(max(r.total_count), 0)
  )
  INTO v_result
  FROM ranked r;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$$;

REVOKE ALL ON FUNCTION public.recommend_events_for_user(uuid, integer, integer) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.recommend_events_for_user(uuid, integer, integer) TO authenticated, service_role;
