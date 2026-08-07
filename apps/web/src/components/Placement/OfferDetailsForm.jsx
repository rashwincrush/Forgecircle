/**
 * OfferDetailsForm -- Modal for creating a placement offer
 * Reuses offer_letters table (Phase 3B)
 * ForgeRouter V4
 */

import React, { useState } from 'react';
import { validatePlacementOffer } from '../../utils/placementValidation';
import { escapeHtml } from '../../utils/escapeHtml';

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
  const [generatedLetter, setGeneratedLetter] = useState(false);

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

  const handleGenerateOfferLetter = () => {
    // P0-SEC: Escape all user-controlled values before injecting into HTML template
    // This prevents XSS via student name, role, location, or other form fields
    const studentName = escapeHtml(application?.applicant_name || application?.applicant_email || 'Student');
    const role = escapeHtml(formData.role || 'the position');
    const ctc = formData.ctc ? `₹${escapeHtml(String(Number(formData.ctc).toLocaleString('en-IN')))} per annum` : 'As per company standards';
    const location = escapeHtml(formData.location || 'As per company policy');
    const joiningDate = formData.joining_date
      ? escapeHtml(new Date(formData.joining_date).toLocaleDateString('en-IN', { day: 'numeric', month: 'long', year: 'numeric' }))
      : 'To be confirmed';
    const today = escapeHtml(new Date().toLocaleDateString('en-IN', { day: 'numeric', month: 'long', year: 'numeric' }));

    const letterHtml = `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>Offer Letter - ${studentName}</title>
<style>
  body { font-family: 'Georgia', 'Times New Roman', serif; max-width: 800px; margin: 40px auto; padding: 0 40px; color: #1f2937; line-height: 1.6; }
  .header { text-align: center; border-bottom: 3px solid #1e293b; padding-bottom: 20px; margin-bottom: 30px; }
  .header h1 { font-size: 28px; letter-spacing: 4px; color: #1e293b; margin: 0; }
  .date { text-align: right; margin-bottom: 30px; font-size: 14px; color: #4b5563; }
  .salutation { font-size: 16px; margin-bottom: 20px; }
  .body p { font-size: 15px; margin-bottom: 16px; }
  .details { background: #f9fafb; padding: 20px; border-left: 4px solid #1e293b; margin: 20px 0; }
  .details p { margin: 8px 0; font-size: 14px; }
  .details strong { color: #1e293b; }
  .signature { margin-top: 50px; }
  .signature-line { border-top: 1px solid #1f2937; width: 200px; margin-top: 60px; padding-top: 8px; font-size: 14px; }
  .print-btn { position: fixed; top: 20px; right: 20px; background: #1e293b; color: white; border: none; padding: 10px 20px; border-radius: 6px; cursor: pointer; font-size: 14px; }
  .print-btn:hover { background: #334155; }
  @media print { .print-btn { display: none; } }
</style>
</head>
<body>
  <button class="print-btn" onclick="window.print()">Print</button>
  <div class="header">
    <h1>OFFER LETTER</h1>
  </div>
  <div class="date">Date: ${today}</div>
  <div class="salutation">Dear ${studentName},</div>
  <div class="body">
    <p>We are pleased to offer you the position of <strong>${role}</strong>. Congratulations on your selection! After careful evaluation of your profile and performance through our recruitment process, we are confident that you will be a valuable addition to our team.</p>
    <div class="details">
      <p><strong>Position:</strong> ${role}</p>
      <p><strong>Annual CTC:</strong> ${ctc}</p>
      <p><strong>Location:</strong> ${location}</p>
      <p><strong>Joining Date:</strong> ${joiningDate}</p>
    </div>
    <p>This offer is subject to the terms and conditions of the company. We request you to confirm your acceptance of this offer at the earliest so that we can proceed with the necessary onboarding formalities.</p>
    <p>We look forward to welcoming you to the team and wish you a successful career ahead.</p>
  </div>
  <div class="signature">
    <p>Sincerely,</p>
    <div class="signature-line">Placement Office</div>
  </div>
</body>
</html>`;

    const blob = new Blob([letterHtml], { type: 'text/html' });
    const url = URL.createObjectURL(blob);

    // Open print preview via Blob URL (avoids deprecated document.write)
    window.open(url, '_blank');

    // Trigger download via a separate Blob URL so the preview URL stays alive
    const downloadUrl = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = downloadUrl;
    a.download = `offer-letter-${studentName.replace(/\s+/g, '-').toLowerCase()}.html`;
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    URL.revokeObjectURL(downloadUrl);

    setGeneratedLetter(true);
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
          <div className="mt-2 flex items-center space-x-3">
            <button
              type="button"
              onClick={handleGenerateOfferLetter}
              className="px-3 py-1.5 border border-indigo-300 rounded-md text-sm font-medium text-indigo-700 bg-indigo-50 hover:bg-indigo-100"
              data-testid="generate-offer-letter-btn"
            >
              Generate Offer Letter
            </button>
            {generatedLetter && (
              <span className="text-sm text-green-600" data-testid="offer-letter-generated-msg">
                Offer letter generated. You can still upload a PDF version if needed.
              </span>
            )}
          </div>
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
