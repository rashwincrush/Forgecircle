import React, { useState, useCallback, useRef, useEffect } from 'react';
import { X, Search, Users, Check, Loader2, UserPlus } from 'lucide-react';
import toast from 'react-hot-toast';
import {
  searchDirectoryUsers,
  createGroupConversation,
} from '../../api/dm';
import { getDisplayName } from '../../utils/displayName';
import { debounce } from '../../utils/debounce';
import logger from '../../utils/logger';

/**
 * CreateGroupChat — modal for creating a group conversation.
 *
 * Allows the user to pick a group name and select multiple participants from the
 * directory (via the secure directory RPC). On submit it creates a conversation
 * record with `is_group = true` and adds all selected participants (plus the
 * current user) to `conversation_participants`.
 *
 * Props:
 *   open        — boolean, controls visibility
 *   onClose     — () => void
 *   onCreated   — ({ conversationId, name }) => void
 *   currentUser — current user/profile object (must include .id)
 */
const CreateGroupChat = ({ open, onClose, onCreated, currentUser }) => {
  const [groupName, setGroupName] = useState('');
  const [searchQuery, setSearchQuery] = useState('');
  const [searchResults, setSearchResults] = useState([]);
  const [searching, setSearching] = useState(false);
  const [selected, setSelected] = useState([]); // [{ id, full_name, avatar_url }]
  const [submitting, setSubmitting] = useState(false);
  const currentUserId = currentUser?.id || null;

  // Reset state when the modal is closed
  useEffect(() => {
    if (!open) {
      setGroupName('');
      setSearchQuery('');
      setSearchResults([]);
      setSelected([]);
      setSubmitting(false);
      setSearching(false);
    }
  }, [open]);

  // Debounced directory search
  const doSearch = useCallback(async (query) => {
    const trimmed = (query || '').trim();
    if (!trimmed) {
      setSearchResults([]);
      setSearching(false);
      return;
    }
    setSearching(true);
    try {
      const rows = await searchDirectoryUsers(trimmed, 20);
      // Exclude the current user from results
      const filtered = (rows || []).filter((r) => r.id !== currentUserId);
      setSearchResults(filtered);
    } catch (err) {
      logger.error('CreateGroupChat: search failed', err);
      setSearchResults([]);
    } finally {
      setSearching(false);
    }
  }, [currentUserId]);

  const debouncedSearch = useRef(debounce(doSearch, 300));
  useEffect(() => {
    debouncedSearch.current = debounce(doSearch, 300);
  }, [doSearch]);

  useEffect(() => {
    if (!open) return;
    debouncedSearch.current(searchQuery);
  }, [searchQuery, open]);

  const toggleSelect = (user) => {
    setSelected((prev) => {
      const exists = prev.find((u) => u.id === user.id);
      if (exists) return prev.filter((u) => u.id !== user.id);
      return [...prev, {
        id: user.id,
        full_name: user.full_name || getDisplayName(user, null),
        avatar_url: user.avatar_url || null,
      }];
    });
  };

  const isSelected = (userId) => selected.some((u) => u.id === userId);

  const handleRemoveSelected = (userId) => {
    setSelected((prev) => prev.filter((u) => u.id !== userId));
  };

  const handleSubmit = async () => {
    if (!groupName.trim()) {
      toast.error('Please enter a group name');
      return;
    }
    if (selected.length === 0) {
      toast.error('Please select at least one participant');
      return;
    }
    setSubmitting(true);
    try {
      const participantIds = selected.map((u) => u.id);
      const result = await createGroupConversation(groupName, participantIds);
      toast.success(`Group "${result.name}" created`);
      if (onCreated) onCreated(result);
      onClose();
    } catch (err) {
      logger.error('CreateGroupChat: create failed', err);
      toast.error(err?.message || 'Failed to create group chat');
    } finally {
      setSubmitting(false);
    }
  };

  // Close on Escape
  useEffect(() => {
    if (!open) return;
    const onKey = (e) => {
      if (e.key === 'Escape' && !submitting) onClose();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open, onClose, submitting]);

  if (!open) return null;

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/40 p-4"
      role="dialog"
      aria-modal="true"
      aria-label="Create group chat"
      onClick={(e) => { if (e.target === e.currentTarget && !submitting) onClose(); }}
    >
      <div className="bg-white rounded-2xl shadow-xl w-full max-w-lg max-h-[90vh] flex flex-col overflow-hidden">
        {/* Header */}
        <div className="flex items-center justify-between px-5 py-4 border-b border-gray-100">
          <div className="flex items-center gap-2">
            <div className="w-8 h-8 rounded-lg bg-ocean-100 flex items-center justify-center">
              <Users className="w-4 h-4 text-ocean-600" />
            </div>
            <h2 className="text-lg font-semibold text-gray-900">New Group Chat</h2>
          </div>
          <button
            onClick={() => !submitting && onClose()}
            className="p-1.5 rounded-lg text-gray-400 hover:text-gray-700 hover:bg-gray-100 transition-colors"
            aria-label="Close"
            disabled={submitting}
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Body */}
        <div className="flex-1 overflow-y-auto px-5 py-4 space-y-4">
          {/* Group name */}
          <div>
            <label className="block text-xs font-medium text-gray-600 mb-1.5">Group name</label>
            <input
              type="text"
              value={groupName}
              onChange={(e) => setGroupName(e.target.value)}
              placeholder="e.g. Batch of 2018 — Planning"
              maxLength={100}
              className="w-full px-3 py-2 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500"
              disabled={submitting}
            />
          </div>

          {/* Selected participants */}
          {selected.length > 0 && (
            <div>
              <span className="block text-xs font-medium text-gray-600 mb-1.5">
                Participants ({selected.length})
              </span>
              <div className="flex flex-wrap gap-2">
                {selected.map((u) => (
                  <span
                    key={u.id}
                    className="inline-flex items-center gap-1.5 pl-1.5 pr-2 py-1 bg-ocean-50 border border-ocean-200 rounded-full text-xs text-ocean-800"
                  >
                    <span className="w-5 h-5 rounded-full bg-ocean-200 flex items-center justify-center text-[10px] font-bold text-ocean-800 overflow-hidden">
                      {u.avatar_url ? (
                        <img src={u.avatar_url} alt={`${u.full_name || 'User'} avatar`} className="w-full h-full object-cover" loading="lazy" />
                      ) : (
                        (u.full_name || 'U').charAt(0).toUpperCase()
                      )}
                    </span>
                    <span className="max-w-[120px] truncate">{u.full_name || 'User'}</span>
                    <button
                      onClick={() => handleRemoveSelected(u.id)}
                      className="text-ocean-500 hover:text-ocean-800"
                      aria-label={`Remove ${u.full_name || 'participant'}`}
                      disabled={submitting}
                    >
                      <X className="w-3 h-3" />
                    </button>
                  </span>
                ))}
              </div>
            </div>
          )}

          {/* Search */}
          <div>
            <label className="block text-xs font-medium text-gray-600 mb-1.5">Add participants</label>
            <div className="relative">
              <input
                type="text"
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                placeholder="Search alumni by name, company, or batch…"
                className="w-full pl-9 pr-3 py-2 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500"
                disabled={submitting}
              />
              <div className="absolute inset-y-0 left-0 flex items-center pl-3 pointer-events-none">
                {searching ? (
                  <Loader2 className="w-4 h-4 text-gray-400 animate-spin" />
                ) : (
                  <Search className="w-4 h-4 text-gray-400" />
                )}
              </div>
            </div>

            {/* Search results */}
            <div className="mt-2 max-h-64 overflow-y-auto border border-gray-100 rounded-lg divide-y divide-gray-50">
              {searchResults.length === 0 ? (
                <div className="p-6 text-center">
                  <UserPlus className="mx-auto h-8 w-8 text-gray-300" />
                  <p className="mt-2 text-xs text-gray-400">
                    {searchQuery ? 'No users found. Try a different search.' : 'Start typing to search the directory.'}
                  </p>
                </div>
              ) : (
                searchResults.map((user) => {
                  const selected_ = isSelected(user.id);
                  const name = user.full_name || getDisplayName(user, null);
                  const sub = [user.current_job_title, user.company_name, user.graduation_year && `Batch of ${user.graduation_year}`]
                    .filter(Boolean).join(' · ');
                  return (
                    <button
                      key={user.id}
                      onClick={() => toggleSelect(user)}
                      disabled={submitting}
                      className={`w-full flex items-center gap-3 px-3 py-2.5 text-left transition-colors ${
                        selected_ ? 'bg-ocean-50 hover:bg-ocean-100' : 'hover:bg-gray-50'
                      }`}
                    >
                      <div className="w-9 h-9 rounded-full bg-gray-100 flex items-center justify-center overflow-hidden shrink-0">
                        {user.avatar_url ? (
                          <img src={user.avatar_url} alt={name} className="w-full h-full object-cover" loading="lazy" />
                        ) : (
                          <span className="text-sm font-medium text-gray-500">{(name || 'U').charAt(0).toUpperCase()}</span>
                        )}
                      </div>
                      <div className="flex-1 min-w-0">
                        <div className="text-sm font-medium text-gray-900 truncate">{name}</div>
                        {sub && <div className="text-xs text-gray-500 truncate">{sub}</div>}
                      </div>
                      <div className={`w-5 h-5 rounded-full flex items-center justify-center shrink-0 ${
                        selected_ ? 'bg-ocean-600 text-white' : 'border border-gray-300 text-transparent'
                      }`}>
                        <Check className="w-3.5 h-3.5" />
                      </div>
                    </button>
                  );
                })
              )}
            </div>
          </div>
        </div>

        {/* Footer */}
        <div className="flex items-center justify-end gap-2 px-5 py-4 border-t border-gray-100 bg-gray-50/50">
          <button
            onClick={onClose}
            disabled={submitting}
            className="px-4 py-2 rounded-lg border border-gray-200 text-sm font-medium text-gray-700 hover:bg-white transition-colors disabled:opacity-50"
          >
            Cancel
          </button>
          <button
            onClick={handleSubmit}
            disabled={submitting || !groupName.trim() || selected.length === 0}
            className="inline-flex items-center gap-2 px-4 py-2 rounded-lg bg-ocean-600 text-white text-sm font-medium hover:bg-ocean-700 transition-colors disabled:opacity-50"
          >
            {submitting ? (
              <>
                <Loader2 className="w-4 h-4 animate-spin" />
                Creating…
              </>
            ) : (
              <>
                <Users className="w-4 h-4" />
                Create Group
              </>
            )}
          </button>
        </div>
      </div>
    </div>
  );
};

export default CreateGroupChat;
