import React, { useState } from 'react';

export default function OnboardingStep2Basics({ onNext, onBack, userRole, formData }) {
  const [data, setData] = useState({
    firstName: formData.firstName || '',
    lastName: formData.lastName || '',
    graduationYear: formData.graduationYear || '',
    expectedGraduationYear: formData.expectedGraduationYear || '',
    degreeProgram: formData.degreeProgram || '',
    department: formData.department || '',
  });

  const handleChange = (e) => {
    setData({ ...data, [e.target.name]: e.target.value });
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    onNext(data);
  };

  return (
    <form onSubmit={handleSubmit}>
      <h2 className="onboarding-v2-step-title">Profile Basics</h2>
      <p className="onboarding-v2-step-desc">Let's start with your basic information.</p>

      <div className="auth-v2-row">
        <div className="auth-v2-field">
          <label className="auth-v2-label">First Name *</label>
          <input
            name="firstName"
            value={data.firstName}
            onChange={handleChange}
            required
            className="auth-v2-input"
            placeholder="Aarav"
          />
        </div>
        <div className="auth-v2-field">
          <label className="auth-v2-label">Last Name *</label>
          <input
            name="lastName"
            value={data.lastName}
            onChange={handleChange}
            required
            className="auth-v2-input"
            placeholder="Sharma"
          />
        </div>
      </div>

      {userRole === 'alumni' && (
        <div className="auth-v2-field">
          <label className="auth-v2-label">Graduation Year *</label>
          <input
            name="graduationYear"
            type="number"
            value={data.graduationYear}
            onChange={handleChange}
            required
            className="auth-v2-input"
            placeholder="e.g., 2020"
          />
        </div>
      )}

      {userRole === 'student' && (
        <>
          <div className="auth-v2-field">
            <label className="auth-v2-label">Expected Graduation Year *</label>
            <input
              name="expectedGraduationYear"
              type="number"
              value={data.expectedGraduationYear}
              onChange={handleChange}
              required
              className="auth-v2-input"
              placeholder="e.g., 2026"
            />
          </div>
          <div className="auth-v2-field">
            <label className="auth-v2-label">Degree Program *</label>
            <input
              name="degreeProgram"
              value={data.degreeProgram}
              onChange={handleChange}
              required
              className="auth-v2-input"
              placeholder="e.g., B.Tech Computer Science"
            />
          </div>
        </>
      )}

      <div className="auth-v2-field">
        <label className="auth-v2-label">Department *</label>
        <input
          name="department"
          value={data.department}
          onChange={handleChange}
          required
          className="auth-v2-input"
          placeholder="e.g., Computer Science & Engineering"
        />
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
