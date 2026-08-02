/**
 * EventGroupsLinker — Link/unlink groups to an event (TS-EVT-08)
 *
 * Renders on the event detail page (manage tab) for organizers/admins.
 * Provides:
 *  - List of groups currently linked to the event (with member counts)
 *  - Unlink button for each linked group
 *  - Dropdown/search to link available groups to the event
 *
 * Uses the event_groups table via Supabase.
 * ForgeRouter V4
 */

import React, { useState, useEffect, useCallback } from 'react';
import {
  linkGroupToEvent,
  unlinkGroupFromEvent,
  getEventGroups,
  getAvailableGroupsForEvent,
} from '../../api/events';
import {
  Link2,
  Unlink,
  Users,
  Search,
  Loader2,
  Plus,
  X,
  Lock,
} from 'lucide-react';
import toast from 'react-hot-toast';

export default function EventGroupsLinker({ eventId }) {
  const [linkedGroups, setLinkedGroups] = useState([]);
  const [availableGroups, setAvailableGroups] = useState([]);
  const [loading, setLoading] = useState(true);
  const [showAddPanel, setShowAddPanel] = useState(false);
  const [search, setSearch] = useState('');
  const [actionLoading, setActionLoading] = useState(null); // groupId being processed

  const loadData = useCallback(async () => {
    if (!eventId) return;
    setLoading(true);
    try {
      const [linkedRes, availRes] = await Promise.all([
        getEventGroups(eventId),
        getAvailableGroupsForEvent(eventId),
      ]);
      if (linkedRes.error) throw linkedRes.error;
      if (availRes.error) throw availRes.error;
      setLinkedGroups(linkedRes.data || []);
      setAvailableGroups(availRes.data || []);
    } catch (err) {
      toast.error(err.message || 'Failed to load event groups.');
    } finally {
      setLoading(false);
    }
  }, [eventId]);

  useEffect(() => {
    loadData();
  }, [loadData]);

  const handleLink = async (groupId, groupName) => {
    setActionLoading(groupId);
    try {
      const { error } = await linkGroupToEvent(eventId, groupId);
      if (error) throw error;
      toast.success(`Linked "${groupName}" to this event.`);
      await loadData();
    } catch (err) {
      toast.error(err.message || 'Failed to link group.');
    } finally {
      setActionLoading(null);
    }
  };

  const handleUnlink = async (groupId, groupName) => {
    setActionLoading(groupId);
    try {
      const { error } = await unlinkGroupFromEvent(eventId, groupId);
      if (error) throw error;
      toast.success(`Unlinked "${groupName}" from this event.`);
      await loadData();
    } catch (err) {
      toast.error(err.message || 'Failed to unlink group.');
    } finally {
      setActionLoading(null);
    }
  };

  const filteredAvailable = availableGroups.filter((g) => {
    if (!search.trim()) return true;
    const q = search.toLowerCase();
    return (
      g.name?.toLowerCase().includes(q) ||
      g.description?.toLowerCase().includes(q)
    );
  });

  return (
    <div className="bg-white rounded-lg border p-6" data-testid="event-groups-linker">
      <div className="flex items-center justify-between mb-4">
        <div className="flex items-center gap-2">
          <Link2 className="w-5 h-5 text-ocean-500" />
          <h3 className="text-lg font-semibold text-gray-900">Linked Groups</h3>
        </div>
        {!showAddPanel && (
          <button
            type="button"
            onClick={() => setShowAddPanel(true)}
            className="inline-flex items-center gap-2 px-3 py-2 rounded-lg bg-ocean-600 text-white text-sm font-semibold hover:bg-ocean-700 transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
          >
            <Plus className="w-4 h-4" />
            Link Group
          </button>
        )}
      </div>

      {/* Add Group Panel */}
      {showAddPanel && (
        <div className="mb-4 bg-ocean-50 border border-ocean-200 rounded-xl p-4 space-y-3">
          <div className="flex items-center justify-between">
            <h4 className="text-sm font-semibold text-gray-900">Select a group to link</h4>
            <button
              type="button"
              onClick={() => { setShowAddPanel(false); setSearch(''); }}
              className="text-gray-400 hover:text-gray-600"
              aria-label="Close add group panel"
            >
              <X className="w-5 h-5" />
            </button>
          </div>

          <div className="relative">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400" />
            <input
              type="text"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search groups by name..."
              className="w-full border border-gray-300 rounded-lg pl-9 pr-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500"
              autoFocus
            />
          </div>

          <div className="max-h-64 overflow-y-auto space-y-2">
            {filteredAvailable.length === 0 ? (
              <p className="text-sm text-gray-500 text-center py-4">
                {availableGroups.length === 0
                  ? 'All visible groups are already linked.'
                  : 'No groups match your search.'}
              </p>
            ) : (
              filteredAvailable.map((g) => (
                <div
                  key={g.id}
                  className="flex items-center justify-between bg-white border border-gray-200 rounded-lg p-3"
                >
                  <div className="min-w-0 flex-1">
                    <div className="flex items-center gap-2">
                      <span className="text-sm font-medium text-gray-900 truncate">{g.name}</span>
                      {g.is_private && (
                        <Lock className="w-3.5 h-3.5 text-gray-400 shrink-0" />
                      )}
                    </div>
                    <div className="flex items-center gap-1 mt-0.5">
                      <Users className="w-3.5 h-3.5 text-gray-400" />
                      <span className="text-xs text-gray-500">{g.memberCount || 0} members</span>
                    </div>
                  </div>
                  <button
                    type="button"
                    onClick={() => handleLink(g.id, g.name)}
                    disabled={actionLoading === g.id}
                    className="inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-semibold text-ocean-600 border border-ocean-300 rounded-lg hover:bg-ocean-50 disabled:opacity-50 transition-colors shrink-0"
                  >
                    {actionLoading === g.id ? (
                      <Loader2 className="w-3.5 h-3.5 animate-spin" />
                    ) : (
                      <Link2 className="w-3.5 h-3.5" />
                    )}
                    Link
                  </button>
                </div>
              ))
            )}
          </div>
        </div>
      )}

      {/* Linked Groups List */}
      {loading ? (
        <div className="flex justify-center py-6">
          <Loader2 className="w-5 h-5 text-ocean-500 animate-spin" />
        </div>
      ) : linkedGroups.length === 0 ? (
        <div className="text-center py-8">
          <Users className="w-10 h-10 text-gray-300 mx-auto mb-2" />
          <p className="text-sm text-gray-500">No groups linked to this event yet.</p>
          <p className="text-xs text-gray-400 mt-1">Click "Link Group" to connect groups.</p>
        </div>
      ) : (
        <div className="space-y-2">
          {linkedGroups.map((entry) => {
            const g = entry.group;
            if (!g) return null;
            return (
              <div
                key={entry.id}
                className="flex items-center justify-between bg-gray-50 border border-gray-200 rounded-lg p-3"
              >
                <div className="min-w-0 flex-1">
                  <div className="flex items-center gap-2">
                    <span className="text-sm font-medium text-gray-900 truncate">{g.name}</span>
                    {g.is_private && (
                      <Lock className="w-3.5 h-3.5 text-gray-400 shrink-0" />
                    )}
                  </div>
                  <div className="flex items-center gap-1 mt-0.5">
                    <Users className="w-3.5 h-3.5 text-gray-400" />
                    <span className="text-xs text-gray-500">{entry.memberCount || 0} members</span>
                    {g.description && (
                      <span className="text-xs text-gray-400 truncate ml-2">· {g.description}</span>
                    )}
                  </div>
                </div>
                <button
                  type="button"
                  onClick={() => handleUnlink(entry.group_id, g.name)}
                  disabled={actionLoading === entry.group_id}
                  className="inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-semibold text-red-600 border border-red-200 rounded-lg hover:bg-red-50 disabled:opacity-50 transition-colors shrink-0"
                >
                  {actionLoading === entry.group_id ? (
                    <Loader2 className="w-3.5 h-3.5 animate-spin" />
                  ) : (
                    <Unlink className="w-3.5 h-3.5" />
                  )}
                  Unlink
                </button>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}
