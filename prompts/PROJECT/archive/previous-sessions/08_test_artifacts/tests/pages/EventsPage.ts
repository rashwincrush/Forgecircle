import { Page, expect } from '@playwright/test';
import { BasePage } from './BasePage';
import { E2EEventData, E2ERsvpResponse } from '../factories/testData';

export class EventsPage extends BasePage {
  // Events listing elements
  get eventsList() {
    return this.page.locator('[data-testid="events-list"], .events-list');
  }

  get eventCard() {
    return this.page.locator('[data-testid="event-card"], .event-card');
  }

  get searchInput() {
    return this.page.locator('[data-testid="events-search-input"], #event-search');
  }

  get filterButton() {
    return this.page.locator('[data-testid="events-filter-button"], button:has-text("Filter")');
  }

  get createEventButton() {
    return this.page.locator('[data-testid="create-event-button"], button:has-text("Create Event")');
  }

  get rsvpButton() {
    return this.page.locator('[data-testid="rsvp-button"], button:has-text("RSVP")');
  }

  get attendButton() {
    return this.page.locator('[data-testid="attend-button"], button:has-text("Attend")');
  }

  get cancelRsvpButton() {
    return this.page.locator('[data-testid="cancel-rsvp-button"], button:has-text("Cancel RSVP")');
  }

  // Event creation form elements
  get eventTitleInput() {
    return this.page.locator('[data-testid="event-title-input"], #event-title, input[name="title"]');
  }

  get eventDescriptionInput() {
    return this.page.locator('[data-testid="event-description-input"], #event-description, textarea[name="description"]');
  }

  get eventLocationInput() {
    return this.page.locator('[data-testid="event-location-input"], #event-location');
  }

  get eventStartTimeInput() {
    return this.page.locator('[data-testid="event-start-time-input"], #start-time, input[name="start_time"]');
  }

  get eventEndTimeInput() {
    return this.page.locator('[data-testid="event-end-time-input"], #end-time, input[name="end_time"]');
  }

  get maxAttendeesInput() {
    return this.page.locator('[data-testid="max-attendees-input"], #max-attendees, input[name="max_attendees"]');
  }

  get eventTypeSelect() {
    return this.page.locator('[data-testid="event-type-select"], select[name="event_type"]');
  }

  get virtualCheckbox() {
    return this.page.locator('[data-testid="virtual-checkbox"], input[name="virtual"]');
  }

  get registrationRequiredCheckbox() {
    return this.page.locator('[data-testid="registration-required-checkbox"], input[name="registration_required"]');
  }

  get submitEventButton() {
    return this.page.locator('[data-testid="submit-event-button"], button[type="submit"]:has-text("Create Event")');
  }

  // RSVP form elements
  get rsvpMessageInput() {
    return this.page.locator('[data-testid="rsvp-message-input"], textarea[name="message"]');
  }

  get submitRsvpButton() {
    return this.page.locator('[data-testid="submit-rsvp-button"], button[type="submit"]:has-text("RSVP")');
  }

  // Event management elements
  get editEventButton() {
    return this.page.locator('[data-testid="edit-event-button"], button:has-text("Edit")');
  }

  get deleteEventButton() {
    return this.page.locator('[data-testid="delete-event-button"], button:has-text("Delete")');
  }

  get attendeesTab() {
    return this.page.locator('[data-testid="attendees-tab"], button:has-text("Attendees")');
  }

  get attendeeList() {
    return this.page.locator('[data-testid="attendee-list"], .attendee-list');
  }

  get attendeeRow() {
    return this.page.locator('[data-testid="attendee-row"], .attendee-row');
  }

  get removeAttendeeButton() {
    return this.page.locator('[data-testid="remove-attendee-button"], button:has-text("Remove")');
  }

  // Filters
  get eventTypeFilter() {
    return this.page.locator('[data-testid="event-type-filter"], select[name="event_type"]');
  }

  get dateFilter() {
    return this.page.locator('[data-testid="date-filter"], input[name="date"]');
  }

  get locationFilter() {
    return this.page.locator('[data-testid="location-filter"], select[name="location"]');
  }

  // Tabs
  get upcomingEventsTab() {
    return this.page.locator('[data-testid="upcoming-events-tab"], button:has-text("Upcoming")');
  }

  get pastEventsTab() {
    return this.page.locator('[data-testid="past-events-tab"], button:has-text("Past")');
  }

  get myEventsTab() {
    return this.page.locator('[data-testid="my-events-tab"], button:has-text("My Events")');
  }

  // Page methods
  async navigate() {
    await this.page.goto('/events');
    await this.waitForPageLoad();
  }

  async verifyEventsPage() {
    await expect(this.eventsList).toBeVisible({ timeout: 10_000 });
  }

  async searchEvents(query: string) {
    await this.searchInput.fill(query);
    await this.page.waitForTimeout(500); // Wait for search results
  }

  async clickCreateEvent() {
    await this.createEventButton.click();
    await this.waitForPageLoad();
  }

  async fillEventForm(eventData: E2EEventData) {
    await this.eventTitleInput.fill(eventData.title);
    await this.eventDescriptionInput.fill(eventData.description);
    await this.eventLocationInput.fill(eventData.location);
    
    // Format datetime for input fields
    const startDateTime = new Date(eventData.start_time).toISOString().slice(0, 16);
    const endDateTime = new Date(eventData.end_time).toISOString().slice(0, 16);
    
    await this.eventStartTimeInput.fill(startDateTime);
    await this.eventEndTimeInput.fill(endDateTime);
    
    if (await this.maxAttendeesInput.isVisible()) {
      await this.maxAttendeesInput.fill(eventData.max_attendees.toString());
    }
    
    if (await this.eventTypeSelect.isVisible()) {
      await this.eventTypeSelect.selectOption(eventData.event_type);
    }
    
    if (eventData.virtual && await this.virtualCheckbox.isVisible()) {
      await this.virtualCheckbox.check();
    }
    
    if (eventData.registration_required && await this.registrationRequiredCheckbox.isVisible()) {
      await this.registrationRequiredCheckbox.check();
    }
  }

  async submitEvent() {
    await this.submitEventButton.click();
    await this.page.waitForTimeout(2000);
  }

  async createEvent(eventData: E2EEventData) {
    await this.clickCreateEvent();
    await this.fillEventForm(eventData);
    await this.submitEvent();
    await this.waitForSuccessMessage();
  }

  async findEventByTitle(title: string) {
    return this.eventCard.locator(`:has-text("${title}")`);
  }

  async clickRsvpToEvent(eventTitle: string) {
    const eventCard = await this.findEventByTitle(eventTitle);
    await eventCard.locator(this.rsvpButton).click();
    await this.page.waitForTimeout(1000);
  }

  async fillRsvpForm(rsvpData: E2ERsvpResponse) {
    if (await this.rsvpMessageInput.isVisible()) {
      await this.rsvpMessageInput.fill(rsvpData.message || '');
    }
  }

  async submitRsvp() {
    await this.submitRsvpButton.click();
    await this.page.waitForTimeout(2000);
  }

  async rsvpToEvent(eventTitle: string, rsvpData?: E2ERsvpResponse) {
    await this.clickRsvpToEvent(eventTitle);
    if (rsvpData) {
      await this.fillRsvpForm(rsvpData);
    }
    await this.submitRsvp();
    await this.waitForSuccessMessage();
  }

  async cancelRsvp(eventTitle: string) {
    const eventCard = await this.findEventByTitle(eventTitle);
    await eventCard.locator(this.cancelRsvpButton).click();
    await this.page.waitForTimeout(1000);
  }

  async attendEvent(eventTitle: string) {
    const eventCard = await this.findEventByTitle(eventTitle);
    await eventCard.locator(this.attendButton).click();
    await this.page.waitForTimeout(1000);
  }

  async viewEventAttendees(eventTitle: string) {
    const eventCard = await this.findEventByTitle(eventTitle);
    await eventCard.locator(this.editEventButton).click();
    await this.attendeesTab.click();
    await this.waitForPageLoad();
  }

  async removeAttendee(attendeeName: string) {
    const attendeeRow = this.attendeeRow.locator(`:has-text("${attendeeName}")`);
    await attendeeRow.locator(this.removeAttendeeButton).click();
    await this.page.waitForTimeout(1000);
  }

  async deleteEvent(eventTitle: string) {
    const eventCard = await this.findEventByTitle(eventTitle);
    await eventCard.locator(this.deleteEventButton).click();
    
    // Handle confirmation dialog
    const confirmButton = this.page.locator('button:has-text("Confirm"), button:has-text("Delete")');
    if (await confirmButton.isVisible()) {
      await confirmButton.click();
    }
    
    await this.page.waitForTimeout(2000);
  }

  async viewUpcomingEvents() {
    await this.upcomingEventsTab.click();
    await this.waitForPageLoad();
  }

  async viewPastEvents() {
    await this.pastEventsTab.click();
    await this.waitForPageLoad();
  }

  async viewMyEvents() {
    await this.myEventsTab.click();
    await this.waitForPageLoad();
  }

  async filterByEventType(eventType: string) {
    await this.eventTypeFilter.selectOption(eventType);
    await this.page.waitForTimeout(500);
  }

  async filterByDate(date: string) {
    await this.dateFilter.fill(date);
    await this.page.waitForTimeout(500);
  }

  async filterByLocation(location: string) {
    await this.locationFilter.selectOption(location);
    await this.page.waitForTimeout(500);
  }

  // Verification methods
  async verifyEventExists(title: string) {
    const eventCard = await this.findEventByTitle(title);
    await expect(eventCard).toBeVisible();
  }

  async verifyEventNotExists(title: string) {
    const eventCard = await this.findEventByTitle(title);
    await expect(eventCard).not.toBeVisible();
  }

  async verifyRsvpStatus(eventTitle: string, status: string) {
    const eventCard = await this.findEventByTitle(eventTitle);
    await expect(eventCard.locator(`text=${status}`)).toBeVisible();
  }

  async verifyAttending(eventTitle: string) {
    const eventCard = await this.findEventByTitle(eventTitle);
    await expect(eventCard.locator(this.cancelRsvpButton)).toBeVisible();
  }

  async verifyNotAttending(eventTitle: string) {
    const eventCard = await this.findEventByTitle(eventTitle);
    await expect(eventCard.locator(this.rsvpButton)).toBeVisible();
  }

  async verifyAttendeeExists(attendeeName: string) {
    const attendeeRow = this.attendeeRow.locator(`:has-text("${attendeeName}")`);
    await expect(attendeeRow).toBeVisible();
  }

  async verifyAttendeeNotExists(attendeeName: string) {
    const attendeeRow = this.attendeeRow.locator(`:has-text("${attendeeName}")`);
    await expect(attendeeRow).not.toBeVisible();
  }

  // Utility methods
  async getEventCount() {
    return await this.eventCard.count();
  }

  async getAttendeeCount() {
    return await this.attendeeRow.count();
  }

  async getEventInfo(title: string) {
    const eventCard = await this.findEventByTitle(title);
    return {
      title: await eventCard.locator('.event-title, .title').textContent(),
      description: await eventCard.locator('.event-description, .description').textContent(),
      location: await eventCard.locator('.event-location, .location').textContent(),
      startTime: await eventCard.locator('.start-time, .time').textContent(),
      eventType: await eventCard.locator('.event-type, .type').textContent(),
      attendeeCount: await eventCard.locator('.attendee-count, .attendees').textContent(),
      rsvpStatus: await eventCard.locator('.rsvp-status, .status').textContent(),
    };
  }

  async getAttendeeInfo(attendeeName: string) {
    const attendeeRow = this.attendeeRow.locator(`:has-text("${attendeeName}")`);
    return {
      name: await attendeeRow.locator('.attendee-name, .name').textContent(),
      email: await attendeeRow.locator('.attendee-email, .email').textContent(),
      rsvpDate: await attendeeRow.locator('.rsvp-date, .date').textContent(),
      status: await attendeeRow.locator('.attendee-status, .status').textContent(),
    };
  }

  async openFilters() {
    if (await this.filterButton.isVisible()) {
      await this.filterButton.click();
      await this.page.waitForTimeout(500);
    }
  }

  async clearFilters() {
    const clearButton = this.page.locator('[data-testid="clear-filters"], button:has-text("Clear"), button:has-text("Reset")');
    if (await clearButton.isVisible()) {
      await clearButton.click();
      await this.page.waitForTimeout(500);
    }
  }

  async sortBy(option: string) {
    const sortSelect = this.page.locator('[data-testid="sort-select"], select[name="sort"]');
    if (await sortSelect.isVisible()) {
      await sortSelect.selectOption(option);
      await this.page.waitForTimeout(500);
    }
  }

  async loadMore() {
    const loadMoreButton = this.page.locator('[data-testid="load-more"], button:has-text("Load More")');
    if (await loadMoreButton.isVisible()) {
      await loadMoreButton.click();
      await this.page.waitForTimeout(1000);
    }
  }

  async shareEvent(eventTitle: string) {
    const eventCard = await this.findEventByTitle(eventTitle);
    const shareButton = eventCard.locator('[data-testid="share-event-button"], button:has-text("Share")');
    if (await shareButton.isVisible()) {
      await shareButton.click();
      await this.page.waitForTimeout(1000);
    }
  }

  async addToCalendar(eventTitle: string) {
    const eventCard = await this.findEventByTitle(eventTitle);
    const calendarButton = eventCard.locator('[data-testid="add-to-calendar-button"], button:has-text("Add to Calendar")');
    if (await calendarButton.isVisible()) {
      await calendarButton.click();
      await this.page.waitForTimeout(1000);
    }
  }
}
