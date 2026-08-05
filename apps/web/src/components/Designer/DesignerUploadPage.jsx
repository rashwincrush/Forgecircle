/**
 * DesignerUploadPage.jsx — External designer landing page submission portal.
 *
 * Public route: /designer-upload/:token
 *
 * Workflow:
 * 1. Designer receives an upload token from the platform admin
 * 2. Designer visits this page with the token in the URL
 * 3. Designer submits a JSON config (or ZIP upload — future)
 * 4. submit_landing_page_upload() RPC creates a draft row
 * 5. Admin reviews and publishes via TenantManagementPanel
 *
 * No auth required — the token IS the authentication.
 */

import React, { useState, useEffect, useCallback } from 'react';
import { useParams, Link } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import { PRODUCT_NAME } from '../../constants/branding';
import logger from '../../utils/logger';

const DesignerUploadPage = () => {
  const { token } = useParams();
  const [loading, setLoading] = useState(true);
  const [validating, setValidating] = useState(true);
  const [tokenError, setTokenError] = useState(null);
  const [submitting, setSubmitting] = useState(false);
  const [submitResult, setSubmitResult] = useState(null);
  const [formData, setFormData] = useState({
    template_variant: '',
    base_story: '',
    industry: '',
    hero_message: '',
    hero_sub: '',
    primary_color: '#0f172a',
    config_json: '',
  });

  // Validate the token on mount
  const validateToken = useCallback(async () => {
    setValidating(true);
    setTokenError(null);
    try {
      // Query the upload link directly — RLS blocks anon, but the token
      // validation happens inside submit_landing_page_upload() via SECURITY DEFINER.
      // For the designer UX, we do a lightweight check: try to call the RPC
      // with empty config to see if the token is valid (it will return an error
      // but the message tells us if the token is valid vs expired).
      // Actually, we can't do a "dry run" — so we just show the form and let
      // the designer submit. The RPC will validate the token on submit.

      // However, we CAN check if the token format looks right (basic UX check)
      if (!token || token.length < 20) {
        setTokenError('Invalid token format. Please check the link you received.');
        setLoading(false);
        return;
      }

      // Token looks valid format-wise — show the form
      setLoading(false);
    } catch (err) {
      logger.error('[DesignerUploadPage] Token validation failed:', err);
      setTokenError('Failed to validate token. Please try again.');
      setLoading(false);
    } finally {
      setValidating(false);
    }
  }, [token]);

  useEffect(() => {
    validateToken();
  }, [validateToken]);

  const handleInputChange = (e) => {
    const { name, value } = e.target;
    setFormData((prev) => ({ ...prev, [name]: value }));
  };

  const buildConfig = () => {
    const config = {};
    if (formData.hero_message) config.hero_message = formData.hero_message;
    if (formData.hero_sub) config.hero_sub = formData.hero_sub;
    if (formData.primary_color) config.primary_color = formData.primary_color;

    // If designer provided a full JSON config, merge it
    if (formData.config_json) {
      try {
        const parsed = JSON.parse(formData.config_json);
        Object.assign(config, parsed);
      } catch {
        // Invalid JSON — ignore, the individual fields above are the fallback
      }
    }

    return config;
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    setSubmitting(true);
    setSubmitResult(null);
    try {
      const config = buildConfig();
      const { data, error } = await supabase.rpc('submit_landing_page_upload', {
        p_token: token,
        p_config: config,
        p_template_variant: formData.template_variant || null,
      });

      if (error) throw error;

      if (data && data.length > 0) {
        const result = data[0];
        if (result.success) {
          setSubmitResult({
            success: true,
            message: result.message || 'Upload successful — awaiting admin review.',
          });
        } else {
          setSubmitResult({
            success: false,
            message: result.message || 'Upload failed.',
          });
        }
      }
    } catch (err) {
      logger.error('[DesignerUploadPage] Submit failed:', err);
      setSubmitResult({
        success: false,
        message: err.message || 'Failed to submit design. The token may be invalid or expired.',
      });
    } finally {
      setSubmitting(false);
    }
  };

  // ─── Loading state ───
  if (loading || validating) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-slate-50">
        <div className="text-center">
          <div className="spinner spinner-lg mx-auto mb-4" aria-hidden="true" />
          <p className="text-sm text-slate-600">Validating upload token...</p>
        </div>
      </div>
    );
  }

  // ─── Token error state ───
  if (tokenError) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-slate-50">
        <div className="text-center max-w-md px-6">
          <div className="text-5xl mb-4">🔗</div>
          <h1 className="text-2xl font-bold text-slate-900 mb-2">Upload Link Invalid</h1>
          <p className="text-slate-600 mb-6">{tokenError}</p>
          <p className="text-sm text-slate-400 mb-6">
            If you believe this is an error, please contact the institution administrator who shared this link with you.
          </p>
          <Link to="/" className="inline-flex items-center gap-2 text-teal-600 font-semibold">
            Back to {PRODUCT_NAME}
          </Link>
        </div>
      </div>
    );
  }

  // ─── Success state ───
  if (submitResult?.success) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-slate-50">
        <div className="text-center max-w-md px-6">
          <div className="text-5xl mb-4">✅</div>
          <h1 className="text-2xl font-bold text-slate-900 mb-2">Design Submitted</h1>
          <p className="text-slate-600 mb-6">{submitResult.message}</p>
          <p className="text-sm text-slate-400">
            The institution administrator has been notified. They will review your design and publish it to the live landing page.
          </p>
        </div>
      </div>
    );
  }

  // ─── Upload form ───
  return (
    <div className="min-h-screen bg-slate-50 py-12 px-4">
      <div className="max-w-2xl mx-auto">
        {/* Header */}
        <div className="text-center mb-8">
          <h1 className="text-3xl font-bold text-slate-900 mb-2">Design Submission Portal</h1>
          <p className="text-slate-600">
            Submit your custom landing page design for review. The institution administrator will review and publish your submission.
          </p>
        </div>

        {/* Error message */}
        {submitResult && !submitResult.success && (
          <div className="mb-6 rounded-lg border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-800">
            {submitResult.message}
          </div>
        )}

        {/* Form */}
        <form onSubmit={handleSubmit} className="bg-white rounded-xl shadow-sm border border-slate-200 p-6 space-y-5">
          {/* Template variant */}
          <div>
            <label className="block text-sm font-semibold text-slate-700 mb-1">
              Template Variant
              <span className="font-normal text-slate-400"> (optional)</span>
            </label>
            <input
              type="text"
              name="template_variant"
              value={formData.template_variant}
              onChange={handleInputChange}
              placeholder="e.g., alumni_connect_engineering"
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm focus:border-teal-500 focus:ring-1 focus:ring-teal-500"
            />
            <p className="text-xs text-slate-400 mt-1">
              Format: {`{base_story}_{industry}`}. Leave blank for custom design.
            </p>
          </div>

          {/* Base story + Industry (side by side) */}
          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-semibold text-slate-700 mb-1">
                Base Story
                <span className="font-normal text-slate-400"> (optional)</span>
              </label>
              <select
                name="base_story"
                value={formData.base_story}
                onChange={handleInputChange}
                className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm focus:border-teal-500 focus:ring-1 focus:ring-teal-500"
              >
                <option value="">— Select —</option>
                <option value="alumni_connect">Alumni Connect</option>
                <option value="placements">Placements</option>
                <option value="complete_campus">Complete Campus</option>
                <option value="custom">Custom</option>
              </select>
            </div>
            <div>
              <label className="block text-sm font-semibold text-slate-700 mb-1">
                Industry
                <span className="font-normal text-slate-400"> (optional)</span>
              </label>
              <select
                name="industry"
                value={formData.industry}
                onChange={handleInputChange}
                className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm focus:border-teal-500 focus:ring-1 focus:ring-teal-500"
              >
                <option value="">— Select —</option>
                <option value="university">University</option>
                <option value="engineering">Engineering</option>
                <option value="medical">Medical</option>
                <option value="management">Management</option>
                <option value="law">Law</option>
                <option value="design">Design</option>
                <option value="maritime">Maritime</option>
              </select>
            </div>
          </div>

          {/* Hero message */}
          <div>
            <label className="block text-sm font-semibold text-slate-700 mb-1">
              Hero Headline
              <span className="font-normal text-slate-400"> (optional)</span>
            </label>
            <input
              type="text"
              name="hero_message"
              value={formData.hero_message}
              onChange={handleInputChange}
              placeholder="e.g., Reconnect. Mentor. Give Back."
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm focus:border-teal-500 focus:ring-1 focus:ring-teal-500"
            />
          </div>

          {/* Hero sub */}
          <div>
            <label className="block text-sm font-semibold text-slate-700 mb-1">
              Hero Subheadline
              <span className="font-normal text-slate-400"> (optional)</span>
            </label>
            <input
              type="text"
              name="hero_sub"
              value={formData.hero_sub}
              onChange={handleInputChange}
              placeholder="e.g., Join your alumni community today."
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm focus:border-teal-500 focus:ring-1 focus:ring-teal-500"
            />
          </div>

          {/* Primary color */}
          <div>
            <label className="block text-sm font-semibold text-slate-700 mb-1">
              Primary Color
              <span className="font-normal text-slate-400"> (optional)</span>
            </label>
            <div className="flex items-center gap-3">
              <input
                type="color"
                name="primary_color"
                value={formData.primary_color}
                onChange={handleInputChange}
                className="h-10 w-16 rounded border border-slate-300 cursor-pointer"
              />
              <input
                type="text"
                value={formData.primary_color}
                onChange={(e) => setFormData((prev) => ({ ...prev, primary_color: e.target.value }))}
                className="flex-1 rounded-lg border border-slate-300 px-3 py-2 text-sm font-mono focus:border-teal-500 focus:ring-1 focus:ring-teal-500"
              />
            </div>
          </div>

          {/* Advanced: Full JSON config */}
          <details className="border-t border-slate-200 pt-4">
            <summary className="text-sm font-semibold text-slate-700 cursor-pointer">
              Advanced: Full JSON Config
            </summary>
            <textarea
              name="config_json"
              value={formData.config_json}
              onChange={handleInputChange}
              placeholder='{"section_config": {"directory_enabled": true, "mentorship_enabled": true, ...}}'
              rows={6}
              className="w-full mt-2 rounded-lg border border-slate-300 px-3 py-2 text-sm font-mono focus:border-teal-500 focus:ring-1 focus:ring-teal-500"
            />
            <p className="text-xs text-slate-400 mt-1">
              Provide a full JSON config object. Individual fields above will be merged into this.
            </p>
          </details>

          {/* Submit */}
          <div className="border-t border-slate-200 pt-4">
            <button
              type="submit"
              disabled={submitting}
              className="w-full rounded-lg bg-teal-600 px-4 py-3 text-sm font-semibold text-white hover:bg-teal-700 disabled:opacity-50 disabled:cursor-not-allowed"
            >
              {submitting ? 'Submitting...' : 'Submit Design for Review'}
            </button>
            <p className="text-xs text-slate-400 text-center mt-2">
              Your submission will be reviewed by the institution administrator before going live.
            </p>
          </div>
        </form>

        {/* Footer */}
        <div className="text-center mt-6">
          <Link to="/" className="text-sm text-slate-400 hover:text-slate-600">
            Back to {PRODUCT_NAME}
          </Link>
        </div>
      </div>
    </div>
  );
};

export default DesignerUploadPage;
