import React, { useState, useMemo } from 'react';
import PropTypes from 'prop-types';
import { XMarkIcon, DocumentTextIcon, CodeBracketIcon } from '@heroicons/react/24/outline';
import { sanitizeRichContent } from '../../../utils/dompurifyConfig';

const SAMPLE_DATA = {
  first_name: 'John',
  last_name: 'Doe',
  email: 'john.doe@example.com',
  verification_link: 'https://forgecircle.com/auth/verify?token=abc123',
  reset_link: 'https://forgecircle.com/auth/reset?token=xyz789',
  dashboard_url: 'https://forgecircle.com/dashboard',
  login_url: 'https://forgecircle.com/login',
  app_name: 'ForgeCircle Platform',
  invite_link: 'https://forgecircle.com/auth/invite?token=invite123',
  invited_by: 'Admin User',
  expiry_hours: '24',
  contact_url: 'https://forgecircle.com/contact',
  security_url: 'https://forgecircle.com/profile/security',
};

export default function EmailTemplatePreview({ subject, htmlContent, textContent, onClose }) {
  const [viewMode, setViewMode] = useState('html'); // 'html' or 'text'
  const [customData, setCustomData] = useState(JSON.stringify(SAMPLE_DATA, null, 2));
  const [useCustomData, setUseCustomData] = useState(false);

  const processedSubject = useMemo(() => {
    return replaceVariables(subject, useCustomData ? JSON.parse(customData) : SAMPLE_DATA);
  }, [subject, useCustomData, customData]);

  const processedHtml = useMemo(() => {
    return replaceVariables(htmlContent, useCustomData ? JSON.parse(customData) : SAMPLE_DATA);
  }, [htmlContent, useCustomData, customData]);

  const processedText = useMemo(() => {
    return replaceVariables(textContent, useCustomData ? JSON.parse(customData) : SAMPLE_DATA);
  }, [textContent, useCustomData, customData]);

  const handleDataChange = (e) => {
    setCustomData(e.target.value);
  };

  return (
    <div className="bg-white rounded-2xl shadow-lg overflow-hidden">
      <div className="flex items-center justify-between p-4 border-b border-gray-200">
        <h3 className="text-lg font-semibold text-gray-900">Email Preview</h3>
        <button
          onClick={onClose}
          className="p-2 text-gray-400 hover:text-gray-600 hover:bg-gray-100 rounded-lg transition-colors"
        >
          <XMarkIcon className="w-5 h-5" />
        </button>
      </div>

      <div className="p-4 border-b border-gray-200 bg-gray-50">
        <div className="flex items-center gap-4 mb-4">
          <div className="flex gap-2">
            <button
              onClick={() => setViewMode('html')}
              className={`px-3 py-1.5 rounded-lg text-sm font-medium transition-colors ${
                viewMode === 'html'
                  ? 'bg-ocean-600 text-white'
                  : 'bg-white text-gray-700 hover:bg-gray-100'
              }`}
            >
              <CodeBracketIcon className="w-4 h-4 inline mr-1" />
              HTML
            </button>
            <button
              onClick={() => setViewMode('text')}
              className={`px-3 py-1.5 rounded-lg text-sm font-medium transition-colors ${
                viewMode === 'text'
                  ? 'bg-ocean-600 text-white'
                  : 'bg-white text-gray-700 hover:bg-gray-100'
              }`}
            >
              <DocumentTextIcon className="w-4 h-4 inline mr-1" />
              Plain Text
            </button>
          </div>
        </div>

        <div className="space-y-3">
          <div className="flex items-center gap-2">
            <input
              type="checkbox"
              id="useCustomData"
              checked={useCustomData}
              onChange={(e) => setUseCustomData(e.target.checked)}
              className="w-4 h-4 text-ocean-600 border-gray-300 rounded focus:ring-ocean-500"
            />
            <label htmlFor="useCustomData" className="text-sm text-gray-700">
              Use custom test data
            </label>
          </div>
          {useCustomData && (
            <textarea
              value={customData}
              onChange={handleDataChange}
              rows={6}
              className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500 font-mono text-xs"
              placeholder='{"first_name": "John", "email": "john@example.com"}'
            />
          )}
        </div>
      </div>

      <div className="p-4">
        <div className="mb-4">
          <label className="block text-sm font-medium text-gray-700 mb-1">Subject</label>
          <div className="px-3 py-2 bg-gray-50 rounded-lg text-gray-900">
            {processedSubject || '<No subject>'}
          </div>
        </div>

        <div>
          <label className="block text-sm font-medium text-gray-700 mb-1">
            {viewMode === 'html' ? 'HTML Content' : 'Plain Text Content'}
          </label>
          <div className="border border-gray-200 rounded-lg overflow-hidden">
            {viewMode === 'html' ? (
              <div className="bg-white">
                <iframe
                  srcDoc={sanitizeRichContent(processedHtml)}
                  title="Email Preview"
                  className="w-full h-96 border-0"
                  sandbox="allow-same-origin"
                  referrerPolicy="no-referrer"
                />
              </div>
            ) : (
              <pre className="p-4 bg-gray-50 text-sm text-gray-800 whitespace-pre-wrap font-mono overflow-auto max-h-96">
                {processedText || '<No plain text content>'}
              </pre>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}

EmailTemplatePreview.propTypes = {
  subject: PropTypes.string,
  htmlContent: PropTypes.string,
  textContent: PropTypes.string,
  onClose: PropTypes.func,
};

function replaceVariables(template, data) {
  if (!template) return '';

  let result = template;
  Object.keys(data).forEach((key) => {
    // Use a literal string split/join instead of a dynamic RegExp to avoid
    // regex injection / ReDoS risk from template variable keys.
    const placeholder = `{{${key}}}`;
    result = result.split(placeholder).join(String(data[key] ?? ''));
  });

  return result;
}
