import React, { useState, useEffect, useCallback } from 'react';
import PropTypes from 'prop-types';
import { toast } from 'react-hot-toast';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import { Skeleton } from '../ui/skeleton';
import { DeleteConfirmationDialog } from '../shared/ConfirmationDialog';
import { captureException, captureMessage } from '../../utils/sentry';
import { trackGroupEvent } from '../../utils/groupAnalytics';
import {
  BarChart3, Plus, X, Check, Loader2, Lock, Clock,
  Vote, Trash2
} from 'lucide-react';
import { cn } from '../../lib/utils';
import { format, isPast } from 'date-fns';

export default function GroupPollsTab({ groupId, isMember, isAdmin, isModerator }) {
  const { user } = useAuth();
  const [polls, setPolls] = useState([]);
  const [loading, setLoading] = useState(true);
  const [showCreate, setShowCreate] = useState(false);
  const [votingPollId, setVotingPollId] = useState(null);
  const [deleteDialogOpen, setDeleteDialogOpen] = useState(false);
  const [pollToDelete, setPollToDelete] = useState(null);
  const [deleteLoading, setDeleteLoading] = useState(false);

  useEffect(() => {
    if (!showCreate) return;
    const onKey = (e) => { if (e.key === 'Escape') setShowCreate(false); };
    document.addEventListener('keydown', onKey);
    return () => document.removeEventListener('keydown', onKey);
  }, [showCreate]);

  const fetchPolls = useCallback(async () => {
    setLoading(true);
    try {
      const { data, error } = await supabase
        .schema('public')
        .from('group_polls')
        .select(`
          id, question, description, status, is_closed, is_multiple_choice, ends_at, closes_at, created_at, created_by,
          options:group_poll_options(id, option_text, sort_order, position),
          votes:group_poll_votes(id, option_id, voter_id, user_id)
        `)
        .eq('group_id', groupId)
        .order('created_at', { ascending: false });

      if (error) throw error;
      setPolls(data || []);
    } catch (err) {
      toast.error('Failed to load polls');
    } finally {
      setLoading(false);
    }
  }, [groupId]);

  useEffect(() => {
    if (isMember || isAdmin || isModerator) fetchPolls();
  }, [fetchPolls, isMember, isAdmin, isModerator]);

  const handleVote = async (pollId, optionId) => {
    // Debounce: prevent double-submit while request in flight
    if (votingPollId === pollId) return;

    setVotingPollId(pollId);
    try {
      const { error } = await supabase.schema('public').from('group_poll_votes').insert({
        poll_id: pollId,
        option_id: optionId,
        voter_id: user.id,
      });
      if (error) {
        if (error.code === '23505') {
          captureMessage('User attempted duplicate poll vote', 'warning', {
            component: 'GroupPollsTab',
            action: 'vote',
            extra: { pollId, optionId, userId: user?.id },
          });
          toast.error('You already voted in this poll');
        } else throw error;
      } else {
        toast.success('Vote recorded');
        trackGroupEvent('poll_voted', { pollId, groupId });
        fetchPolls();
      }
    } catch (err) {
      captureException(err, {
        component: 'GroupPollsTab',
        action: 'vote',
        extra: { pollId, optionId, userId: user?.id },
      });
      toast.error(err.message || 'Failed to vote');
    } finally {
      setVotingPollId(null);
    }
  };

  const handleClosePoll = async (pollId) => {
    try {
      const { error } = await supabase.schema('public').from('group_polls').update({ status: 'closed' }).eq('id', pollId);
      if (error) throw error;
      toast.success('Poll closed');
      fetchPolls();
    } catch (err) {
      captureException(err, { component: 'GroupPollsTab', action: 'close_poll', extra: { pollId, groupId } });
      toast.error('Failed to close poll');
    }
  };

  const handleDeletePoll = (pollId) => {
    setPollToDelete(pollId);
    setDeleteDialogOpen(true);
  };

  const doDeletePoll = async () => {
    if (!pollToDelete) return;
    setDeleteLoading(true);
    try {
      const { error } = await supabase.schema('public').from('group_polls').delete().eq('id', pollToDelete);
      if (error) throw error;
      toast.success('Poll deleted');
      fetchPolls();
    } catch (err) {
      captureException(err, { component: 'GroupPollsTab', action: 'delete_poll', extra: { pollId: pollToDelete, groupId } });
      toast.error('Failed to delete');
    } finally {
      setDeleteLoading(false);
      setDeleteDialogOpen(false);
      setPollToDelete(null);
    }
  };

  if (loading) {
    return (
      <div className="space-y-4 p-4">
        {[1, 2].map((i) => (
          <div key={i} className="bg-white rounded-lg border border-gray-200 p-5">
            <Skeleton className="h-5 w-3/4 mb-3" />
            <Skeleton className="h-4 w-full mb-2" />
            <Skeleton className="h-8 w-full" />
          </div>
        ))}
      </div>
    );
  }

  return (
    <div className="p-4 space-y-4">
      {/* Create Button */}
      {(isAdmin || isModerator) && (
        <div className="flex justify-end">
          <button
            onClick={() => setShowCreate(true)}
            className="inline-flex items-center gap-2 px-3 py-2 bg-ocean-600 text-white rounded-lg text-sm hover:bg-ocean-700 transition-colors"
          >
            <Plus className="w-4 h-4" />
            New Poll
          </button>
        </div>
      )}

      {showCreate && (
        <CreatePollForm
          groupId={groupId}
          userId={user?.id}
          onSuccess={() => { setShowCreate(false); fetchPolls(); }}
          onCancel={() => setShowCreate(false)}
        />
      )}

      {polls.length === 0 ? (
        <div className="bg-white rounded-lg border border-gray-200 p-8 text-center">
          <BarChart3 className="w-10 h-10 text-gray-400 mx-auto mb-2" />
          <h3 className="text-base font-medium text-gray-900">No polls yet</h3>
          <p className="text-sm text-gray-500">Create a poll to gather opinions from group members</p>
        </div>
      ) : (
        polls.map((poll) => (
          <PollCard
            key={poll.id}
            poll={poll}
            userId={user?.id}
            isAdmin={isAdmin || isModerator}
            onVote={handleVote}
            onClose={handleClosePoll}
            onDelete={handleDeletePoll}
            voting={votingPollId === poll.id}
          />
        ))
      )}

      <DeleteConfirmationDialog
        isOpen={deleteDialogOpen}
        onClose={() => { setDeleteDialogOpen(false); setPollToDelete(null); }}
        onConfirm={doDeletePoll}
        itemType="Poll"
        itemName=""
        loading={deleteLoading}
      />
    </div>
  );
}

function PollCard({ poll, userId, isAdmin, onVote, onClose, onDelete, voting }) {
  const totalVotes = poll.votes?.length || 0;
  const hasVoted = poll.votes?.some((v) => (v.voter_id || v.user_id) === userId);
  const isClosed = (poll.status === 'closed' || poll.is_closed === true) || ((poll.ends_at || poll.closes_at) && isPast(new Date(poll.ends_at || poll.closes_at)));
  const canManage = isAdmin || poll.created_by === userId;

  const getOptionVotes = (optionId) => poll.votes?.filter((v) => v.option_id === optionId).length || 0;
  const getOptionPercent = (optionId) => totalVotes > 0 ? Math.round((getOptionVotes(optionId) / totalVotes) * 100) : 0;

  return (
    <div className={cn('bg-white rounded-lg border border-gray-200 p-5', isClosed && 'opacity-70')}>
      <div className="flex items-start justify-between gap-3 mb-3">
        <div className="flex-1 min-w-0">
          <h3 className="font-semibold text-gray-900">{poll.question}</h3>
          {poll.description && <p className="text-sm text-gray-600 mt-1">{poll.description}</p>}
          <div className="flex items-center gap-3 mt-2 text-xs text-gray-500">
            <span className="flex items-center gap-1">
              <Vote className="w-3 h-3" />
              {totalVotes} votes
            </span>
            {(poll.ends_at || poll.closes_at) && (
              <span className="flex items-center gap-1">
                <Clock className="w-3 h-3" />
                {isClosed ? 'Closed' : `Ends ${format(new Date(poll.ends_at || poll.closes_at), 'MMM d')}`}
              </span>
            )}
            {isClosed && (
              <span className="flex items-center gap-1 text-slate-600">
                <Lock className="w-3 h-3" />
                Closed
              </span>
            )}
          </div>
        </div>
        {canManage && !isClosed && (
          <div className="flex items-center gap-1 flex-shrink-0">
            <button onClick={() => onClose(poll.id)} className="p-1.5 text-gray-500 hover:bg-gray-100 rounded" aria-label="Close poll">
              <Lock className="w-4 h-4" />
            </button>
            <button onClick={() => onDelete(poll.id)} className="p-1.5 text-red-500 hover:bg-red-50 rounded" aria-label="Delete poll">
              <Trash2 className="w-4 h-4" />
            </button>
          </div>
        )}
      </div>

      <div className="space-y-2">
        {poll.options?.sort((a, b) => (a.sort_order ?? a.position ?? 0) - (b.sort_order ?? b.position ?? 0)).map((option) => {
          const votes = getOptionVotes(option.id);
          const percent = getOptionPercent(option.id);
          return (
            <div key={option.id}>
              <button
                onClick={() => !hasVoted && !isClosed && onVote(poll.id, option.id)}
                disabled={hasVoted || isClosed || voting}
                className={cn(
                  'w-full text-left px-3 py-2 rounded-lg border text-sm transition-colors relative overflow-hidden',
                  hasVoted || isClosed
                    ? 'border-gray-200 bg-gray-50 cursor-default'
                    : 'border-gray-200 hover:border-ocean-300 hover:bg-ocean-50 cursor-pointer'
                )}
              >
                {/* Progress bar */}
                <div
                  className="absolute inset-y-0 left-0 bg-ocean-100 transition-all"
                  style={{ width: `${percent}%` }}
                />
                <div className="relative flex items-center justify-between">
                  <span className="font-medium text-gray-800">{option.option_text}</span>
                  <span className="text-xs text-gray-500 font-mono">{votes} ({percent}%)</span>
                </div>
              </button>
            </div>
          );
        })}
      </div>

      {hasVoted && <p className="text-xs text-green-600 mt-2 flex items-center gap-1"><Check className="w-3 h-3" /> You voted</p>}
    </div>
  );
}

function CreatePollForm({ groupId, userId, onSuccess, onCancel }) {
  const [question, setQuestion] = useState('');
  const [description, setDescription] = useState('');
  const [options, setOptions] = useState(['', '']);
  const [endsAt, setEndsAt] = useState('');
  const [saving, setSaving] = useState(false);

  const addOption = () => setOptions([...options, '']);
  const removeOption = (idx) => setOptions(options.filter((_, i) => i !== idx));
  const updateOption = (idx, val) => {
    const next = [...options];
    next[idx] = val;
    setOptions(next);
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const validOptions = options.filter((o) => o.trim());
    if (!question.trim() || validOptions.length < 2) {
      toast.error('Question and at least 2 options required');
      return;
    }
    setSaving(true);
    try {
      const { data: pollData, error: pollError } = await supabase
        .schema('public')
        .from('group_polls')
        .insert({
          group_id: groupId,
          created_by: userId,
          question: question.trim(),
          description: description.trim() || null,
          ends_at: endsAt ? new Date(endsAt).toISOString() : null,
        })
        .select('id')
        .single();
      if (pollError) throw pollError;

      const optionRows = validOptions.map((text, i) => ({
        poll_id: pollData.id,
        option_text: text.trim(),
        sort_order: i,
      }));
      const { error: optError } = await supabase.schema('public').from('group_poll_options').insert(optionRows);
      if (optError) throw optError;

      toast.success('Poll created');
      onSuccess();
    } catch (err) {
      toast.error(err.message || 'Failed to create poll');
    } finally {
      setSaving(false);
    }
  };

  return (
    <form onSubmit={handleSubmit} className="bg-white rounded-lg border border-gray-200 p-5 space-y-3">
      <h4 className="font-medium text-gray-900 flex items-center gap-2">
        <Plus className="w-4 h-4" />
        New Poll
      </h4>
      <input
        value={question}
        onChange={(e) => setQuestion(e.target.value)}
        placeholder="Ask a question..."
        className="w-full px-3 py-2 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500"
        required
      />
      <input
        value={description}
        onChange={(e) => setDescription(e.target.value)}
        placeholder="Optional description..."
        className="w-full px-3 py-2 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500"
      />
      <div className="space-y-2">
        <p className="text-xs text-gray-500 font-medium">Options</p>
        {options.map((opt, idx) => (
          <div key={idx} className="flex items-center gap-2">
            <input
              value={opt}
              onChange={(e) => updateOption(idx, e.target.value)}
              placeholder={`Option ${idx + 1}`}
              className="flex-1 px-3 py-2 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500"
            />
            {options.length > 2 && (
              <button type="button" onClick={() => removeOption(idx)} className="p-1.5 text-red-500 hover:bg-red-50 rounded">
                <X className="w-4 h-4" />
              </button>
            )}
          </div>
        ))}
        <button type="button" onClick={addOption} className="text-sm text-ocean-600 hover:text-ocean-700 font-medium">
          + Add option
        </button>
      </div>
      <div>
        <label className="block text-xs text-gray-500 font-medium mb-1">Ends at (optional)</label>
        <input type="date" value={endsAt} onChange={(e) => setEndsAt(e.target.value)} className="px-3 py-2 border border-gray-200 rounded-lg text-sm" />
      </div>
      <div className="flex justify-end gap-2 pt-2">
        <button type="button" onClick={onCancel} className="px-3 py-2 border border-gray-300 rounded-lg text-sm hover:bg-gray-50">Cancel</button>
        <button type="submit" disabled={saving} className="px-3 py-2 bg-ocean-600 text-white rounded-lg text-sm hover:bg-ocean-700 disabled:opacity-50">
          {saving ? <Loader2 className="w-4 h-4 animate-spin" /> : 'Create Poll'}
        </button>
      </div>
    </form>
  );
}

GroupPollsTab.propTypes = {
  groupId: PropTypes.string.isRequired,
  isMember: PropTypes.bool,
  isAdmin: PropTypes.bool,
  isModerator: PropTypes.bool,
};

PollCard.propTypes = {
  poll: PropTypes.object.isRequired,
  userId: PropTypes.string,
  isAdmin: PropTypes.bool,
  onVote: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
  onDelete: PropTypes.func.isRequired,
  voting: PropTypes.bool,
};

CreatePollForm.propTypes = {
  groupId: PropTypes.string.isRequired,
  userId: PropTypes.string,
  onSuccess: PropTypes.func.isRequired,
  onCancel: PropTypes.func.isRequired,
};
