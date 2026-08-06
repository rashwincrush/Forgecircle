import React, { useState, useEffect, useMemo } from 'react';
import { useParams, Link } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import { useTenantPlan } from '../contexts/TenantContext';
import { useGroupManage } from '../hooks/useGroupManage';
import { useAvatars } from '../hooks/useAvatar';
import { isGroupAdmin, isGroupModerator } from '../utils/acl';
import {
  ArrowLeft, Shield, AlertTriangle, Users, CheckCircle, XCircle,
  Search, ArrowDown, Trash2, Loader2,
  ChevronDown, Eye, EyeOff, UserPlus,
  Bell, X, Mail, RefreshCw, ShieldCheck, Archive
} from 'lucide-react';
import { LeaveConfirmationDialog } from '../components/shared';
import { ROLE_LABELS } from '../utils/roleLabels';

// ── Small presentational components ──

const NavItem = ({ icon: Icon, label, count, active, onClick, badgeColor }) => (
  <button
    onClick={onClick}
    className={`w-full flex items-center gap-3 px-4 py-3 rounded-lg text-sm font-medium transition-all focus:outline-none focus:ring-2 focus:ring-blue-500 ${
      active
        ? 'bg-blue-50 text-blue-700 shadow-sm'
        : 'text-gray-600 hover:bg-gray-50 hover:text-gray-900'
    }`}
    aria-current={active ? 'page' : undefined}
    data-testid={`nav-${label.toLowerCase().replace(/\s+/g, '-')}`}
  >
    <Icon className={`w-5 h-5 ${active ? 'text-blue-600' : 'text-gray-400'}`} />
    <span className="flex-1 text-left">{label}</span>
    {count > 0 && (
      <span className={`px-2 py-0.5 text-xs font-semibold rounded-full ${badgeColor || 'bg-gray-100 text-gray-700'}`}>
        {count}
      </span>
    )}
  </button>
);

const MobileTab = ({ icon: Icon, label, count, active, onClick, badgeColor }) => (
  <button
    onClick={onClick}
    className={`flex items-center gap-2 px-4 py-2.5 rounded-full text-sm font-medium transition-all whitespace-nowrap focus:outline-none focus:ring-2 focus:ring-blue-500 ${
      active
        ? 'bg-blue-600 text-white shadow-md'
        : 'text-gray-600 hover:bg-gray-100'
    }`}
    data-testid={`mobile-tab-${label.toLowerCase().replace(/\s+/g, '-')}`}
  >
    <Icon className="w-4 h-4" />
    <span>{label}</span>
    {count > 0 && (
      <span className={`px-1.5 py-0.5 text-xs font-semibold rounded-full ${
        active ? 'bg-white/20 text-white' : badgeColor || 'bg-gray-100 text-gray-700'
      }`}>
        {count}
      </span>
    )}
  </button>
);

const StatCard = ({ label, value, icon: Icon, colorClass, bgClass }) => (
  <div className={`${bgClass} rounded-xl p-5 border`}>
    <div className="flex items-center justify-between mb-3">
      <span className="text-sm font-medium text-gray-600">{label}</span>
      <Icon className={`w-5 h-5 ${colorClass}`} />
    </div>
    <div className="text-3xl font-bold text-gray-900">{value}</div>
  </div>
);

const SectionCard = ({ title, children, className = '' }) => (
  <div className={`bg-white rounded-xl shadow-sm border border-gray-200 overflow-hidden ${className}`}>
    {title && (
      <div className="px-6 py-4 border-b border-gray-100">
        <h3 className="text-base font-semibold text-gray-900">{title}</h3>
      </div>
    )}
    <div className="p-6">{children}</div>
  </div>
);

const MemberAvatar = ({ src, alt, size = 'md' }) => {
  const sizeClass = size === 'sm' ? 'w-8 h-8' : size === 'lg' ? 'w-12 h-12' : 'w-10 h-10';
  return (
    <img
      src={src || '/default-avatar.svg'}
      alt={alt}
      className={`${sizeClass} rounded-full object-cover border border-gray-200`}
      onError={(e) => { e.target.onerror = null; e.target.src = '/default-avatar.svg'; }}
    />
  );
};

const RoleBadge = ({ role }) => {
  if (role === 'owner') {
    return (
      <span className="inline-flex items-center gap-1 px-2.5 py-1 bg-slate-50 text-slate-700 text-xs font-semibold rounded-full border border-slate-100">
        <Shield className="w-3 h-3" />
        Owner
      </span>
    );
  }
  if (isGroupAdmin({ role, status: 'approved' })) {
    return (
      <span className="inline-flex items-center gap-1 px-2.5 py-1 bg-blue-50 text-blue-700 text-xs font-semibold rounded-full border border-blue-100">
        <Shield className="w-3 h-3" />
        Admin
      </span>
    );
  }
  if (isGroupModerator({ role, status: 'approved' })) {
    return (
      <span className="inline-flex items-center gap-1 px-2.5 py-1 bg-purple-50 text-purple-700 text-xs font-semibold rounded-full border border-purple-100">
        <ShieldCheck className="w-3 h-3" />
        Moderator
      </span>
    );
  }
  return (
    <span className="inline-flex items-center gap-1 px-2.5 py-1 bg-gray-50 text-gray-600 text-xs font-medium rounded-full border border-gray-100">
      <Users className="w-3 h-3" />
      Member
    </span>
  );
};

const EmptyState = ({ icon: Icon, title, message, action }) => (
  <div className="text-center py-16 bg-gray-50/50 rounded-xl border-2 border-dashed border-gray-200">
    <Icon className="w-12 h-12 text-gray-300 mx-auto mb-4" />
    <p className="text-base font-medium text-gray-700 mb-1">{title}</p>
    <p className="text-sm text-gray-500 mb-4">{message}</p>
    {action}
  </div>
);

// ── Tab Components ──

function OverviewTab({ group, ownerCount, adminCount, moderatorCount, memberCount, pendingCount, isGroupAdmin, isPrivate, approvalStatus, onInviteClick }) {
  const isPending = approvalStatus === "pending";
  const isRejected = approvalStatus === "rejected";

  return (
    <div className="space-y-6 animate-in fade-in duration-200">
      {isPending && (
        <div className="bg-slate-50 border border-slate-200 rounded-xl p-4 flex items-start gap-3">
          <AlertTriangle className="w-5 h-5 text-slate-600 flex-shrink-0 mt-0.5" />
          <div>
            <p className="text-sm font-medium text-slate-800">Pending Approval</p>
            <p className="text-xs text-slate-700 mt-0.5">This group is awaiting admin approval before it becomes publicly visible.</p>
          </div>
        </div>
      )}
      {isRejected && (
        <div className="bg-red-50 border border-red-200 rounded-xl p-4 flex items-start gap-3">
          <XCircle className="w-5 h-5 text-red-600 flex-shrink-0 mt-0.5" />
          <div>
            <p className="text-sm font-medium text-red-800">Group Rejected</p>
            <p className="text-xs text-red-700 mt-0.5">This group has been rejected by an administrator.</p>
          </div>
        </div>
      )}

      {/* Unified Stats Bar */}
      <div className="flex flex-wrap items-center gap-6 py-4 border-b border-gray-200">
        <div className="flex items-center gap-2">
          <Users className="w-5 h-5 text-gray-400" />
          <span className="text-2xl font-semibold text-gray-900">{memberCount}</span>
          <span className="text-sm text-gray-500">Members</span>
        </div>
        <div className="w-px h-8 bg-gray-200" />
        <div className="flex items-center gap-2">
          <Shield className="w-5 h-5 text-slate-500" />
          <span className="text-2xl font-semibold text-gray-900">{ownerCount}</span>
          <span className="text-sm text-gray-500">Owners</span>
        </div>
        <div className="w-px h-8 bg-gray-200" />
        <div className="flex items-center gap-2">
          <Shield className="w-5 h-5 text-gray-400" />
          <span className="text-2xl font-semibold text-gray-900">{adminCount}</span>
          <span className="text-sm text-gray-500">Admins</span>
        </div>
        <div className="w-px h-8 bg-gray-200" />
        <div className="flex items-center gap-2">
          <ShieldCheck className="w-5 h-5 text-purple-400" />
          <span className="text-2xl font-semibold text-gray-900">{moderatorCount}</span>
          <span className="text-sm text-gray-500">Moderators</span>
        </div>
        <div className="w-px h-8 bg-gray-200" />
        <div className="flex items-center gap-2">
          <Bell className="w-5 h-5 text-gray-400" />
          <span className="text-2xl font-semibold text-gray-900">{pendingCount}</span>
          <span className="text-sm text-gray-500">Pending</span>
        </div>
        <div className="w-px h-8 bg-gray-200" />
        <div className="flex items-center gap-2">
          {isPrivate ? <EyeOff className="w-5 h-5 text-gray-400" /> : <Eye className="w-5 h-5 text-gray-400" />}
          <span className="text-sm text-gray-500">{isPrivate ? "Private" : "Public"}</span>
        </div>
        <div className="flex-1" />
        <div className="flex items-center gap-3">
          <button onClick={onInviteClick} className="inline-flex items-center gap-2 px-4 py-2 bg-blue-600 text-white text-sm font-medium rounded-lg hover:bg-blue-700 transition-colors">
            <UserPlus className="w-4 h-4" /> Invite Member
          </button>
        </div>
      </div>

      {adminCount <= 1 && isGroupAdmin && (
        <div className="bg-slate-50 border border-slate-200 rounded-lg p-4 flex items-start gap-3">
          <AlertTriangle className="w-5 h-5 text-slate-600 flex-shrink-0 mt-0.5" />
          <div>
            <p className="text-sm font-medium text-slate-800">{adminCount === 0 ? "No Admins Assigned" : "Single Admin Risk"}</p>
            <p className="text-xs text-slate-700 mt-0.5">
              {adminCount === 0 ? "Assign at least one admin to restore governance." : "Add another admin to keep this group safe. If you leave, the group will have no admin."}
            </p>
          </div>
        </div>
      )}

      {/* Group Information - Clean, minimal */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
        <div className="lg:col-span-2 space-y-6">
          <div>
            <h3 className="text-sm font-medium text-gray-900 mb-2">Description</h3>
            <p className="text-sm text-gray-600 leading-relaxed">{group?.description || "No description provided."}</p>
          </div>

          {group?.tags && group.tags.length > 0 && (
            <div>
              <h3 className="text-sm font-medium text-gray-900 mb-2">Tags</h3>
              <div className="flex flex-wrap gap-2">
                {group.tags.map((tag) => (
                  <span key={tag} className="px-2.5 py-1 bg-gray-100 text-gray-700 text-xs font-medium rounded-full">{tag}</span>
                ))}
              </div>
            </div>
          )}
        </div>

        <div className="space-y-6">
          <div>
            <h3 className="text-sm font-medium text-gray-900 mb-3">Group Details</h3>
            <dl className="space-y-3">
              <div className="flex justify-between text-sm">
                <dt className="text-gray-500">Created</dt>
                <dd className="text-gray-900">{new Date(group?.created_at).toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' })}</dd>
              </div>
              <div className="flex justify-between text-sm">
                <dt className="text-gray-500">Visibility</dt>
                <dd className="text-gray-900">{group?.is_private ? "Private" : "Public"}</dd>
              </div>
              <div className="flex justify-between text-sm">
                <dt className="text-gray-500">Status</dt>
                <dd className="text-gray-900">{approvalStatus === "pending" ? "Pending Approval" : approvalStatus === "rejected" ? "Rejected" : "Active"}</dd>
              </div>
            </dl>
          </div>
        </div>
      </div>
    </div>
  );
}

function MembersTab({
  members, ownerCount, adminCount, isSiteAdmin, isGroupAdmin, isGroupModerator,
  memberSearch, setMemberSearch, roleFilter, setRoleFilter, displayLimit, setDisplayLimit,
  avatarUrls, actionStatus,
  handlePromote, handleDemote, handleRemove,
  handlePromoteToModerator, handleDemoteModerator,
  onInviteClick
}) {
  const [confirmDialog, setConfirmDialog] = useState(null);
  const canManageMembers = isSiteAdmin || isGroupAdmin || isGroupModerator;
  // Only admins (not moderators) can change roles
  const canChangeRoles = isSiteAdmin || isGroupAdmin;

  const filtered = useMemo(() => {
    return members.filter((m) => {
      const search = memberSearch.toLowerCase();
      const matchesSearch = !search ||
        m.user.full_name?.toLowerCase().includes(search) ||
        m.user.email?.toLowerCase().includes(search);
      const matchesRole = roleFilter === "all" || m.role === roleFilter;
      return matchesSearch && matchesRole;
    });
  }, [members, memberSearch, roleFilter]);

  const owners = useMemo(() => filtered.filter((m) => m.role === "owner"), [filtered]);
  const admins = useMemo(() => filtered.filter((m) => m.role === "admin"), [filtered]);
  const moderators = useMemo(() => filtered.filter((m) => m.role === "moderator"), [filtered]);
  const regularMembers = useMemo(() => filtered.filter((m) => m.role === "member"), [filtered]);
  const showLoadMore = filtered.length > displayLimit;

  const clearFilters = () => { setMemberSearch(""); setRoleFilter("all"); setDisplayLimit(20); };

  return (
    <div className="space-y-6 animate-in fade-in duration-200">
      {canManageMembers && (
        <div className="flex justify-end">
          <button onClick={onInviteClick} className="inline-flex items-center gap-2 px-4 py-2.5 bg-blue-600 text-white text-sm font-medium rounded-lg hover:bg-blue-700 transition-colors focus:outline-none focus:ring-2 focus:ring-blue-500 focus:ring-offset-2">
            <UserPlus className="w-4 h-4" /> Invite Member
          </button>
        </div>
      )}

      <div className="bg-white rounded-xl border border-gray-200 p-4">
        <div className="flex flex-col sm:flex-row gap-3">
          <div className="flex-1 relative">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400" />
            <input type="text" placeholder="Search by name or email..." value={memberSearch} onChange={(e) => setMemberSearch(e.target.value)}
              aria-label="Search members by name or email"
              className="w-full pl-10 pr-4 py-2.5 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-transparent text-sm"
              data-testid="member-search" />
          </div>
          <select value={roleFilter} onChange={(e) => setRoleFilter(e.target.value)}
            className="px-4 py-2.5 border border-gray-300 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-blue-500"
            data-testid="role-filter">
            <option value="all">All Roles</option>
            <option value="owner">Owners Only</option>
            <option value="admin">Admins Only</option>
            <option value="moderator">Moderators Only</option>
            <option value="member">Members Only</option>
          </select>
          {(memberSearch || roleFilter !== "all") && (
            <button onClick={clearFilters} className="text-sm text-blue-600 hover:text-blue-700 font-medium px-3">Clear</button>
          )}
        </div>
        <div className="mt-3 text-xs text-gray-500">
          Showing {Math.min(filtered.length, displayLimit)} of {filtered.length} members
          {filtered.length !== members.length && ` (filtered from ${members.length} total)`}
        </div>
      </div>

      {filtered.length === 0 ? (
        <EmptyState icon={Search} title="No members found" message="Try adjusting your search or filters"
          action={<button onClick={clearFilters} className="px-4 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 text-sm font-medium">Clear Filters</button>} />
      ) : (
        <div className="bg-white rounded-xl border border-gray-200 overflow-hidden">
          {/* Owners section */}
          {owners.length > 0 && (
            <div>
              <div className="px-6 py-3 bg-slate-50/50 border-b border-slate-100">
                <h4 className="text-xs font-semibold text-slate-700 uppercase tracking-wide flex items-center gap-2">
                  <Shield className="w-3.5 h-3.5" /> Owners ({owners.length})
                </h4>
              </div>
              <div className="divide-y divide-gray-100">
                {owners.map((m) => (
                  <MemberTableRow key={m.user.id} member={m} avatarUrl={avatarUrls[m.user.id] || m.user.avatar_url}
                    actionStatus={actionStatus[m.user.id]} canManage={canManageMembers} canChangeRoles={canChangeRoles}
                    isOwner />
                ))}
              </div>
            </div>
          )}
          {/* Admins section */}
          {admins.length > 0 && (
            <div>
              <div className="px-6 py-3 bg-blue-50/50 border-b border-blue-100">
                <h4 className="text-xs font-semibold text-blue-700 uppercase tracking-wide flex items-center gap-2">
                  <Shield className="w-3.5 h-3.5" /> Admins ({admins.length})
                </h4>
              </div>
              <div className="divide-y divide-gray-100">
                {admins.map((m) => (
                  <MemberTableRow key={m.user.id} member={m} avatarUrl={avatarUrls[m.user.id] || m.user.avatar_url}
                    actionStatus={actionStatus[m.user.id]} canManage={canManageMembers} canChangeRoles={canChangeRoles}
                    adminCount={adminCount} onDemote={() => setConfirmDialog({ type: "demote", member: m })} />
                ))}
              </div>
            </div>
          )}
          {/* Moderators section */}
          {moderators.length > 0 && (
            <div>
              <div className="px-6 py-3 bg-purple-50/50 border-b border-purple-100">
                <h4 className="text-xs font-semibold text-purple-700 uppercase tracking-wide flex items-center gap-2">
                  <ShieldCheck className="w-3.5 h-3.5" /> Moderators ({moderators.length})
                </h4>
              </div>
              <div className="divide-y divide-gray-100">
                {moderators.map((m) => (
                  <MemberTableRow key={m.user.id} member={m} avatarUrl={avatarUrls[m.user.id] || m.user.avatar_url}
                    actionStatus={actionStatus[m.user.id]} canManage={canManageMembers} canChangeRoles={canChangeRoles}
                    isModerator
                    onDemoteModerator={() => setConfirmDialog({ type: "demoteModerator", member: m })}
                    onRemove={() => setConfirmDialog({ type: "remove", member: m })} />
                ))}
              </div>
            </div>
          )}
          {/* Members section */}
          {regularMembers.length > 0 && (
            <div>
              {(owners.length > 0 || admins.length > 0 || moderators.length > 0) && (
                <div className="px-6 py-3 bg-gray-50 border-b border-gray-100">
                  <h4 className="text-xs font-semibold text-gray-500 uppercase tracking-wide flex items-center gap-2">
                    <Users className="w-3.5 h-3.5" /> Members ({regularMembers.length})
                  </h4>
                </div>
              )}
              <div className="divide-y divide-gray-100">
                {regularMembers.map((m) => (
                  <MemberTableRow key={m.user.id} member={m} avatarUrl={avatarUrls[m.user.id] || m.user.avatar_url}
                    actionStatus={actionStatus[m.user.id]} canManage={canManageMembers} canChangeRoles={canChangeRoles}
                    onPromote={() => setConfirmDialog({ type: "promote", member: m })}
                    onPromoteToModerator={() => setConfirmDialog({ type: "promoteToModerator", member: m })}
                    onRemove={() => setConfirmDialog({ type: "remove", member: m })} />
                ))}
              </div>
            </div>
          )}
          {showLoadMore && (
            <div className="px-6 py-4 border-t border-gray-100 text-center">
              <button onClick={() => setDisplayLimit((prev) => prev + 20)} className="text-sm font-medium text-blue-600 hover:text-blue-700 flex items-center gap-1.5 mx-auto">
                <ChevronDown className="w-4 h-4" /> Load more ({Math.min(20, filtered.length - displayLimit)} remaining)
              </button>
            </div>
          )}
        </div>
      )}

      {confirmDialog && (
        <ConfirmDialog dialog={confirmDialog} adminCount={adminCount} onCancel={() => setConfirmDialog(null)}
          onConfirm={() => {
            const { type, member } = confirmDialog;
            if (type === "promote") handlePromote(member);
            else if (type === "promoteToModerator") handlePromoteToModerator(member);
            else if (type === "demote") handleDemote(member);
            else if (type === "demoteModerator") handleDemoteModerator(member);
            else if (type === "remove") handleRemove(member);
            setConfirmDialog(null);
          }} />
      )}
    </div>
  );
}

function MemberTableRow({
  member, avatarUrl, actionStatus, canManage, canChangeRoles,
  isModerator, isOwner, adminCount,
  onPromote, onPromoteToModerator, onDemote, onDemoteModerator, onRemove
}) {
  const { user, role } = member;
  const status = actionStatus;
  const isAdmin = isGroupAdmin({ role, status: 'approved' });

  return (
    <div className="px-6 py-4 flex items-center gap-4 hover:bg-gray-50/50 transition-colors">
      <MemberAvatar src={avatarUrl} alt={user.full_name} size="sm" />
      <div className="flex-1 min-w-0">
        <div className="flex items-center gap-2">
          <span className="text-sm font-medium text-gray-900 truncate">{user.full_name}</span>
          <RoleBadge role={role} />
        </div>
        <div className="text-xs text-gray-500 mt-0.5">{user.email || (ROLE_LABELS[user.role] || "Alumni")}</div>
      </div>

      {status && (
        <div className={`text-xs px-2 py-1 rounded-full ${
          status.type === "success" ? "bg-green-50 text-green-700 border border-green-200" :
          status.type === "error" ? "bg-red-50 text-red-700 border border-red-200" :
          "bg-gray-50 text-gray-600 border border-gray-200"
        }`}>
          {status.message || (status.type === "loading" ? "Processing..." : "")}
        </div>
      )}

      {canManage && !isOwner && (
        <div className="flex items-center gap-2 flex-shrink-0">
          {isAdmin ? (
            /* Admin row: only admins can demote */
            canChangeRoles && (
              <button onClick={onDemote} disabled={adminCount <= 1 || status?.type === "loading"}
                title={adminCount <= 1 ? "Cannot demote the last admin" : "Demote to member"}
                className="text-xs px-3 py-1.5 rounded-md bg-gray-50 text-gray-600 hover:bg-gray-100 disabled:opacity-40 transition-colors">
                Demote
              </button>
            )
          ) : isModerator ? (
            /* Moderator row: admins can demote back to member; all can remove */
            <>
              {canChangeRoles && (
                <button onClick={onDemoteModerator} disabled={status?.type === "loading"}
                  title="Return to member"
                  className="text-xs px-3 py-1.5 rounded-md bg-gray-50 text-gray-600 hover:bg-gray-100 disabled:opacity-40 transition-colors">
                  Remove Mod
                </button>
              )}
              <button onClick={onRemove} disabled={status?.type === "loading"}
                className="text-xs px-3 py-1.5 rounded-md bg-red-50 text-red-600 hover:bg-red-100 disabled:opacity-40 transition-colors">
                Remove
              </button>
            </>
          ) : (
            /* Member row: admins can promote to admin or mod; all can remove */
            <>
              {canChangeRoles && (
                <>
                  <button onClick={onPromoteToModerator} disabled={status?.type === "loading"}
                    title="Appoint as moderator"
                    className="text-xs px-3 py-1.5 rounded-md bg-purple-50 text-purple-600 hover:bg-purple-100 disabled:opacity-40 transition-colors">
                    Make Mod
                  </button>
                  <button onClick={onPromote} disabled={status?.type === "loading"}
                    title="Promote to admin"
                    className="text-xs px-3 py-1.5 rounded-md bg-blue-50 text-blue-600 hover:bg-blue-100 disabled:opacity-40 transition-colors">
                    Make Admin
                  </button>
                </>
              )}
              <button onClick={onRemove} disabled={status?.type === "loading"}
                className="text-xs px-3 py-1.5 rounded-md bg-red-50 text-red-600 hover:bg-red-100 disabled:opacity-40 transition-colors">
                Remove
              </button>
            </>
          )}
        </div>
      )}
    </div>
  );
}

function ConfirmDialog({ dialog, adminCount, onCancel, onConfirm }) {
  if (!dialog) return null;
  const { type, member } = dialog;

  if (type === "demote" && adminCount <= 1) { onCancel(); return null; }

  const configs = {
    promote: {
      icon: <Shield className="w-6 h-6 text-blue-600" />,
      bg: "bg-blue-100",
      title: `Promote ${member.user.full_name} to Admin?`,
      desc: "They will have full access to manage members, settings, and group content.",
      btnClass: "bg-blue-600 hover:bg-blue-700",
      btnLabel: "Make Admin",
    },
    promoteToModerator: {
      icon: <ShieldCheck className="w-6 h-6 text-purple-600" />,
      bg: "bg-purple-100",
      title: `Appoint ${member.user.full_name} as Moderator?`,
      desc: "They can delete posts/comments, remove members, and approve join requests. They cannot change group settings or promote to admin.",
      btnClass: "bg-purple-600 hover:bg-purple-700",
      btnLabel: "Appoint Moderator",
    },
    demote: {
      icon: <ArrowDown className="w-6 h-6 text-slate-600" />,
      bg: "bg-slate-100",
      title: `Demote ${member.user.full_name}?`,
      desc: "They will no longer have admin access and will become a regular member.",
      btnClass: "bg-slate-600 hover:bg-slate-700",
      btnLabel: "Demote to Member",
    },
    demoteModerator: {
      icon: <ArrowDown className="w-6 h-6 text-slate-600" />,
      bg: "bg-slate-100",
      title: `Remove moderator role from ${member.user.full_name}?`,
      desc: "They will return to being a regular member without moderation permissions.",
      btnClass: "bg-slate-600 hover:bg-slate-700",
      btnLabel: "Remove Mod Role",
    },
    remove: {
      icon: <Trash2 className="w-6 h-6 text-red-600" />,
      bg: "bg-red-100",
      title: `Remove ${member.user.full_name}?`,
      desc: "They will lose access to all group content and will need to be re-invited.",
      btnClass: "bg-red-600 hover:bg-red-700",
      btnLabel: "Remove Member",
    },
  };

  const cfg = configs[type];
  if (!cfg) return null;

  return (
    <div className="fixed inset-0 bg-black/50 backdrop-blur-sm flex items-center justify-center z-50 p-4" onClick={onCancel}>
      <div className="bg-white rounded-xl shadow-2xl max-w-md w-full p-6" onClick={(e) => e.stopPropagation()}>
        <div className="flex items-start gap-4 mb-5">
          <div className={`p-3 rounded-full ${cfg.bg}`}>{cfg.icon}</div>
          <div>
            <h3 className="text-lg font-semibold text-gray-900">{cfg.title}</h3>
            <p className="text-sm text-gray-600 mt-1">{cfg.desc}</p>
          </div>
        </div>
        <div className="flex gap-3 justify-end">
          <button onClick={onCancel} className="px-4 py-2 text-sm font-medium text-gray-700 hover:bg-gray-50 rounded-lg transition-colors">Cancel</button>
          <button onClick={onConfirm} className={`px-4 py-2 text-sm font-medium text-white rounded-lg transition-colors ${cfg.btnClass}`}>
            {cfg.btnLabel}
          </button>
        </div>
      </div>
    </div>
  );
}

function PendingTab({ pending, actionStatus, handleApprovePending, handleRejectPending, isSiteAdmin, isGroupAdmin, isGroupModerator }) {
  if (pending.length === 0) {
    return <EmptyState icon={CheckCircle} title="All Caught Up!" message="No pending join requests" />;
  }

  return (
    <div className="space-y-4 animate-in fade-in duration-200">
      {pending.map((p) => {
        const status = actionStatus[p.user_id];
        const displayName = p.full_name || p.user_id;
        return (
          <div key={p.user_id} className="bg-white rounded-xl border border-gray-200 p-5 flex flex-col sm:flex-row sm:items-center gap-4 hover:shadow-sm transition-shadow">
            <div className="flex items-center gap-3 flex-1">
              <MemberAvatar src={p.avatar_url} alt={displayName} size="md" />
              <div>
                <p className="text-sm font-medium text-gray-900">{displayName}</p>
                <p className="text-xs text-gray-500">Requested {new Date(p.requested_at).toLocaleDateString()}</p>
              </div>
            </div>

            {status && (
              <div className={`text-xs px-3 py-1.5 rounded-full ${
                status.type === "success" ? "bg-green-50 text-green-700 border border-green-200" :
                status.type === "error" ? "bg-red-50 text-red-700 border border-red-200" :
                "bg-gray-50 text-gray-600 border border-gray-200"
              }`}>
                {status.message || "Processing..."}
              </div>
            )}

            {(isSiteAdmin || isGroupAdmin || isGroupModerator) && !status && (
              <div className="flex gap-2">
                <button onClick={() => handleApprovePending(p.user_id)} className="px-4 py-2 bg-green-600 text-white text-sm font-medium rounded-lg hover:bg-green-700 transition-colors flex items-center gap-1.5">
                  <CheckCircle className="w-4 h-4" /> Approve
                </button>
                <button onClick={() => handleRejectPending(p.user_id)} className="px-4 py-2 bg-red-50 text-red-700 text-sm font-medium rounded-lg hover:bg-red-100 transition-colors border border-red-200">
                  Reject
                </button>
              </div>
            )}
          </div>
        );
      })}
    </div>
  );
}

function SettingsTab({
  group, name, setName, description, setDescription, tags, setTags,
  isPrivate, saving, formErrors, setFormErrors, saveBasics, savePrivacy,
  allowStudents, saveAllowStudents, showStudentAudience
}) {
  return (
    <div className="space-y-6 animate-in fade-in duration-200">
      <SectionCard title="Basic Information">
        <div className="space-y-5">
          <div>
            <label htmlFor="gm-name" className="block text-sm font-medium text-gray-700 mb-2">Group Name <span className="text-red-500">*</span></label>
            <input id="gm-name" value={name}
              onChange={(e) => { setName(e.target.value); if (formErrors.name) setFormErrors((prev) => ({ ...prev, name: undefined })); }}
              className={`w-full px-4 py-2.5 border rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 transition-all text-sm ${formErrors.name ? "border-red-300 bg-red-50" : "border-gray-300"}`}
              placeholder="Enter group name" maxLength={100} data-testid="group-name-input" />
            <div className="flex justify-between mt-1.5">
              {formErrors.name ? <p className="text-xs text-red-600">{formErrors.name}</p> : <p className="text-xs text-gray-500">Keep it short and memorable</p>}
              <span className={`text-xs ${name.length > 90 ? "text-slate-600" : "text-gray-400"}`}>{name.length}/100</span>
            </div>
          </div>

          <div>
            <label htmlFor="gm-description" className="block text-sm font-medium text-gray-700 mb-2">Description</label>
            <textarea id="gm-description" value={description} onChange={(e) => setDescription(e.target.value)} rows={4}
              className="w-full px-4 py-2.5 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 transition-all text-sm resize-y"
              placeholder="Describe your group purpose..." maxLength={2000} />
            <div className="flex justify-between mt-1.5">
              <p className="text-xs text-gray-500">A good description helps members understand your group</p>
              <span className={`text-xs ${description.length > 1800 ? "text-slate-600" : "text-gray-400"}`}>{description.length}/2000</span>
            </div>
          </div>

          <div>
            <label htmlFor="gm-tags" className="block text-sm font-medium text-gray-700 mb-2">Tags</label>
            <input id="gm-tags" value={tags} onChange={(e) => setTags(e.target.value)}
              className="w-full px-4 py-2.5 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 transition-all text-sm"
              placeholder="e.g., technology, networking, alumni" />
            <p className="text-xs text-gray-500 mt-1.5">Separate multiple tags with commas</p>
          </div>
        </div>

        <div className="mt-6 flex justify-end">
          <button onClick={saveBasics} disabled={saving || !name.trim()}
            className="px-6 py-2.5 bg-blue-600 text-white text-sm font-medium rounded-lg hover:bg-blue-700 disabled:opacity-50 disabled:cursor-not-allowed transition-colors focus:outline-none focus:ring-2 focus:ring-blue-500 focus:ring-offset-2 flex items-center gap-2">
            {saving ? <><Loader2 className="w-4 h-4 animate-spin" /> Saving...</> : "Save Changes"}
          </button>
        </div>
      </SectionCard>

      {showStudentAudience && (
        <SectionCard title="Student Audience">
          <div className="flex items-start justify-between gap-6">
            <div className="flex-1">
              <div className="flex items-center gap-2 mb-1">
                <h4 className="text-sm font-medium text-gray-900">Allow students</h4>
                {allowStudents && <span className="px-2 py-0.5 bg-green-100 text-green-700 text-xs font-medium rounded-full">Active</span>}
              </div>
              <p className="text-sm text-gray-600">
                {allowStudents
                  ? "Students can discover and join this group alongside alumni."
                  : "Only alumni and approved members can discover and join this group."}
              </p>
            </div>
            <button
              type="button"
              role="switch"
              aria-checked={allowStudents}
              onClick={() => saveAllowStudents(!allowStudents)}
              disabled={saving}
              className={`relative inline-flex h-6 w-11 items-center rounded-full transition-colors focus:outline-none focus:ring-2 focus:ring-blue-500 focus:ring-offset-2 ${allowStudents ? "bg-blue-600" : "bg-gray-300"} ${saving ? "opacity-60 cursor-not-allowed" : ""}`}
            >
              <span className={`inline-block h-4 w-4 transform rounded-full bg-white shadow-sm transition-transform ${allowStudents ? "translate-x-6" : "translate-x-1"}`} />
            </button>
          </div>
        </SectionCard>
      )}

      <SectionCard title="Privacy & Visibility">
        <div className="flex items-start justify-between gap-6">
          <div className="flex-1">
            <div className="flex items-center gap-2 mb-1">
              <h4 className="text-sm font-medium text-gray-900">Private Group</h4>
              {isPrivate && <span className="px-2 py-0.5 bg-blue-100 text-blue-700 text-xs font-medium rounded-full">Active</span>}
            </div>
            <p className="text-sm text-gray-600">
              {isPrivate ? "Only members can view group content. New members must be approved or invited." : "Anyone can discover and view this group. Members can join freely."}
            </p>
          </div>
          <button type="button" role="switch" aria-checked={isPrivate} onClick={() => savePrivacy(!isPrivate)} disabled={saving}
            className={`relative inline-flex h-6 w-11 items-center rounded-full transition-colors focus:outline-none focus:ring-2 focus:ring-blue-500 focus:ring-offset-2 ${isPrivate ? "bg-blue-600" : "bg-gray-300"} ${saving ? "opacity-60 cursor-not-allowed" : ""}`}>
            <span className={`inline-block h-4 w-4 transform rounded-full bg-white shadow-sm transition-transform ${isPrivate ? "translate-x-6" : "translate-x-1"}`} />
          </button>
        </div>
      </SectionCard>
    </div>
  );
}

function ArchiveCountdownBanner({ archivedAt, ttlDays }) {
  if (!archivedAt) return null;
  const archiveDate = new Date(archivedAt);
  const deleteDate = new Date(archiveDate.getTime() + (ttlDays || 30) * 24 * 60 * 60 * 1000);
  const now = new Date();
  const daysLeft = Math.max(0, Math.ceil((deleteDate - now) / (1000 * 60 * 60 * 24)));
  const isUrgent = daysLeft <= 7;

  return (
    <div className={`rounded-xl border p-4 flex items-start gap-3 ${isUrgent ? 'bg-red-50 border-red-200' : 'bg-slate-50 border-slate-200'}`}>
      <Archive className={`w-5 h-5 flex-shrink-0 mt-0.5 ${isUrgent ? 'text-red-500' : 'text-slate-500'}`} />
      <div>
        <p className={`text-sm font-medium ${isUrgent ? 'text-red-800' : 'text-slate-800'}`}>
          {daysLeft === 0 ? 'This group will be deleted today' : `This group will be permanently deleted in ${daysLeft} day${daysLeft !== 1 ? 's' : ''}`}
        </p>
        <p className={`text-xs mt-0.5 ${isUrgent ? 'text-red-700' : 'text-slate-700'}`}>
          Scheduled deletion: {deleteDate.toLocaleDateString('en-US', { weekday: 'short', month: 'short', day: 'numeric', year: 'numeric' })}.
          Unarchive the group to cancel deletion.
        </p>
      </div>
    </div>
  );
}

function AdvancedTab({ group, saving, leaving, handleArchive, handleUnarchive, handleLeave }) {
  const [isLeaveDialogOpen, setIsLeaveDialogOpen] = useState(false);
  const isArchived = group?.is_archived;

  return (
    <div className="space-y-6 animate-in fade-in duration-200">
      {isArchived && (
        <ArchiveCountdownBanner archivedAt={group?.archived_at} ttlDays={group?.archive_ttl_days} />
      )}

      {!isArchived && (
        <div className="bg-red-50 border border-red-100 rounded-xl p-4 flex items-start gap-3">
          <AlertTriangle className="w-5 h-5 text-red-500 flex-shrink-0 mt-0.5" />
          <div>
            <p className="text-sm font-medium text-red-800">Proceed with caution</p>
            <p className="text-xs text-red-700 mt-0.5">These actions are irreversible or significantly impact the group.</p>
          </div>
        </div>
      )}

      <SectionCard className="border-red-200">
        <div className="space-y-6">
          <div className="flex items-start justify-between gap-4">
            <div className="flex-1">
              {isArchived ? (
                <>
                  <h4 className="text-sm font-medium text-gray-900 mb-1">Unarchive Group</h4>
                  <p className="text-sm text-gray-600">Restore this group to active status. New posts, invites, and member activity will resume. The deletion countdown will be cancelled.</p>
                </>
              ) : (
                <>
                  <h4 className="text-sm font-medium text-gray-900 mb-1">Archive Group</h4>
                  <p className="text-sm text-gray-600">Archiving will disable new posts and hide the group from listings. The group will be permanently deleted after 30 days unless unarchived.</p>
                </>
              )}
            </div>
            {isArchived ? (
              <button onClick={handleUnarchive} disabled={saving}
                className="px-4 py-2 bg-green-600 text-white text-sm font-medium rounded-lg hover:bg-green-700 disabled:opacity-50 disabled:cursor-not-allowed transition-colors focus:outline-none focus:ring-2 focus:ring-green-500 focus:ring-offset-2 flex-shrink-0">
                {saving ? "Restoring..." : "Unarchive Group"}
              </button>
            ) : (
              <button onClick={handleArchive} disabled={saving}
                className="px-4 py-2 bg-red-600 text-white text-sm font-medium rounded-lg hover:bg-red-700 disabled:opacity-50 disabled:cursor-not-allowed transition-colors focus:outline-none focus:ring-2 focus:ring-red-500 focus:ring-offset-2 flex-shrink-0">
                {saving ? "Archiving..." : "Archive Group"}
              </button>
            )}
          </div>

          <div className="border-t border-gray-100 pt-6">
            <div className="flex items-start justify-between gap-4">
              <div className="flex-1">
                <h4 className="text-sm font-medium text-gray-900 mb-1">Leave Group</h4>
                <p className="text-sm text-gray-600">You will lose access to group content.</p>
              </div>
              <button onClick={() => setIsLeaveDialogOpen(true)} disabled={leaving}
                className="px-4 py-2 bg-gray-600 text-white text-sm font-medium rounded-lg hover:bg-gray-700 disabled:opacity-50 disabled:cursor-not-allowed transition-colors focus:outline-none focus:ring-2 focus:ring-gray-500 focus:ring-offset-2 flex-shrink-0">
                {leaving ? "Leaving..." : "Leave Group"}
              </button>
            </div>
          </div>
        </div>
      </SectionCard>

      <LeaveConfirmationDialog
        isOpen={isLeaveDialogOpen}
        onClose={() => setIsLeaveDialogOpen(false)}
        onConfirm={handleLeave}
        title="Leave Group?"
        message="You will lose access to all group content. This action cannot be undone."
        confirmText="Leave Group"
        cancelText="Cancel"
      />
    </div>
  );
}

// ── Main Component ──

export default function GroupManage() {
  const { id } = useParams();
  const { user, userRole } = useAuth();
  const tenantPlan = useTenantPlan();
  const showStudentAudience = !['placements'].includes(tenantPlan);

  const {
    loading, saving, group, members, pending,
    isSiteAdmin, isGroupAdmin, isGroupModerator, authorized, authMessage,
    name, setName, description, setDescription, tags, setTags,
    isPrivate, allowStudents, approvalStatus,
    actionStatus, setActionStatus,
    inviteEmail, setInviteEmail, inviting,
    leaving, formErrors, setFormErrors, refreshing,
    ownerCount, adminCount, moderatorCount, memberCount,
    doRefresh,
    saveBasics, savePrivacy, saveAllowStudents,
    handleApprove, handleReject, handleArchive, handleUnarchive, handleLeave,
    handlePromote, handleDemote, handleRemove,
    handlePromoteToModerator, handleDemoteModerator,
    handleApprovePending, handleRejectPending,
    handleInvite,
  } = useGroupManage(id, user);

  const memberUserIds = members.map((m) => m.user?.id).filter(Boolean);
  const { avatarUrls } = useAvatars(memberUserIds, { useSignedUrls: true, autoFetch: memberUserIds.length > 0 });

  // Tab state
  const [activeTab, setActiveTab] = useState("overview");
  const [inviteModalOpen, setInviteModalOpen] = useState(false);

  // Local UI state for members tab
  const [memberSearch, setMemberSearch] = useState("");
  const [roleFilter, setRoleFilter] = useState("all");
  const [displayLimit, setDisplayLimit] = useState(20);

  // Redirect to pending tab if there are pending requests on first load
  useEffect(() => {
    if (!loading && pending.length > 0 && activeTab === "overview") {
      setActiveTab("pending");
    }
  }, [loading, pending.length, activeTab]);

  const tabs = [
    { key: "overview", label: "Overview", count: 0 },
    { key: "members", label: "Members", count: members.length },
    { key: "pending", label: "Pending", count: pending.length },
    { key: "settings", label: "Settings", count: 0 },
    { key: "advanced", label: "Advanced", count: 0 },
  ];

  if (loading) {
    return (
      <div className="min-h-screen bg-gray-50">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
          <div className="animate-pulse space-y-4">
            <div className="h-8 bg-gray-200 rounded w-1/3" />
            <div className="h-32 bg-gray-200 rounded-lg" />
            <div className="h-64 bg-gray-200 rounded-lg" />
          </div>
        </div>
      </div>
    );
  }

  if (!authorized) {
    return (
      <div className="min-h-screen bg-gray-50 flex items-center justify-center p-4">
        <div className="bg-white rounded-xl shadow-sm border border-gray-200 p-8 max-w-md w-full text-center">
          <AlertTriangle className="w-12 h-12 text-slate-500 mx-auto mb-4" />
          <h2 className="text-lg font-semibold text-gray-900 mb-2">Access Denied</h2>
          <p className="text-sm text-gray-600 mb-6">{authMessage}</p>
          <Link to="/groups" className="inline-flex items-center gap-2 px-4 py-2.5 bg-blue-600 text-white text-sm font-medium rounded-lg hover:bg-blue-700 transition-colors">
            <ArrowLeft className="w-4 h-4" /> Back to Groups
          </Link>
        </div>
      </div>
    );
  }

  const renderTabContent = () => {
    switch (activeTab) {
      case "overview":
        return (
          <OverviewTab
            group={group} ownerCount={ownerCount} adminCount={adminCount} moderatorCount={moderatorCount} memberCount={memberCount}
            pendingCount={pending.length} isGroupAdmin={isGroupAdmin}
            isPrivate={isPrivate} approvalStatus={approvalStatus}
            onInviteClick={() => setInviteModalOpen(true)}
          />
        );
      case "members":
        return (
          <MembersTab
            members={members} ownerCount={ownerCount} adminCount={adminCount}
            isSiteAdmin={isSiteAdmin} isGroupAdmin={isGroupAdmin} isGroupModerator={isGroupModerator}
            memberSearch={memberSearch} setMemberSearch={setMemberSearch}
            roleFilter={roleFilter} setRoleFilter={setRoleFilter}
            displayLimit={displayLimit} setDisplayLimit={setDisplayLimit}
            avatarUrls={avatarUrls} actionStatus={actionStatus}
            handlePromote={handlePromote} handleDemote={handleDemote} handleRemove={handleRemove}
            handlePromoteToModerator={handlePromoteToModerator} handleDemoteModerator={handleDemoteModerator}
            onInviteClick={() => setInviteModalOpen(true)}
          />
        );
      case "pending":
        return (
          <PendingTab
            pending={pending} actionStatus={actionStatus}
            handleApprovePending={handleApprovePending} handleRejectPending={handleRejectPending}
            isSiteAdmin={isSiteAdmin} isGroupAdmin={isGroupAdmin} isGroupModerator={isGroupModerator}
          />
        );
      case "settings":
        return (
          <SettingsTab
            group={group} name={name} setName={setName}
            description={description} setDescription={setDescription}
            tags={tags} setTags={setTags}
            isPrivate={isPrivate} saving={saving}
            formErrors={formErrors} setFormErrors={setFormErrors}
            saveBasics={saveBasics} savePrivacy={savePrivacy}
            allowStudents={allowStudents}
            saveAllowStudents={saveAllowStudents}
            showStudentAudience={showStudentAudience}
          />
        );
      case "advanced":
        return (
          <AdvancedTab
            group={group} saving={saving} leaving={leaving}
            handleArchive={handleArchive} handleUnarchive={handleUnarchive} handleLeave={handleLeave}
          />
        );
      default:
        return null;
    }
  };

  return (
    <div className="min-h-screen bg-gray-50">
      {/* Enterprise Header */}
      <div className="bg-white border-b border-gray-200">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-6">
          {/* Breadcrumb + Actions Row */}
          <div className="flex items-center justify-between mb-4">
            <Link to="/groups" className="inline-flex items-center gap-2 text-sm text-gray-500 hover:text-gray-700 transition-colors">
              <ArrowLeft className="w-4 h-4" />
              Back to Groups
            </Link>
            <div className="flex items-center gap-2">
              <button onClick={doRefresh} disabled={refreshing} className="p-2 rounded-lg hover:bg-gray-100 transition-colors" aria-label="Refresh data">
                <RefreshCw className={`w-5 h-5 text-gray-500 ${refreshing ? "animate-spin" : ""}`} />
              </button>
            </div>
          </div>

          {/* Group Identity Row */}
          <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
            <div className="flex items-center gap-4">
              {/* Group Avatar */}
              <div className="w-16 h-16 rounded-xl bg-gradient-to-br from-blue-500 to-indigo-600 flex items-center justify-center text-white text-xl font-bold shadow-sm">
                {group?.name?.charAt(0)?.toUpperCase() || "G"}
              </div>
              <div>
                <h1 className="text-2xl font-semibold text-gray-900">{group?.name || "Group Management"}</h1>
                <div className="flex items-center gap-3 mt-1 text-sm text-gray-500">
                  <span className="flex items-center gap-1.5">
                    {group?.is_private ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
                    {group?.is_private ? "Private Group" : "Public Group"}
                  </span>
                  <span>·</span>
                  <span>{memberCount} members</span>
                  <span>·</span>
                  <span>Created {new Date(group?.created_at).toLocaleDateString('en-US', { month: 'short', year: 'numeric' })}</span>
                </div>
              </div>
            </div>

            {/* Admin Actions — only shown when group is pending approval */}
            {isSiteAdmin && approvalStatus === "pending" && (
              <div className="flex items-center gap-2">
                <button onClick={handleApprove} disabled={saving} className="px-4 py-2 bg-blue-600 text-white text-sm font-medium rounded-lg hover:bg-blue-700 disabled:opacity-50 transition-colors">
                  {saving ? "Approving..." : "Approve Group"}
                </button>
                <button onClick={handleReject} disabled={saving} className="px-4 py-2 border border-gray-300 text-gray-700 text-sm font-medium rounded-lg hover:bg-gray-50 disabled:opacity-50 transition-colors">
                  {saving ? "Rejecting..." : "Reject"}
                </button>
              </div>
            )}
          </div>
        </div>
      </div>

      {/* Horizontal Navigation Tabs */}
      <div className="bg-white border-b border-gray-200">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <nav className="flex gap-1" aria-label="Group management tabs">
            {tabs.map((tab) => (
              <button
                key={tab.key}
                onClick={() => setActiveTab(tab.key)}
                className={`relative px-4 py-3 text-sm font-medium transition-colors ${
                  activeTab === tab.key
                    ? "text-blue-600 border-b-2 border-blue-600"
                    : "text-gray-500 hover:text-gray-700 hover:bg-gray-50"
                }`}
              >
                {tab.label}
                {tab.count > 0 && (
                  <span className={`ml-2 px-1.5 py-0.5 text-xs rounded-full ${
                    tab.key === "pending" ? "bg-slate-100 text-slate-700" : "bg-gray-100 text-gray-600"
                  }`}>
                    {tab.count}
                  </span>
                )}
              </button>
            ))}
          </nav>
        </div>
      </div>

      {/* Main Content */}
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        <div className="min-w-0">
          {renderTabContent()}
        </div>
      </div>

      {/* Invite Modal */}
      {inviteModalOpen && (
        <div className="fixed inset-0 bg-black/50 backdrop-blur-sm flex items-center justify-center z-50 p-4" onClick={() => setInviteModalOpen(false)}>
          <div className="bg-white rounded-xl shadow-2xl max-w-md w-full p-6" onClick={(e) => e.stopPropagation()}>
            <div className="flex items-center justify-between mb-5">
              <h3 className="text-lg font-semibold text-gray-900">Invite New Member</h3>
              <button onClick={() => setInviteModalOpen(false)} className="p-1 text-gray-400 hover:text-gray-600 rounded-lg hover:bg-gray-100 transition-colors">
                <X className="w-5 h-5" />
              </button>
            </div>
            <div className="space-y-4">
              <div>
                <label htmlFor="invite-email" className="block text-sm font-medium text-gray-700 mb-2">Email Address</label>
                <div className="relative">
                  <Mail className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400" />
                  <input
                    id="invite-email"
                    type="email"
                    value={inviteEmail}
                    onChange={(e) => {
                      setInviteEmail(e.target.value);
                      if (formErrors.email) setFormErrors((prev) => ({ ...prev, email: undefined }));
                    }}
                    onKeyDown={(e) => {
                      if (e.key === "Enter" && inviteEmail && !inviting) {
                        e.preventDefault();
                        handleInvite();
                      }
                    }}
                    placeholder="colleague@example.com"
                    className={`w-full pl-10 pr-4 py-2.5 border rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 transition-all text-sm ${formErrors.email ? "border-red-300 bg-red-50" : "border-gray-300"}`}
                    autoFocus
                  />
                </div>
                {formErrors.email ? (
                  <p className="mt-1.5 text-xs text-red-600">{formErrors.email}</p>
                ) : (
                  <p className="mt-1.5 text-xs text-gray-500">They will receive a notification to join.</p>
                )}
              </div>
              <button
                onClick={handleInvite}
                disabled={inviting || !inviteEmail}
                className="w-full px-4 py-2.5 bg-blue-600 text-white text-sm font-medium rounded-lg hover:bg-blue-700 disabled:opacity-50 disabled:cursor-not-allowed transition-colors focus:outline-none focus:ring-2 focus:ring-blue-500 focus:ring-offset-2 flex items-center justify-center gap-2"
              >
                {inviting ? <><Loader2 className="w-4 h-4 animate-spin" /> Sending...</> : <><Mail className="w-4 h-4" /> Send Invite</>}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}


