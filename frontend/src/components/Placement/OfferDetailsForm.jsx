/**
 * OfferDetailsForm -- Modal for creating a placement offer
 * Reuses offer_letters table (Phase 3B)
 * FADOS V4
 */

import React, { useState } from 'react';
import { validatePlacementOffer } from '../../utils/placementValidation';

export default function OfferDetailsForm({ application, onSave, onCancel, loading }) {
  const [formData, setFormData] = useState({
    ctc: '',
    role: application?.job_title || '',
    location: '',
    joining_date: '',
    notes: '',
  });
  const [file, setFile] = useState(null);
  const [errors, setErrors] = useState({});

  const handleChange = (e) => {
    const { name, value } = e.target;
    setFormData((prev) => ({ ...prev, [name]: value }));
    if (errors[name]) {
      setErrors((prev) => ({ ...prev, [name]: '' }));
    }
  };

  const handleFileChange = (e) => {
    const selected = e.target.files[0];
    if (selected) {
      if (selected.size > 5 * 1024 * 1024) {
        setErrors((prev) => ({ ...prev, file: 'File must be under 5MB.' }));
        return;
      }
      setFile(selected);
      setErrors((prev) => ({ ...prev, file: '' }));
    }
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const validation = validatePlacementOffer(formData);
    if (!validation.isValid) {
      setErrors(validation.errors);
      return;
    }
    onSave(formData, file);
  };

  return (
    <div className="bg-white rounded-lg shadow p-6 w-full max-w-lg">
      <h3 className="text-lg font-semibold mb-4">Create Placement Offer</h3>
      <p className="text-sm text-gray-600 mb-4">
        {application?.applicant_name || application?.applicant_email}
        {' · '}
        {application?.job_title || 'Job'}
      </p>

      <form onSubmit={handleSubmit} className="space-y-4">
        <div>
          <label className="block text-sm font-medium text-gray-700">CTC (Annual)</label>
          <input
            type="number"
            name="ctc"
            value={formData.ctc}
            onChange={handleChange}
            placeholder="e.g. 1200000"
            className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
            data-testid="offer-ctc-input"
          />
          {errors.ctc && <p className="text-sm text-red-600 mt-1">{errors.ctc}</p>}
        </div>

        <div>
          <label className="block text-sm font-medium text-gray-700">Role <span className="text-red-500">*</span></label>
          <input
            type="text"
            name="role"
            value={formData.role}
            onChange={handleChange}
            placeholder="e.g. Software Engineer"
            className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
            data-testid="offer-role-input"
          />
          {errors.role && <p className="text-sm text-red-600 mt-1">{errors.role}</p>}
        </div>

        <div>
          <label className="block text-sm font-medium text-gray-700">Location</label>
          <input
            type="text"
            name="location"
            value={formData.location}
            onChange={handleChange}
            placeholder="e.g. Bangalore"
            className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
            data-testid="offer-location-input"
          />
          {errors.location && <p className="text-sm text-red-600 mt-1">{errors.location}</p>}
        </div>

        <div>
          <label className="block text-sm font-medium text-gray-700">Joining Date</label>
          <input
            type="date"
            name="joining_date"
            value={formData.joining_date}
            onChange={handleChange}
            className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
            data-testid="offer-joining-date-input"
          />
          {errors.joining_date && <p className="text-sm text-red-600 mt-1">{errors.joining_date}</p>}
        </div>

        <div>
          <label className="block text-sm font-medium text-gray-700">Notes</label>
          <textarea
            name="notes"
            value={formData.notes}
            onChange={handleChange}
            placeholder="Optional internal notes"
            rows={3}
            className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
            data-testid="offer-notes-input"
          />
          {errors.notes && <p className="text-sm text-red-600 mt-1">{errors.notes}</p>}
        </div>

        <div>
          <label className="block text-sm font-medium text-gray-700">Offer Letter PDF (optional)</label>
          <input
            type="file"
            accept=".pdf,.doc,.docx"
            onChange={handleFileChange}
            className="mt-1 block w-full text-sm text-gray-500"
            data-testid="offer-file-input"
          />
          {errors.file && <p className="text-sm text-red-600 mt-1">{errors.file}</p>}
        </div>

        <div className="flex justify-end space-x-3 pt-2">
          <button
            type="button"
            onClick={onCancel}
            className="px-4 py-2 border border-gray-300 rounded-md text-sm font-medium text-gray-700 bg-white hover:bg-gray-50"
            disabled={loading}
          >
            Cancel
          </button>
          <button
            type="submit"
            disabled={loading}
            className="px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 disabled:opacity-50"
            data-testid="offer-submit"
          >
            {loading ? 'Creating...' : 'Create Offer'}
          </button>
        </div>
      </form>
    </div>
  );
}
