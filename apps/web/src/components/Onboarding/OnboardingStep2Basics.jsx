import React, { useState } from 'react';
import DegreeSelect from '../academics/DegreeSelect';
import DepartmentSelect from '../academics/DepartmentSelect';

export default function OnboardingStep2Basics({ onNext, onBack, userRole, formData }) {
  const [data, setData] = useState({
    firstName: formData.firstName || '',
    lastName: formData.lastName || '',
    graduationYear: formData.graduationYear || '',
    expectedGraduationYear: formData.expectedGraduationYear || '',
    degreeCode: formData.degreeCode || '',
    departmentId: formData.departmentId || '',
  });
  const [degreeError, setDegreeError] = useState('');
  const [departmentError, setDepartmentError] = useState('');

  const handleChange = (e) => {
    setData({ ...data, [e.target.name]: e.target.value });
  };

  const handleDegreeChange = (value) => {
    setData({ ...data, degreeCode: value, departmentId: '' });
    setDegreeError('');
    setDepartmentError('');
  };

  const handleDepartmentChange = (value) => {
    setData({ ...data, departmentId: value });
    setDepartmentError('');
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    // Validate degree and department are selected (required for approval)
    if (!data.degreeCode) {
      setDegreeError('Please select your degree');
      return;
    }
    if (!data.departmentId) {
      setDepartmentError('Please select your department');
      return;
    }
    onNext(data);
  };

  return (
    <form onSubmit={handleSubmit}>
      <h2 className="onboarding-v2-step-title">Profile Basics</h2>
      <p className="onboarding-v2-step-desc">Let's start with your basic information.</p>

      <div className="auth-v2-row">
        <div className="auth-v2-field">
          <label className="auth-v2-label" htmlFor="firstName">First Name *</label>
          <input
            id="firstName"
            name="firstName"
            value={data.firstName}
            onChange={handleChange}
            required
            className="auth-v2-input"
            placeholder="Aarav"
          />
        </div>
        <div className="auth-v2-field">
          <label className="auth-v2-label" htmlFor="lastName">Last Name *</label>
          <input
            id="lastName"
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
          <label className="auth-v2-label" htmlFor="graduationYear">Graduation Year *</label>
          <input
            id="graduationYear"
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
        <div className="auth-v2-field">
          <label className="auth-v2-label" htmlFor="expectedGraduationYear">Expected Graduation Year *</label>
          <input
            id="expectedGraduationYear"
            name="expectedGraduationYear"
            type="number"
            value={data.expectedGraduationYear}
            onChange={handleChange}
            required
            className="auth-v2-input"
            placeholder="e.g., 2026"
          />
        </div>
      )}

      <div className="auth-v2-field">
        <DegreeSelect
          value={data.degreeCode}
          onChange={handleDegreeChange}
          required
          label="Degree Program"
          error={degreeError}
        />
      </div>

      <div className="auth-v2-field">
        <DepartmentSelect
          degreeCode={data.degreeCode}
          value={data.departmentId}
          onChange={handleDepartmentChange}
          required
          disabled={!data.degreeCode}
          error={departmentError}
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
