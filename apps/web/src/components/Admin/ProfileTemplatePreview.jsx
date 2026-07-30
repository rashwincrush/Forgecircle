import React, { useState, useEffect } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import DynamicProfileForm from '../Profile/DynamicProfileForm';
import { getDisciplines } from '../../services/templateService';

/**
 * Admin preview page for discipline-specific profile field templates.
 * Renders the form a tenant would see for a given discipline without saving data.
 */
export default function ProfileTemplatePreview() {
  const { discipline } = useParams();
  const navigate = useNavigate();
  const selectedDiscipline = discipline || 'generic';
  const [submittedValues, setSubmittedValues] = useState(null);
  const [disciplines, setDisciplines] = useState([]);

  useEffect(() => {
    getDisciplines().then(setDisciplines);
  }, []);

  const handleSubmit = (values) => {
    setSubmittedValues(values);
  };

  const handleCancel = () => {
    setSubmittedValues(null);
  };

  return (
    <div className="min-h-screen bg-[var(--fc-bg)] p-4 md:p-8">
      <div className="mx-auto max-w-3xl">
        <div className="mb-6 flex items-center justify-between">
          <div>
            <h1 className="text-2xl font-bold text-[var(--fc-text-heading)]">
              Profile Template Preview
            </h1>
            <p className="text-sm text-[var(--fc-text-muted)] mt-1">
              Discipline: <span className="font-mono text-[var(--fc-text-body)]">{selectedDiscipline}</span>
            </p>
          </div>
          <select
            value={selectedDiscipline}
            onChange={(e) => navigate(`/admin/profile-template/${e.target.value}`)}
            className="rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-3 py-2 text-sm text-[var(--fc-text-heading)] focus:outline-none focus:ring-2 focus:ring-[var(--fc-primary)]"
          >
            {disciplines.map((d) => (
              <option key={d.code} value={d.code}>
                {d.discipline_themes?.label || d.name}
              </option>
            ))}
          </select>
        </div>

        <div className="fc-card p-6 md:p-8">
          <DynamicProfileForm
            discipline={selectedDiscipline}
            onSubmit={handleSubmit}
            onCancel={handleCancel}
          />
        </div>

        {submittedValues && (
          <div className="mt-6 rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] p-4">
            <h3 className="text-sm font-semibold text-[var(--fc-text-heading)] mb-2">
              Submitted values (preview only — not saved)
            </h3>
            <pre className="overflow-x-auto rounded-lg bg-[var(--fc-bg)] p-3 text-xs text-[var(--fc-text-body)]">
              {JSON.stringify(submittedValues, null, 2)}
            </pre>
          </div>
        )}
      </div>
    </div>
  );
}
