# Sample Event Images

**Purpose:** Documentation for sample event images to be uploaded to Supabase Storage

**Run ID:** e2e_20260605_golden_001

---

## Image Specifications

### Storage Path Pattern
```
event_images/e2e/{e2e_run_id}/{image_name}
```

### Required Images

#### 1. Networking Dinner Image
- **Path:** `event_images/e2e/e2e_20260605_golden_001/networking_dinner.jpg`
- **Event:** Alumni Networking Dinner
- **Dimensions:** 1200x630 (recommended)
- **Format:** JPG
- **Description:** Professional networking event with people mingling at a dinner venue
- **Alt Text:** Alumni networking dinner event at Bangalore Grand Hotel

#### 2. Tech Talk AI/ML Image
- **Path:** `event_images/e2e/e2e_20260605_golden_001/tech_talk_ai_ml.jpg`
- **Event:** Tech Talk: AI/ML
- **Dimensions:** 1200x630 (recommended)
- **Format:** JPG
- **Description:** Technology presentation with AI/ML visuals, speaker on stage
- **Alt Text:** Tech talk on Artificial Intelligence and Machine Learning

#### 3. Career Fair Image
- **Path:** `event_images/e2e/e2e_20260605_golden_001/career_fair.jpg`
- **Dimensions:** 1200x630 (recommended)
- **Format:** JPG
- **Description:** Career fair with booths, recruiters, and job seekers
- **Alt Text:** Annual career fair at Alumni University Convention Center

---

## Group Images

### Storage Path Pattern
```
group_images/e2e/{e2e_run_id}/{image_name}
```

### Required Images

#### 1. Tech Discussion Forum Image
- **Path:** `group_images/e2e/e2e_20260605_golden_001/tech_discussion_forum.jpg`
- **Group:** Tech Discussion Forum
- **Dimensions:** 1200x630 (recommended)
- **Format:** JPG
- **Description:** Technology discussion with diverse group of people
- **Alt Text:** Tech Discussion Forum group banner

#### 2. Mentorship Circle Image
- **Path:** `group_images/e2e/e2e_20260605_golden_001/mentorship_circle.jpg`
- **Group:** Mentorship Circle
- **Dimensions:** 1200x630 (recommended)
- **Format:** JPG
- **Description:** Mentor and mentee in conversation, professional setting
- **Alt Text:** Mentorship Circle group banner

---

## Image Upload Instructions

### Using Supabase Dashboard

1. Navigate to Storage in Supabase dashboard
2. Create bucket `event_images` if not exists
3. Create bucket `group_images` if not exists
4. Set bucket policies to allow authenticated users to upload
5. Upload images to respective paths

### Using Supabase CLI

```bash
# Upload event images
supabase storage upload --bucket event_images --path event_images/e2e/e2e_20260605_golden_001/networking_dinner.jpg ./networking_dinner.jpg
supabase storage upload --bucket event_images --path event_images/e2e/e2e_20260605_golden_001/tech_talk_ai_ml.jpg ./tech_talk_ai_ml.jpg
supabase storage upload --bucket event_images --path event_images/e2e/e2e_20260605_golden_001/career_fair.jpg ./career_fair.jpg

# Upload group images
supabase storage upload --bucket group_images --path group_images/e2e/e2e_20260605_golden_001/tech_discussion_forum.jpg ./tech_discussion_forum.jpg
supabase storage upload --bucket group_images --path group_images/e2e/e2e_20260605_golden_001/mentorship_circle.jpg ./mentorship_circle.jpg
```

### Using SQL

```sql
-- Upload images via storage API (requires signed URLs)
-- This is typically done via frontend or backend, not directly in SQL
```

---

## Placeholder Images

For testing purposes, you can use placeholder images from services like:

- **Unsplash:** https://source.unsplash.com/1200x630/?{keyword}
- **Lorem Picsum:** https://picsum.photos/1200/630
- **Placehold.co:** https://placehold.co/1200x630

### Example Placeholder URLs

```sql
-- Update events with placeholder image URLs
UPDATE public.events 
SET image_url = 'https://images.unsplash.com/photo-1511578314322-379afb476865?w=1200&h=630&fit=crop'
WHERE title = 'Alumni Networking Dinner' AND e2e_run_id = 'e2e_20260605_golden_001';

UPDATE public.events 
SET image_url = 'https://images.unsplash.com/photo-1485827404703-89b55fcc595e?w=1200&h=630&fit=crop'
WHERE title = 'Tech Talk: AI/ML' AND e2e_run_id = 'e2e_20260605_golden_001';

UPDATE public.events 
SET image_url = 'https://images.unsplash.com/photo-1542744173-8e7e53415bb0?w=1200&h=630&fit=crop'
WHERE title = 'Career Fair' AND e2e_run_id = 'e2e_20260605_golden_001';

-- Update groups with placeholder image URLs
UPDATE public.groups 
SET image_url = 'https://images.unsplash.com/photo-1522071820081-009f0129c71c?w=1200&h=630&fit=crop'
WHERE name = 'Tech Discussion Forum' AND e2e_run_id = 'e2e_20260605_golden_001';

UPDATE public.groups 
SET image_url = 'https://images.unsplash.com/photo-1517486808906-6ca8b3f04846?w=1200&h=630&fit=crop'
WHERE name = 'Mentorship Circle' AND e2e_run_id = 'e2e_20260605_golden_001';
```

---

## Image Cleanup

To clean up test images after testing:

```sql
-- Update events to remove image URLs
UPDATE public.events 
SET image_url = NULL 
WHERE e2e_run_id = 'e2e_20260605_golden_001';

-- Update groups to remove image URLs
UPDATE public.groups 
SET image_url = NULL 
WHERE e2e_run_id = 'e2e_20260605_golden_001';

-- Delete images from storage (via Supabase Dashboard or CLI)
supabase storage rm --bucket event_images event_images/e2e/e2e_20260605_golden_001
supabase storage rm --bucket group_images group_images/e2e/e2e_20260605_golden_001
```

---

## Notes

- Images should be optimized for web (JPG, WebP)
- Recommended size: 1200x630 (16:9 aspect ratio)
- Max file size: 5MB
- Use descriptive alt text for accessibility
- Ensure images are appropriate for professional context
