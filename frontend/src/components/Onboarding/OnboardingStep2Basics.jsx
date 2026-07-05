import React, { useState } from 'react';
import { Button } from '../ui/button';
import { Input } from '../ui/input';
import { Label } from '../ui/label';

export default function OnboardingStep2_Basics({ onNext, onBack, userRole, formData }) {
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
    <form onSubmit={handleSubmit} className="space-y-6">
      <div>
        <h2 className="text-2xl font-bold text-gray-900 mb-2">
          Profile Basics
        </h2>
        <p className="text-gray-600">
          Let's start with your basic information.
        </p>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
        <div>
          <Label htmlFor="firstName">First Name *</Label>
          <Input
            id="firstName"
            name="firstName"
            value={data.firstName}
            onChange={handleChange}
            required
            className="mt-1"
          />
        </div>

        <div>
          <Label htmlFor="lastName">Last Name *</Label>
          <Input
            id="lastName"
            name="lastName"
            value={data.lastName}
            onChange={handleChange}
            required
            className="mt-1"
          />
        </div>
      </div>

      {userRole === 'alumni' && (
        <div>
          <Label htmlFor="graduationYear">Graduation Year *</Label>
          <Input
            id="graduationYear"
            name="graduationYear"
            type="number"
            value={data.graduationYear}
            onChange={handleChange}
            required
            className="mt-1"
            placeholder="e.g., 2020"
          />
        </div>
      )}

      {userRole === 'student' && (
        <>
          <div>
            <Label htmlFor="expectedGraduationYear">Expected Graduation Year *</Label>
            <Input
              id="expectedGraduationYear"
              name="expectedGraduationYear"
              type="number"
              value={data.expectedGraduationYear}
              onChange={handleChange}
              required
              className="mt-1"
              placeholder="e.g., 2025"
            />
          </div>

          <div>
            <Label htmlFor="degreeProgram">Degree Program *</Label>
            <Input
              id="degreeProgram"
              name="degreeProgram"
              value={data.degreeProgram}
              onChange={handleChange}
              required
              className="mt-1"
              placeholder="e.g., B.Tech Computer Science"
            />
          </div>
        </>
      )}

      <div>
        <Label htmlFor="department">Department *</Label>
        <Input
          id="department"
          name="department"
          value={data.department}
          onChange={handleChange}
          required
          className="mt-1"
          placeholder="e.g., Computer Science & Engineering"
        />
      </div>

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
