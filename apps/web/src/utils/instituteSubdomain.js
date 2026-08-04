/**
 * Institute subdomain resolver.
 * Resolves a hostname like `iitd.forgecircle.in` to an institute slug.
 * Also supports direct path-based routing: `/institute/:slug`.
 */

const ROOT_DOMAINS = [
  'forgecircle.in',
  'forgecircle.ai',
  'localhost',
  'forgecircle.edu',
];

/**
 * Extracts the institute slug from the current hostname.
 * Returns null if not on an institute subdomain.
 *
 * Examples:
 *   iitd.forgecircle.in → "iitd"
 *   forgecircle.in → null (root domain, no institute)
 *   localhost → null (dev mode)
 *   iitd.localhost → "iitd" (dev mode with subdomain)
 */
export function getInstituteSlugFromHostname(hostname = window.location.hostname) {
  // Check if this is a subdomain of any root domain
  for (const root of ROOT_DOMAINS) {
    if (hostname === root) return null;
    if (hostname.endsWith(`.${root}`)) {
      const subdomain = hostname.slice(0, -(`.${root}`.length));
      // Skip www, api, admin, app subdomains
      if (['www', 'api', 'admin', 'app', 'mail', 'cdn'].includes(subdomain)) return null;
      // Only single-level subdomains (no dots in subdomain)
      if (subdomain.includes('.')) return null;
      return subdomain;
    }
  }
  return null;
}

/**
 * Checks if the current page is an institute landing page.
 * True if either subdomain resolves OR the URL path starts with /institute/.
 */
export function isInstituteLandingPage(pathname = window.location.pathname) {
  if (getInstituteSlugFromHostname()) return true;
  return pathname.startsWith('/institute/');
}

/**
 * Gets the institute slug from either subdomain or path.
 * Priority: subdomain > path parameter.
 */
export function resolveInstituteSlug(pathname = window.location.pathname) {
  const subdomainSlug = getInstituteSlugFromHostname();
  if (subdomainSlug) return subdomainSlug;

  const match = pathname.match(/^\/institute\/([^/]+)/);
  if (match) return decodeURIComponent(match[1]);

  return null;
}
