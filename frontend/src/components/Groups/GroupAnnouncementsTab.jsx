import React, { useState, useEffect, useCallback, useRef } from 'react';
import { useFocusTrap } from '../../hooks/useFocusTrap';
import { toast } from 'react-hot-toast';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import { useAnnouncementReads } from '../../hooks/useAnnouncementReads';
import { Skeleton } from '../ui/skeleton';
import { DeleteConfirmationDialog } from '../shared/ConfirmationDialog';
import {
  Newspaper, Plus, X, Loader2, Trash2, AlertCircle, Megaphone, Star, Clock, Lock,
  Image as ImageIcon, Edit2, MoreHorizontal, Eye, EyeOff, Sparkles, ChevronRight
} from 'lucide-react';
import { cn } from '../../lib/utils';
import { format } from 'date-fns';

/* ------------------------------------------------------------------ */
/*  Substack-model announcements — magazine cards, read tracking,     */
/*  featured sticky section, welcome template.                        */
/* ------------------------------------------------------------------ */

export default function GroupAnnouncementsTab({ groupId, isMember, isAdmin, isModerator, onCountChange }) {
  const { user } = useAuth();
  const { isRead, isNew, markAsRead, markAllAsRead, updateLastVisit } = useAnnouncementReads(user?.id);
  const [announcements, setAnnouncements] = useState([]);
  const [loading, setLoading] = useState(true);
  const [fetchError, setFetchError] = useState(null);
  const [showCreate, setShowCreate] = useState(false);
  const [editingItem, setEditingItem] = useState(null);
  const [saving, setSaving] = useState(false);
  const [openMenuId, setOpenMenuId] = useState(null);
  const [deleteDialogOpen, setDeleteDialogOpen] = useState(false);
  const [itemToDelete, setItemToDelete] = useState(null);
  const [deleteLoading, setDeleteLoading] = useState(false);
  const menuRef = useRef(null);

  // Form state
  const [title, setTitle] = useState('');
  const [excerpt, setExcerpt] = useState('');
  const [content, setContent] = useState('');
  const [isFeatured, setIsFeatured] = useState(false);
  const [status, setStatus] = useState('published');
  const [categoryId, setCategoryId] = useState('');
  const [imageFile, setImageFile] = useState(null);
  const [imagePreview, setImagePreview] = useState('');
  const [viewingItem, setViewingItem] = useState(null);

  const viewingModalRef = useRef(null);

  useFocusTrap(viewingModalRef, !!viewingItem, () => setViewingItem(null));

  useEffect(() => {
    if (!viewingItem) return;
    requestAnimationFrame(() => {
      const closeBtn = viewingModalRef.current?.querySelector('button[aria-label="Close announcement"]');
      if (closeBtn) closeBtn.focus();
    });
  }, [viewingItem]);

  const formRef = useRef(null);

  // Categories
  const [categories, setCategories] = useState([]);

  /* ------------------------ Data fetching -------------------------- */
  const fetchAnnouncements = useCallback(async () => {
    setLoading(true);
    setFetchError(null);
    try {
      const { data, error } = await supabase
        .from('news')
        .select(`
          id, title, slug, excerpt, content, featured, status, view_count, featured_image_url, featured_image_path,
          published_at, created_at, updated_at, category_id,
          author:author_id(id, full_name, avatar_url),
          category:category_id(id, name, slug)
        `)
        .eq('group_id', groupId)
        .eq('status', 'published')
        .order('featured', { ascending: false })
        .order('created_at', { ascending: false });

      if (error) throw error;
      const rows = data || [];
      setAnnouncements(rows);
      if (typeof onCountChange === 'function') {
        onCountChange(rows.length);
      }
    } catch (err) {
      const msg = err?.message || String(err);
      if (/column.*does not exist|relation.*does not exist/i.test(msg)) {
        setFetchError('Announcements feature is not yet enabled on the server. Please contact support.');
      } else {
        setFetchError('Failed to load announcements. Please try again later.');
      }
    } finally {
      setLoading(false);
    }
  }, [groupId, onCountChange]);

  useEffect(() => {
    if (isMember || isAdmin || isModerator) fetchAnnouncements();
  }, [fetchAnnouncements, isMember, isAdmin, isModerator]);

  // Fetch categories
  useEffect(() => {
    const fetchCategories = async () => {
      const { data, error } = await supabase
        .from('news_categories')
        .select('id, name, slug')
        .order('name');
      if (!error) setCategories(data || []);
    };
    fetchCategories();
  }, []);

  // Track visit time for "New" label
  useEffect(() => {
    if (!loading && (isMember || isAdmin || isModerator)) {
      updateLastVisit();
    }
  }, [loading, isMember, isAdmin, isModerator, updateLastVisit]);

  // Close overflow menu on outside click / Escape
  useEffect(() => {
    if (!openMenuId) return;
    const onClick = (e) => {
      if (menuRef.current && !menuRef.current.contains(e.target)) setOpenMenuId(null);
    };
    const onKey = (e) => { if (e.key === 'Escape') setOpenMenuId(null); };
    document.addEventListener('mousedown', onClick);
    document.addEventListener('keydown', onKey);
    return () => { document.removeEventListener('mousedown', onClick); document.removeEventListener('keydown', onKey); };
  }, [openMenuId]);

  /* ------------------------ CRUD handlers -------------------------- */
  const handleImageChange = (e) => {
    const file = e.target.files[0];
    if (!file) return;
    if (!file.type.startsWith('image/')) { toast.error('Please select an image file'); return; }
    if (file.size > 5 * 1024 * 1024) { toast.error('Image must be under 5MB'); return; }
    setImageFile(file);
    setImagePreview(URL.createObjectURL(file));
  };

  const resetForm = () => {
    setTitle(''); setExcerpt(''); setContent(''); setIsFeatured(false); setStatus('published'); setCategoryId('');
    setImageFile(null); setImagePreview(''); setEditingItem(null); setShowCreate(false);
  };

  const populateForm = (item) => {
    setTitle(item.title || ''); setExcerpt(item.excerpt || ''); setContent(item.content || '');
    setIsFeatured(item.featured || false); setStatus(item.status || 'published'); setCategoryId(item.category_id || '');
    setImagePreview(item.featured_image_url || ''); setImageFile(null);
    // Scroll form into view after state update
    setTimeout(() => {
      formRef.current?.scrollIntoView({ behavior: 'smooth', block: 'start' });
    }, 50);
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!title.trim() || !content.trim()) return;
    setSaving(true);
    try {
      if (editingItem) {
        const { error } = await supabase.from('news').update({
          title: title.trim(), excerpt: excerpt.trim() || null, content: content.trim(),
          featured: isFeatured, status, category_id: categoryId || null, updated_at: new Date().toISOString(),
        }).eq('id', editingItem.id);
        if (error) throw error;
        if (imageFile) {
          const BUCKET = 'news-images';
          const ext = (imageFile.name.split('.').pop() || 'jpg').toLowerCase();
          const objectPath = `${user.id}/${editingItem.id}/${Date.now()}.${ext}`;
          const { error: uploadError } = await supabase.storage.from(BUCKET).upload(objectPath, imageFile, {
            upsert: true, contentType: imageFile.type || `image/${ext}`, cacheControl: '31536000',
          });
          if (uploadError) throw uploadError;
          const { data: pub } = supabase.storage.from(BUCKET).getPublicUrl(objectPath);
          const { error: imgErr } = await supabase.from('news')
            .update({ featured_image_url: pub?.publicUrl || '', featured_image_path: objectPath })
            .eq('id', editingItem.id);
          if (imgErr) { await supabase.storage.from(BUCKET).remove([objectPath]); throw imgErr; }
          if (editingItem.featured_image_path && editingItem.featured_image_path !== objectPath) {
            await supabase.storage.from(BUCKET).remove([editingItem.featured_image_path]);
          }
        }
        toast.success('Announcement updated');
      } else {
        const baseSlug = title.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '').substring(0, 50);
        const slug = `${baseSlug}-${Date.now()}`;
        const { data: inserted, error } = await supabase.from('news').insert({
          title: title.trim(), slug,
          excerpt: excerpt.trim() || null, content: content.trim(), featured: isFeatured,
          status, category_id: categoryId || null, group_id: groupId, author_id: user.id,
          published_at: new Date().toISOString(),
        }).select('id').single();
        if (error) throw error;
        if (imageFile && inserted?.id) {
          const BUCKET = 'news-images';
          const ext = (imageFile.name.split('.').pop() || 'jpg').toLowerCase();
          const objectPath = `${user.id}/${inserted.id}/${Date.now()}.${ext}`;
          const { error: uploadError } = await supabase.storage.from(BUCKET).upload(objectPath, imageFile, {
            upsert: true, contentType: imageFile.type || `image/${ext}`, cacheControl: '31536000',
          });
          if (uploadError) throw uploadError;
          const { data: pub } = supabase.storage.from(BUCKET).getPublicUrl(objectPath);
          const { error: imgErr } = await supabase.from('news')
            .update({ featured_image_url: pub?.publicUrl || '', featured_image_path: objectPath })
            .eq('id', inserted.id);
          if (imgErr) { await supabase.storage.from(BUCKET).remove([objectPath]); throw imgErr; }
        }
        toast.success('Announcement posted');
      }
      resetForm(); fetchAnnouncements();
    } catch (err) { toast.error(err.message || 'Failed to save announcement'); }
    finally { setSaving(false); }
  };

  const handleDelete = (item) => {
    setItemToDelete(item);
    setDeleteDialogOpen(true);
  };

  const doDelete = async () => {
    if (!itemToDelete) return;
    setDeleteLoading(true);
    try {
      if (itemToDelete.featured_image_path) {
        await supabase.storage.from('news-images').remove([itemToDelete.featured_image_path]);
      }
      const { error } = await supabase.from('news').delete().eq('id', itemToDelete.id);
      if (error) throw error;
      toast.success('Announcement deleted');
      fetchAnnouncements();
    } catch {
      toast.error('Failed to delete');
    } finally {
      setDeleteLoading(false);
      setDeleteDialogOpen(false);
      setItemToDelete(null);
    }
  };

  const handleToggleFeatured = async (item) => {
    try {
      const { error } = await supabase.from('news').update({ featured: !item.featured }).eq('id', item.id);
      if (error) throw error;
      toast.success(item.featured ? 'Unmarked as featured' : 'Marked as featured');
      fetchAnnouncements();
    } catch { toast.error('Failed to update'); }
  };

  /* ------------------------ Render guards -------------------------- */
  if (!isMember && !isAdmin && !isModerator) {
    return (
      <div className="bg-white rounded-xl border border-gray-200 p-8 text-center">
        <Lock className="w-10 h-10 text-gray-400 mx-auto mb-3" />
        <p className="text-gray-600 font-medium">Join this group to see announcements.</p>
      </div>
    );
  }

  if (loading) {
    return (
      <div className="space-y-4 p-4">
        {[1, 2].map((i) => (
          <div key={i} className="bg-white rounded-lg border border-gray-200 p-5">
            <Skeleton className="h-40 w-full mb-3" />
            <Skeleton className="h-5 w-3/4 mb-3" />
            <Skeleton className="h-4 w-full mb-2" />
            <Skeleton className="h-4 w-2/3" />
          </div>
        ))}
      </div>
    );
  }

  /* ------------------------ Derived data ------------------------- */
  const featured = announcements.filter((a) => a.featured);
  const regular = announcements.filter((a) => !a.featured);
  const unreadIds = regular.filter((a) => !isRead(a.id)).map((a) => a.id);

  /* ---------------------------------------------------------------- */
  /*  Helper: single announcement card (magazine layout)               */
  /* ---------------------------------------------------------------- */
  const AnnouncementCard = ({ item, isFeaturedCard = false }) => {
    const read = isRead(item.id);
    const fresh = isNew(item);
    const menuOpen = openMenuId === item.id;
    const isBeingEdited = editingItem?.id === item.id;

    return (
      <article
        className={cn(
          'bg-white rounded-2xl border overflow-hidden transition-shadow hover:shadow-md',
          isFeaturedCard ? 'border-amber-200' : 'border-gray-200',
          isBeingEdited && 'ring-2 ring-ocean-400 ring-offset-2'
        )}
      >
        {/* Hero image — 16:9 magazine crop */}
        {item.featured_image_url ? (
          <div className="relative w-full aspect-[16/9] overflow-hidden">
            <img
              src={item.featured_image_url}
              alt={item.title}
              className="w-full h-full object-cover"
              loading="lazy"
            />
            {isFeaturedCard && (
              <div className="absolute top-3 left-3">
                <span className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full text-xs font-bold bg-amber-500 text-white shadow-sm">
                  <Star className="w-3 h-3" /> Featured
                </span>
              </div>
            )}
            {fresh && (
              <div className="absolute top-3 right-3">
                <span className="inline-flex items-center px-2 py-1 rounded-full text-xs font-bold bg-blue-600 text-white shadow-sm">
                  New
                </span>
              </div>
            )}
          </div>
        ) : (
          <div className="relative bg-gradient-to-br from-gray-50 to-gray-100 w-full aspect-[16/9] flex items-center justify-center">
            <Megaphone className="w-12 h-12 text-gray-300" />
            {isFeaturedCard && (
              <div className="absolute top-3 left-3">
                <span className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full text-xs font-bold bg-amber-500 text-white shadow-sm">
                  <Star className="w-3 h-3" /> Featured
                </span>
              </div>
            )}
            {fresh && (
              <div className="absolute top-3 right-3">
                <span className="inline-flex items-center px-2 py-1 rounded-full text-xs font-bold bg-blue-600 text-white shadow-sm">New</span>
              </div>
            )}
          </div>
        )}

        <div className="p-5">
          {/* Meta row: author + date + actions */}
          <div className="flex items-center justify-between mb-3">
            <div className="flex items-center gap-2 min-w-0">
              {item.author?.avatar_url ? (
                <img src={item.author.avatar_url} alt="" className="w-7 h-7 rounded-full object-cover border border-gray-100" />
              ) : (
                <div className="w-7 h-7 rounded-full bg-gray-100 flex items-center justify-center text-gray-400 text-xs font-bold">
                  {item.author?.full_name?.charAt(0) || 'A'}
                </div>
              )}
              <div className="min-w-0">
                <p className="text-xs font-semibold text-gray-900 truncate">{item.author?.full_name || 'Admin'}</p>
                <p className="text-[11px] text-gray-400">
                  {item.published_at ? format(new Date(item.published_at), 'MMM d, yyyy') : format(new Date(item.created_at), 'MMM d, yyyy')}
                </p>
              </div>
            </div>

            {/* Mark as read + overflow menu */}
            <div className="flex items-center gap-1 shrink-0">
              <button
                onClick={() => { if (!read) markAsRead(item.id); }}
                title={read ? 'Already read' : 'Mark as read'}
                className={cn(
                  'p-2 rounded-full transition-colors min-h-[36px] min-w-[36px] flex items-center justify-center',
                  read ? 'text-gray-300 cursor-default' : 'text-gray-400 hover:bg-gray-100 hover:text-gray-600'
                )}
                disabled={read}
              >
                {read ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
              </button>

              {(isAdmin || isModerator) && (
                <div className="relative" ref={menuOpen ? menuRef : null}>
                  <button
                    onClick={() => setOpenMenuId(menuOpen ? null : item.id)}
                    className="p-2 rounded-full text-gray-400 hover:bg-gray-100 hover:text-gray-600 transition-colors min-h-[36px] min-w-[36px] flex items-center justify-center"
                    aria-label="More options"
                    aria-expanded={menuOpen}
                  >
                    <MoreHorizontal className="w-4 h-4" />
                  </button>
                  {menuOpen && (
                    <div className="absolute right-0 top-full mt-1 w-44 bg-white rounded-xl border border-gray-200 shadow-lg z-20 py-1 overflow-hidden">
                      <button
                        onClick={() => { populateForm(item); setEditingItem(item); setOpenMenuId(null); }}
                        className="w-full flex items-center gap-2 px-3 py-2.5 text-sm text-gray-700 hover:bg-gray-50 transition-colors"
                      >
                        <Edit2 className="w-4 h-4 text-ocean-600" /> Edit
                      </button>
                      <button
                        onClick={() => { handleToggleFeatured(item); setOpenMenuId(null); }}
                        className="w-full flex items-center gap-2 px-3 py-2.5 text-sm text-gray-700 hover:bg-gray-50 transition-colors"
                      >
                        <Star className={cn('w-4 h-4', item.featured ? 'text-amber-500' : 'text-gray-400')} />
                        {item.featured ? 'Unpin from top' : 'Pin to top'}
                      </button>
                      <button
                        onClick={() => { handleDelete(item); setOpenMenuId(null); }}
                        className="w-full flex items-center gap-2 px-3 py-2.5 text-sm text-red-600 hover:bg-red-50 transition-colors"
                      >
                        <Trash2 className="w-4 h-4" /> Delete
                      </button>
                    </div>
                  )}
                </div>
              )}
            </div>
          </div>

          {/* Headline — clickable to open detail */}
          <button
            onClick={() => { markAsRead(item.id); setViewingItem(item); }}
            className="text-left w-full"
          >
            <h3 className={cn('text-lg font-bold text-gray-900 leading-snug mb-2 hover:text-ocean-700 transition-colors', !read && 'text-gray-900')}>
              {item.title}
            </h3>
          </button>

          {/* Category badge */}
          {item.category?.name && (
            <span className="inline-block px-2.5 py-0.5 bg-ocean-50 text-ocean-700 text-xs font-medium rounded-full mb-2">
              {item.category.name}
            </span>
          )}

          {/* Excerpt */}
          {item.excerpt && (
            <p className="text-gray-600 text-sm leading-relaxed line-clamp-3 mb-3">{item.excerpt}</p>
          )}

          {/* Content preview (only if no excerpt) */}
          {!item.excerpt && item.content && (
            <p className="text-gray-600 text-sm leading-relaxed line-clamp-3 mb-3">{item.content}</p>
          )}

          {/* Read-more link */}
          <button
            onClick={() => { markAsRead(item.id); setViewingItem(item); }}
            className="inline-flex items-center gap-1 text-sm font-semibold text-ocean-600 hover:text-ocean-700 transition-colors"
          >
            Read more <ChevronRight className="w-4 h-4" />
          </button>
        </div>
      </article>
    );
  };

  /* ---------------------------------------------------------------- */
  /*  Main render                                                       */
  /* ---------------------------------------------------------------- */
  const formOpen = showCreate || editingItem;

  return (
    <div className="space-y-6">
      {/* Header — always show New Announcement when no form is open */}
      <div className="flex items-center justify-between">
        <div />
        {(isAdmin || isModerator) && !formOpen && (
          <button
            onClick={() => {
              resetForm();
              setShowCreate(true);
              setTimeout(() => {
                formRef.current?.scrollIntoView({ behavior: 'smooth', block: 'start' });
              }, 50);
            }}
            className="inline-flex items-center gap-2 px-4 py-2.5 bg-ocean-600 text-white rounded-xl hover:bg-ocean-700 text-sm font-semibold transition-colors shadow-sm min-h-[44px]"
          >
            <Plus className="w-4 h-4" />
            New Announcement
          </button>
        )}
      </div>

      {/* Bulk "Mark all as read" for unread regular announcements */}
      {unreadIds.length > 0 && (
        <div className="flex items-center justify-between px-4 py-2 bg-blue-50 rounded-xl border border-blue-100">
          <p className="text-sm text-blue-800 font-medium">{unreadIds.length} new announcement{unreadIds.length > 1 ? 's' : ''}</p>
          <button
            onClick={() => markAllAsRead(unreadIds)}
            className="text-sm font-semibold text-blue-700 hover:text-blue-900 transition-colors"
          >
            Mark all as read
          </button>
        </div>
      )}

      {/* Fetch error */}
      {fetchError && (
        <div className="bg-red-50 border border-red-200 rounded-xl p-6 text-center">
          <AlertCircle className="w-8 h-8 text-red-500 mx-auto mb-2" />
          <p className="text-red-700 text-sm">{fetchError}</p>
          <button onClick={fetchAnnouncements} className="mt-3 px-4 py-2 bg-ocean-600 text-white rounded-lg text-sm font-medium hover:bg-ocean-700 transition-colors">
            Retry
          </button>
        </div>
      )}

      {/* Create / Edit form — AT THE TOP */}
      {formOpen && (isAdmin || isModerator) && (
        <div ref={formRef} className={cn(
          'bg-white rounded-xl border p-5 space-y-4',
          editingItem ? 'border-ocean-300 shadow-md' : 'border-gray-200'
        )}>
          {/* Form header */}
          <div className="flex items-center justify-between border-b border-gray-100 pb-3">
            <div className="flex items-center gap-2">
              {editingItem ? <Edit2 className="w-5 h-5 text-ocean-600" /> : <Plus className="w-5 h-5 text-ocean-600" />}
              <h3 className="text-base font-bold text-gray-900">
                {editingItem ? 'Edit Announcement' : 'New Announcement'}
              </h3>
            </div>
            <button
              type="button"
              onClick={resetForm}
              className="p-2 rounded-lg text-gray-400 hover:bg-gray-100 hover:text-gray-600 transition-colors"
              aria-label="Close form"
            >
              <X className="w-5 h-5" />
            </button>
          </div>

          <form onSubmit={handleSubmit} className="space-y-4">
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Title</label>
              <input type="text" value={title} onChange={(e) => setTitle(e.target.value)} required
                placeholder="e.g., Monthly meet-up this Friday"
                className="w-full px-3 py-2 border border-gray-200 rounded-lg focus:outline-none focus:ring-2 focus:ring-ocean-500 text-sm" />
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Short excerpt (optional)</label>
              <input type="text" value={excerpt} onChange={(e) => setExcerpt(e.target.value)}
                placeholder="One-line summary..."
                className="w-full px-3 py-2 border border-gray-200 rounded-lg focus:outline-none focus:ring-2 focus:ring-ocean-500 text-sm" />
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Content</label>
              <textarea value={content} onChange={(e) => setContent(e.target.value)} required rows={4}
                placeholder="Write the full announcement..."
                className="w-full px-3 py-2 border border-gray-200 rounded-lg focus:outline-none focus:ring-2 focus:ring-ocean-500 text-sm" />
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Cover Image</label>
              <div className="flex items-center gap-4">
                {imagePreview ? (
                  <div className="relative">
                    <img src={imagePreview} alt="Preview" className="w-24 h-24 rounded-lg object-cover" />
                    <button type="button" onClick={() => { setImageFile(null); setImagePreview(''); }}
                      className="absolute -top-1 -right-1 bg-red-500 text-white rounded-full p-0.5 hover:bg-red-600">
                      <X className="w-3 h-3" />
                    </button>
                  </div>
                ) : (
                  <div className="w-24 h-24 rounded-lg bg-gray-100 border-2 border-dashed border-gray-300 flex flex-col items-center justify-center text-gray-400">
                    <ImageIcon className="w-6 h-6 mb-1" /><span className="text-xs">No image</span>
                  </div>
                )}
                <label className="cursor-pointer inline-flex items-center gap-2 px-3 py-2 bg-gray-100 hover:bg-gray-200 rounded-lg text-sm text-gray-700 transition-colors">
                  <Plus className="w-4 h-4" />{imagePreview ? 'Change Image' : 'Add Image'}
                  <input type="file" accept="image/*" className="hidden" onChange={handleImageChange} />
                </label>
              </div>
              <p className="text-xs text-gray-400 mt-1">JPEG, PNG, WebP or GIF (max 5MB)</p>
            </div>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">Category</label>
                <select value={categoryId} onChange={(e) => setCategoryId(e.target.value)}
                  className="w-full px-3 py-2 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500 bg-white">
                  <option value="">None</option>
                  {categories.map((cat) => (
                    <option key={cat.id} value={cat.id}>{cat.name}</option>
                  ))}
                </select>
              </div>
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">Status</label>
                <select value={status} onChange={(e) => setStatus(e.target.value)}
                  className="w-full px-3 py-2 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500 bg-white">
                  <option value="draft">Draft</option>
                  <option value="published">Published</option>
                </select>
              </div>
            </div>
            <div className="flex items-center gap-2">
              <input id="ga-featured" type="checkbox" checked={isFeatured} onChange={(e) => setIsFeatured(e.target.checked)}
                className="w-4 h-4 text-ocean-600 rounded" />
              <label htmlFor="ga-featured" className="text-sm text-gray-700">Pin to top of announcements</label>
            </div>
            {/* Action bar */}
            <div className="flex items-center justify-end gap-3 pt-2 border-t border-gray-100">
              <button
                type="button"
                onClick={resetForm}
                className="px-4 py-2 rounded-lg text-sm font-medium text-gray-600 hover:bg-gray-100 transition-colors"
              >
                Cancel
              </button>
              <button type="submit" disabled={saving || !title.trim() || !content.trim()}
                className={cn('px-4 py-2 rounded-lg text-sm font-medium text-white transition-colors',
                  saving || !title.trim() || !content.trim() ? 'bg-gray-400 cursor-not-allowed' : 'bg-ocean-600 hover:bg-ocean-700')}>
                {saving ? <span className="flex items-center gap-2"><Loader2 className="w-4 h-4 animate-spin" />{editingItem ? 'Saving...' : 'Posting...'}</span>
                  : (editingItem ? 'Update Announcement' : 'Publish Announcement')}
              </button>
            </div>
          </form>
        </div>
      )}

      {/* Empty state with welcome template */}
      {announcements.length === 0 && (
        <div className="bg-white rounded-2xl border border-gray-200 p-8 text-center">
          {(isAdmin || isModerator) ? (
            <>
              <div className="w-16 h-16 bg-ocean-50 rounded-2xl flex items-center justify-center mx-auto mb-4">
                <Sparkles className="w-8 h-8 text-ocean-500" />
              </div>
              <h3 className="text-lg font-bold text-gray-900 mb-1">Welcome your members</h3>
              <p className="text-gray-500 text-sm max-w-sm mx-auto mb-5">
                Announcements are the best way to share important updates, event reminders, and community news with your group.
              </p>
              <div className="bg-gray-50 rounded-xl p-4 text-left max-w-md mx-auto mb-5 border border-gray-100">
                <p className="text-xs font-semibold text-gray-500 uppercase tracking-wide mb-2">Suggested first post</p>
                <p className="text-sm font-semibold text-gray-900 mb-1">Welcome to our group!</p>
                <p className="text-sm text-gray-600 line-clamp-2">
                  We're excited to have you here. This space is for alumni to connect, share opportunities, and stay updated on upcoming events...
                </p>
              </div>
              <button
                onClick={() => {
                  setTitle('Welcome to our group!');
                  setExcerpt("We're excited to have you here. Stay tuned for updates!");
                  setContent("Welcome everyone!\n\nThis group is your home for:\n- Networking with fellow alumni\n- Job opportunities and referrals\n- Upcoming events and reunions\n- Mentorship programs\n\nFeel free to introduce yourself in the posts section.");
                  setShowCreate(true);
                }}
                className="inline-flex items-center gap-2 px-5 py-2.5 bg-ocean-600 text-white rounded-xl text-sm font-semibold hover:bg-ocean-700 transition-colors shadow-sm"
              >
                <Plus className="w-4 h-4" /> Use this template
              </button>
            </>
          ) : (
            <>
              <Newspaper className="w-10 h-10 text-gray-400 mx-auto mb-3" />
              <h3 className="text-base font-medium text-gray-900">No announcements yet</h3>
              <p className="text-gray-500 text-sm mt-1">Check back later for updates from group admins.</p>
            </>
          )}
        </div>
      )}

      {/* Featured section */}
      {featured.length > 0 && (
        <section aria-label="Featured announcements">
          <div className="flex items-center gap-2 mb-3 px-1">
            <Star className="w-4 h-4 text-amber-500" />
            <h4 className="text-sm font-bold text-gray-900 uppercase tracking-wide">Featured</h4>
          </div>
          <div className="space-y-4">
            {featured.map((item) => (
              <AnnouncementCard key={item.id} item={item} isFeaturedCard />
            ))}
          </div>
        </section>
      )}

      {/* Regular announcements */}
      {regular.length > 0 && (
        <section aria-label="All announcements">
          {featured.length > 0 && (
            <div className="flex items-center gap-2 mb-3 px-1 pt-2 border-t border-gray-100">
              <Clock className="w-4 h-4 text-gray-400" />
              <h4 className="text-sm font-bold text-gray-500 uppercase tracking-wide">All announcements</h4>
            </div>
          )}
          <div className="space-y-4">
            {regular.map((item) => (
              <AnnouncementCard key={item.id} item={item} />
            ))}
          </div>
        </section>
      )}

      {/* Detail Modal — full announcement view */}
      {viewingItem && (
        <div
          ref={viewingModalRef}
          className="fixed inset-0 z-[70] flex items-start justify-center overflow-y-auto bg-black/50 backdrop-blur-[2px] p-4"
          role="dialog"
          aria-modal="true"
          aria-label={viewingItem.title}
          onClick={(e) => { if (e.target === e.currentTarget) setViewingItem(null); }}
        >
          <div className="bg-white rounded-2xl shadow-2xl w-full max-w-2xl my-8 overflow-hidden animate-slide-up">
            {/* Hero image */}
            {viewingItem.featured_image_url ? (
              <div className="relative w-full aspect-[16/9] overflow-hidden">
                <img src={viewingItem.featured_image_url} alt={viewingItem.title} className="w-full h-full object-cover" />
                <button
                  onClick={() => setViewingItem(null)}
                  className="absolute top-3 right-3 p-2 bg-white/90 backdrop-blur rounded-full shadow-sm hover:bg-white transition-colors min-h-[44px] min-w-[44px] flex items-center justify-center"
                  aria-label="Close announcement"
                >
                  <X className="w-5 h-5 text-gray-700" />
                </button>
              </div>
            ) : (
              <div className="relative bg-gradient-to-br from-gray-50 to-gray-100 w-full aspect-[16/9] flex items-center justify-center">
                <Megaphone className="w-12 h-12 text-gray-400" />
                <button
                  onClick={() => setViewingItem(null)}
                  className="absolute top-3 right-3 p-2 bg-white/90 backdrop-blur rounded-full shadow-sm hover:bg-white transition-colors min-h-[44px] min-w-[44px] flex items-center justify-center"
                  aria-label="Close announcement"
                >
                  <X className="w-5 h-5 text-gray-700" />
                </button>
              </div>
            )}

            <div className="p-6 sm:p-8">
              {/* Meta */}
              <div className="flex items-center gap-3 mb-4">
                {viewingItem.author?.avatar_url ? (
                  <img src={viewingItem.author.avatar_url} alt="" className="w-10 h-10 rounded-full object-cover border border-gray-100" />
                ) : (
                  <div className="w-10 h-10 rounded-full bg-gray-100 flex items-center justify-center text-gray-400 text-sm font-bold">
                    {viewingItem.author?.full_name?.charAt(0) || 'A'}
                  </div>
                )}
                <div>
                  <p className="text-sm font-bold text-gray-900">{viewingItem.author?.full_name || 'Admin'}</p>
                  <p className="text-xs text-gray-400">
                    {viewingItem.published_at ? format(new Date(viewingItem.published_at), 'MMMM d, yyyy') : format(new Date(viewingItem.created_at), 'MMMM d, yyyy')}
                  </p>
                </div>
                {viewingItem.featured && (
                  <span className="ml-auto inline-flex items-center gap-1 px-2.5 py-1 rounded-full text-xs font-bold bg-amber-100 text-amber-700">
                    <Star className="w-3 h-3" /> Featured
                  </span>
                )}
              </div>

              {/* Title */}
              <h2 className="text-2xl sm:text-3xl font-bold text-gray-900 leading-tight mb-4">
                {viewingItem.title}
              </h2>

              {/* Excerpt */}
              {viewingItem.excerpt && (
                <p className="text-lg text-gray-600 leading-relaxed mb-6 font-medium">
                  {viewingItem.excerpt}
                </p>
              )}

              {/* Full content */}
              <div className="prose prose-sm sm:prose-base max-w-none text-gray-700 whitespace-pre-wrap leading-relaxed">
                {viewingItem.content}
              </div>

              {/* Footer actions */}
              <div className="mt-8 pt-6 border-t border-gray-100 flex items-center justify-between">
                <button
                  onClick={() => setViewingItem(null)}
                  className="px-5 py-2.5 rounded-xl bg-gray-100 text-gray-700 text-sm font-semibold hover:bg-gray-200 transition-colors"
                >
                  Close
                </button>
                <button
                  onClick={() => { markAsRead(viewingItem.id); }}
                  className={cn(
                    'inline-flex items-center gap-2 px-5 py-2.5 rounded-xl text-sm font-semibold transition-colors',
                    isRead(viewingItem.id)
                      ? 'bg-gray-100 text-gray-400 cursor-default'
                      : 'bg-ocean-600 text-white hover:bg-ocean-700'
                  )}
                  disabled={isRead(viewingItem.id)}
                >
                  {isRead(viewingItem.id) ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
                  {isRead(viewingItem.id) ? 'Already read' : 'Mark as read'}
                </button>
              </div>
            </div>
          </div>
        </div>
      )}

      <DeleteConfirmationDialog
        isOpen={deleteDialogOpen}
        onClose={() => { setDeleteDialogOpen(false); setItemToDelete(null); }}
        onConfirm={doDelete}
        itemType="Announcement"
        itemName={itemToDelete?.title || ''}
        loading={deleteLoading}
      />
    </div>
  );
}
