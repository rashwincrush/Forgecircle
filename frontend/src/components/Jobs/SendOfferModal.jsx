import React, { useState } from 'react';
import { toast } from 'react-hot-toast';
import { supabase } from '../../utils/supabase';
import { X, Send, FileText, DollarSign, Calendar, Loader2 } from 'lucide-react';
import { cn } from '../../lib/utils';

export default function SendOfferModal({ isOpen, onClose, application, job, onSent }) {
  const [salary, setSalary] = useState('');
  const [currency, setCurrency] = useState('USD');
  const [startDate, setStartDate] = useState('');
  const [message, setMessage] = useState('');
  const [sending, setSending] = useState(false);

  if (!isOpen || !application) return null;

  const handleSend = async (e) => {
    e.preventDefault();
    if (!salary.trim() || !startDate) {
      toast.error('Salary and start date are required');
      return;
    }
    setSending(true);
    try {
      const { error } = await supabase.from('job_applications').update({
        status: 'offer_sent',
        offer_details: {
          salary: `${currency} ${salary}`,
          start_date: startDate,
          message: message.trim(),
          sent_at: new Date().toISOString(),
        },
        updated_at: new Date().toISOString(),
      }).eq('id', application.id);

      if (error) throw error;
      toast.success('Offer sent successfully');
      onSent?.();
      onClose();
    } catch (err) {
      toast.error(err.message || 'Failed to send offer');
    } finally {
      setSending(false);
    }
  };

  return (
    <div className="fixed inset-0 z-[9999] flex items-center justify-center p-4">
      <div className="absolute inset-0 bg-black/50" onClick={onClose} />
      <div className="relative bg-white rounded-xl shadow-2xl w-full max-w-lg max-h-[90vh] overflow-y-auto">
        <div className="sticky top-0 bg-white border-b border-gray-200 px-6 py-4 flex items-center justify-between">
          <h2 className="text-lg font-semibold flex items-center gap-2">
            <Send className="w-5 h-5 text-ocean-600" />
            Send Job Offer
          </h2>
          <button onClick={onClose} className="p-2 hover:bg-gray-100 rounded-lg"><X className="w-5 h-5" /></button>
        </div>

        <form onSubmit={handleSend} className="p-6 space-y-4">
          <div className="bg-ocean-50 rounded-lg p-3 text-sm">
            <p className="font-medium text-gray-900">{job?.title}</p>
            <p className="text-gray-600">Applicant: {application?.applicant?.full_name || 'Unknown'}</p>
          </div>

          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Salary *</label>
              <div className="flex">
                <select
                  value={currency}
                  onChange={(e) => setCurrency(e.target.value)}
                  className="px-2 py-2 border border-r-0 border-gray-200 rounded-l-lg text-sm bg-gray-50"
                >
                  <option value="USD">$</option>
                  <option value="EUR">€</option>
                  <option value="GBP">£</option>
                  <option value="INR">₹</option>
                </select>
                <input
                  type="number"
                  value={salary}
                  onChange={(e) => setSalary(e.target.value)}
                  placeholder="50000"
                  className="flex-1 px-3 py-2 border border-gray-200 rounded-r-lg text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500"
                  required
                />
              </div>
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Start Date *</label>
              <input
                type="date"
                value={startDate}
                onChange={(e) => setStartDate(e.target.value)}
                className="w-full px-3 py-2 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500"
                required
              />
            </div>
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Offer Message</label>
            <textarea
              value={message}
              onChange={(e) => setMessage(e.target.value)}
              placeholder="Congratulations! We are pleased to offer you the position..."
              rows={4}
              className="w-full px-3 py-2 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500"
            />
          </div>

          <div className="flex justify-end gap-2 pt-2">
            <button type="button" onClick={onClose} className="px-4 py-2 border border-gray-300 rounded-lg text-sm hover:bg-gray-50">
              Cancel
            </button>
            <button
              type="submit"
              disabled={sending}
              className="px-4 py-2 bg-ocean-600 text-white rounded-lg text-sm hover:bg-ocean-700 disabled:opacity-50 inline-flex items-center gap-2"
            >
              {sending ? <Loader2 className="w-4 h-4 animate-spin" /> : <Send className="w-4 h-4" />}
              {sending ? 'Sending...' : 'Send Offer'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
