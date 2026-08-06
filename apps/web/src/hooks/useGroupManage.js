import { useState, useEffect, useCallback, useMemo } from 'react';
import logger from '../utils/logger';
import { useAuth } from '../contexts/AuthContext';
import { useTenantPlan } from '../contexts/TenantContext';
import { showSuccess, showError } from '../components/shared';
import { isGroupAdmin as checkIsGroupAdmin, isGroupModerator as checkIsGroupModerator } from '../utils/acl';
import {
  fetchGroupDetails,
  updateGroupDetails,
  fetchGroupMembers,
  getMyGroupMembership,
  listPendingMembers,
  approveGroupMember,
  rejectGroupMember,
  setMemberRoleRpc,
  removeMemberRpc,
  inviteMemberByEmail,
  leaveGroupRpc,
  approveGroupRpc,
  rejectGroupRpc,
  archiveGroupRpc,
  unarchiveGroupRpc,
} from '../api/groups';
import { sendGroupInviteEmail } from '../utils/emailService';
import { getFriendlyErrorMessage } from '../utils/errors';

const isValidEmail = (email) => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);

export function useGroupManage(groupId, user) {
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [group, setGroup] = useState(null);
  const [members, setMembers] = useState([]);
  const [pending, setPending] = useState([]);
  const [isSiteAdmin, setIsSiteAdmin] = useState(false);
  const [isGroupAdmin, setIsGroupAdmin] = useState(false);
  const [isGroupModerator, setIsGroupModerator] = useState(false);
  const [authorized, setAuthorized] = useState(false);
  const [authMessage, setAuthMessage] = useState('You are not authorized to manage this group.');

  // Editable fields
  const [name, setName] = useState('');
  const [description, setDescription] = useState('');
  const [tags, setTags] = useState('');
  const [isPrivate, setIsPrivate] = useState(false);
  const [allowStudents, setAllowStudents] = useState(false);
  const [approvalStatus, setApprovalStatus] = useState('pending');

  const tenantPlan = useTenantPlan();
  const showStudentAudience = !['placements'].includes(tenantPlan);

  // Action status for per-member feedback
  const [actionStatus, setActionStatus] = useState({});
  // Invite
  const [inviteEmail, setInviteEmail] = useState('');
  const [inviting, setInviting] = useState(false);
  // Leave
  const [leaving, setLeaving] = useState(false);
  // Form errors
  const [formErrors, setFormErrors] = useState({});
  // Refreshing
  const [refreshing, setRefreshing] = useState(false);



  const computeOwnerCount = useCallback((memberList) => {
    return memberList.filter((m) => m.role === 'owner').length;
  }, []);

  const computeAdminCount = useCallback((memberList) => {
    return memberList.filter((m) => m.role === 'admin').length;
  }, []);

  const computeModeratorCount = useCallback((memberList) => {
    return memberList.filter((m) => m.role === 'moderator').length;
  }, []);

  const computeMemberCount = useCallback((memberList) => {
    return memberList.filter((m) => m.role === 'member').length;
  }, []);

  const ownerCount = useMemo(() => computeOwnerCount(members), [members, computeOwnerCount]);
  const adminCount = useMemo(() => computeAdminCount(members), [members, computeAdminCount]);
  const moderatorCount = useMemo(() => computeModeratorCount(members), [members, computeModeratorCount]);
  const memberCount = useMemo(() => computeMemberCount(members), [members, computeMemberCount]);

  const { isAdminLike } = useAuth();

  const load = useCallback(async () => {
    setLoading(true);
    try {
      const siteAdminFlag = isAdminLike;

      const [{ data: groupData, error: groupError }, { data: memberData }] = await Promise.all([
        fetchGroupDetails(groupId),
        fetchGroupMembers(groupId),
      ]);

      if (groupError) throw groupError;

      // Authorization check
      let canManage = false;
      let isGroupAdminLocal = false;
      let message = 'You are not authorized to manage this group.';

      let isGroupModeratorLocal = false;
      if (siteAdminFlag) {
        canManage = true;
      } else if (user) {
        const { data: myMembership, error: membershipError } = await getMyGroupMembership(groupId, user.id);
        if (!membershipError && checkIsGroupAdmin(myMembership)) {
          canManage = true;
          isGroupAdminLocal = true;
        } else if (!membershipError && checkIsGroupModerator(myMembership)) {
          canManage = true;
          isGroupModeratorLocal = true;
        } else {
          message = 'Only group admins, moderators, and site administrators can manage this group.';
        }
      }

      if (!canManage) {
        setAuthorized(false);
        setAuthMessage(message);
        return;
      }

      // Load pending requests
      let pendingData = [];
      if (canManage) {
        try {
          pendingData = await listPendingMembers(groupId);
        } catch (e) {
          logger.warn('Failed to load pending members:', e);
        }
      }

      const derivedApprovalStatus = groupData?.is_approved
        ? 'approved'
        : groupData?.is_rejected
        ? 'rejected'
        : 'pending';

      setGroup(groupData);
      setMembers(memberData || []);
      setPending(pendingData || []);
      setIsSiteAdmin(siteAdminFlag);
      setIsGroupAdmin(isGroupAdminLocal);
      setIsGroupModerator(isGroupModeratorLocal);
      setAuthorized(true);
      setName(groupData?.name || '');
      setDescription(groupData?.description || '');
      setTags(Array.isArray(groupData?.tags) ? groupData.tags.join(', ') : (groupData?.tags || ''));
      setIsPrivate(!!groupData?.is_private);
      setAllowStudents(!!groupData?.allow_students);
      setApprovalStatus(derivedApprovalStatus);
      setActionStatus({});
    } catch (err) {
      logger.error('Failed to load group manage data:', err);
      setAuthorized(false);
      setAuthMessage(getFriendlyErrorMessage(err, 'Failed to load group data. Please try again.'));
    } finally {
      setLoading(false);
    }
  }, [groupId, user, isAdminLike]);

  useEffect(() => {
    if (groupId) load();
  }, [groupId, load]);

  const doRefresh = useCallback(async () => {
    setRefreshing(true);
    await load();
    setRefreshing(false);
  }, [load]);

  // ── Mutations ──

  const saveBasics = useCallback(async () => {
    const errors = {};
    if (!name.trim()) errors.name = 'Group name is required';
    if (name.trim().length > 100) errors.name = 'Group name must be 100 characters or less';

    if (Object.keys(errors).length > 0) {
      setFormErrors(errors);
      return;
    }
    setFormErrors({});

    const updates = {
      name: name.trim(),
      description: description.trim() || null,
      tags: tags.split(',').map((t) => t.trim()).filter(Boolean),
    };

    setSaving(true);
    try {
      const { error } = await updateGroupDetails(groupId, updates);
      if (error) throw error;
      showSuccess('Group details updated successfully');
      await load();
    } catch (err) {
      showError(getFriendlyErrorMessage(err, 'Failed to update group details'));
    } finally {
      setSaving(false);
    }
  }, [groupId, name, description, tags, load]);

  const savePrivacy = useCallback(async (nextIsPrivate) => {
    setSaving(true);
    try {
      const { error } = await updateGroupDetails(groupId, { is_private: nextIsPrivate });
      if (error) throw error;
      showSuccess(nextIsPrivate ? 'Group is now private' : 'Group is now public');
      await load();
    } catch (err) {
      showError(getFriendlyErrorMessage(err, 'Failed to update privacy'));
      setIsPrivate(!nextIsPrivate);
    } finally {
      setSaving(false);
    }
  }, [groupId, load]);

  const saveAllowStudents = useCallback(async (nextAllowStudents) => {
    const effectiveValue = showStudentAudience ? nextAllowStudents : true;
    setSaving(true);
    try {
      const { error } = await updateGroupDetails(groupId, { allow_students: effectiveValue });
      if (error) throw error;
      showSuccess(effectiveValue ? 'Students can now discover this group' : 'Group is now alumni-only');
      await load();
    } catch (err) {
      showError(getFriendlyErrorMessage(err, 'Failed to update student audience'));
      setAllowStudents(!nextAllowStudents);
    } finally {
      setSaving(false);
    }
  }, [groupId, load, showStudentAudience]);

  const handleApprove = useCallback(async () => {
    setSaving(true);
    try {
      await approveGroupRpc(groupId);
      showSuccess('Group approved');
      await load();
    } catch (err) {
      showError(getFriendlyErrorMessage(err, 'Failed to approve group'));
    } finally {
      setSaving(false);
    }
  }, [groupId, load]);

  const handleReject = useCallback(async () => {
    setSaving(true);
    try {
      await rejectGroupRpc(groupId);
      showSuccess('Group rejected');
      await load();
    } catch (err) {
      showError(getFriendlyErrorMessage(err, 'Failed to reject group'));
    } finally {
      setSaving(false);
    }
  }, [groupId, load]);

  const handleArchive = useCallback(async () => {
    setSaving(true);
    try {
      await archiveGroupRpc(groupId);
      showSuccess('Group archived. It will be permanently deleted in 30 days unless unarchived.');
      await load();
    } catch (err) {
      showError(getFriendlyErrorMessage(err, 'Failed to archive group'));
    } finally {
      setSaving(false);
    }
  }, [groupId, load]);

  const handleUnarchive = useCallback(async () => {
    setSaving(true);
    try {
      await unarchiveGroupRpc(groupId);
      showSuccess('Group restored. The deletion countdown has been cancelled.');
      await load();
    } catch (err) {
      showError(getFriendlyErrorMessage(err, 'Failed to unarchive group'));
    } finally {
      setSaving(false);
    }
  }, [groupId, load]);

  const handleLeave = useCallback(async () => {
    if (adminCount <= 1 && isGroupAdmin) {
      showError('You cannot leave as the only admin. Promote another member first.');
      return;
    }
    setLeaving(true);
    try {
      await leaveGroupRpc(groupId);
      showSuccess('You have left the group');
      window.location.href = '/groups';
    } catch (err) {
      showError(getFriendlyErrorMessage(err, 'Failed to leave group'));
      setLeaving(false);
    }
  }, [groupId, adminCount, isGroupAdmin]);

  // Member actions
  const handlePromote = useCallback(async (member) => {
    setActionStatus((prev) => ({ ...prev, [member.user.id]: { type: 'loading' } }));
    try {
      await setMemberRoleRpc(groupId, member.user.id, 'admin');
      showSuccess(`${member.user.full_name} promoted to admin`);
      setActionStatus((prev) => ({ ...prev, [member.user.id]: { type: 'success', message: 'Promoted to admin' } }));
      await load();
    } catch (err) {
      showError(getFriendlyErrorMessage(err, 'Failed to promote member'));
      setActionStatus((prev) => ({ ...prev, [member.user.id]: { type: 'error', message: 'Failed to promote' } }));
    }
  }, [groupId, load]);

  // Promote member → moderator (admin only)
  const handlePromoteToModerator = useCallback(async (member) => {
    setActionStatus((prev) => ({ ...prev, [member.user.id]: { type: 'loading' } }));
    try {
      await setMemberRoleRpc(groupId, member.user.id, 'moderator');
      showSuccess(`${member.user.full_name} appointed as moderator`);
      setActionStatus((prev) => ({ ...prev, [member.user.id]: { type: 'success', message: 'Appointed as moderator' } }));
      await load();
    } catch (err) {
      showError(getFriendlyErrorMessage(err, 'Failed to appoint moderator'));
      setActionStatus((prev) => ({ ...prev, [member.user.id]: { type: 'error', message: 'Failed' } }));
    }
  }, [groupId, load]);

  // Demote moderator → member (admin only)
  const handleDemoteModerator = useCallback(async (member) => {
    setActionStatus((prev) => ({ ...prev, [member.user.id]: { type: 'loading' } }));
    try {
      await setMemberRoleRpc(groupId, member.user.id, 'member');
      showSuccess(`${member.user.full_name} returned to member`);
      setActionStatus((prev) => ({ ...prev, [member.user.id]: { type: 'success', message: 'Returned to member' } }));
      await load();
    } catch (err) {
      showError(getFriendlyErrorMessage(err, 'Failed to demote moderator'));
      setActionStatus((prev) => ({ ...prev, [member.user.id]: { type: 'error', message: 'Failed' } }));
    }
  }, [groupId, load]);

  const handleDemote = useCallback(async (member) => {
    if (adminCount <= 1) {
      showError('Cannot demote the last admin. Promote another member first.');
      return;
    }
    setActionStatus((prev) => ({ ...prev, [member.user.id]: { type: 'loading' } }));
    try {
      await setMemberRoleRpc(groupId, member.user.id, 'member');
      showSuccess(`${member.user.full_name} demoted to member`);
      setActionStatus((prev) => ({ ...prev, [member.user.id]: { type: 'success', message: 'Demoted to member' } }));
      await load();
    } catch (err) {
      showError(getFriendlyErrorMessage(err, 'Failed to demote member'));
      setActionStatus((prev) => ({ ...prev, [member.user.id]: { type: 'error', message: 'Failed to demote' } }));
    }
  }, [groupId, adminCount, load]);

  const handleRemove = useCallback(async (member) => {
    setActionStatus((prev) => ({ ...prev, [member.user.id]: { type: 'loading' } }));
    try {
      await removeMemberRpc(groupId, member.user.id);
      showSuccess(`${member.user.full_name} removed from group`);
      setActionStatus((prev) => ({ ...prev, [member.user.id]: { type: 'success', message: 'Removed from group' } }));
      await load();
    } catch (err) {
      showError(getFriendlyErrorMessage(err, 'Failed to remove member'));
      setActionStatus((prev) => ({ ...prev, [member.user.id]: { type: 'error', message: 'Failed to remove' } }));
    }
  }, [groupId, load]);

  const handleApprovePending = useCallback(async (userId) => {
    setActionStatus((prev) => ({ ...prev, [userId]: { type: 'loading' } }));
    try {
      await approveGroupMember(groupId, userId);
      showSuccess('Member approved');
      setActionStatus((prev) => ({ ...prev, [userId]: { type: 'success', message: 'Approved' } }));
      await load();
    } catch (err) {
      showError(getFriendlyErrorMessage(err, 'Failed to approve'));
      setActionStatus((prev) => ({ ...prev, [userId]: { type: 'error', message: 'Failed to approve' } }));
    }
  }, [groupId, load]);

  const handleRejectPending = useCallback(async (userId) => {
    setActionStatus((prev) => ({ ...prev, [userId]: { type: 'loading' } }));
    try {
      await rejectGroupMember(groupId, userId);
      showSuccess('Member rejected');
      setActionStatus((prev) => ({ ...prev, [userId]: { type: 'success', message: 'Rejected' } }));
      await load();
    } catch (err) {
      showError(getFriendlyErrorMessage(err, 'Failed to reject'));
      setActionStatus((prev) => ({ ...prev, [userId]: { type: 'error', message: 'Failed to reject' } }));
    }
  }, [groupId, load]);

  const handleInvite = useCallback(async () => {
    if (!isValidEmail(inviteEmail)) {
      setFormErrors((prev) => ({ ...prev, email: 'Please enter a valid email address' }));
      return;
    }
    setFormErrors((prev) => ({ ...prev, email: undefined }));
    setInviting(true);
    try {
      await inviteMemberByEmail(groupId, inviteEmail);
      try {
        await sendGroupInviteEmail(groupId, inviteEmail, group?.name || 'Forgecircle Group');
      } catch (emailErr) {
        logger.warn('Group invite email failed:', emailErr);
      }
      showSuccess('Invitation sent!');
      setInviteEmail('');
      await load();
    } catch (e) {
      logger.error('Invite failed', e);
      const msg = String(e?.message || '').toLowerCase();
      let displayMsg = getFriendlyErrorMessage(e, 'Failed to invite member. Please try again.');
      if (/employer/i.test(msg)) displayMsg = 'Employers cannot be invited to groups.';
      else if (/alumni.?only/i.test(msg)) displayMsg = 'This group is alumni-only. Students cannot be invited.';
      else if (/already a member/i.test(msg)) displayMsg = 'This user is already a member of this group.';
      else if (/not authenticated/i.test(msg)) displayMsg = 'You must be logged in to send invites.';
      else if (/only group members/i.test(msg)) displayMsg = 'Only group members can send invites.';
      else if (/archived/i.test(msg)) displayMsg = 'Cannot invite to an archived group.';
      else if (/unapproved/i.test(msg) || /pending approval/i.test(msg)) displayMsg = 'Cannot invite to a group that is not yet approved.';
      else if (/rate limit/i.test(msg)) displayMsg = 'Too many invites sent. Please wait before sending more.';
      else if (/no user found/i.test(msg) || /user not found/i.test(msg)) displayMsg = 'No user found with this email address.';
      showError(displayMsg);
    } finally {
      setInviting(false);
    }
  }, [groupId, inviteEmail, group?.name, load]);

  return {
    // State
    loading, saving, group, members, pending,
    isSiteAdmin, isGroupAdmin, isGroupModerator, authorized, authMessage,
    name, setName, description, setDescription, tags, setTags,
    isPrivate, setIsPrivate, allowStudents, setAllowStudents, approvalStatus,
    actionStatus, setActionStatus,
    inviteEmail, setInviteEmail, inviting,
    leaving, formErrors, setFormErrors, refreshing,
    // Computed
    ownerCount, adminCount, moderatorCount, memberCount,
    // Actions
    load, doRefresh,
    saveBasics, savePrivacy, saveAllowStudents,
    handleApprove, handleReject, handleArchive, handleUnarchive, handleLeave,
    handlePromote, handleDemote, handleRemove,
    handlePromoteToModerator, handleDemoteModerator,
    handleApprovePending, handleRejectPending,
    handleInvite,
  };
}
