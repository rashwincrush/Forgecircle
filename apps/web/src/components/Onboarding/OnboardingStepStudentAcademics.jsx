import React, { useState } from 'react';

export default function OnboardingStepStudentAcademics({ onNext, onBack, formData }) {
  const [data, setData] = useState({
    cgpa: formData.cgpa || '',
    backlogStatus: formData.backlogStatus || 'none',
    certifications: formData.certifications || [],
  });
  const [certInput, setCertInput] = useState({ name: '', issuer: '', year: '' });
  const [cgpaError, setCgpaError] = useState('');

  const handleChange = (e) => {
    const { name, value } = e.target;
    setData({ ...data, [name]: value });
    if (name === 'cgpa') {
      const num = parseFloat(value);
      if (value && (isNaN(num) || num < 0 || num > 10)) {
        setCgpaError('CGPA must be between 0 and 10');
      } else {
        setCgpaError('');
      }
    }
  };

  const handleCertChange = (e) => {
    setCertInput({ ...certInput, [e.target.name]: e.target.value });
  };

  const addCertification = () => {
    if (!certInput.name.trim()) return;
    setData({
      ...data,
      certifications: [...data.certifications, { ...certInput, year: certInput.year ? parseInt(certInput.year) : null }],
    });
    setCertInput({ name: '', issuer: '', year: '' });
  };

  const removeCertification = (idx) => {
    setData({
      ...data,
      certifications: data.certifications.filter((_, i) => i !== idx),
    });
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    if (cgpaError) return;
    onNext(data);
  };

  return (
    <form onSubmit={handleSubmit}>
      <h2 className="onboarding-v2-step-title">Academic Information</h2>
      <p className="onboarding-v2-step-desc">Tell us about your academic background. This helps with placement matching.</p>

      <div className="auth-v2-field">
        <label className="auth-v2-label" htmlFor="cgpa">CGPA (out of 10)</label>
        <input
          id="cgpa"
          name="cgpa"
          type="number"
          step="0.01"
          min="0"
          max="10"
          value={data.cgpa}
          onChange={handleChange}
          className="auth-v2-input"
          placeholder="e.g., 8.5"
        />
        {cgpaError && <div style={{ color: 'var(--fc-error)', fontSize: '13px', marginTop: '6px' }}>{cgpaError}</div>}
        <div style={{ color: 'var(--fc-text-muted)', fontSize: '13px', marginTop: '6px' }}>Optional — leave blank if not applicable.</div>
      </div>

      <div className="auth-v2-field">
        <label className="auth-v2-label" htmlFor="backlogStatus">Backlog Status</label>
        <select id="backlogStatus" name="backlogStatus" value={data.backlogStatus} onChange={handleChange} className="onboarding-v2-select">
          <option value="none">No backlogs</option>
          <option value="active">Active backlogs</option>
          <option value="cleared">Cleared backlogs</option>
        </select>
      </div>

      <div className="auth-v2-field">
        <label className="auth-v2-label" htmlFor="certifications">Certifications</label>
        <div style={{ color: 'var(--fc-text-muted)', fontSize: '13px', marginBottom: '12px' }}>Add any certifications you have completed.</div>

        {data.certifications.length > 0 && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '8px', marginBottom: '12px' }}>
            {data.certifications.map((cert, idx) => (
              <div key={idx} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', padding: '12px 16px', background: 'var(--fc-surface-soft)', borderRadius: '12px' }}>
                <div>
                  <span style={{ fontWeight: 600, fontSize: '14px', color: 'var(--fc-text-heading)' }}>{cert.name}</span>
                  {cert.issuer && <span style={{ fontSize: '13px', color: 'var(--fc-text-body)' }}> — {cert.issuer}</span>}
                  {cert.year && <span style={{ fontSize: '13px', color: 'var(--fc-text-muted)' }}> ({cert.year})</span>}
                </div>
                <button type="button" onClick={() => removeCertification(idx)} style={{ color: 'var(--fc-error)', fontSize: '13px', background: 'none', border: 'none', cursor: 'pointer' }}>
                  Remove
                </button>
              </div>
            ))}
          </div>
        )}

        <div className="auth-v2-row" style={{ marginBottom: '12px' }}>
          <input id="certifications" name="name" value={certInput.name} onChange={handleCertChange} className="auth-v2-input" placeholder="Certification name" />
          <input name="issuer" value={certInput.issuer} onChange={handleCertChange} className="auth-v2-input" placeholder="Issuer (e.g., AWS)" />
          <input name="year" type="number" value={certInput.year} onChange={handleCertChange} className="auth-v2-input" placeholder="Year" />
        </div>
        <button type="button" onClick={addCertification} disabled={!certInput.name.trim()} className="auth-v2-btn-secondary" style={{ marginBottom: 0 }}>
          + Add Certification
        </button>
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
