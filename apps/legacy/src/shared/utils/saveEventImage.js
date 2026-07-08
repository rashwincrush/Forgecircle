export async function saveEventImage({ supabase, eventId, file, oldPath }) {
  const BUCKET = 'event-images';

  // Use the real Supabase Auth user id (JWT sub), never profiles.id,
  // created_by, currentUser.id from app context, or event owner id.
  const { data: authData } = await supabase.auth.getUser();
  const authUserId = authData?.user?.id;
  if (!authUserId) {
    throw new Error('Could not resolve authenticated user identity for storage upload.');
  }

  const ext = (() => {
    const m = (file?.type || '').toLowerCase();
    if (m.includes('png')) return 'png';
    if (m.includes('webp')) return 'webp';
    if (m.includes('jpeg') || m.includes('jpg')) return 'jpg';
    if (m.includes('avif')) return 'avif';
    return (file?.name?.split('.').pop() || 'bin').toLowerCase();
  })();

  const objectPath = `${authUserId}/${eventId}-${Date.now()}.${ext}`;

  // eslint-disable-next-line no-console
  console.log('[saveEventImage] Upload identity check:', { authUserId, objectPath });

  // upsert: false because filenames are already unique (timestamped).
  // upsert: true requires SELECT + UPDATE policies which event-images lacks.
  const { error: upErr } = await supabase.storage
    .from(BUCKET)
    .upload(objectPath, file, {
      upsert: false,
      contentType: file?.type || `image/${ext}`,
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
