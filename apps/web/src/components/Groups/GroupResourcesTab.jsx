import React, { useState, useEffect, useCallback } from 'react';
import PropTypes from 'prop-types';
import { toast } from 'react-hot-toast';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import { Skeleton } from '../ui/skeleton';
import { DeleteConfirmationDialog } from '../shared/ConfirmationDialog';
import { captureException } from '../../utils/sentry';
import { trackGroupEvent } from '../../utils/groupAnalytics';
import {
  Link2, FileText, Image, Video, Pin, PinOff,
  ExternalLink, Trash2, Plus, Loader2, File
} from 'lucide-react';
import { cn } from '../../lib/utils';
import { format } from 'date-fns';

const RESOURCE_ICONS = {
  link: Link2,
  document: FileText,
  image: Image,
  video: Video,
  other: File,
};

const RESOURCE_COLORS = {
  link: 'text-blue-600 bg-blue-50',
  document: 'text-amber-600 bg-amber-50',
  image: 'text-purple-600 bg-purple-50',
  video: 'text-red-600 bg-red-50',
  other: 'text-gray-600 bg-gray-50',
};

export default function GroupResourcesTab({ groupId, isMember, isAdmin, isModerator }) {
  const { user } = useAuth();
  const [resources, setResources] = useState([]);
  const [loading, setLoading] = useState(true);
  const [showCreate, setShowCreate] = useState(false);
  const [deleteDialogOpen, setDeleteDialogOpen] = useState(false);
  const [resourceToDelete, setResourceToDelete] = useState(null);
  const [deleteLoading, setDeleteLoading] = useState(false);

  useEffect(() => {
    if (!showCreate) return;
    const onKey = (e) => { if (e.key === 'Escape') setShowCreate(false); };
    document.addEventListener('keydown', onKey);
    return () => document.removeEventListener('keydown', onKey);
  }, [showCreate]);

  const fetchResources = useCallback(async () => {
    setLoading(true);
    try {
      const { data, error } = await supabase
        .schema('public').from('group_resources')
        .select(`
          id, title, description, resource_type, url, storage_path, file_size, mime_type,
          is_pinned, pin_order, download_count, created_at,
          uploader:uploaded_by(id, full_name, avatar_url)
        `)
        .eq('group_id', groupId)
        .order('is_pinned', { ascending: false })
        .order('pin_order', { ascending: true })
        .order('created_at', { ascending: false });

      if (error) throw error;
      setResources(data || []);
    } catch (err) {
      toast.error('Failed to load resources');
    } finally {
      setLoading(false);
    }
  }, [groupId]);

  useEffect(() => {
    if (isMember || isAdmin || isModerator) fetchResources();
  }, [fetchResources, isMember, isAdmin, isModerator]);

  const handlePinToggle = async (id, currentPinned) => {
    try {
      const { error } = await supabase
        .schema('public').from('group_resources')
        .update({ is_pinned: !currentPinned, pin_order: !currentPinned ? 0 : null })
        .eq('id', id);
      if (error) throw error;
      toast.success(currentPinned ? 'Unpinned' : 'Pinned');
      fetchResources();
    } catch (err) {
      captureException(err, { component: 'GroupResourcesTab', action: 'toggle_pin', extra: { resourceId: id, groupId } });
      toast.error('Failed to update pin');
    }
  };

  const handleDelete = (id) => {
    setResourceToDelete(id);
    setDeleteDialogOpen(true);
  };

  const doDelete = async () => {
    if (!resourceToDelete) return;
    setDeleteLoading(true);
    try {
      const { error } = await supabase.schema('public').from('group_resources').delete().eq('id', resourceToDelete);
      if (error) throw error;
      toast.success('Resource deleted');
      fetchResources();
    } catch (err) {
      captureException(err, { component: 'GroupResourcesTab', action: 'delete_resource', extra: { resourceId: resourceToDelete, groupId } });
      toast.error('Failed to delete');
    } finally {
      setDeleteLoading(false);
      setDeleteDialogOpen(false);
      setResourceToDelete(null);
    }
  };

  const handleDownload = async (resource) => {
    if (resource.url) {
      window.open(resource.url, '_blank', 'noopener,noreferrer');
    }
    // Increment download count atomically via RPC (fixes race condition)
    try {
      const { data: newCount, error } = await supabase.rpc(
        'increment_resource_download_count',
        { p_resource_id: resource.id }
      );
      if (error) throw error;
      // Optimistically update local state with server-returned count
      setResources(prev =>
        prev.map(r => (r.id === resource.id ? { ...r, download_count: newCount } : r))
      );
      trackGroupEvent('resource_downloaded', {
        resourceId: resource.id,
        groupId,
        resourceType: resource.resource_type,
      });
    } catch (err) {
      captureException(err, {
        component: 'GroupResourcesTab',
        action: 'increment_download_count',
        extra: { resourceId: resource.id, groupId },
      });
    }
  };

  if (loading) {
    return (
      <div className="space-y-3 p-4">
        {[1, 2, 3].map((i) => (
          <div key={i} className="bg-white rounded-lg border border-gray-200 p-4">
            <Skeleton className="h-5 w-2/3 mb-2" />
            <Skeleton className="h-4 w-1/2" />
          </div>
        ))}
      </div>
    );
  }

  return (
    <div className="p-4 space-y-4">
      {(isAdmin || isModerator) && (
        <div className="flex justify-end">
          <button
            onClick={() => setShowCreate(true)}
            className="inline-flex items-center gap-2 px-3 py-2 bg-ocean-600 text-white rounded-lg text-sm hover:bg-ocean-700 transition-colors"
          >
            <Plus className="w-4 h-4" />
            Add Resource
          </button>
        </div>
      )}

      {showCreate && (
        <CreateResourceForm
          groupId={groupId}
          userId={user?.id}
          onSuccess={() => { setShowCreate(false); fetchResources(); }}
          onCancel={() => setShowCreate(false)}
        />
      )}

      {resources.length === 0 ? (
        <div className="bg-white rounded-lg border border-gray-200 p-8 text-center">
          <Link2 className="w-10 h-10 text-gray-400 mx-auto mb-2" />
          <h3 className="text-base font-medium text-gray-900">No resources yet</h3>
          <p className="text-sm text-gray-500">Share documents, links, and files with the group</p>
        </div>
      ) : (
        <div className="space-y-3">
          {resources.map((resource) => {
            const Icon = RESOURCE_ICONS[resource.resource_type] || File;
            const colorClass = RESOURCE_COLORS[resource.resource_type] || RESOURCE_COLORS.other;
            const canManage = isAdmin || isModerator || resource.uploader?.id === user?.id;

            return (
              <div
                key={resource.id}
                className={cn(
                  'bg-white rounded-lg border border-gray-200 p-4 flex items-start gap-3',
                  resource.is_pinned && 'border-amber-200 bg-amber-50/30'
                )}
              >
                <div className={cn('w-10 h-10 rounded-lg flex items-center justify-center flex-shrink-0', colorClass)}>
                  <Icon className="w-5 h-5" />
                </div>
                <div className="flex-1 min-w-0">
                  <div className="flex items-center gap-2 flex-wrap">
                    <h4 className="font-medium text-gray-900 truncate">{resource.title}</h4>
                    {resource.is_pinned && (
                      <span className="inline-flex items-center gap-1 px-2 py-0.5 bg-amber-100 text-amber-700 text-xs rounded-full font-medium">
                        <Pin className="w-3 h-3" />
                        Pinned
                      </span>
                    )}
                  </div>
                  {resource.description && (
                    <p className="text-sm text-gray-600 mt-1">{resource.description}</p>
                  )}
                  <div className="flex items-center gap-3 mt-2 text-xs text-gray-500">
                    <span>{resource.uploader?.full_name || 'Unknown'}</span>
                    <span>{format(new Date(resource.created_at), 'MMM d, yyyy')}</span>
                    {resource.file_size && (
                      <span>{(resource.file_size / 1024).toFixed(1)} KB</span>
                    )}
                    <span>{resource.download_count || 0} downloads</span>
                  </div>
                </div>
                <div className="flex items-center gap-1 flex-shrink-0">
                  <button
                    onClick={() => handleDownload(resource)}
                    className="p-1.5 text-gray-500 hover:bg-gray-100 rounded"
                    aria-label="Open or download resource"
                  >
                    <ExternalLink className="w-4 h-4" />
                  </button>
                  {canManage && (
                    <>
                      <button
                        onClick={() => handlePinToggle(resource.id, resource.is_pinned)}
                        className={cn(
                          'p-1.5 rounded',
                          resource.is_pinned ? 'text-amber-600 hover:bg-amber-50' : 'text-gray-500 hover:bg-gray-100'
                        )}
                        aria-label={resource.is_pinned ? 'Unpin resource' : 'Pin resource'}
                      >
                        {resource.is_pinned ? <PinOff className="w-4 h-4" /> : <Pin className="w-4 h-4" />}
                      </button>
                      <button
                        onClick={() => handleDelete(resource.id)}
                        className="p-1.5 text-red-500 hover:bg-red-50 rounded"
                        aria-label="Delete resource"
                      >
                        <Trash2 className="w-4 h-4" />
                      </button>
                    </>
                  )}
                </div>
              </div>
            );
          })}
        </div>
      )}

      <DeleteConfirmationDialog
        isOpen={deleteDialogOpen}
        onClose={() => { setDeleteDialogOpen(false); setResourceToDelete(null); }}
        onConfirm={doDelete}
        itemType="Resource"
        itemName=""
        loading={deleteLoading}
      />
    </div>
  );
}

function CreateResourceForm({ groupId, userId, onSuccess, onCancel }) {
  const [title, setTitle] = useState('');
  const [description, setDescription] = useState('');
  const [resourceType, setResourceType] = useState('link');
  const [url, setUrl] = useState('');
  const [saving, setSaving] = useState(false);

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!title.trim()) {
      toast.error('Title is required');
      return;
    }
    if (resourceType === 'link' && !url.trim()) {
      toast.error('URL is required for links');
      return;
    }
    setSaving(true);
    try {
      const { error } = await supabase.schema('public').from('group_resources').insert({
        group_id: groupId,
        uploaded_by: userId,
        title: title.trim(),
        description: description.trim() || null,
        resource_type: resourceType,
        url: url.trim() || null,
      });
      if (error) throw error;
      toast.success('Resource added');
      onSuccess();
    } catch (err) {
      toast.error(err.message || 'Failed to add resource');
    } finally {
      setSaving(false);
    }
  };

  return (
    <form onSubmit={handleSubmit} className="bg-white rounded-lg border border-gray-200 p-5 space-y-3">
      <h4 className="font-medium text-gray-900 flex items-center gap-2">
        <Plus className="w-4 h-4" />
        Add Resource
      </h4>
      <input
        value={title}
        onChange={(e) => setTitle(e.target.value)}
        placeholder="Resource title..."
        className="w-full px-3 py-2 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500"
        required
      />
      <textarea
        value={description}
        onChange={(e) => setDescription(e.target.value)}
        placeholder="Optional description..."
        rows={2}
        className="w-full px-3 py-2 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500"
      />
      <div className="grid grid-cols-2 gap-3">
        <div>
          <label className="block text-xs text-gray-500 font-medium mb-1">Type</label>
          <select
            value={resourceType}
            onChange={(e) => setResourceType(e.target.value)}
            className="w-full px-3 py-2 border border-gray-200 rounded-lg text-sm"
          >
            <option value="link">Link</option>
            <option value="document">Document</option>
            <option value="image">Image</option>
            <option value="video">Video</option>
            <option value="other">Other</option>
          </select>
        </div>
        <div>
          <label className="block text-xs text-gray-500 font-medium mb-1">URL</label>
          <input
            type="url"
            value={url}
            onChange={(e) => setUrl(e.target.value)}
            placeholder="https://..."
            className="w-full px-3 py-2 border border-gray-200 rounded-lg text-sm"
          />
        </div>
      </div>
      <div className="flex justify-end gap-2 pt-2">
        <button type="button" onClick={onCancel} className="px-3 py-2 border border-gray-300 rounded-lg text-sm hover:bg-gray-50">Cancel</button>
        <button type="submit" disabled={saving} className="px-3 py-2 bg-ocean-600 text-white rounded-lg text-sm hover:bg-ocean-700 disabled:opacity-50">
          {saving ? <Loader2 className="w-4 h-4 animate-spin" /> : 'Add Resource'}
        </button>
      </div>
    </form>
  );
}

GroupResourcesTab.propTypes = {
  groupId: PropTypes.string.isRequired,
  isMember: PropTypes.bool,
  isAdmin: PropTypes.bool,
  isModerator: PropTypes.bool,
};

CreateResourceForm.propTypes = {
  groupId: PropTypes.string.isRequired,
  userId: PropTypes.string,
  onSuccess: PropTypes.func.isRequired,
  onCancel: PropTypes.func.isRequired,
};
