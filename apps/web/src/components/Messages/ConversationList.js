import React, { useMemo, useState } from 'react';
import PropTypes from 'prop-types';
import { useTranslation } from 'react-i18next';
import { formatDistanceToNow } from 'date-fns';
import { Users } from 'lucide-react';
import { useProfileById } from '../../hooks/useProfileById';
import { getDisplayName } from '../../utils/displayName';
import Avatar from '../common/Avatar';
import { useAvatars } from '../../hooks/useAvatar';

const ThreadRow = ({ thread, selected, onSelect, avatarUrl }) => {
  const { t } = useTranslation();
  const isGroup = !!thread.is_group;
  const groupName = thread.group_name || t('messages.groupChat');
  const participantCount = thread.participant_count || 0;

  // For 1:1 threads, resolve the peer profile
  const { profile, isLoading } = useProfileById(isGroup ? null : thread.other_user_id);
  const name = isGroup ? groupName : getDisplayName(profile, null);
  const resolvedAvatar = isGroup ? null : (avatarUrl ?? profile?.avatar_url ?? null);

  // Green dot = connected & can send DMs (driven by backend connections.status = 'accepted')
  const isConnected = !!thread.can_send;

  return (
    <div
      onClick={() => onSelect(thread)}
      data-testid="thread-row"
      className={`px-4 py-3 border-b cursor-pointer hover:bg-gray-50 ${selected ? 'bg-gray-100' : ''}`}
    >
      <div className="flex items-center">
        <div className="relative">
          {isGroup ? (
            <div className="w-12 h-12 rounded-full bg-ocean-100 flex items-center justify-center">
              <Users className="w-6 h-6 text-ocean-600" />
            </div>
          ) : isLoading ? (
            <div className="w-12 h-12 bg-gray-100 rounded-full flex items-center justify-center">
              <div className="spinner spinner-sm" aria-hidden="true" />
            </div>
          ) : (
            <Avatar
              src={resolvedAvatar}
              alt={name || 'avatar'}
              size={48}
              rounded="full"
            />
          )}

          {isConnected && !isGroup && (
            <span
              className="absolute bottom-0 right-0 w-3 h-3 bg-green-500 rounded-full border-2 border-white"
              title={t('messages.connectedCanSend')}
              aria-label={t('messages.connectedCanSend')}
            />
          )}
        </div>

        <div className="ml-4 flex-1">
          <div className="flex justify-between items-center">
            <div className="flex-1">
              <h4 className="font-medium flex items-center gap-1.5">
                <span className="truncate">{(name || '').replace(/\s*\(\d+\)\s*$/, '').trim()}</span>
                {isGroup && (
                  <span
                    className="flex-shrink-0 inline-flex items-center gap-0.5 text-[10px] font-medium px-1.5 py-0.5 rounded-full bg-ocean-100 text-ocean-700"
                    title={t('messages.participants', { count: participantCount })}
                  >
                    <Users className="w-3 h-3" />
                    {participantCount > 0 ? participantCount : ''}
                  </span>
                )}
                {thread.context_type === 'mentorship' && (
                  <span
                    title={t('messages.mentorshipConversation')}
                    aria-label={t('messages.mentorshipConversation')}
                    className="flex-shrink-0 text-base leading-none"
                  >🤝</span>
                )}
                {thread.unread_count > 0 && (
                  <span className="flex-shrink-0 inline-block w-2 h-2 bg-ocean-500 rounded-full"></span>
                )}
              </h4>
              {isGroup ? (
                <p className="text-xs text-gray-500 truncate">
                  {participantCount > 0 ? t('messages.participants', { count: participantCount }) : t('messages.groupConversation')}
                </p>
              ) : thread.other_user_role === 'employer' ? (
                <p className="text-xs text-gray-500 truncate">
                  {thread.other_user_company || 'Company'}
                </p>
              ) : (
                <p className="text-xs text-gray-500 truncate">
                  {[thread.other_user_title, thread.other_user_company].filter(Boolean).join(' · ')}
                </p>
              )}
              {thread.last_message_excerpt && (
                <p className="text-xs text-gray-400 truncate mt-0.5">
                  {thread.last_message_excerpt}
                </p>
              )}
              {!isConnected && !isGroup && thread.last_message_at && (
                <p className="text-xs text-slate-600 mt-0.5">
                  {t('messages.connectionRequired')}
                </p>
              )}
            </div>
            {thread.last_message_at && (
              <span className="text-xs text-gray-400 flex-shrink-0 ml-2">
                {formatDistanceToNow(new Date(thread.last_message_at), { addSuffix: true })}
              </span>
            )}
          </div>
        </div>
      </div>
    </div>
  );
};

const ConversationList = ({
  threads = [],
  loading = false,
  selectedThread = null,
  onSelectThread,
  currentUser = null
}) => {
  const { t } = useTranslation();
  const [searchQuery, setSearchQuery] = useState('');

  // Filter conversations based on search query and sort by latest activity (newest first)
  const filteredThreads = useMemo(() => {
    const q = searchQuery.toLowerCase();
    const base = Array.isArray(threads)
      ? threads.filter((t) => {
          if (t.is_group) {
            return (t.group_name || t('messages.groupChat')).toLowerCase().includes(q);
          }
          return (t.other_user_name || '').toLowerCase().includes(q);
        })
      : [];

    const getTimestamp = (t) =>
      t.last_message_at ||
      t.latest_message_at ||
      t.last_dm_at ||
      t.updated_at ||
      t.created_at ||
      null;

    return base.slice().sort((a, b) => {
      const aTs = getTimestamp(a);
      const bTs = getTimestamp(b);
      const aTime = aTs ? new Date(aTs).getTime() : 0;
      const bTime = bTs ? new Date(bTs).getTime() : 0;
      return bTime - aTime; // newest first
    });
  }, [threads, searchQuery]);

  const otherUserIds = useMemo(
    () => (filteredThreads || []).map((t) => t.other_user_id).filter(Boolean),
    [filteredThreads]
  );

  const { avatarUrls } = useAvatars(otherUserIds, {
    useSignedUrls: true,
    autoFetch: otherUserIds.length > 0,
  });

  if (loading) {
    return (
      <div className="w-full bg-white p-4 flex items-center justify-center py-12" role="status" aria-live="polite">
        <div className="flex flex-col items-center gap-3">
          <div className="spinner spinner-lg" aria-hidden="true" />
          <p className="text-sm text-gray-500 font-medium">{t('messages.loadingConversations')}</p>
          <span className="sr-only">{t('messages.loadingConversations')}</span>
        </div>
      </div>
    );
  }

  return (
    <div className="w-full bg-white flex flex-col">
      {/* Search input */}
      <div className="px-4 pb-2">
        <div className="relative">
          <input
            type="text"
            placeholder={t('messages.searchConversations')}
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="w-full p-2 pl-10 border rounded focus:outline-none focus:ring-2 focus:ring-ocean-500"
          />
          <div className="absolute inset-y-0 left-0 flex items-center pl-3 pointer-events-none">
            <svg className="w-5 h-5 text-gray-400" fill="none" stroke="currentColor" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2" d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z"></path>
            </svg>
          </div>
        </div>
      </div>

      {/* Threads list (no inner scrollbar) */}
      <div className="flex-1">
        {filteredThreads.length > 0 ? (
          filteredThreads.map((thread) => (
            <ThreadRow
              key={thread.thread_id}
              thread={thread}
              selected={selectedThread?.thread_id === thread.thread_id}
              onSelect={onSelectThread}
              avatarUrl={avatarUrls[thread.other_user_id] || null}
            />
          ))
        ) : searchQuery ? (
          // No search results
          <div className="p-8 text-center">
            <svg className="mx-auto h-12 w-12 text-gray-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" aria-hidden="true">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2" d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z" />
            </svg>
            <h3 className="mt-2 text-sm font-medium text-gray-900">{t('messages.noConversationsFound')}</h3>
            <p className="mt-1 text-sm text-gray-500">{t('messages.noConversationsMatch')}</p>
          </div>
        ) : (
          // Empty state
          <div className="p-8 text-center">
            <svg className="mx-auto h-12 w-12 text-gray-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" aria-hidden="true">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2" d="M8 12h.01M12 12h.01M16 12h.01M21 12c0 4.418-4.03 8-9 8a9.863 9.863 0 01-4.255-.949L3 20l1.395-3.72C3.512 15.042 3 13.574 3 12c0-4.418 4.03-8 9-8s9 3.582 9 8z" />
            </svg>
            <h3 className="mt-2 text-sm font-medium text-gray-900">{t('messages.noConversations')}</h3>
            <p className="mt-1 text-sm text-gray-500">{t('messages.startConversation')}</p>
          </div>
        )}
      </div>
    </div>
  );
};

ConversationList.propTypes = {
  threads: PropTypes.arrayOf(
    PropTypes.shape({
      thread_id: PropTypes.string,
      other_user_id: PropTypes.string,
      other_user_name: PropTypes.string,
      other_user_title: PropTypes.string,
      other_user_company: PropTypes.string,
      other_user_role: PropTypes.string,
      can_send: PropTypes.bool,
      unread_count: PropTypes.number,
      last_message_excerpt: PropTypes.string,
      last_message_at: PropTypes.string,
      latest_message_at: PropTypes.string,
      last_dm_at: PropTypes.string,
      updated_at: PropTypes.string,
      created_at: PropTypes.string,
      context_type: PropTypes.string,
    })
  ),
  loading: PropTypes.bool,
  selectedThread: PropTypes.shape({
    thread_id: PropTypes.string,
  }),
  onSelectThread: PropTypes.func.isRequired,
  currentUser: PropTypes.shape({
    id: PropTypes.string,
  }),
};

export default ConversationList;
