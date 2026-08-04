import React, { useState, useEffect, useCallback, useRef } from 'react';
import { toast } from 'react-hot-toast';
import { useAuth } from '../contexts/AuthContext';
import { Breadcrumbs } from '../components/common/Breadcrumbs';
import { ConfirmationDialog } from '../components/shared/ConfirmationDialog';
import { Skeleton } from '../components/ui/skeleton';
import TiptapEditor from '../components/ui/TiptapEditor';
import {
  Newspaper, Plus, CheckCircle, XCircle, Eye, Edit2, Trash2,
  Search, Calendar, X, Filter, Image as ImageIcon, ChevronDown, MonitorPlay,
  BarChart3, FileText, CheckCircle2, ArchiveRestore, Archive, Send,
  MessageSquare
} from 'lucide-react';
import { format } from 'date-fns';
import { cn } from '../lib/utils';
import { supabase } from '../utils/supabase';
import logger from '../utils/logger';
import { sanitizeRichContent } from '../utils/dompurifyConfig';
import {
  fetchAllNews,
  fetchNewsCategories,
  changeNewsStatus,
  toggleNewsFeatured,
  deleteNewsArticle,
  bulkDeleteNewsArticles,
  createNewsArticle,
  updateNewsArticle,
  updateNewsImage,
  validateNewsImage,
  fetchNewsAdminStats,
  exportNewsAnalytics,
} from '../api/news';

const AUTOSAVE_KEY = 'forgecircle_news_draft';

export default function AdminNewsPage() {
  const { user } = useAuth();
  const [news, setNews] = useState([]);
  const [categories, setCategories] = useState([]);
  const [loading, setLoading] = useState(true);
  const [searchQuery, setSearchQuery] = useState('');
  const [statusFilter, setStatusFilter] = useState('all');
  const [showCreateModal, setShowCreateModal] = useState(false);
  const [editingItem, setEditingItem] = useState(null);
  const [error, setError] = useState(null);
  const [selectedIds, setSelectedIds] = useState(new Set());
  const [page, setPage] = useState(1);
  const [hasMore, setHasMore] = useState(false);
  const [adminStats, setAdminStats] = useState({});
  const searchTimeoutRef = useRef(null);
  const [confirmDialog, setConfirmDialog] = useState(null);

  // Comment moderation state
  const [activeTab, setActiveTab] = useState('articles');
  const [comments, setComments] = useState([]);
  const [commentsLoading, setCommentsLoading] = useState(false);
  const [commentSearch, setCommentSearch] = useState('');

  const fetchNews = useCallback(async (append = false, offset = 0) => {
    setLoading(true);
    setError(null);
    try {
      const result = await fetchAllNews({
        status: statusFilter,
        search: searchQuery,
        offset,
        limit: 25,
      });
      setNews((prev) => (append ? [...prev, ...result.items] : result.items));
      setHasMore(result.count ? offset + result.items.length < result.count : false);
      if (!append) setPage(1);
    } catch (err) {
      setError(err.message);
      toast.error('Failed to load news');
    } finally {
      setLoading(false);
    }
  }, [searchQuery, statusFilter]);

  const fetchCategories = useCallback(async () => {
    try {
      const data = await fetchNewsCategories();
      setCategories(data);
    } catch (err) {
      toast.error('Failed to load categories');
    }
  }, []);

  const fetchStats = useCallback(async () => {
    try {
      const data = await fetchNewsAdminStats();
      const statsMap = {};
      data.forEach((row) => { statsMap[row.status] = row.count; });
      setAdminStats(statsMap);
    } catch (err) {
      logger.error('Failed to load news stats:', err);
      toast.error('Failed to load news stats');
    }
  }, []);

  useEffect(() => {
    fetchCategories();
  }, [fetchCategories]);

  useEffect(() => {
    fetchNews(false, 0);
    fetchStats();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [statusFilter]);

  // Debounced search
  useEffect(() => {
    if (searchTimeoutRef.current) clearTimeout(searchTimeoutRef.current);
    searchTimeoutRef.current = setTimeout(() => {
      fetchNews(false, 0);
    }, 350);
    return () => {
      if (searchTimeoutRef.current) clearTimeout(searchTimeoutRef.current);
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [searchQuery]);

  const handleStatusChange = async (id, newStatus) => {
    try {
      await changeNewsStatus(id, newStatus);
      toast.success(`News ${newStatus}`);
      fetchNews(false, 0);
    } catch (err) {
      toast.error('Failed to update status');
    }
  };

  const handleDelete = (id) => {
    setConfirmDialog({
      title: 'Delete News Item',
      description: 'Are you sure you want to delete this news item? This cannot be undone.',
      confirmText: 'Delete',
      variant: 'danger',
      onConfirm: async () => {
        setConfirmDialog(null);
        try {
          const itemToDelete = news.find((n) => n.id === id);
          await deleteNewsArticle(id, itemToDelete?.featured_image_path);
          toast.success('News deleted');
          setSelectedIds((prev) => { const next = new Set(prev); next.delete(id); return next; });
          fetchNews(false, 0);
        } catch (err) {
          toast.error('Failed to delete');
        }
      },
    });
  };

  const handleBulkDelete = () => {
    const ids = Array.from(selectedIds);
    if (ids.length === 0) return;
    setConfirmDialog({
      title: 'Delete Selected Items',
      description: `Delete ${ids.length} selected item${ids.length > 1 ? 's' : ''}? This cannot be undone.`,
      confirmText: 'Delete All',
      variant: 'danger',
      onConfirm: async () => {
        setConfirmDialog(null);
        try {
          await bulkDeleteNewsArticles(ids, news);
          toast.success(`${ids.length} item${ids.length > 1 ? 's' : ''} deleted`);
          setSelectedIds(new Set());
          fetchNews(false, 0);
        } catch (err) {
          toast.error('Failed to delete selected items');
        }
      },
    });
  };

  const handleBulkArchive = () => {
    const ids = Array.from(selectedIds);
    if (ids.length === 0) return;
    setConfirmDialog({
      title: 'Archive Selected Items',
      description: `Archive ${ids.length} selected item${ids.length > 1 ? 's' : ''}?`,
      confirmText: 'Archive',
      variant: 'warning',
      onConfirm: async () => {
        setConfirmDialog(null);
        try {
          await Promise.all(ids.map((id) => changeNewsStatus(id, 'archived')));
          toast.success(`${ids.length} item${ids.length > 1 ? 's' : ''} archived`);
          setSelectedIds(new Set());
          fetchNews(false, 0);
          fetchStats();
        } catch {
          toast.error('Failed to archive selected items');
        }
      },
    });
  };

  const handleBulkPublish = () => {
    const ids = Array.from(selectedIds);
    if (ids.length === 0) return;
    setConfirmDialog({
      title: 'Publish Selected Items',
      description: `Publish ${ids.length} selected item${ids.length > 1 ? 's' : ''}?`,
      confirmText: 'Publish',
      variant: 'info',
      onConfirm: async () => {
        setConfirmDialog(null);
        try {
          await Promise.all(ids.map((id) => changeNewsStatus(id, 'published')));
          toast.success(`${ids.length} item${ids.length > 1 ? 's' : ''} published`);
          setSelectedIds(new Set());
          fetchNews(false, 0);
          fetchStats();
        } catch {
          toast.error('Failed to publish selected items');
        }
      },
    });
  };

  // ─── Comment Moderation ──────────────────────────────────────────────────
  const fetchComments = useCallback(async () => {
    setCommentsLoading(true);
    try {
      const { data, error } = await supabase
        .from('news_comments')
        .select(`
          id, content, created_at, updated_at,
          user:user_id(id, full_name, avatar_url),
          news:news_id(id, title, slug)
        `)
        .order('created_at', { ascending: false })
        .limit(100);
      if (error) throw error;
      let rows = data || [];
      if (commentSearch.trim()) {
        const q = commentSearch.trim().toLowerCase();
        rows = rows.filter((c) =>
          c.content?.toLowerCase().includes(q) ||
          c.user?.full_name?.toLowerCase().includes(q) ||
          c.news?.title?.toLowerCase().includes(q)
        );
      }
      setComments(rows);
    } catch {
      toast.error('Failed to load comments');
    } finally {
      setCommentsLoading(false);
    }
  }, [commentSearch]);

  const handleDeleteComment = (commentId) => {
    setConfirmDialog({
      title: 'Delete Comment',
      description: 'Are you sure you want to delete this comment?',
      confirmText: 'Delete',
      variant: 'danger',
      onConfirm: async () => {
        setConfirmDialog(null);
        try {
          const { error } = await supabase.from('news_comments').delete().eq('id', commentId);
          if (error) throw error;
          toast.success('Comment deleted');
          fetchComments();
        } catch {
          toast.error('Failed to delete comment');
        }
      },
    });
  };

  useEffect(() => {
    if (activeTab === 'comments') fetchComments();
  }, [activeTab, fetchComments]);

  const toggleSelect = (id) => {
    setSelectedIds((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id); else next.add(id);
      return next;
    });
  };

  const selectAll = () => {
    if (selectedIds.size === news.length) {
      setSelectedIds(new Set());
    } else {
      setSelectedIds(new Set(news.map((n) => n.id)));
    }
  };

  const handleToggleFeatured = async (id, current) => {
    try {
      await toggleNewsFeatured(id, current);
      toast.success(current ? 'Removed from featured' : 'Marked as featured');
      fetchNews(false, 0);
    } catch (err) {
      toast.error('Failed to update');
    }
  };

  const statusColors = {
    draft: 'bg-gray-100 text-gray-700',
    published: 'bg-green-100 text-green-700',
    archived: 'bg-slate-100 text-slate-700',
  };

  return (
    <div className="max-w-7xl mx-auto">
      <Breadcrumbs items={[{ label: 'Admin', href: '/admin/settings' }, { label: 'News' }]} />

      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 mb-6">
        <div>
          <div className="flex items-center gap-3 mb-1">
            <div className="w-10 h-10 rounded-xl bg-ocean-100 flex items-center justify-center">
              <Newspaper className="w-5 h-5 text-ocean-600" />
            </div>
            <h1 className="text-2xl font-bold text-gray-900">
              News Management
            </h1>
          </div>
          <p className="text-gray-500 mt-1 text-sm">Create, approve, and manage institutional news</p>
        </div>
        <div className="flex items-center gap-2">
          <button
            onClick={async () => {
              try {
                const data = await exportNewsAnalytics({ format: 'json', days: 30 });
                const blob = new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' });
                const url = URL.createObjectURL(blob);
                const a = document.createElement('a');
                a.href = url;
                a.download = `news-analytics-${new Date().toISOString().split('T')[0]}.json`;
                a.click();
                URL.revokeObjectURL(url);
                toast.success('Analytics exported');
              } catch {
                toast.error('Failed to export analytics');
              }
            }}
            className="inline-flex items-center gap-2 px-4 py-2.5 bg-white border border-gray-200 text-gray-700 rounded-xl text-sm font-semibold hover:bg-gray-50 transition-colors"
          >
            <BarChart3 className="w-4 h-4" />
            Export
          </button>
          <button
            onClick={() => { setEditingItem(null); setShowCreateModal(true); }}
            className="inline-flex items-center gap-2 px-5 py-2.5 bg-ocean-600 text-white rounded-xl text-sm font-bold hover:bg-ocean-700 transition-colors shadow-sm"
          >
            <Plus className="w-4 h-4" />
            Create News
          </button>
        </div>
      </div>

      {/* Tabs */}
      <div className="flex items-center gap-1 mb-6 bg-white rounded-xl border border-gray-200 p-1 w-fit" role="tablist" aria-label="News management tabs">
        <button
          role="tab"
          aria-selected={activeTab === 'articles'}
          aria-controls="news-articles-panel"
          id="news-articles-tab"
          onClick={() => setActiveTab('articles')}
          className={`px-4 py-2 rounded-lg text-sm font-semibold transition-all ${activeTab === 'articles' ? 'bg-ocean-600 text-white shadow-sm' : 'text-gray-600 hover:bg-gray-50'}`}
        >
          Articles
        </button>
        <button
          role="tab"
          aria-selected={activeTab === 'comments'}
          aria-controls="news-comments-panel"
          id="news-comments-tab"
          onClick={() => setActiveTab('comments')}
          className={`px-4 py-2 rounded-lg text-sm font-semibold transition-all flex items-center gap-1.5 ${activeTab === 'comments' ? 'bg-ocean-600 text-white shadow-sm' : 'text-gray-600 hover:bg-gray-50'}`}
        >
          <MessageSquare className="w-3.5 h-3.5" />
          Comments
        </button>
      </div>

      {activeTab === 'articles' && (
        <div role="tabpanel" id="news-articles-panel" aria-labelledby="news-articles-tab">
        <>
      {/* Filters */}
      <div className="bg-white rounded-2xl shadow-sm border border-gray-100 p-4 mb-6">
        <div className="flex flex-col sm:flex-row gap-3">
          <div className="relative flex-1">
            <Search className="absolute left-3.5 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400" />
            <input
              type="text"
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              placeholder="Search news..."
              className="w-full pl-10 pr-4 py-2.5 rounded-xl border border-gray-200 focus:outline-none focus:ring-2 focus:ring-ocean-500/20 focus:border-ocean-400 text-sm transition-all"
            />
          </div>
          <div className="flex items-center gap-2">
            <Filter className="w-4 h-4 text-gray-400" />
            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="px-4 py-2.5 rounded-xl border border-gray-200 text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500/20 focus:border-ocean-400 bg-white transition-all"
            >
              <option value="all">All Statuses</option>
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
          { label: 'Total', key: 'total', icon: BarChart3, color: 'bg-gray-100 text-gray-700', iconBg: 'bg-gray-100 text-gray-600' },
          { label: 'Published', key: 'published', icon: CheckCircle2, color: 'bg-green-100 text-green-700', iconBg: 'bg-green-100 text-green-600' },
          { label: 'Draft', key: 'draft', icon: FileText, color: 'bg-gray-100 text-gray-700', iconBg: 'bg-gray-100 text-gray-600' },
          { label: 'Archived', key: 'archived', icon: ArchiveRestore, color: 'bg-slate-100 text-slate-700', iconBg: 'bg-slate-100 text-slate-600' },
        ].map((stat) => (
          <div key={stat.label} className="bg-white rounded-2xl border border-gray-100 p-5 shadow-sm flex items-center gap-4">
            <div className={cn('w-10 h-10 rounded-xl flex items-center justify-center', stat.iconBg)}>
              <stat.icon className="w-5 h-5" />
            </div>
            <div>
              <p className="text-2xl font-bold text-gray-900 leading-none">{adminStats[stat.key]?.toLocaleString() || '0'}</p>
              <p className="text-xs text-gray-500 font-medium mt-1">{stat.label}</p>
            </div>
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
          <button onClick={() => fetchNews(false, 0)} className="px-4 py-2 bg-ocean-600 text-white rounded-lg text-sm">Retry</button>
        </div>
      ) : news.length === 0 ? (
        <div className="bg-white rounded-2xl border border-gray-100 p-14 text-center">
          <div className="w-16 h-16 bg-gray-50 rounded-2xl flex items-center justify-center mx-auto mb-4">
            <Newspaper className="w-8 h-8 text-gray-300" />
          </div>
          <h3 className="text-xl font-bold text-gray-900 mb-2">No news items</h3>
          <p className="text-gray-500 mb-6 max-w-sm mx-auto">Create your first news article to share with your alumni community.</p>
          <button
            onClick={() => { setEditingItem(null); setShowCreateModal(true); }}
            className="inline-flex items-center gap-2 px-5 py-2.5 bg-ocean-600 text-white rounded-xl text-sm font-medium hover:bg-ocean-700 transition-colors shadow-sm"
          >
            <Plus className="w-4 h-4" />
            Create News
          </button>
        </div>
      ) : (
        <div className="bg-white rounded-2xl border border-gray-100 overflow-hidden shadow-sm">
          {/* Bulk action bar */}
          {selectedIds.size > 0 && (
            <div className="flex items-center justify-between px-5 py-3.5 bg-ocean-50/80 border-b border-ocean-100">
              <p className="text-sm font-bold text-ocean-800">{selectedIds.size} selected</p>
              <div className="flex items-center gap-2">
                <button
                  onClick={() => setSelectedIds(new Set())}
                  className="px-3 py-1.5 text-sm font-medium text-ocean-700 hover:bg-white rounded-lg transition-colors border border-ocean-200"
                >
                  Clear
                </button>
                <button
                  onClick={handleBulkArchive}
                  className="inline-flex items-center gap-1.5 px-3 py-1.5 bg-slate-600 text-white rounded-lg text-sm font-medium hover:bg-slate-700 transition-colors shadow-sm"
                >
                  <Archive className="w-4 h-4" />
                  Archive
                </button>
                <button
                  onClick={handleBulkPublish}
                  className="inline-flex items-center gap-1.5 px-3 py-1.5 bg-green-600 text-white rounded-lg text-sm font-medium hover:bg-green-700 transition-colors shadow-sm"
                >
                  <Send className="w-4 h-4" />
                  Publish
                </button>
                <button
                  onClick={handleBulkDelete}
                  className="inline-flex items-center gap-1.5 px-3 py-1.5 bg-red-600 text-white rounded-lg text-sm font-medium hover:bg-red-700 transition-colors shadow-sm"
                >
                  <Trash2 className="w-4 h-4" />
                  Delete
                </button>
              </div>
            </div>
          )}
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead className="bg-gray-50/80 border-b border-gray-100">
                <tr>
                  <th className="px-4 py-3.5 w-10">
                    <input
                      type="checkbox"
                      aria-label="Select all news articles"
                      checked={news.length > 0 && selectedIds.size === news.length}
                      onChange={selectAll}
                      className="w-4 h-4 text-ocean-600 rounded border-gray-300 focus:ring-ocean-500"
                    />
                  </th>
                  <th className="px-4 py-3.5 text-left font-semibold text-gray-700 text-xs uppercase tracking-wider">Title</th>
                  <th className="px-4 py-3.5 text-left font-semibold text-gray-700 text-xs uppercase tracking-wider">Status</th>
                  <th className="px-4 py-3.5 text-left font-semibold text-gray-700 text-xs uppercase tracking-wider">Category</th>
                  <th className="px-4 py-3.5 text-left font-semibold text-gray-700 text-xs uppercase tracking-wider">Group</th>
                  <th className="px-4 py-3.5 text-left font-semibold text-gray-700 text-xs uppercase tracking-wider">Author</th>
                  <th className="px-4 py-3.5 text-left font-semibold text-gray-700 text-xs uppercase tracking-wider">Views</th>
                  <th className="px-4 py-3.5 text-left font-semibold text-gray-700 text-xs uppercase tracking-wider">Date</th>
                  <th className="px-4 py-3.5 text-right font-semibold text-gray-700 text-xs uppercase tracking-wider">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-gray-50">
                {news.map((item) => (
                  <tr key={item.id} className={cn('hover:bg-gray-50/60 transition-colors', selectedIds.has(item.id) && 'bg-ocean-50/30')}>
                    <td className="px-4 py-3.5">
                      <input
                        type="checkbox"
                        aria-label={`Select ${item.title || 'news item'}`}
                        checked={selectedIds.has(item.id)}
                        onChange={() => toggleSelect(item.id)}
                        className="w-4 h-4 text-ocean-600 rounded border-gray-300 focus:ring-ocean-500"
                      />
                    </td>
                    <td className="px-4 py-3.5">
                      <div className="flex items-center gap-3">
                        {item.featured_image_url ? (
                          <img src={item.featured_image_url} alt={`${item.title} featured thumbnail`} className="w-11 h-11 rounded-xl object-cover shrink-0 ring-1 ring-gray-100" />
                        ) : (
                          <div className="w-11 h-11 rounded-xl bg-gray-50 flex items-center justify-center shrink-0 ring-1 ring-gray-100">
                            <ImageIcon className="w-4 h-4 text-gray-300" />
                          </div>
                        )}
                        <div>
                          <div className="font-semibold text-gray-900 max-w-xs truncate text-sm">{item.title}</div>
                          {item.featured && <span className="text-[11px] text-slate-600 font-bold uppercase tracking-wide">Featured</span>}
                        </div>
                      </div>
                    </td>
                    <td className="px-4 py-3.5">
                      <span className={cn('px-2.5 py-1 rounded-full text-[11px] font-bold uppercase tracking-wide', statusColors[item.status])}>
                        {item.status}
                      </span>
                    </td>
                    <td className="px-4 py-3.5 text-gray-600 text-sm">{item.category?.name || '-'}</td>
                    <td className="px-4 py-3.5 text-gray-600 text-sm">{item.group?.name || 'Global'}</td>
                    <td className="px-4 py-3.5 text-gray-600 text-sm">{item.author?.full_name || '-'}</td>
                    <td className="px-4 py-3.5 text-gray-600 text-sm font-medium">{item.view_count?.toLocaleString?.() || item.view_count || 0}</td>
                    <td className="px-4 py-3.5 text-gray-400 text-xs font-medium">
                      {item.published_at ? format(new Date(item.published_at), 'MMM d, yyyy') : format(new Date(item.created_at), 'MMM d, yyyy')}
                    </td>
                    <td className="px-4 py-3.5">
                      <div className="flex items-center justify-end gap-0.5">
                        {item.status === 'pending' && (
                          <>
                            <button onClick={() => handleStatusChange(item.id, 'published')} className="p-2 rounded-lg text-green-600 hover:bg-green-50 transition-colors" title="Approve">
                              <CheckCircle className="w-4 h-4" />
                            </button>
                            <button onClick={() => handleStatusChange(item.id, 'draft')} className="p-2 rounded-lg text-red-600 hover:bg-red-50 transition-colors" title="Reject">
                              <XCircle className="w-4 h-4" />
                            </button>
                          </>
                        )}
                        <button onClick={() => handleToggleFeatured(item.id, item.featured)} className={cn('p-2 rounded-lg transition-colors', item.featured ? 'text-slate-600 hover:bg-slate-50' : 'text-gray-400 hover:bg-gray-100')} title="Toggle featured">
                          <Eye className="w-4 h-4" />
                        </button>
                        <button onClick={() => { setEditingItem(item); setShowCreateModal(true); }} className="p-2 rounded-lg text-ocean-600 hover:bg-ocean-50 transition-colors" title="Edit">
                          <Edit2 className="w-4 h-4" />
                        </button>
                        <button onClick={() => handleDelete(item.id)} className="p-2 rounded-lg text-red-600 hover:bg-red-50 transition-colors" title="Delete">
                          <Trash2 className="w-4 h-4" />
                        </button>
                      </div>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          {hasMore && (
            <div className="p-4 border-t border-gray-200 text-center">
              <button
                onClick={() => {
                  const nextPage = page + 1;
                  setPage(nextPage);
                  fetchNews(true, (nextPage - 1) * 25);
                }}
                disabled={loading}
                className="inline-flex items-center gap-2 px-4 py-2 text-sm text-ocean-600 hover:bg-ocean-50 rounded-lg transition-colors disabled:opacity-50"
              >
                <ChevronDown className="w-4 h-4" />
                Load more
              </button>
            </div>
          )}
        </div>
      )}
        </>
        </div>
      )}

      {activeTab === 'comments' && (
        <div role="tabpanel" id="news-comments-panel" aria-labelledby="news-comments-tab" className="space-y-6">
          {/* Comment search */}
          <div className="bg-white rounded-2xl shadow-sm border border-gray-100 p-4">
            <div className="relative">
              <Search className="absolute left-3.5 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400" />
              <input
                type="text"
                value={commentSearch}
                onChange={(e) => { setCommentSearch(e.target.value); }}
                placeholder="Search comments by content, author, or article..."
                className="w-full pl-10 pr-4 py-2.5 rounded-xl border border-gray-200 focus:outline-none focus:ring-2 focus:ring-ocean-500/20 focus:border-ocean-400 text-sm transition-all"
              />
            </div>
          </div>

          {commentsLoading ? (
            <div className="space-y-4">
              {[1, 2, 3].map((i) => (
                <div key={i} className="bg-white rounded-xl border border-gray-100 p-5">
                  <Skeleton className="h-4 w-48 mb-3" />
                  <Skeleton className="h-4 w-full mb-2" />
                  <Skeleton className="h-4 w-2/3" />
                </div>
              ))}
            </div>
          ) : comments.length === 0 ? (
            <div className="bg-white rounded-2xl border border-gray-100 p-14 text-center">
              <MessageSquare className="w-8 h-8 text-gray-300 mx-auto mb-3" />
              <h3 className="text-lg font-bold text-gray-900 mb-1">No comments found</h3>
              <p className="text-gray-500 text-sm">Comments will appear here once users start engaging with articles.</p>
            </div>
          ) : (
            <div className="space-y-4">
              {comments.map((comment) => (
                <div key={comment.id} className="bg-white rounded-xl border border-gray-100 p-5 shadow-sm">
                  <div className="flex items-start gap-3 mb-3">
                    {comment.user?.avatar_url ? (
                      <img src={comment.user.avatar_url} alt={`${comment.user?.full_name || 'User'}'s avatar`} className="w-8 h-8 rounded-full object-cover" />
                    ) : (
                      <div className="w-8 h-8 rounded-full bg-gray-100 flex items-center justify-center text-xs font-bold text-gray-500">
                        {comment.user?.full_name?.charAt(0) || '?'}
                      </div>
                    )}
                    <div className="flex-1 min-w-0">
                      <div className="flex items-center justify-between">
                        <p className="text-sm font-semibold text-gray-900">{comment.user?.full_name || 'Unknown'}</p>
                        <button
                          onClick={() => handleDeleteComment(comment.id)}
                          className="p-1.5 rounded-lg text-red-500 hover:bg-red-50 transition-colors"
                          title="Delete comment"
                        >
                          <Trash2 className="w-4 h-4" />
                        </button>
                      </div>
                      <p className="text-xs text-gray-400">
                        {format(new Date(comment.created_at), 'MMM d, yyyy • h:mm a')}
                      </p>
                    </div>
                  </div>
                  <p className="text-sm text-gray-700 leading-relaxed mb-3">{comment.content}</p>
                  <div className="flex items-center gap-2 text-xs">
                    <span className="text-gray-400">On:</span>
                    <a
                      href={`/news/${comment.news?.slug}`}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="text-ocean-600 hover:text-ocean-800 font-medium truncate"
                    >
                      {comment.news?.title || 'Unknown article'}
                    </a>
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      )}

      {/* Create/Edit Modal */}
      {showCreateModal && (
        <NewsEditorModal
          key={editingItem?.id || 'new'}
          item={editingItem}
          categories={categories}
          onClose={() => { setShowCreateModal(false); setEditingItem(null); }}
          onSave={() => { setShowCreateModal(false); setEditingItem(null); fetchNews(false, 0); }}
          authorId={user?.id}
        />
      )}

      <ConfirmationDialog
        isOpen={!!confirmDialog}
        onClose={() => setConfirmDialog(null)}
        onConfirm={confirmDialog?.onConfirm}
        title={confirmDialog?.title || ''}
        description={confirmDialog?.description || ''}
        confirmText={confirmDialog?.confirmText || 'Confirm'}
        variant={confirmDialog?.variant || 'danger'}
        loading={confirmDialog?.loading}
      />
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
  const [scheduledAt, setScheduledAt] = useState(item?.scheduled_at ? item.scheduled_at.split('T')[0] : '');
  const [seoTitle, setSeoTitle] = useState(item?.seo_title || '');
  const [seoDescription, setSeoDescription] = useState(item?.seo_description || '');
  const [saving, setSaving] = useState(false);
  const [imageFile, setImageFile] = useState(null);
  const [imagePreview, setImagePreview] = useState(item?.featured_image_url || '');
  const [activeTab, setActiveTab] = useState('edit'); // 'edit' | 'preview' | 'seo'
  const [dragOver, setDragOver] = useState(false);
  const autosaveTimerRef = useRef(null);

  // ─── Autosave ──────────────────────────────────────────────────────────────
  const draftKey = item?.id ? `${AUTOSAVE_KEY}_${item.id}` : `${AUTOSAVE_KEY}_new`;

  useEffect(() => {
    // Restore draft on mount
    try {
      const raw = localStorage.getItem(draftKey);
      if (raw && !item) {
        const draft = JSON.parse(raw);
        if (draft.title) setTitle(draft.title);
        if (draft.excerpt) setExcerpt(draft.excerpt);
        if (draft.content) setContent(draft.content);
        if (draft.categoryId) setCategoryId(draft.categoryId);
        if (draft.status) setStatus(draft.status);
        if (draft.featured !== undefined) setFeatured(draft.featured);
        if (draft.expiresAt) setExpiresAt(draft.expiresAt);
        if (draft.scheduledAt) setScheduledAt(draft.scheduledAt);
        if (draft.seoTitle) setSeoTitle(draft.seoTitle);
        if (draft.seoDescription) setSeoDescription(draft.seoDescription);
      }
    } catch { /* ignore */ }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  useEffect(() => {
    if (autosaveTimerRef.current) clearTimeout(autosaveTimerRef.current);
    autosaveTimerRef.current = setTimeout(() => {
      try {
        localStorage.setItem(draftKey, JSON.stringify({
          title, excerpt, content, categoryId, status, featured, expiresAt, scheduledAt, seoTitle, seoDescription
        }));
      } catch { /* ignore */ }
    }, 2000);
    return () => {
      if (autosaveTimerRef.current) clearTimeout(autosaveTimerRef.current);
    };
  }, [title, excerpt, content, categoryId, status, featured, expiresAt, scheduledAt, seoTitle, seoDescription, draftKey]);

  const clearDraft = () => {
    try { localStorage.removeItem(draftKey); } catch { /* ignore */ }
  };

  const handleImageChange = async (e) => {
    const file = e.target.files[0];
    if (!file) return;
    const validation = await validateNewsImage(file);
    if (!validation.valid) {
      toast.error(validation.error);
      return;
    }
    setImageFile(file);
    setImagePreview(URL.createObjectURL(file));
  };

  const handleDrop = async (e) => {
    e.preventDefault();
    e.stopPropagation();
    setDragOver(false);
    const file = e.dataTransfer.files[0];
    if (!file) return;
    const validation = await validateNewsImage(file);
    if (!validation.valid) {
      toast.error(validation.error);
      return;
    }
    setImageFile(file);
    setImagePreview(URL.createObjectURL(file));
  };

  const handleDragOver = (e) => {
    e.preventDefault();
    e.stopPropagation();
    setDragOver(true);
  };

  const handleDragLeave = (e) => {
    e.preventDefault();
    e.stopPropagation();
    setDragOver(false);
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!title.trim() || !content.trim()) {
      toast.error('Title and content are required');
      return;
    }
    setSaving(true);
    try {
      if (item) {
        await updateNewsArticle(item.id, {
          title,
          excerpt,
          content,
          categoryId,
          status,
          featured,
          expiresAt: expiresAt ? new Date(expiresAt).toISOString() : null,
          scheduledAt: scheduledAt ? new Date(scheduledAt).toISOString() : null,
          seoTitle,
          seoDescription,
          publishedAt: status === 'published' && !item.published_at ? new Date().toISOString() : undefined,
        });
        if (imageFile) {
          await updateNewsImage(item.id, imageFile, authorId, item.featured_image_path);
        }
        toast.success('News updated');
      } else {
        await createNewsArticle({
          title,
          excerpt: excerpt.trim() || title.trim(),
          content,
          categoryId,
          status,
          expiresAt: expiresAt ? new Date(expiresAt).toISOString() : null,
          scheduledAt: scheduledAt ? new Date(scheduledAt).toISOString() : null,
          seoTitle,
          seoDescription,
          imageFile,
          userId: authorId,
        });
        toast.success('News created');
      }
      clearDraft();
      onSave();
    } catch (err) {
      toast.error(err.message || 'Failed to save');
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="fixed inset-0 z-[var(--fc-layer-modal-content)] flex items-center justify-center p-4">
      <div className="absolute inset-0 bg-black/40 backdrop-blur-sm" onClick={onClose} />
      <div className="relative bg-white rounded-2xl shadow-2xl w-full max-w-2xl max-h-[90vh] overflow-y-auto border border-gray-100">
        <div className="sticky top-0 bg-white/95 backdrop-blur-md border-b border-gray-100 px-6 py-4 flex items-center justify-between z-10">
          <h2 className="text-lg font-bold text-gray-900">{item ? 'Edit News' : 'Create News'}</h2>
          <button onClick={onClose} aria-label="Close" className="p-2 hover:bg-gray-100 rounded-xl transition-colors"><X className="w-5 h-5 text-gray-500" /></button>
        </div>

        {/* Tabs */}
        <div className="flex border-b border-gray-100 px-2">
          <button
            type="button"
            onClick={() => setActiveTab('edit')}
            className={`flex items-center gap-2 px-5 py-3 text-sm font-bold border-b-2 transition-colors ${
              activeTab === 'edit' ? 'border-ocean-600 text-ocean-700' : 'border-transparent text-gray-400 hover:text-gray-700'
            }`}
          >
            <Edit2 className="w-4 h-4" />
            Edit
          </button>
          <button
            type="button"
            onClick={() => setActiveTab('preview')}
            className={`flex items-center gap-2 px-5 py-3 text-sm font-bold border-b-2 transition-colors ${
              activeTab === 'preview' ? 'border-ocean-600 text-ocean-700' : 'border-transparent text-gray-400 hover:text-gray-700'
            }`}
          >
            <MonitorPlay className="w-4 h-4" />
            Preview
          </button>
          <button
            type="button"
            onClick={() => setActiveTab('seo')}
            className={`flex items-center gap-2 px-5 py-3 text-sm font-bold border-b-2 transition-colors ${
              activeTab === 'seo' ? 'border-ocean-600 text-ocean-700' : 'border-transparent text-gray-400 hover:text-gray-700'
            }`}
          >
            <Search className="w-4 h-4" />
            SEO
          </button>
        </div>

        {activeTab === 'edit' ? (
          <form onSubmit={handleSubmit} className="p-6 space-y-5">
            <div>
              <label className="block text-sm font-semibold text-gray-700 mb-1.5">Title *</label>
              <input value={title} onChange={(e) => setTitle(e.target.value)} className="w-full px-4 py-2.5 border border-gray-200 rounded-xl focus:outline-none focus:ring-2 focus:ring-ocean-500/20 focus:border-ocean-400 text-sm transition-all" required />
            </div>
            <div>
              <label className="block text-sm font-semibold text-gray-700 mb-1.5">Excerpt</label>
              <input value={excerpt} onChange={(e) => setExcerpt(e.target.value)} className="w-full px-4 py-2.5 border border-gray-200 rounded-xl focus:outline-none focus:ring-2 focus:ring-ocean-500/20 focus:border-ocean-400 text-sm transition-all" />
            </div>
            <div>
              <label className="block text-sm font-semibold text-gray-700 mb-1.5">Content *</label>
              <TiptapEditor value={content} onChange={setContent} placeholder="Write your article content..." />
            </div>
            <div className="grid grid-cols-2 gap-4">
              <div>
                <label className="block text-sm font-semibold text-gray-700 mb-1.5">Category</label>
                <select value={categoryId} onChange={(e) => setCategoryId(e.target.value)} className="w-full px-4 py-2.5 border border-gray-200 rounded-xl text-sm bg-white focus:outline-none focus:ring-2 focus:ring-ocean-500/20 focus:border-ocean-400 transition-all">
                  <option value="">None</option>
                  {categories.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
                </select>
              </div>
              <div>
                <label className="block text-sm font-semibold text-gray-700 mb-1.5">Status</label>
                <select value={status} onChange={(e) => setStatus(e.target.value)} className="w-full px-4 py-2.5 border border-gray-200 rounded-xl text-sm bg-white focus:outline-none focus:ring-2 focus:ring-ocean-500/20 focus:border-ocean-400 transition-all">
                  <option value="draft">Draft</option>
                  <option value="published">Published</option>
                  <option value="archived">Archived</option>
                </select>
              </div>
            </div>
            <div>
              <label className="block text-sm font-semibold text-gray-700 mb-1.5">Cover Image</label>
              <div
                onDrop={handleDrop}
                onDragOver={handleDragOver}
                onDragLeave={handleDragLeave}
                className={cn(
                  'relative flex items-center gap-4 p-4 rounded-2xl border-2 border-dashed transition-all',
                  dragOver
                    ? 'border-ocean-400 bg-ocean-50/50'
                    : 'border-gray-200 bg-white hover:border-gray-300'
                )}
              >
                {imagePreview ? (
                  <div className="relative shrink-0">
                    <img src={imagePreview} alt="Preview" className="w-24 h-24 rounded-xl object-cover ring-1 ring-gray-100" />
                    <button
                      type="button"
                      onClick={() => { setImageFile(null); setImagePreview(''); }}
                      className="absolute -top-2 -right-2 bg-red-500 text-white rounded-full p-1 hover:bg-red-600 shadow-sm"
                    >
                      <X className="w-3 h-3" />
                    </button>
                  </div>
                ) : (
                  <div className="w-24 h-24 rounded-xl bg-gray-50 flex flex-col items-center justify-center text-gray-300 shrink-0">
                    <ImageIcon className="w-6 h-6 mb-1" />
                    <span className="text-xs">No image</span>
                  </div>
                )}
                <div className="flex-1 min-w-0">
                  <p className="text-sm text-gray-600 font-medium">
                    {dragOver ? 'Drop image here' : imagePreview ? 'Replace cover image' : 'Drag & drop an image here'}
                  </p>
                  <p className="text-xs text-gray-400 mt-1">
                    {dragOver ? 'Release to upload' : 'or click to browse. JPEG, PNG, WebP, or GIF (max 5MB)'}
                  </p>
                  <label className={cn(
                    'cursor-pointer inline-flex items-center gap-2 mt-3 px-4 py-2 rounded-xl text-sm font-medium transition-colors',
                    dragOver
                      ? 'bg-ocean-600 text-white hover:bg-ocean-700'
                      : 'bg-gray-100 text-gray-700 hover:bg-gray-200'
                  )}>
                    <Plus className="w-4 h-4" />
                    {imagePreview ? 'Change Image' : 'Browse Files'}
                    <input type="file" accept="image/jpeg,image/png,image/webp,image/gif" className="hidden" onChange={handleImageChange} />
                  </label>
                </div>
              </div>
            </div>
            <div className="grid grid-cols-2 gap-4">
              <div>
                <label className="block text-sm font-semibold text-gray-700 mb-1.5">Expires At</label>
                <input type="date" value={expiresAt} onChange={(e) => setExpiresAt(e.target.value)} className="w-full px-4 py-2.5 border border-gray-200 rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500/20 focus:border-ocean-400 transition-all" />
              </div>
              <div>
                <label className="block text-sm font-semibold text-gray-700 mb-1.5">Scheduled At</label>
                <input type="datetime-local" value={scheduledAt} onChange={(e) => setScheduledAt(e.target.value)} className="w-full px-4 py-2.5 border border-gray-200 rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500/20 focus:border-ocean-400 transition-all" />
              </div>
            </div>
            <div className="flex items-center gap-2.5">
              <input type="checkbox" id="featured" checked={featured} onChange={(e) => setFeatured(e.target.checked)} className="w-4 h-4 text-ocean-600 rounded border-gray-300 focus:ring-ocean-500" />
              <label htmlFor="featured" className="text-sm text-gray-700 font-medium">Featured on homepage</label>
            </div>
            <div className="flex justify-end gap-3 pt-4 border-t border-gray-100">
              <button type="button" onClick={onClose} className="px-5 py-2.5 border border-gray-200 rounded-xl text-sm font-medium hover:bg-gray-50 transition-colors">Cancel</button>
              <button type="submit" disabled={saving} className="px-5 py-2.5 bg-ocean-600 text-white rounded-xl text-sm font-medium hover:bg-ocean-700 disabled:opacity-50 shadow-sm transition-colors">
                {saving ? 'Saving...' : (item ? 'Update' : 'Create')}
              </button>
            </div>
          </form>
        ) : activeTab === 'seo' ? (
          /* SEO Tab */
          <form onSubmit={handleSubmit} className="p-6 space-y-5">
            <div>
              <label className="block text-sm font-semibold text-gray-700 mb-1.5">SEO Title</label>
              <input
                value={seoTitle}
                onChange={(e) => setSeoTitle(e.target.value)}
                placeholder={title || 'Article title will be used'}
                className="w-full px-4 py-2.5 border border-gray-200 rounded-xl focus:outline-none focus:ring-2 focus:ring-ocean-500/20 focus:border-ocean-400 text-sm transition-all"
              />
              <p className="text-xs text-gray-400 mt-1.5">Override the browser tab title. Default: article title.</p>
            </div>
            <div>
              <label className="block text-sm font-semibold text-gray-700 mb-1.5">SEO Description</label>
              <textarea
                value={seoDescription}
                onChange={(e) => setSeoDescription(e.target.value)}
                placeholder={excerpt || 'Article excerpt will be used'}
                rows={3}
                className="w-full px-4 py-2.5 border border-gray-200 rounded-xl focus:outline-none focus:ring-2 focus:ring-ocean-500/20 focus:border-ocean-400 text-sm transition-all"
              />
              <p className="text-xs text-gray-400 mt-1.5">Meta description for search engines. Default: excerpt or first 160 chars of content.</p>
            </div>
            <div className="flex justify-end gap-3 pt-4 border-t border-gray-100">
              <button type="button" onClick={onClose} className="px-5 py-2.5 border border-gray-200 rounded-xl text-sm font-medium hover:bg-gray-50 transition-colors">Cancel</button>
              <button type="submit" disabled={saving} className="px-5 py-2.5 bg-ocean-600 text-white rounded-xl text-sm font-medium hover:bg-ocean-700 disabled:opacity-50 shadow-sm transition-colors">
                {saving ? 'Saving...' : (item ? 'Update' : 'Create')}
              </button>
            </div>
          </form>
        ) : (
          /* Preview Tab */
          <div className="p-6">
            <div className="max-w-none">
              {imagePreview && (
                <div className="w-full aspect-[21/9] rounded-2xl overflow-hidden mb-6 shadow-sm">
                  <img src={imagePreview} alt={title} className="w-full h-full object-cover" />
                </div>
              )}
              <div className="flex items-center gap-2 flex-wrap mb-3">
                {categoryId && categories.find((c) => c.id === categoryId) && (
                  <span className="px-2.5 py-1 bg-ocean-100 text-ocean-700 text-xs font-bold uppercase tracking-wide rounded-full">
                    {categories.find((c) => c.id === categoryId)?.name}
                  </span>
                )}
                {featured && (
                  <span className="px-2.5 py-1 bg-slate-100 text-slate-700 text-xs font-bold uppercase tracking-wide rounded-full">Featured</span>
                )}
              </div>
              <h1 className="text-2xl md:text-4xl font-bold text-gray-900 mb-4 leading-tight font-serif">{title || 'Untitled Article'}</h1>
              <div className="flex items-center gap-3 pb-6 border-b border-gray-100 mb-6">
                <div className="text-xs text-gray-500 font-medium">
                  {status === 'published' ? (
                    <span className="flex items-center gap-1"><Calendar className="w-3 h-3" />{format(new Date(), 'MMM d, yyyy')}</span>
                  ) : (
                    <span className="px-2.5 py-1 rounded-full text-xs font-bold uppercase tracking-wide bg-gray-100 text-gray-600">{status}</span>
                  )}
                </div>
              </div>
              {excerpt && (
                <p className="text-lg text-gray-600 font-medium mb-6 leading-relaxed font-serif">{excerpt}</p>
              )}
              <div
                className="prose prose-lg prose-gray max-w-none text-gray-800 leading-relaxed"
                dangerouslySetInnerHTML={{
                  __html: sanitizeRichContent(content || '<p class="text-gray-400 italic">No content yet...</p>'),
                }}
              />
            </div>
          </div>
        )}
      </div>
    </div>
  );
}
