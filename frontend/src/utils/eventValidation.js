/**
 * Pure validation utility for event create/edit forms.
 * Extracted from CreateEvent.js for testability and reuse.
 */

export function validateEventForm(formData, userRole) {
  const errors = {};

  if (!formData.title?.trim()) errors.title = 'Event title is required';
  if (!formData.description?.trim()) errors.description = 'Description is required';
  if (!formData.date) errors.date = 'Date is required';
  if (!formData.startTime) errors.startTime = 'Start time is required';
  if (!formData.endTime) errors.endTime = 'End time is required';

  if (formData.type === 'in-person') {
    if (!formData.venue?.trim()) errors.venue = 'Venue name is required';
    if (!formData.address?.trim()) errors.address = 'Address is required';
  }
  if (formData.type === 'virtual' && !formData.virtualLink?.trim()) {
    errors.virtualLink = 'Virtual meeting link is required';
  }

  if (!formData.maxAttendees || formData.maxAttendees.toString().trim() === '') {
    errors.maxAttendees = 'Maximum attendees is required';
  } else {
    const maxAttendeesNum = parseInt(formData.maxAttendees, 10);
    if (isNaN(maxAttendeesNum)) {
      errors.maxAttendees = 'Maximum attendees must be a valid number';
    } else if (maxAttendeesNum < 1) {
      errors.maxAttendees = 'Maximum attendees must be at least 1';
    }
  }

  const priceNum = parseFloat(formData.price);
  if (formData.priceType === 'paid' && (isNaN(priceNum) || priceNum < 0)) {
    errors.price = 'Price must be a valid number for paid events';
  }

  if (!formData.organizerName?.trim()) errors.organizerName = 'Organizer name is required';
  if (!formData.organizerEmail?.trim()) errors.organizerEmail = 'Organizer email is required';

  if (formData.date) {
    const eventDate = new Date(formData.date);
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    if (!isNaN(eventDate.getTime()) && eventDate < today) {
      errors.date = 'Event date cannot be in the past';
    }
  }

  if (formData.registrationDeadline && formData.date) {
    const deadline = new Date(formData.registrationDeadline);
    const eventDate = new Date(formData.date);
    if (!isNaN(deadline.getTime()) && !isNaN(eventDate.getTime()) && deadline > eventDate) {
      errors.registrationDeadline = 'Registration deadline must be before the event date';
    }
  }

  if (formData.startTime && formData.endTime) {
    const start = new Date(`2000-01-01T${formData.startTime}`);
    const end = new Date(`2000-01-01T${formData.endTime}`);
    if (!isNaN(start.getTime()) && !isNaN(end.getTime()) && end <= start) {
      errors.endTime = 'End time must be after start time';
    }
  }

  const errorList = Object.values(errors);
  let errorMessage = null;
  if (errorList.length === 1) {
    errorMessage = errorList[0];
  } else if (errorList.length > 1 && errorList.length <= 3) {
    errorMessage = `Please fix the following: ${errorList.join(', ')}`;
  } else if (errorList.length > 3) {
    errorMessage = `Please fix ${errorList.length} errors marked in the form`;
  }

  return {
    isValid: Object.keys(errors).length === 0,
    errors,
    errorMessage,
  };
}
