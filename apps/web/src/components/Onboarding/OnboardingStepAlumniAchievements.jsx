import React, { useState } from 'react';
import { sanitizeUrl } from '../../utils/sanitize';

const ACHIEVEMENT_CATEGORIES = [
  'Award', 'Patent', 'Publication', 'Speaking', 'Leadership', 'Project', 'Other',
];

export default function OnboardingStepAlumniAchievements({ onNext, onBack, formData }) {
  const [achievements, setAchievements] = useState(formData.achievements || []);
  const [input, setInput] = useState({
    category: 'Award', title: '', organization: '', year: '', url: '',
  });

  const handleChange = (e) => {
    setInput({ ...input, [e.target.name]: e.target.value });
  };

  const addAchievement = () => {
    if (!input.title.trim()) return;
    setAchievements([
      ...achievements,
      {
        category: input.category,
        title: input.title.trim(),
        organization: input.organization.trim() || null,
        year: input.year ? parseInt(input.year) : null,
        url: input.url.trim() || null,
      },
    ]);
    setInput({ category: 'Award', title: '', organization: '', year: '', url: '' });
  };

  const removeAchievement = (idx) => {
    setAchievements(achievements.filter((_, i) => i !== idx));
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    onNext({ achievements });
  };

  return (
    <form onSubmit={handleSubmit}>
      <h2 className="onboarding-v2-step-title">Achievements</h2>
      <p className="onboarding-v2-step-desc">
        Add your notable achievements — awards, publications, patents, talks, or projects.
        These appear on your profile and help students and alumni discover you.
      </p>

      {achievements.length > 0 && (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '8px', marginBottom: '16px' }}>
          {achievements.map((ach, idx) => (
            <div key={idx} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', padding: '12px 16px', background: 'var(--fc-surface-soft)', borderRadius: '12px' }}>
              <div style={{ flex: 1 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '4px' }}>
                  <span style={{ fontSize: '11px', fontWeight: 700, background: 'var(--fc-primary-soft)', color: 'var(--fc-primary-text)', padding: '2px 8px', borderRadius: '4px' }}>
                    {ach.category}
                  </span>
                  <span style={{ fontWeight: 600, fontSize: '14px', color: 'var(--fc-text-heading)' }}>{ach.title}</span>
                </div>
                {ach.organization && <span style={{ fontSize: '13px', color: 'var(--fc-text-body)' }}>{ach.organization}</span>}
                {ach.year && <span style={{ fontSize: '13px', color: 'var(--fc-text-muted)' }}> — {ach.year}</span>}
                {ach.url && (() => { const { valid, url: safeUrl } = sanitizeUrl(ach.url); return valid && safeUrl ? (
                  <a href={safeUrl} target="_blank" rel="noopener noreferrer" style={{ display: 'block', fontSize: '12px', color: 'var(--fc-primary)', marginTop: '4px' }}>
                    {ach.url}
                  </a>
                ) : null; })()}
              </div>
              <button type="button" onClick={() => removeAchievement(idx)} style={{ color: 'var(--fc-error)', fontSize: '13px', background: 'none', border: 'none', cursor: 'pointer', marginLeft: '12px' }}>
                Remove
              </button>
            </div>
          ))}
        </div>
      )}

      <div style={{ border: '1px solid var(--fc-border)', borderRadius: '14px', padding: '20px', marginBottom: '16px' }}>
        <label className="auth-v2-label" htmlFor="category">Add an Achievement</label>

        <div className="auth-v2-field">
          <label className="auth-v2-label" style={{ fontSize: '12px' }}>Category</label>
          <select id="category" name="category" value={input.category} onChange={handleChange} className="onboarding-v2-select">
            {ACHIEVEMENT_CATEGORIES.map((cat) => (
              <option key={cat} value={cat}>{cat}</option>
            ))}
          </select>
        </div>

        <div className="auth-v2-field">
          <label className="auth-v2-label" style={{ fontSize: '12px' }}>Title *</label>
          <input name="title" value={input.title} onChange={handleChange} className="auth-v2-input" placeholder="e.g., Best Paper Award at ICML 2024" />
        </div>

        <div className="auth-v2-row">
          <div className="auth-v2-field">
            <label className="auth-v2-label" style={{ fontSize: '12px' }}>Organization</label>
            <input name="organization" value={input.organization} onChange={handleChange} className="auth-v2-input" placeholder="e.g., ICML" />
          </div>
          <div className="auth-v2-field">
            <label className="auth-v2-label" style={{ fontSize: '12px' }}>Year</label>
            <input name="year" type="number" value={input.year} onChange={handleChange} className="auth-v2-input" placeholder="e.g., 2024" />
          </div>
        </div>

        <div className="auth-v2-field">
          <label className="auth-v2-label" style={{ fontSize: '12px' }}>URL (optional)</label>
          <input name="url" type="url" value={input.url} onChange={handleChange} className="auth-v2-input" placeholder="https://link-to-achievement.com" />
        </div>

        <button type="button" onClick={addAchievement} disabled={!input.title.trim()} className="auth-v2-btn-secondary" style={{ marginBottom: 0 }}>
          + Add Achievement
        </button>
      </div>

      <div className="onboarding-v2-info-box">
        <strong>Optional:</strong> You can skip this step and add achievements later in your profile settings.
      </div>

      <div style={{ display: 'flex', gap: '12px', marginTop: '24px' }}>
        <button type="button" onClick={onBack} className="auth-v2-btn-secondary" style={{ flex: 1, marginBottom: 0 }}>
          Back
        </button>
        <button type="submit" className="auth-v2-btn-primary" style={{ flex: 1, marginBottom: 0 }}>
          Next
        </button>
      </div>
    </form>
  );
}
