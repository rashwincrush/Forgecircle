import React, { useState, useEffect, useCallback } from 'react';
import { toast } from 'react-hot-toast';
import { supabase } from '../utils/supabase';
import { useAuth } from '../contexts/AuthContext';
import { Breadcrumbs } from '../components/ui/Breadcrumbs';
import { Skeleton } from '../components/ui/skeleton';
import {
  Newspaper, Plus, CheckCircle, XCircle, Archive, Eye, Edit2, Trash2,
  Search, Calendar, Save, X, Filter, Image as ImageIcon
} from 'lucide-react';
import { format } from 'date-fns';
import { cn } from '../lib/utils';

export default function AdminNewsPage() {
  const { user, profile } = useAuth();
  const [news, setNews] = useState([]);
  const [categories, setCategories] = useState([]);
  const [loading, setLoading] = useState(true);
  const [searchQuery, setSearchQuery] = useState('');
  const [statusFilter, setStatusFilter] = useState('all');
  const [showCreateModal, setShowCreateModal] = useState(false);
  const [editingItem, setEditingItem] = useState(null);
  const [error, setError] = useState(null);
  const [selectedIds, setSelectedIds] = useState(new Set());

  const fetchNews = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      let query = supabase
        .from('news')
        .select(`
          id, title, slug, excerpt, status, featured, view_count, featured_image_url,
          published_at, expires_at, created_at, updated_at,
          author:author_id(id, full_name),
          category:category_id(id, name),
          group:group_id(id, name)
        `)
        .order('created_at', { ascending: false });

      if (statusFilter && statusFilter !== 'all') {
        query = query.eq('status', statusFilter);
      }
      if (searchQuery.trim()) {
        query = query.or(`title.ilike.%${searchQuery}%,excerpt.ilike.%${searchQuery}%`);
      }

      const { data, error: fetchError } = await query.limit(100);
      if (fetchError) throw fetchError;
      setNews(data || []);
    } catch (err) {
      setError(err.message);
      toast.error('Failed to load news');
    } finally {
      setLoading(false);
    }
  }, [searchQuery, statusFilter]);

  const fetchCategories = useCallback(async () => {
    try {
      const { data, error } = await supabase
        .from('news_categories')
        .select('id, name, slug')
        .order('name');
      if (error) throw error;
      setCategories(data || []);
    } catch (err) {
      toast.error('Failed to load categories');
    }
  }, []);

  useEffect(() => {
    fetchCategories();
  }, [fetchCategories]);

  useEffect(() => {
    fetchNews();
  }, [fetchNews]);

  const handleStatusChange = async (id, newStatus) => {
    try {
      const updates = { status: newStatus };
      if (newStatus === 'published') {
        updates.published_at = new Date().toISOString();
      }
      const { error } = await supabase.from('news').update(updates).eq('id', id);
      if (error) throw error;
      toast.success(`News ${newStatus}`);
      fetchNews();
    } catch (err) {
      toast.error('Failed to update status');
    }
  };

  const handleDelete = async (id) => {
    if (!window.confirm('Are you sure you want to delete this news item? This cannot be undone.')) return;
    try {
      const { error } = await supabase.from('news').delete().eq('id', id);
      if (error) throw error;
      toast.success('News deleted');
      setSelectedIds(prev => { const next = new Set(prev); next.delete(id); return next; });
      fetchNews();
    } catch (err) {
      toast.error('Failed to delete');
    }
  };

  const handleBulkDelete = async () => {
    const ids = Array.from(selectedIds);
    if (ids.length === 0) return;
    if (!window.confirm(`Delete ${ids.length} selected item${ids.length > 1 ? 's' : ''}? This cannot be undone.`)) return;
    try {
      const { error } = await supabase.from('news').delete().in('id', ids);
      if (error) throw error;
      toast.success(`${ids.length} item${ids.length > 1 ? 's' : ''} deleted`);
      setSelectedIds(new Set());
      fetchNews();
    } catch (err) {
      toast.error('Failed to delete selected items');
    }
  };

  const toggleSelect = (id) => {
    setSelectedIds(prev => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id); else next.add(id);
      return next;
    });
  };

  const selectAll = () => {
    if (selectedIds.size === news.length) {
      setSelectedIds(new Set());
    } else {
      setSelectedIds(new Set(news.map(n => n.id)));
    }
  };

  const handleToggleFeatured = async (id, current) => {
    try {
      const { error } = await supabase.from('news').update({ featured: !current }).eq('id', id);
      if (error) throw error;
      toast.success(current ? 'Removed from featured' : 'Marked as featured');
      fetchNews();
    } catch (err) {
      toast.error('Failed to update');
    }
  };

  const statusColors = {
    draft: 'bg-gray-100 text-gray-700',
    published: 'bg-green-100 text-green-700',
    archived: 'bg-yellow-100 text-yellow-700',
  };

  return (
    <div className="max-w-7xl mx-auto">
      <Breadcrumbs items={[{ label: 'Admin', href: '/admin/settings' }, { label: 'News' }]} />

      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 mb-6">
        <div>
          <h1 className="text-2xl font-bold text-gray-900 flex items-center gap-2">
            <Newspaper className="w-7 h-7 text-ocean-600" />
            News Management
          </h1>
          <p className="text-gray-600 mt-1">Create, approve, and manage institutional news</p>
        </div>
        <button
          onClick={() => { setEditingItem(null); setShowCreateModal(true); }}
          className="inline-flex items-center gap-2 px-4 py-2 bg-ocean-600 text-white rounded-lg hover:bg-ocean-700 text-sm font-medium transition-colors"
        >
          <Plus className="w-4 h-4" />
          Create News
        </button>
      </div>

      {/* Filters */}
      <div className="bg-white rounded-xl shadow-sm border border-gray-200 p-4 mb-6">
        <div className="flex flex-col sm:flex-row gap-3">
          <div className="relative flex-1">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400" />
            <input
              type="text"
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              placeholder="Search news..."
              className="w-full pl-10 pr-4 py-2 rounded-lg border border-gray-200 focus:outline-none focus:ring-2 focus:ring-ocean-500 text-sm"
            />
          </div>
          <div className="flex items-center gap-2">
            <Filter className="w-4 h-4 text-gray-400" />
            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="px-3 py-2 rounded-lg border border-gray-200 text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500 bg-white"
            >
              <option value="all">All Status</option>
              <option value="draft">Draft</option>
              <option value="published">Published</option>
              <option value="archived">Archived</option>
            </select>
          </div>
        </div>
      </div>

      {/* Stats */}
      <div className="grid grid-cols-2 sm:grid-cols-4 gap-4 mb-6">
        {[
          { label: 'Total', count: news.length, color: 'bg-gray-100 text-gray-700' },
          { label: 'Published', count: news.filter(n => n.status === 'published').length, color: 'bg-green-100 text-green-700' },
          { label: 'Draft', count: news.filter(n => n.status === 'draft').length, color: 'bg-gray-100 text-gray-700' },
          { label: 'Archived', count: news.filter(n => n.status === 'archived').length, color: 'bg-yellow-100 text-yellow-700' },
        ].map((stat) => (
          <div key={stat.label} className="bg-white rounded-xl border border-gray-200 p-4">
            <p className="text-2xl font-bold text-gray-900">{stat.count}</p>
            <p className="text-sm text-gray-500">{stat.label}</p>
          </div>
        ))}
      </div>

      {/* Table */}
      {loading ? (
        <div className="bg-white rounded-xl border border-gray-200 p-6 space-y-4">
          {[1, 2, 3].map((i) => (
            <Skeleton key={i} className="h-12 w-full" />
          ))}
        </div>
      ) : error ? (
        <div className="bg-red-50 border border-red-200 rounded-xl p-6 text-center">
          <p className="text-red-700 mb-3">{error}</p>
          <button onClick={fetchNews} className="px-4 py-2 bg-ocean-600 text-white rounded-lg text-sm">Retry</button>
        </div>
      ) : news.length === 0 ? (
        <div className="bg-white rounded-xl border border-gray-200 p-12 text-center">
          <Newspaper className="w-12 h-12 text-gray-300 mx-auto mb-3" />
          <h3 className="text-lg font-medium text-gray-900">No news items</h3>
          <p className="text-gray-500">Create your first news article</p>
        </div>
      ) : (
        <div className="bg-white rounded-xl border border-gray-200 overflow-hidden">
          {/* Bulk action bar */}
          {selectedIds.size > 0 && (
            <div className="flex items-center justify-between px-4 py-3 bg-ocean-50 border-b border-ocean-100">
              <p className="text-sm font-medium text-ocean-800">{selectedIds.size} selected</p>
              <div className="flex items-center gap-2">
                <button
                  onClick={() => setSelectedIds(new Set())}
                  className="px-3 py-1.5 text-sm text-ocean-700 hover:bg-ocean-100 rounded-lg transition-colors"
                >
                  Clear
                </button>
                <button
                  onClick={handleBulkDelete}
                  className="inline-flex items-center gap-1.5 px-3 py-1.5 bg-red-600 text-white rounded-lg text-sm font-medium hover:bg-red-700 transition-colors"
                >
                  <Trash2 className="w-4 h-4" />
                  Delete
                </button>
              </div>
            </div>
          )}
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead className="bg-gray-50 border-b border-gray-200">
                <tr>
                  <th className="px-3 py-3">
                    <input
                      type="checkbox"
                      checked={news.length > 0 && selectedIds.size === news.length}
                      onChange={selectAll}
                      className="w-4 h-4 text-ocean-600 rounded border-gray-300 focus:ring-ocean-500"
                    />
                  </th>
                  <th className="px-4 py-3 text-left font-medium text-gray-700">Title</th>
                  <th className="px-4 py-3 text-left font-medium text-gray-700">Status</th>
                  <th className="px-4 py-3 text-left font-medium text-gray-700">Category</th>
                  <th className="px-4 py-3 text-left font-medium text-gray-700">Group</th>
                  <th className="px-4 py-3 text-left font-medium text-gray-700">Author</th>
                  <th className="px-4 py-3 text-left font-medium text-gray-700">Views</th>
                  <th className="px-4 py-3 text-left font-medium text-gray-700">Date</th>
                  <th className="px-4 py-3 text-right font-medium text-gray-700">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-gray-100">
                {news.map((item) => (
                  <tr key={item.id} className={cn('hover:bg-gray-50', selectedIds.has(item.id) && 'bg-ocean-50/40')}>
                    <td className="px-3 py-3">
                      <input
                        type="checkbox"
                        checked={selectedIds.has(item.id)}
                        onChange={() => toggleSelect(item.id)}
                        className="w-4 h-4 text-ocean-600 rounded border-gray-300 focus:ring-ocean-500"
                      />
                    </td>
                    <td className="px-4 py-3">
                      <div className="flex items-center gap-3">
                        {item.featured_image_url ? (
                          <img src={item.featured_image_url} alt="" className="w-10 h-10 rounded-lg object-cover shrink-0" />
                        ) : (
                          <div className="w-10 h-10 rounded-lg bg-gray-100 flex items-center justify-center shrink-0">
                            <ImageIcon className="w-4 h-4 text-gray-400" />
                          </div>
                        )}
                        <div>
                          <div className="font-medium text-gray-900 max-w-xs truncate">{item.title}</div>
                          {item.featured && <span className="text-xs text-amber-600 font-medium">Featured</span>}
                        </div>
                      </div>
                    </td>
                    <td className="px-4 py-3">
                      <span className={cn('px-2 py-0.5 rounded-full text-xs font-medium', statusColors[item.status])}>
                        {item.status}
                      </span>
                    </td>
                    <td className="px-4 py-3 text-gray-600">{item.category?.name || '-'}</td>
                    <td className="px-4 py-3 text-gray-600">{item.group?.name || 'Global'}</td>
                    <td className="px-4 py-3 text-gray-600">{item.author?.full_name || '-'}</td>
                    <td className="px-4 py-3 text-gray-600">{item.view_count}</td>
                    <td className="px-4 py-3 text-gray-500 text-xs">
                      {item.published_at ? format(new Date(item.published_at), 'MMM d') : format(new Date(item.created_at), 'MMM d')}
                    </td>
                    <td className="px-4 py-3">
                      <div className="flex items-center justify-end gap-1">
                        {item.status === 'pending' && (
                          <>
                            <button onClick={() => handleStatusChange(item.id, 'published')} className="p-1.5 rounded-lg text-green-600 hover:bg-green-50" title="Approve">
                              <CheckCircle className="w-4 h-4" />
                            </button>
                            <button onClick={() => handleStatusChange(item.id, 'draft')} className="p-1.5 rounded-lg text-red-600 hover:bg-red-50" title="Reject">
                              <XCircle className="w-4 h-4" />
                            </button>
                          </>
                        )}
                        <button onClick={() => handleToggleFeatured(item.id, item.featured)} className={cn('p-1.5 rounded-lg', item.featured ? 'text-amber-600 hover:bg-amber-50' : 'text-gray-400 hover:bg-gray-100')} title="Toggle featured">
                          <Eye className="w-4 h-4" />
                        </button>
                        <button onClick={() => { setEditingItem(item); setShowCreateModal(true); }} className="p-1.5 rounded-lg text-ocean-600 hover:bg-ocean-50" title="Edit">
                          <Edit2 className="w-4 h-4" />
                        </button>
                        <button onClick={() => handleDelete(item.id)} className="p-1.5 rounded-lg text-red-600 hover:bg-red-50" title="Delete">
                          <Trash2 className="w-4 h-4" />
                        </button>
                      </div>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* Create/Edit Modal */}
      {showCreateModal && (
        <NewsEditorModal
          key={editingItem?.id || 'new'}
          item={editingItem}
          categories={categories}
          onClose={() => { setShowCreateModal(false); setEditingItem(null); }}
          onSave={() => { setShowCreateModal(false); setEditingItem(null); fetchNews(); }}
          authorId={user?.id}
        />
      )}
    </div>
  );
}

function NewsEditorModal({ item, categories, onClose, onSave, authorId }) {
  const [title, setTitle] = useState(item?.title || '');
  const [excerpt, setExcerpt] = useState(item?.excerpt || '');
  const [content, setContent] = useState(item?.content || '');
  const [categoryId, setCategoryId] = useState(item?.category?.id || '');
  const [status, setStatus] = useState(item?.status || 'draft');
  const [featured, setFeatured] = useState(item?.featured || false);
  const [expiresAt, setExpiresAt] = useState(item?.expires_at ? item.expires_at.split('T')[0] : '');
  const [saving, setSaving] = useState(false);
  const [imageFile, setImageFile] = useState(null);
  const [imagePreview, setImagePreview] = useState(item?.featured_image_url || '');

  const handleImageChange = (e) => {
    const file = e.target.files[0];
    if (!file) return;
    if (!file.type.startsWith('image/')) {
      toast.error('Please select an image file');
      return;
    }
    if (file.size > 5 * 1024 * 1024) {
      toast.error('Image must be under 5MB');
      return;
    }
    setImageFile(file);
    setImagePreview(URL.createObjectURL(file));
  };

  const uploadNewsImage = async (newsId, file) => {
    const BUCKET = 'news-images';
    const ext = (file.name.split('.').pop() || 'jpg').toLowerCase();
    const objectPath = `${authorId}/${newsId}/${Date.now()}.${ext}`;

    const { error: uploadError } = await supabase.storage
      .from(BUCKET)
      .upload(objectPath, file, {
        upsert: true,
        contentType: file.type || `image/${ext}`,
        cacheControl: '31536000',
      });

    if (uploadError) throw uploadError;

    const { data: pub } = supabase.storage.from(BUCKET).getPublicUrl(objectPath);
    return { publicUrl: pub?.publicUrl || '', path: objectPath };
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!title.trim() || !content.trim()) {
      toast.error('Title and content are required');
      return;
    }
    setSaving(true);
    try {
      const slug = title.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
      const payload = {
        title: title.trim(),
        slug: `${slug}-${Date.now()}`,
        excerpt: excerpt.trim() || title.trim(),
        content: content.trim(),
        category_id: categoryId || null,
        status,
        featured,
        expires_at: expiresAt ? new Date(expiresAt).toISOString() : null,
      };

      if (status === 'published' && (!item || !item.published_at)) {
        payload.published_at = new Date().toISOString();
      }

      let newsId = item?.id;
      if (item) {
        const { error } = await supabase.from('news').update(payload).eq('id', item.id);
        if (error) throw error;
        newsId = item.id;
        toast.success('News updated');
      } else {
        const { data: inserted, error } = await supabase.from('news').insert({ ...payload, author_id: authorId }).select('id').single();
        if (error) throw error;
        newsId = inserted.id;
        toast.success('News created');
      }

      // Upload image if selected
      if (imageFile && newsId) {
        const { publicUrl, path } = await uploadNewsImage(newsId, imageFile);
        const { error: imgErr } = await supabase.from('news').update({ featured_image_url: publicUrl, featured_image_path: path }).eq('id', newsId);
        if (imgErr) {
          // rollback upload to avoid orphan
          await supabase.storage.from('news-images').remove([path]);
          throw imgErr;
        }
        // Best-effort cleanup of old image
        if (item?.featured_image_path && item.featured_image_path !== path) {
          await supabase.storage.from('news-images').remove([item.featured_image_path]);
        }
      }

      onSave();
    } catch (err) {
      toast.error(err.message || 'Failed to save');
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="fixed inset-0 z-[9999] flex items-center justify-center p-4">
      <div className="absolute inset-0 bg-black/50" onClick={onClose} />
      <div className="relative bg-white rounded-xl shadow-2xl w-full max-w-2xl max-h-[90vh] overflow-y-auto">
        <div className="sticky top-0 bg-white border-b border-gray-200 px-6 py-4 flex items-center justify-between">
          <h2 className="text-lg font-semibold">{item ? 'Edit News' : 'Create News'}</h2>
          <button onClick={onClose} className="p-2 hover:bg-gray-100 rounded-lg"><X className="w-5 h-5" /></button>
        </div>
        <form onSubmit={handleSubmit} className="p-6 space-y-4">
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Title *</label>
            <input value={title} onChange={(e) => setTitle(e.target.value)} className="w-full px-3 py-2 border border-gray-200 rounded-lg focus:outline-none focus:ring-2 focus:ring-ocean-500 text-sm" required />
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Excerpt</label>
            <input value={excerpt} onChange={(e) => setExcerpt(e.target.value)} className="w-full px-3 py-2 border border-gray-200 rounded-lg focus:outline-none focus:ring-2 focus:ring-ocean-500 text-sm" />
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Content *</label>
            <textarea value={content} onChange={(e) => setContent(e.target.value)} rows={6} className="w-full px-3 py-2 border border-gray-200 rounded-lg focus:outline-none focus:ring-2 focus:ring-ocean-500 text-sm" required />
          </div>
          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Category</label>
              <select value={categoryId} onChange={(e) => setCategoryId(e.target.value)} className="w-full px-3 py-2 border border-gray-200 rounded-lg text-sm">
                <option value="">None</option>
                {categories.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
              </select>
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Status</label>
              <select value={status} onChange={(e) => setStatus(e.target.value)} className="w-full px-3 py-2 border border-gray-200 rounded-lg text-sm">
                <option value="draft">Draft</option>
                <option value="published">Published</option>
                <option value="archived">Archived</option>
              </select>
            </div>
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Cover Image</label>
            <div className="flex items-center gap-4">
              {imagePreview ? (
                <div className="relative">
                  <img src={imagePreview} alt="Preview" className="w-24 h-24 rounded-lg object-cover" />
                  <button
                    type="button"
                    onClick={() => { setImageFile(null); setImagePreview(''); }}
                    className="absolute -top-1 -right-1 bg-red-500 text-white rounded-full p-0.5 hover:bg-red-600"
                  >
                    <X className="w-3 h-3" />
                  </button>
                </div>
              ) : (
                <div className="w-24 h-24 rounded-lg bg-gray-100 border-2 border-dashed border-gray-300 flex flex-col items-center justify-center text-gray-400">
                  <ImageIcon className="w-6 h-6 mb-1" />
                  <span className="text-xs">No image</span>
                </div>
              )}
              <label className="cursor-pointer inline-flex items-center gap-2 px-3 py-2 bg-gray-100 hover:bg-gray-200 rounded-lg text-sm text-gray-700 transition-colors">
                <Plus className="w-4 h-4" />
                {imagePreview ? 'Change Image' : 'Add Image'}
                <input type="file" accept="image/*" className="hidden" onChange={handleImageChange} />
              </label>
            </div>
            <p className="text-xs text-gray-400 mt-1">JPEG, PNG, WebP or GIF (max 5MB)</p>
          </div>
          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Expires At</label>
              <input type="date" value={expiresAt} onChange={(e) => setExpiresAt(e.target.value)} className="w-full px-3 py-2 border border-gray-200 rounded-lg text-sm" />
            </div>
            <div className="flex items-center gap-2 pt-6">
              <input type="checkbox" id="featured" checked={featured} onChange={(e) => setFeatured(e.target.checked)} className="w-4 h-4 text-ocean-600 rounded" />
              <label htmlFor="featured" className="text-sm text-gray-700">Featured on homepage</label>
            </div>
          </div>
          <div className="flex justify-end gap-3 pt-4">
            <button type="button" onClick={onClose} className="px-4 py-2 border border-gray-300 rounded-lg text-sm hover:bg-gray-50">Cancel</button>
            <button type="submit" disabled={saving} className="px-4 py-2 bg-ocean-600 text-white rounded-lg text-sm hover:bg-ocean-700 disabled:opacity-50">
              {saving ? 'Saving...' : (item ? 'Update' : 'Create')}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
