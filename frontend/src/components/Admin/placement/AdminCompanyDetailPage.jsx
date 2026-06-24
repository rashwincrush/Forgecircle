/**
 * AdminCompanyDetailPage — Company CRM detail view
 * FADOS V4 Phase 1
 */

import React, { useEffect, useState } from 'react';
import { useParams, Link } from 'react-router-dom';
import { fetchCompanyForCrm } from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';

export default function AdminCompanyDetailPage() {
  const { id } = useParams();
  const [company, setCompany] = useState(null);
  const [loading, setLoading] = useState(true);
  const { addNotification } = useNotification();

  useEffect(() => {
    const load = async () => {
      setLoading(true);
      const { data, error } = await fetchCompanyForCrm(id);
      if (error) {
        addNotification('Failed to load company', 'error');
      } else {
        setCompany(data);
      }
      setLoading(false);
    };
    load();
  }, [id, addNotification]);

  if (loading) {
    return (
      <div className="flex justify-center py-12">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-indigo-500"></div>
      </div>
    );
  }

  if (!company) {
    return (
      <div className="container mx-auto p-4">
        <div className="bg-white rounded-lg shadow p-6 text-center text-gray-500">Company not found.</div>
      </div>
    );
  }

  const fields = [
    { label: 'Name', value: company.name },
    { label: 'Industry', value: company.industry || '—' },
    { label: 'Website', value: company.website ? <a href={company.website} target="_blank" rel="noopener noreferrer" className="text-indigo-600 hover:text-indigo-900">{company.website}</a> : '—' },
    { label: 'LinkedIn', value: company.linkedin_url ? <a href={company.linkedin_url} target="_blank" rel="noopener noreferrer" className="text-indigo-600 hover:text-indigo-900">{company.linkedin_url}</a> : '—' },
    { label: 'Location', value: company.location || '—' },
    { label: 'Verification Status', value: <span className="capitalize">{company.verification_status || 'pending'}</span> },
    { label: 'Relationship Status', value: <span className="capitalize">{company.relationship_status || 'prospect'}</span> },
    { label: 'Placement Owner', value: company.placement_owner_id || 'Unassigned' },
    { label: 'Notes', value: company.notes || '—' },
  ];

  return (
    <div className="container mx-auto p-4">
      <div className="flex justify-between items-center mb-6">
        <h1 className="text-2xl font-bold">Company CRM Detail</h1>
        <div className="space-x-2">
          <Link to="/admin/companies" className="text-gray-600 hover:text-gray-900">← Back</Link>
          <Link to={`/admin/companies/${id}/edit`} className="inline-flex items-center px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700">Edit CRM</Link>
        </div>
      </div>

      <div className="bg-white rounded-lg shadow overflow-hidden">
        <div className="px-6 py-4 border-b border-gray-200">
          <h2 className="text-lg font-semibold">{company.name}</h2>
        </div>
        <dl className="divide-y divide-gray-200">
          {fields.map((field) => (
            <div key={field.label} className="px-6 py-4 grid grid-cols-3 gap-4">
              <dt className="text-sm font-medium text-gray-500">{field.label}</dt>
              <dd className="text-sm text-gray-900 col-span-2">{field.value}</dd>
            </div>
          ))}
        </dl>
      </div>
    </div>
  );
}
