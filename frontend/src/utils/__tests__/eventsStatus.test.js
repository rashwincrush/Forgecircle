import { computeEventTimelineFlags } from '../eventsStatus';

describe('computeEventTimelineFlags', () => {
  test('returns safe defaults for null event', () => {
    const result = computeEventTimelineFlags(null);
    expect(result).toEqual({
      startISO: null,
      endISO: null,
      eventStarted: false,
      eventEnded: false,
      statusLabel: 'Upcoming',
    });
  });

  test('returns safe defaults for undefined event', () => {
    const result = computeEventTimelineFlags(undefined);
    expect(result).toEqual({
      startISO: null,
      endISO: null,
      eventStarted: false,
      eventEnded: false,
      statusLabel: 'Upcoming',
    });
  });

  test('detects upcoming event (start in future)', () => {
    const futureStart = new Date(Date.now() + 86400000).toISOString(); // +1 day
    const futureEnd = new Date(Date.now() + 90000000).toISOString();
    const event = { start_date: futureStart, end_date: futureEnd };
    const result = computeEventTimelineFlags(event);
    expect(result.eventStarted).toBe(false);
    expect(result.eventEnded).toBe(false);
    expect(result.statusLabel).toBe('Upcoming');
  });

  test('detects ongoing event (start in past, end in future)', () => {
    const pastStart = new Date(Date.now() - 3600000).toISOString(); // -1 hour
    const futureEnd = new Date(Date.now() + 3600000).toISOString(); // +1 hour
    const event = { start_date: pastStart, end_date: futureEnd };
    const result = computeEventTimelineFlags(event);
    expect(result.eventStarted).toBe(true);
    expect(result.eventEnded).toBe(false);
    expect(result.statusLabel).toBe('Happening Now');
  });

  test('detects past event (end in past)', () => {
    const pastStart = new Date(Date.now() - 7200000).toISOString(); // -2 hours
    const pastEnd = new Date(Date.now() - 3600000).toISOString(); // -1 hour
    const event = { start_date: pastStart, end_date: pastEnd };
    const result = computeEventTimelineFlags(event);
    expect(result.eventStarted).toBe(true);
    expect(result.eventEnded).toBe(true);
    expect(result.statusLabel).toBe('Past');
  });

  test('prefers start_at over start_date', () => {
    const event = { start_at: '2025-01-01T00:00:00Z', end_date: '2025-01-02T00:00:00Z' };
    const result = computeEventTimelineFlags(event);
    expect(result.startISO).toBe('2025-01-01T00:00:00Z');
  });

  test('falls back to start_date when start_at missing', () => {
    const event = { start_date: '2025-01-01T00:00:00Z' };
    const result = computeEventTimelineFlags(event);
    expect(result.startISO).toBe('2025-01-01T00:00:00Z');
    expect(result.endISO).toBe('2025-01-01T00:00:00Z');
  });

  test('handles exact same-time boundary as started/ended', () => {
    const nowISO = new Date().toISOString();
    const event = { start_date: nowISO, end_date: nowISO };
    const result = computeEventTimelineFlags(event);
    // inclusive boundary: now >= start => started, now >= end => ended
    expect(result.eventStarted).toBe(true);
    expect(result.eventEnded).toBe(true);
  });
});
