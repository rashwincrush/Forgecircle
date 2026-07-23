import React from 'react';
import { sanitizeUrl } from '../../utils/sanitize';

/**
 * SafeLink — A wrapper around <a> that sanitizes the href to prevent
 * javascript:, data:, and other dangerous URL schemes.
 *
 * P1-SEC: Prevent XSS via user-controlled href attributes.
 *
 * Usage:
 * <SafeLink href={company.website} target="_blank" rel="noopener noreferrer">
 *   Visit Website
 * </SafeLink>
 *
 * If the URL is invalid/dangerous, the link is not rendered.
 */
export default function SafeLink({ href, children, ...rest }) {
  const { valid, url } = sanitizeUrl(href);

  if (!valid || !url) {
    // Render as plain text if URL is invalid/dangerous
    return <span className={rest.className}>{children}</span>;
  }

  return (
    <a href={url} {...rest}>
      {children}
    </a>
  );
}
