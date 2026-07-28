/**
 * OpenTelemetry / W3C Trace Context initialization for the ForgeCircle web app.
 *
 * - Registers a WebTracerProvider with a StackContextManager.
 - Uses a console exporter in development and an OTLP/HTTP exporter when
 *   REACT_APP_OTEL_ENDPOINT is configured.
 * - Auto-instruments fetch() so Supabase, Edge, and REST calls carry traceparent.
 */
import { trace } from '@opentelemetry/api';
import { W3CTraceContextPropagator } from '@opentelemetry/core';
import { registerInstrumentations } from '@opentelemetry/instrumentation';
import { FetchInstrumentation } from '@opentelemetry/instrumentation-fetch';
import { Resource } from '@opentelemetry/resources';
import { ConsoleSpanExporter, SimpleSpanProcessor } from '@opentelemetry/sdk-trace-base';
import { OTLPTraceExporter } from '@opentelemetry/exporter-trace-otlp-http';
import { BatchSpanProcessor, WebTracerProvider } from '@opentelemetry/sdk-trace-web';

let initialized = false;

export function initTelemetry() {
  if (initialized) return;
  initialized = true;

  if (process.env.NODE_ENV === 'test') {
    // Do not initialize real telemetry in unit tests to avoid side effects.
    return;
  }

  const resource = new Resource({
    'service.name': process.env.REACT_APP_OTEL_SERVICE_NAME || 'forgecircle-web',
    'service.version': process.env.REACT_APP_VERSION || 'unknown',
    'deployment.environment': process.env.NODE_ENV || 'production',
  });

  const provider = new WebTracerProvider({
    resource,
  });

  if (process.env.REACT_APP_OTEL_ENDPOINT) {
    const otlpExporter = new OTLPTraceExporter({
      url: process.env.REACT_APP_OTEL_ENDPOINT,
      headers: process.env.REACT_APP_OTEL_HEADERS
        ? parseHeaders(process.env.REACT_APP_OTEL_HEADERS)
        : undefined,
    });
    // Batch spans for network efficiency; sendBeacon on page hide.
    provider.addSpanProcessor(new BatchSpanProcessor(otlpExporter));
  }

  if (process.env.NODE_ENV === 'development') {
    // Local visibility; safe because production locks down the console.
    provider.addSpanProcessor(new SimpleSpanProcessor(new ConsoleSpanExporter()));
  }

  provider.register({
    propagator: new W3CTraceContextPropagator(),
  });

  // Patch fetch() so every outbound request carries a traceparent header
  // and is recorded as a client span. This covers supabase-js, edge calls,
  // and direct fetch() usage.
  registerInstrumentations({
    instrumentations: [
      new FetchInstrumentation({
        propagateTraceHeaderCorsUrls: /.*/, // propagate to all origins
        clearTimingResources: true,
      }),
    ],
  });
}

function parseHeaders(raw) {
  try {
    return JSON.parse(raw);
  } catch {
    // Fallback: key=value pairs separated by commas.
    const headers = {};
    for (const part of raw.split(',')) {
      const [key, ...rest] = part.trim().split('=');
      if (key && rest.length) {
        headers[key.trim()] = rest.join('=').trim();
      }
    }
    return headers;
  }
}

// Convenience helper for manual spans in components / API helpers.
export function getTelemetryTracer() {
  return trace.getTracer('forgecircle-web');
}
