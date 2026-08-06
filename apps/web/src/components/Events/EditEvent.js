import React, { useState, useEffect, useRef } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { useQueryClient } from '@tanstack/react-query';
import logger from '../../utils/logger';
import {
  PhotoIcon,
  ArrowLeftIcon,
  InformationCircleIcon
} from '@heroicons/react/24/outline';
import { toast } from 'react-hot-toast';
import { AlertCircle } from 'lucide-react';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import { useTenantPlan, useTenantSupportsStudentAudience } from '../../contexts/TenantContext';
import { mergeAndConvertToUTC, formatInIST, convertToUTCFromIST } from '../../utils/timezone';
import AccessDenied from '../Auth/AccessDenied';
import { upsertEventPaymentSettings, getEventPaymentSettings } from '../../api/payments';
import { ensureAlumniGivingItemForEventPayment } from '../../api/alumniGiving';
import { useAlumniGivingItemsForEntity } from '../../hooks/useAlumniGiving';
import { saveEventImage } from '../../shared/utils/saveEventImage';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import { captureException } from '../../utils/sentry';
import { validateImageFile } from '../../utils/fileValidation';

const EditEvent = () => {
  const { id } = useParams();
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const { user, hasPermission, profile } = useAuth();
  const tenantPlan = useTenantPlan();
  const { data: supportsStudentAudience } = useTenantSupportsStudentAudience();
  const showStudentAudience = supportsStudentAudience !== false;
  const eventPaymentsEnabled = useFeatureFlag('event_payments_enabled');
  const { data: linkedGivingItems } = useAlumniGivingItemsForEntity('event', id);
  const hasLinkedGivingItem = linkedGivingItems && linkedGivingItems.length > 0;
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [loading, setLoading] = useState(true);
  const [formData, setFormData] = useState({
    title: '',
    description: '',
    longDescription: '',
    category: 'networking',
    type: 'in-person',
    date: '',
    startTime: '',
    endTime: '',
    registrationDeadline: '',
    venue: '',
    address: '',
    virtualLink: '',
    maxAttendees: '',
    price: '',
    priceType: 'free',
    paymentMode: 'none',
    manualInstructions: '',
    referenceLabel: 'Transaction Reference / UTR',
    requiresProof: true,
    refundPolicy: '',
    tags: '',
    organizerName: '',
    organizerEmail: '',
    organizerPhone: '',
    allowStudents: false,
    allowVolunteering: false,
    allowWaitingList: true,
    sponsorInfo: '',
    image: null,
    agenda: [{ time: '', activity: '' }]
  });

  const [errors, setErrors] = useState({});
  const [previewImage, setPreviewImage] = useState(null);
  const canEditEvents = hasPermission('events:create');
  const isMountedRef = useRef(true);

  useEffect(() => {
    isMountedRef.current = true;
    return () => {
      isMountedRef.current = false;
    };
  }, []);

  // eslint-disable-next-line no-unused-vars
  const categories = [
    { value: 'networking', label: 'Networking' },
    { value: 'workshop', label: 'Workshop' },
    { value: 'seminar', label: 'Seminar' },
    { value: 'reunion', label: 'Reunion' },
    { value: 'sports', label: 'Sports' },
    { value: 'cultural', label: 'Cultural' },
    { value: 'career', label: 'Career Development' },
    { value: 'technical', label: 'Technical' },
    { value: 'social', label: 'Social' },
    { value: 'jobs', label: 'Jobs' }
  ];

  // Fetch event data when component mounts
  useEffect(() => {
    if (!canEditEvents) {
      if (isMountedRef.current) {
        setLoading(false);
      }
      return;
    }

    fetchEvent();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [id, canEditEvents]); // fetchEvent defined in component body, stable

  const fetchEvent = async () => {
    try {
      if (!isMountedRef.current) return;
      setLoading(true);

      // P2-SEC: Select only needed columns for event edit form
      const { data, error } = await supabase
        .from('events')
        .select('id, title, description, event_date, end_date, location, event_type, status, created_by, created_at, max_attendees, registration_deadline, banner_image_url')
        .eq('id', id)
        .single();

      if (error) throw error;
      if (!data) throw new Error('Event not found');

      // Derive sensible defaults for organizer fields when the event row doesn't have them yet
      const fallbackOrganizerName =
        data.organizer_name ||
        profile?.full_name ||
        `${profile?.first_name || ''} ${profile?.last_name || ''}`.trim() ||
        profile?.name ||
        user?.user_metadata?.full_name ||
        user?.user_metadata?.name ||
        '';

      const fallbackOrganizerEmail =
        data.organizer_email ||
        profile?.email ||
        user?.email ||
        '';

      const fallbackOrganizerPhone =
        data.organizer_phone ||
        profile?.phone ||
        profile?.phone_number ||
        '';

      // Format the data to match our form structure
      // Load payment settings if they exist
      let paymentSettings = null;
      try {
        paymentSettings = await getEventPaymentSettings(id);
      } catch (psErr) {
        logger.warn('Could not load payment settings:', psErr);
      }

      const eventData = {
        title: data.title || '',
        description: data.description || '',
        longDescription: data.long_description || '',
        category: data.category || 'networking',
        type: data.event_type || 'in-person',
        // Convert UTC database times to IST for form display
        date: data.start_date ? formatInIST(data.start_date, 'yyyy-MM-dd') : '',
        startTime: data.start_date ? formatInIST(data.start_date, 'HH:mm') : '',
        endTime: data.end_date ? formatInIST(data.end_date, 'HH:mm') : '',
        registrationDeadline: data.registration_deadline ? formatInIST(data.registration_deadline, 'yyyy-MM-dd') : '',
        venue: data.venue || '',
        address: data.address || '',
        virtualLink: data.virtual_link || '',
        maxAttendees: data.max_attendees || '',
        price: data.price || '',
        priceType: data.price > 0 ? 'paid' : 'free',
        paymentMode: paymentSettings?.payment_mode || 'none',
        manualInstructions: paymentSettings?.manual_instructions || '',
        referenceLabel: paymentSettings?.reference_label || 'Transaction Reference / UTR',
        requiresProof: paymentSettings?.requires_proof ?? true,
        refundPolicy: paymentSettings?.refund_policy || '',
        tags: Array.isArray(data.tags) ? data.tags.join(', ') : (data.tags || ''),
        // Organizer fields: prefer event row values, else fall back to current user's profile once
        organizerName: fallbackOrganizerName,
        organizerEmail: fallbackOrganizerEmail,
        organizerPhone: fallbackOrganizerPhone,
        allowStudents: data.allow_students ?? false,
        allowVolunteering: data.allow_volunteering ?? false,
        allowWaitingList: data.allow_waitlist ?? true,
        sponsorInfo: data.sponsor_info || '',
        agenda: data.agenda && data.agenda.length > 0 ? data.agenda : [{ time: '', activity: '' }]
      };

      logger.log('Formatted event data:', eventData); // Debug log

      if (isMountedRef.current) {
        setFormData(eventData);
      }

      // If there's an image, set the preview
      if (data.featured_image_url && isMountedRef.current) {
        setPreviewImage(data.featured_image_url);
        logger.log('Setting preview image:', data.featured_image_url); // Debug log
      }
    } catch (err) {
      logger.error('Error fetching event:', err);
      toast.error('Failed to load event details');
    } finally {
      if (isMountedRef.current) {
        setLoading(false);
      }
    }
  };

  const handleInputChange = (e) => {
    const { name, value, type, checked } = e.target;
    setFormData(prev => ({
      ...prev,
      [name]: type === 'checkbox' ? checked : value
    }));

    // Clear error when user starts typing
    if (errors[name]) {
      setErrors(prev => ({ ...prev, [name]: '' }));
    }
  };

  const handleImageChange = async (e) => {
    const file = e.target.files[0];
    if (file) {
      // P2-18: Validate magic bytes to prevent disguised image uploads
      const magicCheck = await validateImageFile(file);
      if (!magicCheck.valid) {
        toast.error(`File validation failed: ${magicCheck.error || 'file content does not match type'}`);
        e.target.value = '';
        return;
      }
      setFormData(prev => ({ ...prev, image: file }));
      const reader = new FileReader();
      reader.onload = (e) => setPreviewImage(e.target.result);
      reader.readAsDataURL(file);
    }
  };

  // eslint-disable-next-line no-unused-vars
  const handleAgendaChange = (index, field, value) => {
    const newAgenda = [...formData.agenda];
    newAgenda[index][field] = value;
    setFormData(prev => ({ ...prev, agenda: newAgenda }));
  };

  // eslint-disable-next-line no-unused-vars
  const addAgendaItem = () => {
    setFormData(prev => ({
      ...prev,
      agenda: [...prev.agenda, { time: '', activity: '' }]
    }));
  };

  // eslint-disable-next-line no-unused-vars
  const removeAgendaItem = (index) => {
    if (formData.agenda.length > 1) {
      const newAgenda = formData.agenda.filter((_, i) => i !== index);
      setFormData(prev => ({ ...prev, agenda: newAgenda }));
    }
  };

  const validateForm = () => {
    const newErrors = {};

    if (formData.type === 'in-person') {
      if (!formData.venue.trim()) newErrors.venue = 'Venue name is required';
      if (!formData.address.trim()) newErrors.address = 'Address is required';
    }

    if (!formData.title.trim()) newErrors.title = 'Event title is required';
    if (!formData.description.trim()) newErrors.description = 'Description is required';
    if (!formData.date) newErrors.date = 'Date is required';
    if (!formData.startTime) newErrors.startTime = 'Start time is required';
    if (!formData.endTime) newErrors.endTime = 'End time is required';

    if (formData.type === 'in-person' && !formData.address.trim()) {
      newErrors.address = 'Address is required for in-person events';
    }

    if (formData.type === 'virtual' && !formData.virtualLink.trim()) {
      newErrors.virtualLink = 'Virtual link is required for virtual events';
    }

    if (formData.priceType === 'paid' && (!formData.price || parseFloat(formData.price) <= 0)) {
      newErrors.price = 'Please enter a valid price amount';
    }

    if (!formData.organizerName.trim()) newErrors.organizerName = 'Organizer name is required';
    if (!formData.organizerEmail.trim()) newErrors.organizerEmail = 'Organizer email is required';

    // Validate email format
    if (formData.organizerEmail && !/^\S+@\S+\.\S+$/.test(formData.organizerEmail)) {
      newErrors.organizerEmail = 'Please enter a valid email address';
    }

    if (!newErrors.endTime && formData.date && formData.startTime && formData.endTime) {
      try {
        const startUtc = convertToUTCFromIST(formData.date, formData.startTime);
        const endUtc = convertToUTCFromIST(formData.date, formData.endTime);
        if (endUtc <= startUtc) {
          newErrors.endTime = 'End time must be after start time';
        }
      } catch (err) {
        logger.warn('Failed to validate event times', err);
      }
    }

    if (formData.registrationDeadline && formData.date) {
      try {
        const deadlineUtc = convertToUTCFromIST(formData.registrationDeadline, '00:00');
        const eventDateUtc = convertToUTCFromIST(formData.date, '00:00');
        if (deadlineUtc > eventDateUtc) {
          newErrors.registrationDeadline = 'Registration deadline cannot be after the event date';
        }
      } catch (err) {
        logger.warn('Failed to validate registration deadline', err);
      }
    }

    setErrors(newErrors);
    return Object.keys(newErrors).length === 0;
  };

  const handleSubmit = async (e) => {
    e.preventDefault();

    if (!validateForm()) {
      toast.error('Please fix the errors in the form');
      return;
    }

    if (!isMountedRef.current) return;
    setIsSubmitting(true);

    try {
      const eventData = {
        title: formData.title,
        description: formData.description.trim(),
        long_description: formData.longDescription.trim(),
        category: formData.category,
        event_type: formData.type,
        // Use mergeAndConvertToUTC to properly convert dates to UTC
        start_date: mergeAndConvertToUTC(new Date(formData.date), new Date(`2000-01-01T${formData.startTime}`)),
        end_date: formData.endTime ? mergeAndConvertToUTC(new Date(formData.date), new Date(`2000-01-01T${formData.endTime}`)) : null,
        registration_deadline: formData.registrationDeadline
          ? new Date(formData.registrationDeadline).toISOString()
          : null,
        venue: formData.venue,
        address: formData.address,
        virtual_link: formData.virtualLink,
        max_attendees: formData.maxAttendees ? parseInt(formData.maxAttendees) : null,
        price: formData.priceType === 'paid' && formData.price ? parseFloat(formData.price) : 0,
        has_cost: formData.priceType === 'paid',
        sponsor_info: formData.sponsorInfo || null,
        allow_students: showStudentAudience ? !!formData.allowStudents : true,
        allow_volunteering: !!formData.allowVolunteering,
        allow_waitlist: !!formData.allowWaitingList,
        tags: formData.tags.split(',').map(tag => tag.trim()).filter(tag => tag !== ''),
        organizer_name: formData.organizerName,
        organizer_email: formData.organizerEmail,
        organizer_phone: formData.organizerPhone,
        agenda: Array.isArray(formData.agenda) ? formData.agenda.filter(item => item.time.trim() !== '' || item.activity.trim() !== '') : [],
        updated_at: new Date().toISOString(),
        updated_by: user?.id
      };

      logger.log('Submitting event data via update_event_safe RPC:', eventData);
      const { error: updateError } = await supabase
        .rpc('update_event_safe', { p_event_id: id, p_event_data: eventData });

      if (updateError) throw updateError;

      // Update payment settings if event is paid and payment mode is selected and feature is enabled
      if (eventPaymentsEnabled && formData.priceType === 'paid' && formData.paymentMode && formData.paymentMode !== 'none') {
        try {
          await upsertEventPaymentSettings({
            eventId: id,
            paymentMode: formData.paymentMode,
            amount: parseFloat(formData.price) || 0,
            currency: 'INR',
            manualInstructions: formData.manualInstructions || null,
            referenceLabel: formData.referenceLabel || 'Transaction Reference / UTR',
            requiresProof: !!formData.requiresProof,
            isRefundable: !!(formData.refundPolicy && formData.refundPolicy.trim()),
            refundPolicy: formData.refundPolicy || null,
          });
          logger.log('Event payment settings updated');

          // P0D: Bridge event payment to Alumni Giving hub
          // EVP-006: Surface bridge errors to user instead of silent failure
          try {
            await ensureAlumniGivingItemForEventPayment(id);
            logger.log('Event payment bridged to Alumni Giving hub');
          } catch (bridgeError) {
            logger.warn('Alumni Giving bridge failed for event:', bridgeError);
            toast('Event updated, but the Contributions hub bridge failed. You may need to manually link this event in Contributions.', { icon: '⚠️' });
          }
        } catch (paymentSettingsError) {
          // EVP-005: Surface payment settings errors instead of silent skip
          logger.warn('Event payment settings update failed:', paymentSettingsError);
          toast.error('Event updated, but payment settings could not be saved. Attendees won\'t see updated payment instructions.');
        }
      }

      // Handle image upload if a new image was selected
      if (formData.image && formData.image instanceof File) {
        await saveEventImage({
          supabase,
          eventId: id,
          file: formData.image,
          oldPath: formData.featured_image_path || null,
        });
      }

      queryClient.invalidateQueries({ queryKey: ['event', id] });
      queryClient.invalidateQueries({ queryKey: ['eventOrganizer', id] });

      toast.success('Event updated successfully!');
      navigate(`/events/${id}`);
    } catch (err) {
      logger.error('Error updating event:', err);
      captureException(err, { component: 'EditEvent', action: 'handleSubmit' });
      toast.error('Failed to update event');
    } finally {
      if (isMountedRef.current) {
        setIsSubmitting(false);
      }
    }
  };

  if (!canEditEvents) {
    return <AccessDenied />;
  }

  if (loading) {
    return (
      <div className="flex justify-center items-center h-64">
        <div className="animate-spin rounded-full h-12 w-12 border-t-2 border-b-2 border-blue-500"></div>
      </div>
    );
  }

  return (
    <div className="max-w-5xl mx-auto px-4 py-8 pb-20">
      <div className="mb-6">
        <button
          type="button"
          onClick={() => navigate(`/events/${id}`)}
          className="flex items-center text-sm font-medium text-gray-600 hover:text-gray-900 mb-2"
          aria-label="Back to event detail"
        >
          <ArrowLeftIcon className="w-4 h-4 mr-1" />
          Back to Event
        </button>
        <h1 className="text-2xl font-bold text-gray-900">Edit Event</h1>
        <p className="text-gray-600">Update your event details below. Changes are saved when you click Update Event.</p>
      </div>

      {/* Section Navigation */}
      <nav aria-label="Form sections" className="hidden md:flex items-center gap-2 overflow-x-auto pb-2 mb-2 sticky top-0 z-10 bg-gray-50/80 backdrop-blur-sm py-2 -mx-4 px-4">
        {[
          { id: 'basics', label: 'Basics' },
          { id: 'schedule', label: 'Schedule' },
          { id: 'media', label: 'Media' },
          { id: 'organizer', label: 'Organizer' },
        ].map((section) => (
          <button
            key={section.id}
            type="button"
            onClick={() => {
              const el = document.getElementById(`section-${section.id}`);
              el?.scrollIntoView({ behavior: 'smooth', block: 'start' });
            }}
            className="px-4 py-2 rounded-lg text-sm font-medium bg-white border border-gray-200 text-gray-600 hover:border-blue-400 hover:text-blue-600 hover:shadow-sm transition-all whitespace-nowrap focus:outline-none focus:ring-2 focus:ring-blue-500 focus:ring-offset-1"
          >
            {section.label}
          </button>
        ))}
      </nav>

      {/* Error Summary Banner */}
      {Object.keys(errors).length > 0 && (
        <div className="bg-red-50 border border-red-200 rounded-xl p-4 mb-6">
          <div className="flex items-start gap-3">
            <AlertCircle className="w-5 h-5 text-red-600 shrink-0 mt-0.5" />
            <div>
              <p className="font-semibold text-red-800 text-sm">Please fix the following errors:</p>
              <ul className="mt-1 space-y-1">
                {Object.entries(errors).filter(([_, msg]) => msg).map(([field, msg]) => (
                  <li key={field} className="text-sm text-red-700">
                    <button
                      type="button"
                      onClick={() => {
                        const el = document.querySelector(`[name="${field}"]`);
                        el?.scrollIntoView({ behavior: 'smooth', block: 'center' });
                        el?.focus();
                      }}
                      className="underline hover:text-red-900 text-left"
                    >
                      {msg}
                    </button>
                  </li>
                ))}
              </ul>
            </div>
          </div>
        </div>
      )}

      <form onSubmit={handleSubmit} className="space-y-8">
        {/* Basic Information */}
        <div id="section-basics" className="glass-card rounded-lg p-6 scroll-mt-6">
          <h2 className="text-lg font-semibold text-gray-900 mb-4">Basic Information</h2>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <div className="md:col-span-2">
              <label htmlFor="title" className="block text-sm font-medium text-gray-700 mb-2">
                Event Title *
              </label>
              <input
                type="text"
                id="title"
                name="title"
                value={formData.title}
                onChange={handleInputChange}
                className={`form-input w-full px-3 py-2 rounded-lg ${errors.title ? 'border-red-500' : ''}`}
                placeholder="Enter event title"
              />
              {errors.title && <p className="text-red-500 text-sm mt-1">{errors.title}</p>}
            </div>

            <div className="md:col-span-2">
              <label htmlFor="description" className="block text-sm font-medium text-gray-700 mb-2">
                Short Description *
              </label>
              <textarea
                id="description"
                name="description"
                value={formData.description}
                onChange={handleInputChange}
                rows="2"
                className={`form-textarea w-full px-3 py-2 rounded-lg ${errors.description ? 'border-red-500' : ''}`}
                placeholder="Brief description of your event (max 200 characters)"
                maxLength="200"
              ></textarea>
              {errors.description && <p className="text-red-500 text-sm mt-1">{errors.description}</p>}
            </div>

            <div className="md:col-span-2">
              <label htmlFor="longDescription" className="block text-sm font-medium text-gray-700 mb-2">
                Detailed Description
              </label>
              <textarea
                id="longDescription"
                name="longDescription"
                value={formData.longDescription || ''}
                onChange={handleInputChange}
                rows="5"
                className="form-textarea w-full px-3 py-2 rounded-lg"
                placeholder="Provide more details about your event"
              ></textarea>
              <p className="text-sm text-gray-500 mt-1">
                Note: This will be shown in the event details page.
              </p>
            </div>
            <div>
              <label htmlFor="priceType" className="block text-sm font-medium text-gray-700 mb-2">
                Pricing
              </label>
              <select
                id="priceType"
                name="priceType"
                value={formData.priceType}
                onChange={handleInputChange}
                className="form-select w-full px-3 py-2 rounded-lg"
              >
                <option value="free">Free</option>
                <option value="paid">Paid</option>
              </select>
            </div>

            {formData.priceType === 'paid' && (
              <>
                <div>
                  <label htmlFor="price" className="block text-sm font-medium text-gray-700 mb-2">
                    Price (₹) *
                  </label>
                  <input
                    type="number"
                    id="price"
                    name="price"
                    value={formData.price}
                    onChange={handleInputChange}
                    className={`form-input w-full px-3 py-2 rounded-lg ${errors.price ? 'border-red-500' : ''}`}
                    placeholder="Enter price"
                  />
                  {errors.price && <p className="text-red-500 text-sm mt-1">{errors.price}</p>}
                </div>

                {eventPaymentsEnabled && (
                  <div className="md:col-span-3">
                    <div className="bg-blue-50 border border-blue-200 rounded-lg p-4 flex items-start gap-3">
                      <InformationCircleIcon className="w-5 h-5 text-blue-600 flex-shrink-0 mt-0.5" />
                      <div className="text-sm text-blue-800">
                        <p className="font-medium mb-1">Paid events are managed through Contributions</p>
                        <p>
                          When you save this event, a contribution item is created in the Contributions hub. Attendees contribute through the Contributions flow. Advanced payment settings are managed in Contributions.
                        </p>
                      </div>
                    </div>

                    {hasLinkedGivingItem && (
                      <div className="mt-3 bg-green-50 border border-green-200 rounded-lg p-4">
                        <p className="text-sm font-medium text-green-800 mb-1">Linked Contribution Item</p>
                        <p className="text-sm text-green-700">
                          This event is linked to: <span className="font-semibold">{linkedGivingItems[0].title}</span>
                        </p>
                        <p className="text-xs text-green-600 mt-1">
                          Status: {linkedGivingItems[0].status} | Amount: {linkedGivingItems[0].currency === 'INR' ? '₹' : linkedGivingItems[0].currency} {linkedGivingItems[0].goal_amount}
                        </p>
                      </div>
                    )}
                  </div>
                )}
              </>
            )}
          </div>

          {/* Additional Options */}
          <div className="mt-6 space-y-4">
            <div className="flex items-center">
              <input
                type="checkbox"
                id="allowWaitingList"
                name="allowWaitingList"
                checked={formData.allowWaitingList}
                onChange={handleInputChange}
                className="h-4 w-4 text-ocean-600 focus:ring-ocean-500 border-gray-300 rounded"
              />
              <label htmlFor="allowWaitingList" className="ml-2 block text-sm text-gray-700">
                Enable waiting list when event reaches capacity
              </label>
            </div>
            <p className="text-xs text-gray-500 ml-6">
              If the event is full, new registrants will be placed on a waitlist and automatically promoted if spots open up.
            </p>

            <div className="flex items-center">
              <input
                type="checkbox"
                id="allowVolunteering"
                name="allowVolunteering"
                checked={formData.allowVolunteering}
                onChange={handleInputChange}
                className="h-4 w-4 text-ocean-600 focus:ring-ocean-500 border-gray-300 rounded"
              />
              <label htmlFor="allowVolunteering" className="ml-2 block text-sm text-gray-700">
                Allow attendees to sign up as volunteers
              </label>
            </div>
            <p className="text-xs text-gray-500 ml-6">
              Volunteers can help with event setup, registration, or other tasks
            </p>

            {showStudentAudience && (
              <>
                <div className="flex items-center">
                  <input
                    type="checkbox"
                    id="allowStudents"
                    name="allowStudents"
                    checked={formData.allowStudents}
                    onChange={handleInputChange}
                    className="h-4 w-4 text-ocean-600 focus:ring-ocean-500 border-gray-300 rounded"
                  />
                  <label htmlFor="allowStudents" className="ml-2 block text-sm text-gray-700">
                    Allow students to view and attend this event
                  </label>
                </div>
                <p className="text-xs text-gray-500 ml-6">
                  When checked, student members will see this event in listings and can RSVP.
                </p>
              </>
            )}
          </div>
        </div>

        {/* Date & Time */}
        <div id="section-schedule" className="glass-card rounded-lg p-6 scroll-mt-6">
          <h2 className="text-lg font-semibold text-gray-900 mb-4">Date & Time</h2>

          <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
            <div>
              <label htmlFor="date" className="block text-sm font-medium text-gray-700 mb-2">
                Event Date *
              </label>
              <input
                type="date"
                id="date"
                name="date"
                value={formData.date}
                onChange={handleInputChange}
                className={`form-input w-full px-3 py-2 rounded-lg ${errors.date ? 'border-red-500' : ''}`}
              />
              {errors.date && <p className="text-red-500 text-sm mt-1">{errors.date}</p>}
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1" htmlFor="event-edit-start-time">Start Time</label>
              <input
                type="time"
                id="event-edit-start-time"
                name="startTime"
                value={formData.startTime || ''}
                onChange={handleInputChange}
                required
                className={`w-full rounded-md border px-3 py-2 text-sm ${errors.startTime ? 'border-red-500' : 'border-gray-300'}`}
              />
              {errors.startTime && <p className="text-red-500 text-sm mt-1">{errors.startTime}</p>}
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1" htmlFor="event-edit-end-time">End Time</label>
              <input
                type="time"
                id="event-edit-end-time"
                name="endTime"
                value={formData.endTime || ''}
                onChange={handleInputChange}
                required
                className={`w-full rounded-md border px-3 py-2 text-sm ${errors.endTime ? 'border-red-500' : 'border-gray-300'}`}
              />
              {errors.endTime && <p className="text-red-500 text-sm mt-1">{errors.endTime}</p>}
            </div>

            <div>
              <label htmlFor="registrationDeadline" className="block text-sm font-medium text-gray-700 mb-2">
                Registration Deadline
              </label>
              <input
                type="date"
                id="registrationDeadline"
                name="registrationDeadline"
                value={formData.registrationDeadline}
                onChange={handleInputChange}
                className="form-input w-full px-3 py-2 rounded-lg"
              />
              <p className="text-xs text-gray-500 mt-1">Leave blank for no deadline</p>
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-6 mt-6">
            {formData.type === 'in-person' && (
              <div className="md:col-span-2">
                <label htmlFor="venue" className="block text-sm font-medium text-gray-700 mb-2">
                  Venue Name *
                </label>
                <input
                  type="text"
                  id="venue"
                  name="venue"
                  value={formData.venue || ''}
                  onChange={handleInputChange}
                  className={`form-input w-full px-3 py-2 rounded-lg ${errors.venue ? 'border-red-500' : ''}`}
                  placeholder="e.g., Campus Auditorium"
                />
                {errors.venue && <p className="text-red-500 text-sm mt-1">{errors.venue}</p>}
              </div>
            )}

            {(formData.type === 'in-person' || formData.type === 'hybrid') && (
              <div className="md:col-span-2">
                <label htmlFor="address" className="block text-sm font-medium text-gray-700 mb-2">
                  Address
                </label>
                <input
                  type="text"
                  id="address"
                  name="address"
                  value={formData.address}
                  onChange={handleInputChange}
                  className={`form-input w-full px-3 py-2 rounded-lg ${errors.address ? 'border-red-500' : ''}`}
                  placeholder="Full address of the venue"
                />
                {errors.address && <p className="text-red-500 text-sm mt-1">{errors.address}</p>}
              </div>
            )}

            {(formData.type === 'virtual' || formData.type === 'hybrid') && (
              <div className="md:col-span-2">
                <label htmlFor="virtualLink" className="block text-sm font-medium text-gray-700 mb-2">
                  Virtual Meeting Link
                </label>
                <input
                  type="url"
                  id="virtualLink"
                  name="virtualLink"
                  value={formData.virtualLink || ''}
                  onChange={handleInputChange}
                  className={`form-input w-full px-3 py-2 rounded-lg ${errors.virtualLink ? 'border-red-500' : ''}`}
                  placeholder="https://zoom.us/j/123456789"
                />
                {errors.virtualLink && <p className="text-red-500 text-sm mt-1">{errors.virtualLink}</p>}
              </div>
            )}
          </div>
        </div>

        {/* Event Image */}
        <div id="section-media" className="glass-card rounded-lg p-6 scroll-mt-6">
          <h2 className="text-lg font-semibold text-gray-900 mb-4">Event Image</h2>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-2">
              Cover Image
            </label>
            <div className="mt-1 flex justify-center px-6 pt-5 pb-6 border-2 border-gray-300 border-dashed rounded-lg">
              <div className="space-y-1 text-center">
                {previewImage ? (
                  <div className="relative">
                    <img
                      src={previewImage}
                      alt="Event cover"
                      className="mx-auto h-64 object-cover rounded-lg"
                    />
                    <button
                      type="button"
                      onClick={() => {
                        setPreviewImage(null);
                        setFormData(prev => ({ ...prev, image: null }));
                      }}
                      className="absolute top-2 right-2 bg-red-500 text-white rounded-full p-1"
                      aria-label="Remove image"
                    >
                      <svg xmlns="http://www.w3.org/2000/svg" className="h-5 w-5" viewBox="0 0 20 20" fill="currentColor">
                        <path fillRule="evenodd" d="M4.293 4.293a1 1 0 011.414 0L10 8.586l4.293-4.293a1 1 0 111.414 1.414L11.414 10l4.293 4.293a1 1 0 01-1.414 1.414L10 11.414l-4.293 4.293a1 1 0 01-1.414-1.414L8.586 10 4.293 5.707a1 1 0 010-1.414z" clipRule="evenodd" />
                      </svg>
                    </button>
                  </div>
                ) : (
                  <label
                    htmlFor="file-upload"
                    className="relative cursor-pointer bg-white rounded-md font-medium text-blue-600 hover:text-blue-500 focus-within:outline-none focus-within:ring-2 focus-within:ring-offset-2 focus-within:ring-blue-500"
                  >
                    <div className="flex flex-col items-center justify-center pt-5 pb-6">
                      <PhotoIcon className="w-8 h-8 mb-2 text-gray-400" />
                      <p className="mb-2 text-sm text-gray-500">
                        <span className="font-semibold">Click to upload</span> event cover image
                      </p>
                      <p className="text-xs text-gray-500">PNG, JPG or JPEG (MAX. 3MB)</p>
                    </div>
                    <input
                      id="file-upload"
                      type="file"
                      className="hidden"
                      accept="image/*"
                      onChange={handleImageChange}
                    />
                  </label>
                )}
              </div>
            </div>
          </div>
        </div>

        {/* Sponsors / Partners / Additional Notes */}
        <div id="section-sponsors" className="glass-card rounded-lg p-6 scroll-mt-6">
          <h2 className="text-lg font-semibold text-gray-900 mb-1">Sponsors / Partners / Additional Notes</h2>
          <p className="text-sm text-gray-500 mb-4">Optional public notes about sponsors or partners.</p>

          <div>
            <textarea
              name="sponsorInfo"
              value={formData.sponsorInfo}
              onChange={handleInputChange}
              rows="2"
              className="form-textarea w-full px-3 py-2 rounded-lg"
              placeholder="List event sponsors or partners (optional)"
            ></textarea>
          </div>
        </div>

        {/* Organizer Information */}
        <div id="section-organizer" className="glass-card rounded-lg p-6 scroll-mt-6">
          <h2 className="text-lg font-semibold text-gray-900 mb-4">Organizer Information</h2>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <div>
              <label htmlFor="organizerName" className="block text-sm font-medium text-gray-700 mb-2">
                Organizer Name *
              </label>
              <input
                type="text"
                id="organizerName"
                name="organizerName"
                value={formData.organizerName}
                onChange={handleInputChange}
                className={`form-input w-full px-3 py-2 rounded-lg ${errors.organizerName ? 'border-red-500' : ''}`}
                placeholder="Your name"
              />
              {errors.organizerName && <p className="text-red-500 text-sm mt-1">{errors.organizerName}</p>}
            </div>

            <div>
              <label htmlFor="organizerEmail" className="block text-sm font-medium text-gray-700 mb-2">
                Email *
              </label>
              <input
                type="email"
                id="organizerEmail"
                name="organizerEmail"
                value={formData.organizerEmail}
                onChange={handleInputChange}
                className={`form-input w-full px-3 py-2 rounded-lg ${errors.organizerEmail ? 'border-red-500' : ''}`}
                placeholder="organizer@email.com"
              />
              {errors.organizerEmail && <p className="text-red-500 text-sm mt-1">{errors.organizerEmail}</p>}
            </div>

            <div>
              <label htmlFor="organizerPhone" className="block text-sm font-medium text-gray-700 mb-2">
                Phone
              </label>
              <input
                type="tel"
                id="organizerPhone"
                name="organizerPhone"
                value={formData.organizerPhone}
                onChange={handleInputChange}
                className="form-input w-full px-3 py-2 rounded-lg"
                placeholder="+91 98765 43210"
              />
            </div>
          </div>
        </div>

        {/* Sticky Save Bar */}
        <div className="sticky bottom-0 z-10 bg-white/90 backdrop-blur-sm border-t border-gray-200 -mx-4 px-4 py-3 md:rounded-lg md:border md:mx-0">
          <div className="flex justify-end space-x-3 max-w-5xl mx-auto">
            <button
              type="button"
              onClick={() => navigate(`/events/${id}`)}
              className="btn-ocean-outline px-5 py-2 rounded-lg"
            >
              Cancel
            </button>
            <button
              type="submit"
              disabled={isSubmitting}
              className="btn-ocean px-5 py-2 rounded-lg disabled:opacity-50 disabled:cursor-not-allowed"
            >
              {isSubmitting ? (
                <div className="flex items-center">
                  <div className="loading-wave"></div>
                  <div className="loading-wave"></div>
                  <div className="loading-wave"></div>
                  <span className="ml-2">Updating Event...</span>
                </div>
              ) : (
                'Update Event'
              )}
            </button>
          </div>
        </div>
      </form>
    </div>
  );
};

export default EditEvent;