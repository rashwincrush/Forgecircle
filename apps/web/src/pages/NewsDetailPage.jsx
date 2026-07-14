import React, { useState, useEffect, useRef, useMemo } from 'react';
import { useParams, useNavigate, Link } from 'react-router-dom';
import { toast } from 'react-hot-toast';
import DOMPurify from 'dompurify';
import { useAuth } from '../contexts/AuthContext';
import { Skeleton } from '../components/ui/skeleton';
import ShimmerImage from '../components/common/ShimmerImage';
import TiptapEditor from '../components/ui/TiptapEditor';
import {
  ArrowLeft, Calendar, Eye, Share2, MessageCircle, Send, Trash2, Edit2,
  Clock, Sparkles, TrendingUp, Newspaper, CornerDownRight,
} from 'lucide-react';
import { format, formatDistanceToNow } from 'date-fns';
import {
  fetchNewsBySlug,
  trackNewsView,
  fetchNewsComments,
  createNewsComment,
  updateNewsComment,
  deleteNewsComment,
  fetchPublishedNews,
} from '../api/news';
import { cn } from '../lib/utils';
import { getCategoryStyle, estimateReadingTime, formatRelativeTime } from '../lib/newsUI';

const FIVE_MINUTES = 5 * 60 * 1000;

export default function NewsDetailPage() {
  const { slug } = useParams();
  const navigate = useNavigate();
  const { user, loading: authLoading } = useAuth();
  const [article, setArticle] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [progress, setProgress] = useState(0);
  const contentRef = useRef(null);

  // Related articles
  const [related, setRelated] = useState([]);
  const [relatedLoading, setRelatedLoading] = useState(false);

  // Previous / Next navigation
  const [prevArticle, setPrevArticle] = useState(null);
  const [nextArticle, setNextArticle] = useState(null);

  // Comments state
  const [comments, setComments] = useState([]);
  const [commentText, setCommentText] = useState('');
  const [commentLoading, setCommentLoading] = useState(false);
  const [editingCommentId, setEditingCommentId] = useState(null);
  const [editText, setEditText] = useState('');
  const [replyingTo, setReplyingTo] = useState(null); // { id, name }
  const [replyText, setReplyText] = useState('');

  // Scroll progress
  useEffect(() => {
    const handleScroll = () => {
      const scrollTop = window.scrollY;
      const docHeight = document.documentElement.scrollHeight - window.innerHeight;
      const pct = docHeight > 0 ? (scrollTop / docHeight) * 100 : 0;
      setProgress(Math.min(100, Math.max(0, pct)));
    };
    window.addEventListener('scroll', handleScroll, { passive: true });
    return () => window.removeEventListener('scroll', handleScroll);
  }, []);

  // Fetch article
  useEffect(() => {
    if (authLoading) return;

    const fetchArticle = async () => {
      setLoading(true);
      setError(null);
      try {
        const row = await fetchNewsBySlug(slug);
        if (!row) {
          throw new Error('Article not found');
        }
        setArticle(row);

        // SEO meta tags
        const seoTitle = row.seo_title || row.title;
        const seoDesc = row.seo_description || row.excerpt || row.content?.substring(0, 160) || '';
        document.title = `${seoTitle} | News`;
        let metaDesc = document.querySelector('meta[name="description"]');
        if (!metaDesc) {
          metaDesc = document.createElement('meta');
          metaDesc.setAttribute('name', 'description');
          document.head.appendChild(metaDesc);
        }
        metaDesc.setAttribute('content', seoDesc);

        // Track view (rate-limited)
        if (user?.id) {
          try {
            const throttleKey = `news_view_${row.id}`;
            const lastView = localStorage.getItem(throttleKey);
            const now = Date.now();
            if (!lastView || now - parseInt(lastView, 10) > FIVE_MINUTES) {
              localStorage.setItem(throttleKey, String(now));
              await trackNewsView(row.id, user.id);
            }
          } catch {
            await trackNewsView(row.id, user.id);
          }
        }

        // Load comments (non-critical)
        try {
          const commentData = await fetchNewsComments(row.id);
          setComments(commentData);
        } catch {
          // Silently fail
        }

        // Load related articles (same category or recent)
        try {
          setRelatedLoading(true);
          const rel = await fetchPublishedNews({
            categoryId: row.category?.id || 'all',
            limit: 3,
          });
          setRelated((rel.items || []).filter((r) => r.slug !== row.slug).slice(0, 3));
        } catch {
          setRelated([]);
        } finally {
          setRelatedLoading(false);
        }

        // Load previous / next articles for navigation
        try {
          const all = await fetchPublishedNews({ limit: 50 });
          const items = all.items || [];
          const idx = items.findIndex((a) => a.slug === row.slug);
          setPrevArticle(idx > 0 ? items[idx - 1] : null);
          setNextArticle(idx >= 0 && idx < items.length - 1 ? items[idx + 1] : null);
        } catch {
          setPrevArticle(null);
          setNextArticle(null);
        }
      } catch (err) {
        setError(err.message || 'Failed to load article');
        document.title = 'Article Not Found | News';
      } finally {
        setLoading(false);
      }
    };

    if (slug) fetchArticle();

    return () => {
      document.title = 'ForgeCircle';
    };
  }, [slug, user?.id, authLoading]);

  const handleShare = async () => {
    try {
      await navigator.clipboard.writeText(window.location.href);
      toast.success('Link copied to clipboard');
    } catch {
      toast.error('Could not copy link');
    }
  };

  const MAX_COMMENT_LENGTH = 2000;

  const handlePostComment = async () => {
    if (!commentText.trim() || !article?.id || !user?.id) return;
    if (commentText.trim().length > MAX_COMMENT_LENGTH) {
      toast.error(`Comment must be under ${MAX_COMMENT_LENGTH} characters`);
      return;
    }
    setCommentLoading(true);
    try {
      const newComment = await createNewsComment({
        newsId: article.id,
        userId: user.id,
        content: commentText,
      });
      setComments((prev) => [...prev, newComment]);
      setCommentText('');
      toast.success('Comment posted');
    } catch (err) {
      toast.error(err.message || 'Failed to post comment');
    } finally {
      setCommentLoading(false);
    }
  };

  const handlePostReply = async (parentId) => {
    if (!replyText.trim() || !article?.id || !user?.id) return;
    if (replyText.trim().length > MAX_COMMENT_LENGTH) {
      toast.error(`Comment must be under ${MAX_COMMENT_LENGTH} characters`);
      return;
    }
    setCommentLoading(true);
    try {
      const newComment = await createNewsComment({
        newsId: article.id,
        userId: user.id,
        content: replyText,
        parentId,
      });
      setComments((prev) => [...prev, newComment]);
      setReplyText('');
      setReplyingTo(null);
      toast.success('Reply posted');
    } catch (err) {
      toast.error(err.message || 'Failed to post reply');
    } finally {
      setCommentLoading(false);
    }
  };

  // Build a nested comment tree from the flat comments list (which includes parent_id).
  // Replies are limited to MAX_NESTING_DEPTH levels of indentation.
  const MAX_NESTING_DEPTH = 3;

  const byIdRef = useRef(new Map());
  useEffect(() => {
    byIdRef.current = new Map(comments.map((c) => [c.id, c]));
  }, [comments]);

  const commentTree = useMemo(() => {
    const byId = new Map();
    comments.forEach((c) => byId.set(c.id, { ...c, replies: [] }));
    byIdRef.current = byId;
    const roots = [];
    byId.forEach((c) => {
      if (c.parent_id && byId.has(c.parent_id)) {
        byId.get(c.parent_id).replies.push(c);
      } else {
        roots.push(c);
      }
    });
    return roots;
  }, [comments]);

  // Recursive renderer for a single comment + its nested replies.
  // `depth` controls indentation (ml-4 per level), capped at MAX_NESTING_DEPTH.
  const renderComment = (comment, depth = 0) => {
    const canReply = depth < MAX_NESTING_DEPTH - 1;
    const isReplying = replyingTo?.id === comment.id;
    return (
      <div key={comment.id} className={depth > 0 ? `ml-4 md:ml-8 border-l border-gray-100 pl-4` : ''}>
        <div className="flex gap-4">
          <img
            src={comment.user?.avatar_url || '/default-avatar.svg'}
            alt={comment.user?.full_name || 'User'}
            className="w-10 h-10 rounded-full object-cover ring-2 ring-white shadow-sm shrink-0"
          />
          <div className="flex-1 min-w-0">
            <div className="flex items-center gap-2 mb-1">
              <span className="text-sm font-bold text-gray-900">{comment.user?.full_name || 'Anonymous'}</span>
              <span className="text-xs text-gray-400">
                {formatDistanceToNow(new Date(comment.created_at), { addSuffix: true })}
                {comment.updated_at !== comment.created_at && ' (edited)'}
              </span>
            </div>

            {editingCommentId === comment.id ? (
              <div className="space-y-2 bg-gray-50 rounded-xl p-4">
                <TiptapEditor value={editText} onChange={setEditText} placeholder="Edit your comment..." />
                <div className="flex gap-2">
                  <button
                    onClick={() => handleEditComment(comment.id)}
                    className="px-4 py-2 bg-ocean-600 text-white rounded-lg text-xs font-medium hover:bg-ocean-700"
                  >
                    Save
                  </button>
                  <button
                    onClick={() => { setEditingCommentId(null); setEditText(''); }}
                    className="px-4 py-2 border border-gray-200 rounded-lg text-xs hover:bg-white"
                  >
                    Cancel
                  </button>
                </div>
              </div>
            ) : (
              <div
                className="text-sm text-gray-700 prose prose-sm max-w-none bg-gray-50 rounded-xl p-4"
                dangerouslySetInnerHTML={{ __html: DOMPurify.sanitize(comment.content, { ALLOWED_TAGS: ['p', 'br', 'strong', 'em', 'a', 'ul', 'ol', 'li', 'span', 'div', 'code', 'pre', 'blockquote'], ALLOWED_ATTR: ['href', 'target', 'rel', 'class', 'style'], ALLOW_DATA_ATTR: false }) }}
              />
            )}

            {/* Action row: Reply (all users), Edit/Delete (owner only) */}
            {editingCommentId !== comment.id && (
              <div className="flex items-center gap-4 mt-2 ml-1">
                {user?.id && canReply && (
                  <button
                    onClick={() => {
                      setReplyingTo({ id: comment.id, name: comment.user?.full_name || 'comment' });
                      setReplyText('');
                      setEditingCommentId(null);
                    }}
                    className="inline-flex items-center gap-1 text-xs text-gray-500 hover:text-ocean-600 transition-colors font-medium"
                  >
                    <CornerDownRight className="w-3 h-3" /> Reply
                  </button>
                )}
                {user?.id === comment.user?.id && (
                  <>
                    <button
                      onClick={() => { setEditingCommentId(comment.id); setEditText(comment.content); setReplyingTo(null); }}
                      className="inline-flex items-center gap-1 text-xs text-gray-500 hover:text-ocean-600 transition-colors font-medium"
                    >
                      <Edit2 className="w-3 h-3" /> Edit
                    </button>
                    <button
                      onClick={() => handleDeleteComment(comment.id)}
                      className="inline-flex items-center gap-1 text-xs text-gray-500 hover:text-red-600 transition-colors font-medium"
                    >
                      <Trash2 className="w-3 h-3" /> Delete
                    </button>
                  </>
                )}
              </div>
            )}

            {/* Inline reply form */}
            {isReplying && user?.id && (
              <div className="mt-3 bg-white rounded-xl border border-gray-100 p-4">
                <div className="flex items-center gap-2 mb-2">
                  <CornerDownRight className="w-3.5 h-3.5 text-gray-400" />
                  <span className="text-xs text-gray-500">
                    Replying to <span className="font-medium text-gray-700">{replyingTo?.name}</span>
                  </span>
                  <button
                    onClick={() => { setReplyingTo(null); setReplyText(''); }}
                    className="ml-auto text-xs text-gray-400 hover:text-gray-700"
                  >
                    Cancel
                  </button>
                </div>
                <TiptapEditor value={replyText} onChange={setReplyText} placeholder="Write a reply…" className="mb-2" />
                <div className="flex items-center justify-between">
                  <span className={cn(
                    'text-xs font-medium',
                    replyText.length > MAX_COMMENT_LENGTH ? 'text-red-500' : 'text-gray-400'
                  )}>
                    {replyText.length} / {MAX_COMMENT_LENGTH}
                  </span>
                  <button
                    onClick={() => handlePostReply(comment.id)}
                    disabled={commentLoading || !replyText.trim() || replyText.length > MAX_COMMENT_LENGTH}
                    className="inline-flex items-center gap-2 px-4 py-2 bg-ocean-600 text-white rounded-lg text-xs font-medium hover:bg-ocean-700 disabled:opacity-50 transition-colors"
                  >
                    <Send className="w-3.5 h-3.5" />
                    {commentLoading ? 'Posting...' : 'Post Reply'}
                  </button>
                </div>
              </div>
            )}

            {/* Nested replies */}
            {comment.replies && comment.replies.length > 0 && (
              <div className="mt-4 space-y-6">
                {comment.replies.map((reply) => renderComment(reply, depth + 1))}
              </div>
            )}
          </div>
        </div>
      </div>
    );
  };

  const handleEditComment = async (commentId) => {
    if (!editText.trim()) return;
    if (editText.trim().length > MAX_COMMENT_LENGTH) {
      toast.error(`Comment must be under ${MAX_COMMENT_LENGTH} characters`);
      return;
    }
    try {
      await updateNewsComment(commentId, editText);
      setComments((prev) =>
        prev.map((c) => (c.id === commentId ? { ...c, content: editText, updated_at: new Date().toISOString() } : c))
      );
      setEditingCommentId(null);
      setEditText('');
      toast.success('Comment updated');
    } catch (err) {
      toast.error(err.message || 'Failed to update comment');
    }
  };

  const handleDeleteComment = async (commentId) => {
    if (!window.confirm('Delete this comment?')) return;
    try {
      await deleteNewsComment(commentId);
      setComments((prev) => prev.filter((c) => c.id !== commentId));
      toast.success('Comment deleted');
    } catch (err) {
      toast.error(err.message || 'Failed to delete comment');
    }
  };

  if (loading) {
    return (
      <div className="max-w-5xl mx-auto px-4 py-8">
        <Skeleton className="h-6 w-32 mb-6" />
        <Skeleton className="h-72 md:h-96 w-full rounded-2xl mb-8" />
        <Skeleton className="h-6 w-40 mb-4" />
        <Skeleton className="h-10 w-3/4 mb-6" />
        <Skeleton className="h-4 w-full mb-3" />
        <Skeleton className="h-4 w-full mb-3" />
        <Skeleton className="h-4 w-2/3 mb-3" />
        <Skeleton className="h-4 w-full mb-3" />
        <Skeleton className="h-4 w-5/6" />
      </div>
    );
  }

  if (error || !article) {
    return (
      <div className="max-w-3xl mx-auto px-4 py-16 text-center">
        <div className="w-16 h-16 bg-gray-50 rounded-2xl flex items-center justify-center mx-auto mb-4">
          <TrendingUp className="w-8 h-8 text-gray-300" />
        </div>
        <h2 className="text-2xl font-bold text-gray-900 mb-2 font-serif">Article not found</h2>
        <p className="text-gray-500 mb-8 max-w-md mx-auto">
          The announcement you are looking for may have been removed or is unavailable.
        </p>
        <Link
          to="/news"
          className="inline-flex items-center gap-2 px-5 py-2.5 bg-ocean-600 text-white rounded-xl text-sm font-medium hover:bg-ocean-700 transition-colors shadow-sm"
        >
          <ArrowLeft className="w-4 h-4" />
          Back to News
        </Link>
      </div>
    );
  }

  const catStyle = getCategoryStyle(article.category?.name);
  const readTime = estimateReadingTime(article.content);

  return (
    <div className="relative">
      {/* Reading Progress Bar */}
      <div className="fixed top-0 left-0 right-0 h-1 z-50 bg-gray-100">
        <div
          className="h-full bg-ocean-500 transition-all duration-150 ease-out"
          style={{ width: `${progress}%` }}
        />
      </div>

      {/* Sticky Back Navigation */}
      <div className="sticky top-1 z-40 max-w-5xl mx-auto px-4">
        <div className="flex items-center justify-between py-3">
          <button
            onClick={() => navigate(-1)}
            className="inline-flex items-center gap-2 px-3 py-2 bg-white/90 backdrop-blur-md rounded-xl text-sm text-gray-700 hover:bg-white hover:text-ocean-700 border border-gray-200/60 shadow-sm transition-all"
            aria-label="Go back"
          >
            <ArrowLeft className="w-4 h-4" />
            Back
          </button>
          <button
            onClick={handleShare}
            className="inline-flex items-center gap-2 px-3 py-2 bg-white/90 backdrop-blur-md rounded-xl text-sm text-gray-700 hover:bg-white hover:text-ocean-700 border border-gray-200/60 shadow-sm transition-all"
            title="Share"
            aria-label="Share article"
          >
            <Share2 className="w-4 h-4" />
            Share
          </button>
        </div>
      </div>

      <div className="max-w-5xl mx-auto px-4 pb-16">
        {/* Cinematic Hero */}
        {article.featured_image_url && (
          <div className="relative w-full aspect-[21/9] md:aspect-[21/8] rounded-3xl overflow-hidden mb-8 shadow-lg">
            <ShimmerImage
              src={article.featured_image_url}
              alt={article.title}
              containerClassName="w-full h-full"
            />
            <div className="absolute inset-0 bg-black/20" />
            <div className="absolute inset-0 bg-gradient-to-t from-black/60 via-transparent to-transparent" />
            {article.featured && (
              <div className="absolute top-4 left-4">
                <span className="inline-flex items-center gap-1 px-3 py-1.5 rounded-full text-xs font-bold bg-amber-400 text-amber-950 shadow-lg backdrop-blur-sm">
                  <Sparkles className="w-3.5 h-3.5" />
                  Featured
                </span>
              </div>
            )}
          </div>
        )}

        <div className="grid grid-cols-1 lg:grid-cols-[1fr_280px] gap-10">
          {/* Main Content */}
          <div>
            {/* Category */}
            <div className="flex items-center gap-2 mb-4">
              {article.category && (
                <span className={cn(
                  'px-3 py-1 rounded-full text-xs font-bold uppercase tracking-wider',
                  catStyle.bg,
                  catStyle.text
                )}>
                  {article.category.name}
                </span>
              )}
            </div>

            {/* Title */}
            <h1 className="text-3xl md:text-5xl font-bold text-gray-900 mb-6 font-serif leading-[1.15] tracking-tight">
              {article.title}
            </h1>

            {/* Author + Meta */}
            <div className="flex items-center justify-between flex-wrap gap-4 pb-8 mb-8 border-b border-gray-100">
              <div className="flex items-center gap-3">
                {article.author && (
                  <>
                    <img
                      src={article.author.avatar_url || '/default-avatar.svg'}
                      alt={article.author.full_name}
                      className="w-11 h-11 rounded-full object-cover ring-2 ring-white shadow-md"
                    />
                    <div>
                      <p className="text-sm font-semibold text-gray-900">{article.author.full_name}</p>
                      <div className="flex items-center gap-3 text-xs text-gray-500 mt-0.5">
                        <span className="flex items-center gap-1">
                          <Calendar className="w-3 h-3" />
                          {article.published_at
                            ? format(new Date(article.published_at), 'MMM d, yyyy')
                            : format(new Date(article.created_at), 'MMM d, yyyy')}
                        </span>
                        <span className="flex items-center gap-1">
                          <Clock className="w-3 h-3" />
                          {readTime} min read
                        </span>
                        <span className="flex items-center gap-1">
                          <Eye className="w-3 h-3" />
                          {article.view_count?.toLocaleString?.() || article.view_count || 0} views
                        </span>
                      </div>
                    </div>
                  </>
                )}
              </div>
            </div>

            {/* Excerpt */}
            {article.excerpt && (
              <p className="text-xl text-gray-600 font-medium mb-8 leading-relaxed font-serif">
                {article.excerpt}
              </p>
            )}

            {/* Content */}
            <article ref={contentRef} className="prose prose-lg prose-gray max-w-none prose-headings:font-serif prose-headings:tracking-tight prose-a:text-ocean-600 prose-a:no-underline hover:prose-a:underline">
              <div
                className="text-gray-800 leading-[1.8]"
                dangerouslySetInnerHTML={{ __html: DOMPurify.sanitize(article.content, { ALLOWED_TAGS: ['p', 'br', 'strong', 'em', 'a', 'ul', 'ol', 'li', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'blockquote', 'img', 'figure', 'figcaption', 'span', 'div', 'table', 'tr', 'td', 'th', 'thead', 'tbody', 'code', 'pre', 'hr'], ALLOWED_ATTR: ['href', 'target', 'rel', 'src', 'alt', 'style', 'class', 'width', 'height'], ALLOW_DATA_ATTR: false }) }}
              />
            </article>

            {/* Author Bio Card */}
            {article.author && (
              <div className="mt-12 p-6 bg-gray-50 rounded-2xl border border-gray-100">
                <p className="text-xs font-bold text-gray-400 uppercase tracking-widest mb-3">Written by</p>
                <div className="flex items-center gap-4">
                  <img
                    src={article.author.avatar_url || '/default-avatar.svg'}
                    alt={article.author.full_name}
                    className="w-14 h-14 rounded-full object-cover ring-2 ring-white shadow-sm"
                  />
                  <div>
                    <p className="text-base font-bold text-gray-900">{article.author.full_name}</p>
                    <p className="text-sm text-gray-500 mt-0.5">
                      Published on {article.published_at
                        ? format(new Date(article.published_at), 'MMMM d, yyyy')
                        : format(new Date(article.created_at), 'MMMM d, yyyy')}
                    </p>
                  </div>
                </div>
              </div>
            )}

            {/* Previous / Next Navigation */}
            {(prevArticle || nextArticle) && (
              <div className="mt-10 flex flex-col sm:flex-row gap-4">
                {prevArticle && (
                  <Link
                    to={`/news/${prevArticle.slug}`}
                    className="group flex items-center gap-4 p-5 bg-gray-50 rounded-2xl border border-gray-100 hover:border-ocean-200 hover:bg-white hover:shadow-sm transition-all flex-1 min-w-0"
                  >
                    <div className="shrink-0 w-8 h-8 rounded-lg bg-white border border-gray-100 flex items-center justify-center text-ocean-400 group-hover:text-ocean-600 group-hover:border-ocean-200 transition-colors">
                      <ArrowLeft className="w-4 h-4" />
                    </div>
                    <div className="min-w-0 text-left">
                      <p className="text-[11px] font-bold text-gray-400 uppercase tracking-widest mb-1">Previous Article</p>
                      <p className="text-sm font-bold text-gray-900 line-clamp-2 group-hover:text-ocean-700 transition-colors">
                        {prevArticle.title}
                      </p>
                    </div>
                  </Link>
                )}
                {nextArticle && (
                  <Link
                    to={`/news/${nextArticle.slug}`}
                    className="group flex items-center gap-4 p-5 bg-gray-50 rounded-2xl border border-gray-100 hover:border-ocean-200 hover:bg-white hover:shadow-sm transition-all flex-1 min-w-0 sm:flex-row-reverse"
                  >
                    <div className="shrink-0 w-8 h-8 rounded-lg bg-white border border-gray-100 flex items-center justify-center text-ocean-400 group-hover:text-ocean-600 group-hover:border-ocean-200 transition-colors">
                      <ArrowLeft className="w-4 h-4 rotate-180" />
                    </div>
                    <div className="min-w-0 text-left sm:text-right flex-1">
                      <p className="text-[11px] font-bold text-gray-400 uppercase tracking-widest mb-1">Next Article</p>
                      <p className="text-sm font-bold text-gray-900 line-clamp-2 group-hover:text-ocean-700 transition-colors">
                        {nextArticle.title}
                      </p>
                    </div>
                  </Link>
                )}
              </div>
            )}

            {/* Comments Section */}
            <section className="mt-14 pt-10 border-t border-gray-100" aria-label="Comments">
              <div className="flex items-center gap-2 mb-8">
                <div className="w-8 h-8 rounded-lg bg-ocean-100 flex items-center justify-center">
                  <MessageCircle className="w-4 h-4 text-ocean-600" />
                </div>
                <h2 className="text-xl font-bold text-gray-900 font-serif">
                  Comments ({comments.length})
                </h2>
              </div>

              {/* Comment form */}
              {user?.id && (
                <div className="mb-10 bg-white rounded-2xl border border-gray-100 p-5">
                  <div className="flex items-center gap-3 mb-3">
                    <img
                      src={user?.avatar_url || '/default-avatar.svg'}
                      alt={user?.full_name || 'You'}
                      className="w-8 h-8 rounded-full object-cover ring-2 ring-white shadow-sm"
                    />
                    <span className="text-sm font-medium text-gray-900">{user?.full_name || 'You'}</span>
                  </div>
                  <TiptapEditor
                    value={commentText}
                    onChange={setCommentText}
                    placeholder="Share your thoughts on this article..."
                    className="mb-3"
                  />
                  <div className="flex items-center justify-between">
                    <span className={cn(
                      'text-xs font-medium',
                      commentText.length > MAX_COMMENT_LENGTH ? 'text-red-500' : 'text-gray-400'
                    )}>
                      {commentText.length} / {MAX_COMMENT_LENGTH}
                    </span>
                    <button
                      onClick={handlePostComment}
                      disabled={commentLoading || !commentText.trim() || commentText.length > MAX_COMMENT_LENGTH}
                      className="inline-flex items-center gap-2 px-5 py-2.5 bg-ocean-600 text-white rounded-xl text-sm font-medium hover:bg-ocean-700 disabled:opacity-50 transition-colors shadow-sm"
                    >
                      <Send className="w-4 h-4" />
                      {commentLoading ? 'Posting...' : 'Post Comment'}
                    </button>
                  </div>
                </div>
              )}

              {/* Comments list (threaded, up to 3 levels deep) */}
              <div className="space-y-8">
                {comments.length === 0 ? (
                  <div className="text-center py-14 bg-gray-50/50 rounded-2xl border border-gray-100">
                    <div className="w-14 h-14 bg-white rounded-2xl border border-gray-100 flex items-center justify-center mx-auto mb-4 shadow-sm">
                      <MessageCircle className="w-6 h-6 text-gray-300" />
                    </div>
                    <p className="text-gray-900 text-sm font-bold mb-1">No comments yet</p>
                    <p className="text-gray-400 text-sm">Be the first to share your thoughts on this article.</p>
                  </div>
                ) : (
                  commentTree.map((comment) => renderComment(comment, 0))
                )}
              </div>
            </section>
          </div>

          {/* Sidebar */}
          <aside className="hidden lg:block space-y-8 sticky top-24 self-start h-fit">
            {/* Article Stats */}
            <div className="bg-white rounded-2xl border border-gray-100 p-5 shadow-sm">
              <p className="text-xs font-bold text-gray-400 uppercase tracking-widest mb-4">Article Info</p>
              <div className="space-y-3">
                <div className="flex items-center gap-3 text-sm text-gray-600">
                  <Clock className="w-4 h-4 text-ocean-500" />
                  {readTime} min read
                </div>
                <div className="flex items-center gap-3 text-sm text-gray-600">
                  <Eye className="w-4 h-4 text-ocean-500" />
                  {article.view_count?.toLocaleString?.() || article.view_count || 0} views
                </div>
                <div className="flex items-center gap-3 text-sm text-gray-600">
                  <Calendar className="w-4 h-4 text-ocean-500" />
                  {article.published_at
                    ? format(new Date(article.published_at), 'MMM d, yyyy')
                    : format(new Date(article.created_at), 'MMM d, yyyy')}
                </div>
                <div className="flex items-center gap-3 text-sm text-gray-600">
                  <MessageCircle className="w-4 h-4 text-ocean-500" />
                  {comments.length} comment{comments.length !== 1 ? 's' : ''}
                </div>
              </div>
            </div>

            {/* Related Articles */}
            <div className="bg-white rounded-2xl border border-gray-100 p-5 shadow-sm">
              <p className="text-xs font-bold text-gray-400 uppercase tracking-widest mb-4">More to Read</p>
              {relatedLoading ? (
                <div className="space-y-3">
                  <Skeleton className="h-16 rounded-xl" />
                  <Skeleton className="h-16 rounded-xl" />
                  <Skeleton className="h-16 rounded-xl" />
                </div>
              ) : related.length === 0 ? (
                <p className="text-sm text-gray-400">No related articles yet.</p>
              ) : (
                <div className="space-y-4">
                  {related.map((item) => (
                    <Link
                      key={item.id}
                      to={`/news/${item.slug}`}
                      className="group flex gap-3 items-start"
                    >
                      {item.featured_image_url ? (
                        <ShimmerImage
                          src={item.featured_image_url}
                          alt={item.title}
                          containerClassName="w-14 h-14 rounded-lg shrink-0"
                          className="rounded-lg"
                        />
                      ) : (
                        <div className="w-14 h-14 rounded-lg bg-gray-50 flex items-center justify-center shrink-0">
                          <Newspaper className="w-5 h-5 text-gray-300" />
                        </div>
                      )}
                      <div className="min-w-0">
                        <p className="text-sm font-semibold text-gray-900 line-clamp-2 group-hover:text-ocean-700 transition-colors">
                          {item.title}
                        </p>
                        <p className="text-xs text-gray-400 mt-1">{formatRelativeTime(item.published_at || item.created_at)}</p>
                      </div>
                    </Link>
                  ))}
                </div>
              )}
            </div>

            {/* Back to News */}
            <Link
              to="/news"
              className="flex items-center gap-2 px-5 py-3 bg-ocean-50 text-ocean-700 rounded-2xl text-sm font-medium hover:bg-ocean-100 transition-colors"
            >
              <ArrowLeft className="w-4 h-4" />
              Browse all news
            </Link>
          </aside>
        </div>

        {/* Mobile: Related Articles (visible only on small screens) */}
        <div className="lg:hidden mt-12 pt-8 border-t border-gray-100">
          <div className="flex items-center gap-2 mb-5">
            <TrendingUp className="w-5 h-5 text-ocean-500" />
            <h3 className="text-sm font-bold text-gray-900 uppercase tracking-widest">More to Read</h3>
          </div>
          {related.length > 0 && (
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              {related.map((item) => (
                <Link
                  key={item.id}
                  to={`/news/${item.slug}`}
                  className="group flex gap-3 bg-white rounded-xl border border-gray-100 p-3 hover:border-ocean-200 transition-colors"
                >
                  {item.featured_image_url ? (
                    <ShimmerImage
                      src={item.featured_image_url}
                      alt={item.title}
                      containerClassName="w-16 h-16 rounded-lg shrink-0"
                      className="rounded-lg"
                    />
                  ) : (
                    <div className="w-16 h-16 rounded-lg bg-gray-50 flex items-center justify-center shrink-0">
                      <Newspaper className="w-5 h-5 text-gray-300" />
                    </div>
                  )}
                  <div className="min-w-0">
                    <p className="text-sm font-semibold text-gray-900 line-clamp-2 group-hover:text-ocean-700 transition-colors">
                      {item.title}
                    </p>
                    <p className="text-xs text-gray-400 mt-1">{formatRelativeTime(item.published_at || item.created_at)}</p>
                  </div>
                </Link>
              ))}
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
