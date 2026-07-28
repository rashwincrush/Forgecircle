import React from 'react';
import { Navigate, useParams } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { supabase } from '../utils/supabase';
import { useAuth } from '../contexts/AuthContext';
import { isGroupAdmin } from '../utils/acl';

async function getMyMembership(supabase, groupId) {
  const { data: authData, error: authErr } = await supabase.auth.getUser();
  if (authErr || !authData?.user) return null;
  const userId = authData.user.id;
  const { data, error } = await supabase
    .schema('public')
    .from('group_members')
    .select('role')
    .eq('group_id', groupId)
    .eq('user_id', userId)
    .maybeSingle();

  // ignore "0 rows" variant (PGRST116) since maybeSingle handles it
  if (error && error.code !== 'PGRST116') throw error;
  return data;
}

export default function RequireGroupAdmin({ children }) {
  const { id } = useParams();
  const { hasAnyPermission } = useAuth();
  const { data: membership, isLoading } = useQuery({
    queryKey: ['gm', id],
    queryFn: () => getMyMembership(supabase, id),
  });

  if (isLoading) return null;

  // SSOT: site admin is a canonical permission, not a legacy role label.
  const siteAdminPermissions = ['admin.console.access', 'tenant.content.moderate', 'platform.tenants.manage'];
  const isSiteAdmin = hasAnyPermission(siteAdminPermissions);
  const isGroupAdminUser = !!membership && isGroupAdmin(membership);
  const isGroupModerator = !!membership && membership.role === 'moderator';

  if (!isSiteAdmin && !isGroupAdminUser && !isGroupModerator) {
    return <Navigate to={`/groups/${id}`} replace />;
  }

  return children || null;
}
