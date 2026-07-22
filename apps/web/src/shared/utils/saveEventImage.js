import { stripExifAndResize } from '../../utils/imageProcessing';

export async function saveEventImage({ supabase, eventId, file, oldPath }) {
  const BUCKET = 'event-images';

  // Use the real Supabase Auth user id (JWT sub), never profiles.id,
  // created_by, currentUser.id from app context, or event owner id.
  const { data: authData } = await supabase.auth.getUser();
  const authUserId = authData?.user?.id;
  if (!authUserId) {
    throw new Error('Could not resolve authenticated user identity for storage upload.');
  }

  // Resolve tenant_id for tenant-prefixed storage path (security: cross-tenant isolation)
  const { data: profileData } = await supabase
    .from('profiles')
    .select('tenant_id')
    .eq('id', authUserId)
    .maybeSingle();
  const tenantId = profileData?.tenant_id || authUserId; // fallback to userId if tenant unset

  // Strip EXIF metadata before upload (privacy)
  const processedFile = await stripExifAndResize(file);

  const ext = (() => {
    const m = (processedFile?.type || '').toLowerCase();
    if (m.includes('png')) return 'png';
    if (m.includes('webp')) return 'webp';
    if (m.includes('jpeg') || m.includes('jpg')) return 'jpg';
    if (m.includes('avif')) return 'avif';
    return (processedFile?.name?.split('.').pop() || 'bin').toLowerCase();
  })();

  // Tenant-prefixed path: {tenant_id}/events/{event_id}/{timestamp}.{ext}
  const objectPath = `${tenantId}/events/${eventId}/${Date.now()}.${ext}`;

  // upsert: false because filenames are already unique (timestamped).
  // upsert: true requires SELECT + UPDATE policies which event-images lacks.
  const { error: upErr } = await supabase.storage
    .from(BUCKET)
    .upload(objectPath, processedFile, {
      upsert: false,
      contentType: processedFile?.type || `image/${ext}`,
      cacheControl: '31536000',
    });
  if (upErr) throw upErr;

  const { data: pub } = supabase.storage.from(BUCKET).getPublicUrl(objectPath);
  const publicUrl = pub?.publicUrl;

  const { error: dbErr } = await supabase
    .from('events')
    .update({ featured_image_url: publicUrl, featured_image_path: objectPath })
    .eq('id', eventId);

  if (dbErr) {
    await supabase.storage.from(BUCKET).remove([objectPath]).catch(() => {});
    throw dbErr;
  }

  if (oldPath && oldPath !== objectPath && !oldPath.startsWith('defaults/')) {
    await supabase.storage.from(BUCKET).remove([oldPath]).catch(() => {});
  }

  return { publicUrl, objectPath };
}
