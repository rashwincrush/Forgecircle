import React, { useState } from 'react';
import { Button } from '../ui/button';
import { Input } from '../ui/input';
import { Label } from '../ui/label';

export default function OnboardingStep3_Work({ onNext, onBack, userRole, formData }) {
  const [data, setData] = useState({
    companyName: formData.companyName || '',
    jobTitle: formData.jobTitle || '',
    location: formData.location || '',
    industry: formData.industry || '',
    companySize: formData.companySize || '',
  });

  const handleChange = (e) => {
    setData({ ...data, [e.target.name]: e.target.value });
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    onNext(data);
  };

  return (
    <form onSubmit={handleSubmit} className="space-y-6">
      <div>
        <h2 className="text-2xl font-bold text-gray-900 mb-2">
          {userRole === 'alumni' ? 'Work Information' : 'Company Information'}
        </h2>
        <p className="text-gray-600">
          {userRole === 'alumni' 
            ? 'Tell us about your current work and career.'
            : 'Tell us about your company.'}
        </p>
      </div>

      <div>
        <Label htmlFor="companyName">Company Name *</Label>
        <Input
          id="companyName"
          name="companyName"
          value={data.companyName}
          onChange={handleChange}
          required
          className="mt-1"
          placeholder="e.g., Google, Microsoft, Startup Inc."
        />
      </div>

      {userRole === 'alumni' && (
        <div>
          <Label htmlFor="jobTitle">Job Title *</Label>
          <Input
            id="jobTitle"
            name="jobTitle"
            value={data.jobTitle}
            onChange={handleChange}
            required
            className="mt-1"
            placeholder="e.g., Senior Software Engineer"
          />
        </div>
      )}

      <div>
        <Label htmlFor="location">Location *</Label>
        <Input
          id="location"
          name="location"
          value={data.location}
          onChange={handleChange}
          required
          className="mt-1"
          placeholder="e.g., San Francisco, CA"
        />
      </div>

      {userRole === 'employer' && (
        <>
          <div>
            <Label htmlFor="industry">Industry *</Label>
            <Input
              id="industry"
              name="industry"
              value={data.industry}
              onChange={handleChange}
              required
              className="mt-1"
              placeholder="e.g., Technology, Healthcare, Finance"
            />
          </div>

          <div>
            <Label htmlFor="companySize">Company Size *</Label>
            <select
              id="companySize"
              name="companySize"
              value={data.companySize}
              onChange={handleChange}
              required
              className="mt-1 w-full border border-gray-300 rounded-lg px-3 py-2"
            >
              <option value="">Select company size</option>
              <option value="1-10">1-10 employees</option>
              <option value="11-50">11-50 employees</option>
              <option value="51-200">51-200 employees</option>
              <option value="201-500">201-500 employees</option>
              <option value="501-1000">501-1000 employees</option>
              <option value="1000+">1000+ employees</option>
            </select>
          </div>
        </>
      )}

      <div className="flex gap-3">
        <Button type="button" variant="outline" onClick={onBack}>
          Back
        </Button>
        <Button type="submit" className="flex-1">
          Next
        </Button>
      </div>
    </form>
  );
}
