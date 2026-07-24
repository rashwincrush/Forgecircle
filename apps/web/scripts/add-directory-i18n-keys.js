const fs = require('fs');
const path = require('path');
const LOCALES_DIR = path.join(__dirname, '..', 'src', 'i18n', 'locales');
const LOCALES = ['en', 'hi', 'ar', 'ta', 'bn'];

// Placeholder macro: non-English locales default to the English string so the
// keys exist in every locale file. Native translations should be reviewed later.
const T = (en, hi = en, ar = en, ta = en, bn = en) => ({ en, hi, ar, ta, bn });

const K = {
  directory: {
    // Page header
    alumniNetwork: T('Alumni Network'),
    subtitle: T('Find alumni, mentors, and trusted professional connections across batches, roles, companies, and locations.'),
    shareDirectory: T('Share directory'),
    shareDirectoryAria: T('Share directory'),
    inviteAlumni: T('Invite alumni'),
    inviteAlumniAria: T('Invite alumni'),

    // View switcher
    directoryView: T('Directory view'),
    tabDirectory: T('Directory'),
    tabMyConnections: T('My Connections'),
    tabFavorites: T('Favorites'),

    // Favorites
    favoritesLoadErrorTitle: T("Couldn't load favorites"),
    noFavoritesTitle: T('No favorites yet'),
    noFavoritesDescription: T('Browse the directory and tap the bookmark icon on any profile to save it here for quick access.'),
    browseDirectory: T('Browse Directory'),

    // Student notice
    studentNoticeTitle: T('This directory shows approved member profiles that are visible in the Alumni Network.'),
    studentNoticeBody: T('As a current student, your profile will appear here after you become an alumnus and your details are approved for the directory.'),

    // Search / filters
    searchByPlaceholder: T('Search name, company, skill, location...'),
    searchAria: T('Search directory'),
    openFilters: T('Open filters'),
    resultCount: T('{{count}} alumni shown'),
    resultCount_one: T('{{count}} alumnus shown'),
    resultCount_other: T('{{count}} alumni shown'),
    viewMode: T('View mode'),
    grid: T('Grid'),
    list: T('List'),
    sortBy: T('Sort alumni'),
    sortNameAsc: T('Name A to Z'),
    sortNameDesc: T('Name Z to A'),
    sortGraduationNewest: T('Graduation newest'),
    sortGraduationOldest: T('Graduation oldest'),

    // Active filter chips
    activeFilters: T('Active filters:'),
    mentorsOnlyChip: T('Mentors only'),
    removeMentorsOnlyFilter: T('Remove mentors only filter'),
    batchChip: T('Batch: {{year}}'),
    removeBatchFilter: T('Remove batch {{year}} filter'),
    removeFilter: T('Remove {{value}} filter'),
    connectionStateConnected: T('Connected'),
    connectionStateOpen: T('Open to connect'),
    connectionStateIncoming: T('Incoming request'),
    connectionStateSent: T('Request sent'),
    clearAll: T('Clear all'),

    // Error / empty
    errorTitle: T('Unable to load directory'),
    errorDescription: T('We encountered an error while loading the alumni directory. Please try again.'),
    noMembersTitle: T('No members found'),
    noMembersAdmin: T('No profiles match the current filters. Try adjusting your search or filters.'),
    noMembersStudent: T('No matching profiles found. As a current student, your profile will appear here after you become an alumnus and your details are approved.'),
    noMembersAlumni: T('No approved profiles found. Profiles appear here after admin approval.'),

    // Partial results filter description pieces
    filterDescriptionSearch: T('search: "{{term}}"'),
    filterDescriptionMentors: T('mentors only'),
    filterDescriptionBatch: T('batch: {{years}}'),
    filterDescriptionDepartment: T('department: {{departments}}'),
    filterDescriptionDegree: T('degree: {{degrees}}'),
    filterDescriptionLocation: T('location: {{locations}}'),

    // Pagination
    page: T('Page'),
    pageOf: T('/ {{total}}'),

    // Mobile filter drawer
    filterOptions: T('Filter options'),
    closeFilters: T('Close filters'),
    showResults: T('Show results'),

    // Access restrictions
    employerAccessDenied: T('You do not have access to this directory with an employer account.'),
    accessRestrictedTitle: T('Access restricted'),
    accessRestrictedBody: T('Your account is currently restricted. Please contact an administrator for assistance.'),
  },
};

let total = 0;
for (const loc of LOCALES) {
  const fp = path.join(LOCALES_DIR, `${loc}.json`);
  const c = JSON.parse(fs.readFileSync(fp, 'utf8'));
  let n = 0;
  for (const [ns, keys] of Object.entries(K)) {
    if (!c[ns]) c[ns] = {};
    for (const [k, tr] of Object.entries(keys)) {
      if (!c[ns][k]) {
        c[ns][k] = tr[loc];
        n++;
      }
    }
  }
  fs.writeFileSync(fp, JSON.stringify(c, null, 2) + '\n', 'utf8');
  console.log(`✅ ${loc}: +${n}`);
  total += n;
}
console.log(`Total: ${total}`);
