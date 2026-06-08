import React, { useState } from 'react';
import { toast } from 'react-hot-toast';
import { supabase } from '../../utils/supabase';
import { CheckCircle, XCircle, Clock, FileText, AlertTriangle, Loader2 } from 'lucide-react';
import { cn } from '../../lib/utils';

export default function OfferResponse({ application, onResponded }) {
  const [response, setResponse] = useState(null); // 'accepted' | 'declined' | 'negotiating'
  const [message, setMessage] = useState('');
  const [saving, setSaving] = useState(false);

  if (!application || application.status !== 'offer_sent') return null;

  const offer = application.offer_details || {};

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!response) {
      toast.error('Please select a response');
      return;
    }
    setSaving(true);
    try {
      const updates = {
        status: response === 'accepted' ? 'offer_accepted' : response === 'declined' ? 'offer_declined' : 'offer_negotiating',
        response_message: message.trim() || null,
        responded_at: new Date().toISOString(),
      };
      const { error } = await supabase.from('job_applications').update(updates).eq('id', application.id);
      if (error) throw error;
      toast.success(response === 'accepted' ? 'Offer accepted!' : response === 'declined' ? 'Offer declined' : 'Counter offer sent');
      onResponded?.();
    } catch (err) {
      toast.error(err.message || 'Failed to submit response');
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="bg-white rounded-xl border border-gray-200 p-6">
      <div className="flex items-center gap-3 mb-4">
        <div className="w-10 h-10 bg-amber-100 rounded-full flex items-center justify-center">
          <FileText className="w-5 h-5 text-amber-600" />
        </div>
        <div>
          <h3 className="font-semibold text-gray-900">You have a job offer</h3>
          <p className="text-sm text-gray-600">Review the details and respond</p>
        </div>
      </div>

      {offer.salary && (
        <div className="bg-gray-50 rounded-lg p-3 mb-4 text-sm">
          <p><span className="font-medium">Salary:</span> {offer.salary}</p>
          {offer.start_date && <p><span className="font-medium">Start Date:</span> {offer.start_date}</p>}
          {offer.message && <p className="mt-2 text-gray-600 italic">"{offer.message}"</p>}
        </div>
      )}

      <form onSubmit={handleSubmit} className="space-y-4">
        <div>
          <label className="block text-sm font-medium text-gray-700 mb-2">Your Response</label>
          <div className="grid grid-cols-3 gap-2">
            {[
              { value: 'accepted', label: 'Accept', icon: CheckCircle, color: 'green' },
              { value: 'negotiating', label: 'Negotiate', icon: Clock, color: 'amber' },
              { value: 'declined', label: 'Decline', icon: XCircle, color: 'red' },
            ].map((opt) => (
              <button
                key={opt.value}
                type="button"
                onClick={() => setResponse(opt.value)}
                className={cn(
                  'flex flex-col items-center gap-1 p-3 rounded-lg border text-sm transition-colors',
                  response === opt.value
                    ? `border-${opt.color}-500 bg-${opt.color}-50 text-${opt.color}-700`
                    : 'border-gray-200 hover:bg-gray-50 text-gray-600'
                )}
              >
                <opt.icon className={cn('w-5 h-5', response === opt.value ? `text-${opt.color}-600` : 'text-gray-400')} />
                {opt.label}
              </button>
            ))}
          </div>
        </div>

        <div>
          <label className="block text-sm font-medium text-gray-700 mb-1">Message (optional)</label>
          <textarea
            value={message}
            onChange={(e) => setMessage(e.target.value)}
            placeholder={response === 'negotiating' ? 'I would like to discuss the salary...' : 'Any additional comments...'}
            rows={3}
            className="w-full px-3 py-2 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500"
          />
        </div>

        <button
          type="submit"
          disabled={saving || !response}
          className="w-full inline-flex items-center justify-center gap-2 px-4 py-2 bg-ocean-600 text-white rounded-lg text-sm hover:bg-ocean-700 disabled:opacity-50"
        >
          {saving ? <Loader2 className="w-4 h-4 animate-spin" /> : <CheckCircle className="w-4 h-4" />}
          Submit Response
        </button>
      </form>
    </div>
  );
}
