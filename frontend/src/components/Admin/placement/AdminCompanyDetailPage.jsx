/**
 * AdminCompanyDetailPage — Company CRM detail view
 * FADOS V4 Phase 1 / Design System Refresh
 */

import React, { useEffect, useState } from 'react';
import { useParams, Link } from 'react-router-dom';
import {
  BuildingOfficeIcon,
  GlobeAltIcon,
  LinkIcon,
  MapPinIcon,
  UserIcon,
  PencilIcon,
  PlusIcon,
  ClipboardDocumentListIcon,
} from '@heroicons/react/24/outline';
import { fetchCompanyForCrm } from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';
import { Button } from '../../../components/ui/button';
import {
  Card,
  CardHeader,
  CardTitle,
  CardDescription,
  CardContent,
} from '../../../components/ui/card';
import {
  AdminPageHeader,
  StatusBadge,
  DetailField,
  EmptyState,
} from './shared';

export default function AdminCompanyDetailPage() {
  const { id } = useParams();
  const [company, setCompany] = useState(null);
  const [loading, setLoading] = useState(true);
  const { showError } = useNotification();

  useEffect(() => {
    const load = async () => {
      setLoading(true);
      const { data, error } = await fetchCompanyForCrm(id);
      if (error) {
        showError('Failed to load company');
      } else {
        setCompany(data);
      }
      setLoading(false);
    };
    load();
  }, [id, showError]);

  if (loading) {
    return (
      <div className="flex justify-center py-12">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-500"></div>
      </div>
    );
  }

  if (!company) {
    return (
      <div className="container mx-auto p-4">
        <EmptyState
          title="Company not found"
          description="The company you are looking for does not exist or has been removed."
          action={
            <Button asChild variant="outline">
              <Link to="/admin/companies">Back to companies</Link>
            </Button>
          }
        />
      </div>
    );
  }

  const hasWebsite = Boolean(company.website);
  const hasLinkedIn = Boolean(company.linkedin_url);
  const hasLocation = Boolean(company.location);
  const hasNotes = Boolean(company.notes);

  return (
    <div className="container mx-auto p-4 space-y-6">
      <AdminPageHeader
        title={company.name}
        subtitle={company.industry || 'No industry listed'}
        backTo="/admin/companies"
        backLabel="Back to companies"
        actions={
          <div className="flex flex-wrap gap-2">
            <Button asChild variant="outline">
              <Link to={`/admin/companies/${id}/edit`}>
                <PencilIcon className="w-4 h-4 mr-1" />
                Edit CRM
              </Link>
            </Button>
          </div>
        }
      />

      <div className="flex flex-col lg:flex-row gap-6">
        {/* Main details */}
        <div className="flex-1 min-w-0 space-y-6">
          <Card>
            <CardHeader>
              <CardTitle className="flex items-center gap-2">
                <BuildingOfficeIcon className="w-5 h-5 text-ocean-500" />
                Company Overview
              </CardTitle>
              <CardDescription>
                CRM details and verification status for {company.name}.
              </CardDescription>
            </CardHeader>
            <CardContent>
              <dl className="grid grid-cols-1 sm:grid-cols-2 gap-6">
                <DetailField label="Company Name" value={company.name} />
                <DetailField label="Industry" value={company.industry} />
                <DetailField
                  label="Verification Status"
                  value={<StatusBadge status={company.verification_status || 'pending'} />}
                />
                <DetailField
                  label="Relationship Status"
                  value={<StatusBadge status={company.relationship_status || 'prospect'} />}
                />
                <DetailField
                  label="Placement Owner"
                  value={
                    company.placement_owner_id ? (
                      <div className="flex items-center gap-2">
                        <UserIcon className="w-4 h-4 text-gray-400" />
                        <span>{company.placement_owner_id}</span>
                      </div>
                    ) : (
                      <span className="inline-flex items-center gap-2 text-gray-500">
                        <UserIcon className="w-4 h-4" />
                        Unassigned
                      </span>
                    )
                  }
                />
                <DetailField
                  label="Location"
                  value={
                    hasLocation ? (
                      <div className="flex items-center gap-2">
                        <MapPinIcon className="w-4 h-4 text-gray-400" />
                        <span>{company.location}</span>
                      </div>
                    ) : null
                  }
                />
                <DetailField
                  label="Website"
                  value={
                    hasWebsite ? (
                      <a
                        href={company.website}
                        target="_blank"
                        rel="noopener noreferrer"
                        className="inline-flex items-center gap-2 text-ocean-600 hover:text-ocean-700 hover:underline"
                      >
                        <GlobeAltIcon className="w-4 h-4" />
                        <span className="truncate">{company.website}</span>
                      </a>
                    ) : null
                  }
                />
                <DetailField
                  label="LinkedIn"
                  value={
                    hasLinkedIn ? (
                      <a
                        href={company.linkedin_url}
                        target="_blank"
                        rel="noopener noreferrer"
                        className="inline-flex items-center gap-2 text-ocean-600 hover:text-ocean-700 hover:underline"
                      >
                        <LinkIcon className="w-4 h-4" />
                        <span className="truncate">{company.linkedin_url}</span>
                      </a>
                    ) : null
                  }
                />
              </dl>
            </CardContent>
          </Card>

          <Card>
            <CardHeader>
              <CardTitle className="flex items-center gap-2">
                <ClipboardDocumentListIcon className="w-5 h-5 text-ocean-500" />
                Notes
              </CardTitle>
            </CardHeader>
            <CardContent>
              {hasNotes ? (
                <p className="text-sm text-gray-700 whitespace-pre-wrap leading-relaxed">
                  {company.notes}
                </p>
              ) : (
                <EmptyState
                  title="No notes added"
                  description="Add notes to track conversations, next steps, and context for this company."
                  action={
                    <Button asChild variant="outline" size="sm">
                      <Link to={`/admin/companies/${id}/edit`}>
                        <PlusIcon className="w-4 h-4 mr-1" />
                        Add notes
                      </Link>
                    </Button>
                  }
                />
              )}
            </CardContent>
          </Card>
        </div>

        {/* Sidebar */}
        <div className="w-full lg:w-80 xl:w-96 space-y-6">
          <Card>
            <CardHeader>
              <CardTitle>CRM Status</CardTitle>
              <CardDescription>Current state in the pipeline.</CardDescription>
            </CardHeader>
            <CardContent className="space-y-4">
              <div className="flex items-center justify-between">
                <span className="text-sm text-gray-500">Verification</span>
                <StatusBadge status={company.verification_status || 'pending'} />
              </div>
              <div className="flex items-center justify-between">
                <span className="text-sm text-gray-500">Relationship</span>
                <StatusBadge status={company.relationship_status || 'prospect'} />
              </div>
              <div className="flex items-center justify-between">
                <span className="text-sm text-gray-500">Owner</span>
                <span className="text-sm text-gray-900">
                  {company.placement_owner_id ? 'Assigned' : 'Unassigned'}
                </span>
              </div>
              <div className="pt-4 border-t border-gray-100">
                <Button asChild className="w-full">
                  <Link to={`/admin/companies/${id}/edit`}>
                    <PencilIcon className="w-4 h-4 mr-1" />
                    Edit CRM
                  </Link>
                </Button>
              </div>
            </CardContent>
          </Card>

          <Card>
            <CardHeader>
              <CardTitle>Quick Links</CardTitle>
              <CardDescription>External profiles and actions.</CardDescription>
            </CardHeader>
            <CardContent className="space-y-2">
              <Button
                asChild
                variant="outline"
                className="w-full justify-start"
                disabled={!hasWebsite}
              >
                <a
                  href={company.website || '#'}
                  target="_blank"
                  rel="noopener noreferrer"
                  onClick={(e) => !hasWebsite && e.preventDefault()}
                >
                  <GlobeAltIcon className="w-4 h-4 mr-2" />
                  Visit website
                </a>
              </Button>
              <Button
                asChild
                variant="outline"
                className="w-full justify-start"
                disabled={!hasLinkedIn}
              >
                <a
                  href={company.linkedin_url || '#'}
                  target="_blank"
                  rel="noopener noreferrer"
                  onClick={(e) => !hasLinkedIn && e.preventDefault()}
                >
                  <LinkIcon className="w-4 h-4 mr-2" />
                  Open LinkedIn
                </a>
              </Button>
            </CardContent>
          </Card>
        </div>
      </div>
    </div>
  );
}
