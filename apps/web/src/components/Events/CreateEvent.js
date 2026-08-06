import React, { useState, useEffect, useRef } from 'react';
import { useNavigate } from 'react-router-dom';

import logger from '../../utils/logger';
import {
  PhotoIcon,
  VideoCameraIcon,
  BuildingOfficeIcon,
  ArrowLeftIcon,
  InformationCircleIcon
} from '@heroicons/react/24/outline';
import { toast } from 'react-hot-toast';
import { AlertCircle } from 'lucide-react';
import { supabase, ensureValidSession } from '../../utils/supabase';
import { saveEventImage } from '../../shared/utils/saveEventImage';
import { getFriendlyErrorMessage } from '../../utils/errors';
import { useAuth } from '../../contexts/AuthContext';
import { useTenantPlan, useTenantSupportsStudentAudience } from '../../contexts/TenantContext';
import AccessDenied from '../Auth/AccessDenied';
import { upsertEventPaymentSettings } from '../../api/payments';
import { ensureAlumniGivingItemForEventPayment } from '../../api/alumniGiving';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import { validateEventForm } from '../../utils/eventValidation';
import { captureException } from '../../utils/sentry';
import { validateImageFile } from '../../utils/fileValidation';

const CreateEvent = () => {
  const navigate = useNavigate();
  const { user, userRole, profile, hasPermission, isAdminLike } = useAuth();
  const tenantPlan = useTenantPlan();
  const { data: supportsStudentAudience } = useTenantSupportsStudentAudience();
  const showStudentAudience = supportsStudentAudience !== false;
  const eventPaymentsEnabled = useFeatureFlag('event_payments_enabled');
  const [isSubmitting, setIsSubmitting] = useState(false);
  const isMountedRef = useRef(true);

  useEffect(() => {
    isMountedRef.current = true;
    return () => {
      isMountedRef.current = false;
    };
  }, []);
  useEffect(() => {
    window.scrollTo({ top: 0, left: 0, behavior: 'auto' });
  }, []);
  const [formData, setFormData] = useState({
    title: '',
    description: '',
    longDescription: '',
    category: 'networking',
    type: 'in-person',
    date: '',
    startTime: '',
    endTime: '',
    registrationDeadline: '', // New: Registration deadline
    venue: '',
    address: '',
    virtualLink: '',
    maxAttendees: '',
    price: '',
    priceType: 'free',
    requiresApproval: false,
    allowStudents: false,
    allowWaitingList: true,
    allowVolunteering: false, // New: Allow volunteering signups
    tags: '',
    organizerName: '',
    organizerEmail: '',
    organizerPhone: '',
    sponsorInfo: '', // New: Sponsor information
    image: null,
    agenda: [{ time: '', activity: '' }],
    requirements: [''],
    amenities: ['']
  });

  // Auto-prefill Organizer Information from the logged-in user's profile
  useEffect(() => {
    if (!user && !profile) return;

    setFormData((prev) => {
      // Do not overwrite if the user has already typed anything
      if (prev.organizerName || prev.organizerEmail || prev.organizerPhone) {
        return prev;
      }

      const fullName =
        (profile?.full_name || `${profile?.first_name || ''} ${profile?.last_name || ''}`.trim()) ||
        profile?.name ||
        user?.user_metadata?.full_name ||
        user?.user_metadata?.name ||
        '';

      const email = (profile?.email || user?.email || '').toLowerCase();
      const phone = profile?.phone || profile?.phone_number || '';

      if (!fullName && !email && !phone) {
        return prev;
      }

      return {
        ...prev,
        organizerName: prev.organizerName || fullName,
        organizerEmail: prev.organizerEmail || email,
        organizerPhone: prev.organizerPhone || phone,
      };
    });
  }, [profile, user]);

  const [errors, setErrors] = useState({});
  const [previewImage, setPreviewImage] = useState(null);

  const canCreateEvents = hasPermission('events:create');

  if (!canCreateEvents) {
    return <AccessDenied />;
  }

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

  // eslint-disable-next-line no-unused-vars
  const handleListChange = (field, index, value) => {
    const newList = [...formData[field]];
    newList[index] = value;
    setFormData(prev => ({ ...prev, [field]: newList }));
  };

  // eslint-disable-next-line no-unused-vars
  const addListItem = (field) => {
    setFormData(prev => ({
      ...prev,
      [field]: [...prev[field], '']
    }));
  };

  // eslint-disable-next-line no-unused-vars
  const removeListItem = (field, index) => {
    if (formData[field].length > 1) {
      const newList = formData[field].filter((_, i) => i !== index);
      setFormData(prev => ({ ...prev, [field]: newList }));
    }
  };

  const validateForm = () => {
    logger.log('Entering validateForm...');
    try {
      const { isValid, errors: newErrors } = validateEventForm(formData, userRole);
      setErrors(newErrors);
      logger.log('validateForm - errors:', JSON.stringify(newErrors));
      logger.log('validateForm - isValid:', isValid);
      return isValid;
    } catch (error) {
      logger.error('Error caught inside validateForm:', error);
      setErrors(prevErrors => ({ ...prevErrors, form: 'An unexpected error occurred during validation.' }));
      return false;
    }
  };

  const handleSubmit = async (e) => {
    try {
      logger.log('Submit button clicked - starting event creation');
      e.preventDefault();
      if (!user) {
        toast.error("You must be logged in to create an event.");
        return;
      }

      await ensureValidSession();

      logger.log('Form validation starting...');
      const isFormValid = validateForm();
      if (!isFormValid) {
        const { errorMessage } = validateEventForm(formData, userRole);
        logger.log('handleSubmit: Form validation failed.');
        toast.error(errorMessage || 'Please fix the errors in the form');
        return;
      }
      logger.log('Form validation passed');
      if (!isMountedRef.current) return;
      setIsSubmitting(true);
      logger.log('Starting submission');

      logger.log('Image processing complete');
      logger.log('Creating event data object');
      // Create date objects in local timezone first
      const startDate = new Date(formData.date);
      const [startHours, startMinutes] = formData.startTime.split(':').map(Number);
      const [endHours, endMinutes] = formData.endTime.split(':').map(Number);

      // Set the time components
      startDate.setHours(startHours, startMinutes, 0, 0);
      const endDate = new Date(startDate);
      endDate.setHours(endHours, endMinutes, 0, 0);

      const eventData = {
        title: formData.title,
        description: formData.description,
        // Employers create 'recruitment' events by default, else use chosen category
        category: userRole === 'employer' ? 'recruitment' : formData.category,
        event_type: formData.type,
        // Convert to ISO strings (in UTC)
        start_date: startDate.toISOString(),
        end_date: endDate.toISOString(),
        // Registration deadline (new field)
        registration_deadline: formData.registrationDeadline ? new Date(formData.registrationDeadline).toISOString() : null,
        venue: formData.venue,
        address: formData.address,
        virtual_link: formData.virtualLink,
        max_attendees: !isNaN(parseInt(formData.maxAttendees, 10)) ? parseInt(formData.maxAttendees, 10) : null,
        cost: formData.priceType === 'free' ? '0' : (!isNaN(parseFloat(formData.price)) ? formData.price.toString() : '0'),
        // New cost flag
        has_cost: formData.priceType === 'paid',
        // Sponsor information (new field)
        sponsor_info: formData.sponsorInfo || null,
        tags: formData.tags.split(',').map(tag => tag.trim()).filter(t => t),
        featured_image_url: null,
        agenda: JSON.stringify(formData.agenda.filter(item => item.time && item.activity)),
        requirements: formData.requirements.filter(r => r.trim()),
        amenities: formData.amenities.filter(a => a.trim()),
        is_published: true,
        is_public: true,
        approval_status: isAdminLike ? 'approved' : 'pending',
        // Organizer identity + display fields
        organizer_id: user.id,
        creator_id: user.id,
        created_by: user.id,
        organizer_name: formData.organizerName,
        organizer_email: formData.organizerEmail,
        organizer_phone: formData.organizerPhone,
        allow_students: showStudentAudience ? formData.allowStudents : true,
        allow_volunteering: formData.allowVolunteering,
        allow_waitlist: formData.allowWaitingList,
        // Legacy user_id used elsewhere in analytics
        user_id: user.id,
      };

      logger.log('Submitting event data via RPC:', eventData);
      const { data: rpcResult, error: insertError } = await supabase
        .rpc('create_event_safe', { p_event_data: eventData });
      logger.log('Response from create_event_safe:', { data: rpcResult, error: insertError });

      if (insertError) {
        logger.error('create_event_safe RPC error:', insertError);
        throw insertError;
      }

      const row = rpcResult;
      if (!row || !row.id) {
        logger.error('Event created but no ID returned from RPC.');
        throw new Error('Event was not created successfully. Please try again.');
      }

      // Create payment settings if event is paid and feature is enabled
      if (row?.id && eventPaymentsEnabled && formData.priceType === 'paid') {
        try {
          await upsertEventPaymentSettings({
            eventId: row.id,
            paymentMode: 'manual',
            amount: parseFloat(formData.price) || 0,
            currency: 'INR',
            manualInstructions: null,
            referenceLabel: 'Transaction Reference / UTR',
            requiresProof: true,
            isRefundable: false,
            refundPolicy: null,
          });
          logger.log('Event payment settings created');

          // P0D: Bridge event payment to Alumni Giving hub
          // EVP-006: Surface bridge errors to user instead of silent failure
          try {
            await ensureAlumniGivingItemForEventPayment(row.id);
            logger.log('Event payment bridged to Alumni Giving hub');
          } catch (bridgeError) {
            logger.warn('Alumni Giving bridge failed for event:', bridgeError);
            toast('Event created, but the Contributions hub bridge failed. You may need to manually link this event in Contributions.', { icon: '⚠️' });
          }
        } catch (paymentSettingsError) {
          // EVP-005: Surface payment settings errors instead of silent skip
          logger.warn('Event payment settings creation failed:', paymentSettingsError);
          toast.error('Event created, but payment settings could not be saved. Attendees won\'t see payment instructions. Edit the event to retry.');
        }
      } else if (row?.id && !eventPaymentsEnabled && formData.priceType === 'paid') {
        // EVP-005: Warn when event is marked paid but payments feature is disabled
        toast('Event created as paid, but the payments feature is currently disabled. Payment settings were not created.', { icon: '⚠️' });
      }

      // Upload event image if provided (non-blocking - event is already created)
      if (row?.id && formData.image) {
        try {
          await saveEventImage({
            supabase,
            eventId: row.id,
            file: formData.image,
            oldPath: row.featured_image_path,
          });
          logger.log('Event image uploaded successfully');
        } catch (imageError) {
          // Log the error but don't fail the event creation
          logger.warn('Event image upload failed (storage RLS issue):', imageError);
          // Show success toast but mention the image issue - event is already created
          toast.success('Event created! (Cover image could not be uploaded - you can add it later by editing the event.)');
          navigate('/events');
          return; // Exit early - we've already shown the toast and navigated
        }
      }

      toast.success('Event created successfully!');
      navigate('/events');
    } catch (error) {
      logger.error('Top level error caught in handleSubmit:', error);
      logger.error('Error creating event:', error);
      captureException(error, { component: 'CreateEvent', action: 'handleSubmit' });
      toast.error(getFriendlyErrorMessage(error, 'Unable to create event. Please try again.'));
    } finally {
      if (isMountedRef.current) {
        setIsSubmitting(false);
      }
    }
  };

  return (
    <div className="max-w-4xl mx-auto space-y-6 pb-8">
      {/* Header */}
      <div className="glass-card rounded-lg p-6">
        <button
          type="button"
          onClick={() => navigate('/events')}
          className="flex items-center text-sm font-medium text-gray-600 hover:text-gray-900 mb-3"
          aria-label="Back to Events"
        >
          <ArrowLeftIcon className="w-4 h-4 mr-1" />
          Back to Events
        </button>
        <h1 className="text-2xl font-bold text-gray-900 mb-2">Create New Event</h1>
        <p className="text-gray-600">Set up a new event for the alumni community. Fields marked with * are required.</p>
      </div>

      {/* Section Navigation */}
      <nav aria-label="Form sections" className="hidden md:flex items-center gap-2 overflow-x-auto pb-2 mb-2 sticky top-0 z-10 bg-gray-50/80 backdrop-blur-sm py-2 -mx-4 px-4">
        {[
          { id: 'basics', label: 'Basics' },
          { id: 'schedule', label: 'Schedule' },
          { id: 'location', label: 'Location' },
          { id: 'attendance', label: 'Attendance' },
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

      <form onSubmit={handleSubmit} data-testid="create-event-form" className="space-y-6" noValidate>
        {/* Basic Information */}
        <div id="section-basics" className="glass-card rounded-lg p-6 scroll-mt-6">
          <h2 className="text-lg font-semibold text-gray-900 mb-1">Basic Information</h2>
          <p className="text-sm text-gray-500 mb-4">What is this event about?</p>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <div className="md:col-span-2">
              <label htmlFor="title" className="block text-sm font-medium text-gray-700 mb-2">
                Event Title *
              </label>
              <input
                type="text"
                id="title"
                name="title"
                data-testid="event-title-input"
                value={formData.title}
                onChange={handleInputChange}
                className={`form-input w-full px-3 py-2 rounded-lg ${errors.title ? 'border-red-500' : ''}`}
                placeholder="Enter event title"
                aria-required="true"
                aria-invalid={!!errors.title}
                aria-describedby={errors.title ? 'title-error' : undefined}
              />
              {errors.title && <p id="title-error" className="text-red-500 text-sm mt-1" role="alert">{errors.title}</p>}
            </div>

            <div>
              <label htmlFor="category" className="block text-sm font-medium text-gray-700 mb-2">
                Category *
              </label>
              <select
                id="category"
                name="category"
                data-testid="event-category-select"
                value={formData.category}
                onChange={handleInputChange}
                className="form-input w-full px-3 py-2 rounded-lg"
                aria-required="true"
                aria-label="Event category"
              >
                {categories.map(cat => (
                  <option key={cat.value} value={cat.value}>{cat.label}</option>
                ))}
              </select>
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-2">
                Event Type *
              </label>
              <div className="flex space-x-4">
                <label className="flex items-center">
                  <input
                    type="radio"
                    name="type"
                    data-testid="event-type-in-person"
                    value="in-person"
                    checked={formData.type === 'in-person'}
                    onChange={handleInputChange}
                    className="mr-2"
                  />
                  <BuildingOfficeIcon className="w-4 h-4 mr-1" />
                  In-Person
                </label>
                <label className="flex items-center">
                  <input
                    type="radio"
                    name="type"
                    data-testid="event-type-virtual"
                    value="virtual"
                    checked={formData.type === 'virtual'}
                    onChange={handleInputChange}
                    className="mr-2"
                  />
                  <VideoCameraIcon className="w-4 h-4 mr-1" />
                  Virtual
                </label>
              </div>
            </div>

            <div className="md:col-span-2">
              <label htmlFor="description" className="block text-sm font-medium text-gray-700 mb-2">
                Short Description *
              </label>
              <textarea
                id="description"
                name="description"
                data-testid="event-description-input"
                value={formData.description}
                onChange={handleInputChange}
                rows={3}
                className={`form-input w-full px-3 py-2 rounded-lg ${errors.description ? 'border-red-500' : ''}`}
                placeholder="Brief description of the event"
                aria-invalid={!!errors.description}
                aria-describedby={errors.description ? 'description-error' : undefined}
              />
              {errors.description && <p id="description-error" className="text-red-500 text-sm mt-1" role="alert">{errors.description}</p>}
            </div>

            <div className="md:col-span-2">
              <label htmlFor="longDescription" className="block text-sm font-medium text-gray-700 mb-2">
                Detailed Description
              </label>
              <textarea
                id="longDescription"
                name="longDescription"
                data-testid="event-long-description-input"
                value={formData.longDescription}
                onChange={handleInputChange}
                rows={6}
                className="form-input w-full px-3 py-2 rounded-lg"
                placeholder="Detailed description, agenda, what attendees can expect..."
              />
            </div>

            <div className="md:col-span-2">
              <label htmlFor="tags" className="block text-sm font-medium text-gray-700 mb-2">
                Tags (comma-separated)
              </label>
              <input
                type="text"
                id="tags"
                name="tags"
                data-testid="event-tags-input"
                value={formData.tags}
                onChange={handleInputChange}
                className="form-input w-full px-3 py-2 rounded-lg"
                placeholder="e.g., networking, career, technology"
              />
            </div>
          </div>
        </div>

        {/* Date & Time */}
        <div id="section-schedule" className="glass-card rounded-lg p-6 scroll-mt-6">
          <h2 className="text-lg font-semibold text-gray-900 mb-1">Schedule</h2>
          <p className="text-sm text-gray-500 mb-4">When does the event take place?</p>

          <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
            <div>
              <label htmlFor="date" className="block text-sm font-medium text-gray-700 mb-2">
                Event Date *
              </label>
              <input
                type="date"
                id="date"
                name="date"
                data-testid="event-date-input"
                value={formData.date}
                onChange={handleInputChange}
                className={`form-input w-full px-3 py-2 rounded-lg ${errors.date ? 'border-red-500' : ''}`}
              />
              {errors.date && <p className="text-red-500 text-sm mt-1">{errors.date}</p>}
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1" htmlFor="event-start-time-input">Start Time</label>
              <input
                type="time"
                id="event-start-time-input"
                name="startTime"
                value={formData.startTime || ''}
                onChange={handleInputChange}
                required
                className={`w-full rounded-md border px-3 py-2 text-sm ${errors.startTime ? 'border-red-500' : 'border-gray-300'}`}
              />
              {errors.startTime && <p className="text-red-500 text-sm mt-1">{errors.startTime}</p>}
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1" htmlFor="event-end-time-input">End Time</label>
              <input
                type="time"
                id="event-end-time-input"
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
                data-testid="event-registration-deadline-input"
                value={formData.registrationDeadline}
                onChange={handleInputChange}
                className="form-input w-full px-3 py-2 rounded-lg"
              />
              <p className="text-xs text-gray-500 mt-1">Leave blank for no deadline</p>
            </div>
          </div>
        </div>

        {/* Location */}
        <div id="section-location" className="glass-card rounded-lg p-6 scroll-mt-6">
          <h2 className="text-lg font-semibold text-gray-900 mb-1">Location</h2>
          <p className="text-sm text-gray-500 mb-4">Where will the event be held?</p>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <div>
              <label htmlFor="venue" className="block text-sm font-medium text-gray-700 mb-2">
                Venue Name *
              </label>
              <input
                type="text"
                id="venue"
                name="venue"
                data-testid="event-venue-input"
                value={formData.venue}
                onChange={handleInputChange}
                className={`form-input w-full px-3 py-2 rounded-lg ${errors.venue ? 'border-red-500' : ''}`}
                placeholder="e.g., Campus Auditorium"
              />
              {errors.venue && <p className="text-red-500 text-sm mt-1">{errors.venue}</p>}
            </div>

            {formData.type === 'in-person' && (
              <div>
                <label htmlFor="address" className="block text-sm font-medium text-gray-700 mb-2">
                  Full Address *
                </label>
                <input
                  type="text"
                  id="address"
                  name="address"
                  data-testid="event-address-input"
                  value={formData.address}
                  onChange={handleInputChange}
                  className={`form-input w-full px-3 py-2 rounded-lg ${errors.address ? 'border-red-500' : ''}`}
                  placeholder="Full address of the venue"
                />
                {errors.address && <p className="text-red-500 text-sm mt-1">{errors.address}</p>}
              </div>
            )}
            {formData.type === 'virtual' && (
              <div>
                <label htmlFor="virtualLink" className="block text-sm font-medium text-gray-700 mb-2">
                  Virtual Meeting Link *
                </label>
                <input
                  type="url"
                  id="virtualLink"
                  name="virtualLink"
                  data-testid="event-virtual-link-input"
                  value={formData.virtualLink}
                  onChange={handleInputChange}
                  className={`form-input w-full px-3 py-2 rounded-lg ${errors.virtualLink ? 'border-red-500' : ''}`}
                  placeholder="https://zoom.us/j/123456789"
                />
                {errors.virtualLink && <p className="text-red-500 text-sm mt-1">{errors.virtualLink}</p>}
              </div>
            )}
          </div>
        </div>

        {/* Attendance & Pricing */}
        <div id="section-attendance" className="glass-card rounded-lg p-6 scroll-mt-6">
          <h2 className="text-lg font-semibold text-gray-900 mb-1">Attendance</h2>
          <p className="text-sm text-gray-500 mb-4">Who can attend and how much does it cost?</p>

          <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
            <div>
              <label htmlFor="maxAttendees" className="block text-sm font-medium text-gray-700 mb-2">
                Maximum Attendees *
              </label>
              <input
                type="number"
                id="maxAttendees"
                name="maxAttendees"
                data-testid="event-max-attendees-input"
                value={formData.maxAttendees}
                onChange={handleInputChange}
                min="1"
                className={`form-input w-full px-3 py-2 rounded-lg ${errors.maxAttendees ? 'border-red-500' : ''}`}
                placeholder="50"
              />
              {errors.maxAttendees && <p className="text-red-500 text-sm mt-1">{errors.maxAttendees}</p>}
            </div>

            <div>
              <label htmlFor="priceType" className="block text-sm font-medium text-gray-700 mb-2">
                Pricing
              </label>
              <select
                id="priceType"
                name="priceType"
                data-testid="event-price-type-select"
                value={formData.priceType}
                onChange={handleInputChange}
                className="form-input w-full px-3 py-2 rounded-lg"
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
                    data-testid="event-price-input"
                    value={formData.price}
                    onChange={handleInputChange}
                    min="0"
                    className={`form-input w-full px-3 py-2 rounded-lg ${errors.price ? 'border-red-500' : ''}`}
                    placeholder="500"
                  />
                  {errors.price && <p className="text-red-500 text-sm mt-1">{errors.price}</p>}
                </div>

                {eventPaymentsEnabled && (
                  <div className="md:col-span-3">
                    <div className="bg-blue-50 border border-blue-200 rounded-lg p-4 flex items-start gap-3">
                      <InformationCircleIcon className="w-5 h-5 text-blue-600 flex-shrink-0 mt-0.5" />
                      <div className="text-sm text-blue-800">
                        <p className="font-medium mb-1">Paid events automatically create an Contribution item</p>
                        <p>
                          When you save this event, a contribution item will be created in the Contributions hub. Attendees will contribute through the Contributions flow. Advanced payment settings are managed in Contributions.
                        </p>
                      </div>
                    </div>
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
                data-testid="event-allow-waiting-list-checkbox"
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
                data-testid="event-allow-volunteering-checkbox"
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
                    data-testid="event-allow-students-checkbox"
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

          {/* Sponsors / Partners / Additional Notes */}
          <div className="mt-6">
            <label htmlFor="sponsorInfo" className="block text-sm font-medium text-gray-700 mb-2">
              Sponsors / Partners / Additional Notes
            </label>
            <p className="text-xs text-gray-500 mb-2">
              Optional. Use this for sponsor names, partner organizations, or any extra public notes.
            </p>
            <textarea
              id="sponsorInfo"
              name="sponsorInfo"
              data-testid="event-sponsor-info-input"
              value={formData.sponsorInfo}
              onChange={handleInputChange}
              rows={2}
              className="form-input w-full px-3 py-2 rounded-lg"
              placeholder="List event sponsors or partners (optional)"
            />
          </div>
        </div>

        {/* Event Image */}
        <div id="section-media" className="glass-card rounded-lg p-6 scroll-mt-6">
          <h2 className="text-lg font-semibold text-gray-900 mb-1">Media</h2>
          <p className="text-sm text-gray-500 mb-4">Add a cover image. Ideal aspect ratio is 16:9.</p>

          <div className="space-y-4">
            <div className="flex items-center justify-center w-full">
              <label className="flex flex-col items-center justify-center w-full h-40 border-2 border-gray-300 border-dashed rounded-lg cursor-pointer bg-gray-50 hover:bg-gray-100">
                <div className="flex flex-col items-center justify-center pt-5 pb-6">
                  <PhotoIcon className="w-8 h-8 mb-2 text-gray-400" />
                  <p className="mb-1 text-sm text-gray-500">
                    <span className="font-semibold">Click to upload</span> event cover image
                  </p>
                  <p className="text-xs text-gray-500">PNG, JPG or JPEG (MAX. 3MB)</p>
                  <p className="text-xs text-gray-400 mt-1">Recommended 16:9 aspect ratio for best results</p>
                </div>
                <input
                  type="file"
                  data-testid="event-image-input"
                  className="hidden"
                  accept="image/*"
                  onChange={handleImageChange}
                />
              </label>
            </div>

            {previewImage && (
              <div className="mt-4">
                <img
                  src={previewImage}
                  alt="Preview"
                  className="w-full h-40 object-cover rounded-lg"
                />
              </div>
            )}
          </div>
        </div>

        {/* Organizer Information */}
        <div id="section-organizer" className="glass-card rounded-lg p-6 scroll-mt-6">
          <h2 className="text-lg font-semibold text-gray-900 mb-1">Organizer</h2>
          <p className="text-sm text-gray-500 mb-4">Who is responsible for this event?</p>

          <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
            <div>
              <label htmlFor="organizerName" className="block text-sm font-medium text-gray-700 mb-2">
                Organizer Name *
              </label>
              <input
                type="text"
                id="organizerName"
                name="organizerName"
                data-testid="event-organizer-name-input"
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
                data-testid="event-organizer-email-input"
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
                data-testid="event-organizer-phone-input"
                value={formData.organizerPhone}
                onChange={handleInputChange}
                className="form-input w-full px-3 py-2 rounded-lg"
                placeholder="+91 98765 43210"
              />
            </div>
          </div>
        </div>

        {/* Sticky Submit Bar */}
        <div className="sticky bottom-0 z-10 bg-white/90 backdrop-blur-sm border-t border-gray-200 -mx-4 px-4 py-3 md:rounded-lg md:border md:mx-0">
          <div className="flex justify-end space-x-3 max-w-4xl mx-auto">
            <button
              type="button"
              data-testid="event-cancel-button"
              onClick={() => navigate('/events')}
              className="inline-flex items-center justify-center min-h-[44px] px-4 rounded-lg border-2 border-ocean-600 text-ocean-600 hover:bg-ocean-600 hover:text-white transition-[colors,opacity,transform,shadow] duration-200 ease-out focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
            >
              Cancel
            </button>
            <button
              type="submit"
              data-testid="event-submit-button"
              disabled={isSubmitting}
              className="inline-flex items-center justify-center min-h-[44px] px-5 rounded-lg bg-gradient-to-b from-ocean-500 to-ocean-600 text-white hover:from-ocean-600 hover:to-ocean-700 transition-[colors,opacity,transform,shadow] duration-200 ease-out focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2 disabled:opacity-50 disabled:cursor-not-allowed active:scale-95"
            >
              {isSubmitting ? (
                <div className="flex items-center">
                  <div className="loading-wave"></div>
                  <div className="loading-wave"></div>
                  <div className="loading-wave"></div>
                  <span className="ml-2">Creating Event...</span>
                </div>
              ) : (
                'Create Event'
              )}
            </button>
          </div>
        </div>
      </form>
    </div>
  );
};

export default CreateEvent;