import { validateEventForm } from '../eventValidation';

const validFormData = {
  title: 'Test Event',
  description: 'A great event',
  date: new Date(Date.now() + 86400000).toISOString().split('T')[0], // tomorrow
  startTime: '10:00',
  endTime: '12:00',
  type: 'in-person',
  venue: 'Main Hall',
  address: '123 College Road',
  virtualLink: '',
  maxAttendees: '50',
  price: '',
  priceType: 'free',
  organizerName: 'John Doe',
  organizerEmail: 'john@example.com',
  organizerPhone: '',
  registrationDeadline: '',
};

describe('validateEventForm', () => {
  test('returns valid for complete correct form', () => {
    const result = validateEventForm(validFormData, 'admin');
    expect(result.isValid).toBe(true);
    expect(result.errors).toEqual({});
    expect(result.errorMessage).toBeNull();
  });

  test('requires title', () => {
    const result = validateEventForm({ ...validFormData, title: '' }, 'admin');
    expect(result.isValid).toBe(false);
    expect(result.errors.title).toBe('Event title is required');
  });

  test('requires description', () => {
    const result = validateEventForm({ ...validFormData, description: '   ' }, 'admin');
    expect(result.isValid).toBe(false);
    expect(result.errors.description).toBe('Description is required');
  });

  test('requires date', () => {
    const result = validateEventForm({ ...validFormData, date: '' }, 'admin');
    expect(result.isValid).toBe(false);
    expect(result.errors.date).toBe('Date is required');
  });

  test('requires start time', () => {
    const result = validateEventForm({ ...validFormData, startTime: '' }, 'admin');
    expect(result.isValid).toBe(false);
    expect(result.errors.startTime).toBe('Start time is required');
  });

  test('requires end time', () => {
    const result = validateEventForm({ ...validFormData, endTime: '' }, 'admin');
    expect(result.isValid).toBe(false);
    expect(result.errors.endTime).toBe('End time is required');
  });

  test('requires venue for in-person', () => {
    const result = validateEventForm({ ...validFormData, venue: '' }, 'admin');
    expect(result.isValid).toBe(false);
    expect(result.errors.venue).toBe('Venue name is required');
  });

  test('requires address for in-person', () => {
    const result = validateEventForm({ ...validFormData, address: '' }, 'admin');
    expect(result.isValid).toBe(false);
    expect(result.errors.address).toBe('Address is required');
  });

  test('requires virtual link for virtual events', () => {
    const virtual = { ...validFormData, type: 'virtual', venue: '', address: '', virtualLink: '' };
    const result = validateEventForm(virtual, 'admin');
    expect(result.isValid).toBe(false);
    expect(result.errors.virtualLink).toBe('Virtual meeting link is required');
  });

  test('requires maxAttendees', () => {
    const result = validateEventForm({ ...validFormData, maxAttendees: '' }, 'admin');
    expect(result.isValid).toBe(false);
    expect(result.errors.maxAttendees).toBe('Maximum attendees is required');
  });

  test('maxAttendees must be at least 1', () => {
    const result = validateEventForm({ ...validFormData, maxAttendees: '0' }, 'admin');
    expect(result.isValid).toBe(false);
    expect(result.errors.maxAttendees).toBe('Maximum attendees must be at least 1');
  });

  test('maxAttendees must be a number', () => {
    const result = validateEventForm({ ...validFormData, maxAttendees: 'abc' }, 'admin');
    expect(result.isValid).toBe(false);
    expect(result.errors.maxAttendees).toBe('Maximum attendees must be a valid number');
  });

  test('paid events require valid price', () => {
    const result = validateEventForm({ ...validFormData, priceType: 'paid', price: '-10' }, 'admin');
    expect(result.isValid).toBe(false);
    expect(result.errors.price).toBe('Price must be a valid number for paid events');
  });

  test('requires organizer name', () => {
    const result = validateEventForm({ ...validFormData, organizerName: '' }, 'admin');
    expect(result.isValid).toBe(false);
    expect(result.errors.organizerName).toBe('Organizer name is required');
  });

  test('requires organizer email', () => {
    const result = validateEventForm({ ...validFormData, organizerEmail: '' }, 'admin');
    expect(result.isValid).toBe(false);
    expect(result.errors.organizerEmail).toBe('Organizer email is required');
  });

  test('date cannot be in the past', () => {
    const yesterday = new Date(Date.now() - 86400000).toISOString().split('T')[0];
    const result = validateEventForm({ ...validFormData, date: yesterday }, 'admin');
    expect(result.isValid).toBe(false);
    expect(result.errors.date).toBe('Event date cannot be in the past');
  });

  test('registration deadline must be before event date', () => {
    const tomorrow = new Date(Date.now() + 86400000).toISOString().split('T')[0];
    const dayAfter = new Date(Date.now() + 172800000).toISOString().split('T')[0];
    const result = validateEventForm(
      { ...validFormData, date: tomorrow, registrationDeadline: dayAfter },
      'admin'
    );
    expect(result.isValid).toBe(false);
    expect(result.errors.registrationDeadline).toBe('Registration deadline must be before the event date');
  });

  test('end time must be after start time', () => {
    const result = validateEventForm({ ...validFormData, startTime: '14:00', endTime: '09:00' }, 'admin');
    expect(result.isValid).toBe(false);
    expect(result.errors.endTime).toBe('End time must be after start time');
  });

  test('builds single-error message', () => {
    const result = validateEventForm({ ...validFormData, title: '' }, 'admin');
    expect(result.errorMessage).toBe('Event title is required');
  });

  test('builds multi-error message for 2-3 errors', () => {
    const result = validateEventForm({ ...validFormData, title: '', description: '' }, 'admin');
    expect(result.errorMessage).toContain('Please fix the following:');
  });

  test('builds count message for >3 errors', () => {
    const bad = { ...validFormData, title: '', description: '', date: '', startTime: '', endTime: '' };
    const result = validateEventForm(bad, 'admin');
    expect(result.errorMessage).toMatch(/Please fix \d+ errors/);
  });
});
