const fs = require('fs');
const path = require('path');
const LOCALES_DIR = path.join(__dirname, '..', 'src', 'i18n', 'locales');
const LOCALES = ['en', 'hi', 'ar', 'ta', 'bn'];

// Placeholder macro: non-English locales default to the English string so the
// keys exist in every locale file. Native translations should be reviewed later.
const T = (en, hi = en, ar = en, ta = en, bn = en) => ({ en, hi, ar, ta, bn });

const K = {
  jobs: {
    // Header / actions
    myApplications: T('My Applications'),
    myJobAlerts: T('My Job Alerts'),
    postAJob: T('Post a Job'),
    matchingEducationAndExperience: T('Matching your education and experience'),

    // Search / filter UI
    searchAria: T('Search jobs'),
    clearSearch: T('Clear search'),
    toggleFilters: T('Toggle filters'),
    filters: T('Filters'),
    hideFilters: T('Hide Filters'),
    statusFilterAria: T('Status filter'),
    resetFilters: T('Reset filters'),
    matchMyEducation: T('Match my education'),
    skillsFilterLabel: T('Skills (comma-separated, e.g. React, Python)'),
    skillsFilterPlaceholder: T('Filter by skills...'),
    filterBySkills: T('Filter by skills'),

    // Filter option groups
    jobTypeAll: T('All Job Types'),
    fullTime: T('Full-Time'),
    partTime: T('Part-Time'),
    contract: T('Contract'),
    internship: T('Internship'),
    temporary: T('Temporary'),

    experienceAll: T('All Experience Levels'),
    entryLevel: T('Entry Level'),
    midLevel: T('Mid Level'),
    seniorLevel: T('Senior Level'),
    directorPlus: T('Director+'),

    salaryAll: T('All Salary Ranges'),
    salaryUpTo3L: T('Up to 3L'),
    salary3LTo6L: T('3L to 6L'),
    salary6LTo10L: T('6L to 10L'),
    salary10LTo15L: T('10L to 15L'),
    salaryAbove15L: T('Above 15L'),

    postedAnytime: T('Anytime'),
    postedToday: T('Today'),
    postedLastWeek: T('Last Week'),
    postedLastMonth: T('Last Month'),
    postedLast3Months: T('Last 3 Months'),

    // Status options
    statusAll: T('All statuses'),
    statusLive: T('Live'),
    statusPaused: T('Paused'),
    statusPendingApproval: T('Pending approval'),
    statusDisabled: T('Disabled'),
    statusRejected: T('Rejected'),

    // Filter aria labels
    filterBy: T('Filter by {{field}}'),
    jobTypeFilterLabel: T('Job Type'),
    experienceFilterLabel: T('Experience'),
    salaryRangeFilterLabel: T('Salary Range'),
    postedWithinFilterLabel: T('Posted Within'),

    // View / sort
    gridView: T('Grid view'),
    listView: T('List view'),
    refreshJobListings: T('Refresh job listings'),
    sortJobsAria: T('Sort jobs'),
    sortByNewest: T('Sort by Newest'),
    sortByOldest: T('Sort by Oldest'),
    deadlineSoonest: T('Deadline (Soonest)'),
    deadlineLatest: T('Deadline (Latest)'),
    titleAZ: T('Title (A-Z)'),
    titleZA: T('Title (Z-A)'),

    // Status legend
    statusLegend: T('Status legend:'),
    statusLiveDesc: T(' – visible to students & alumni, accepting applications;'),
    statusPendingApprovalDesc: T(' – waiting for admin review;'),
    statusPausedDesc: T(' – hidden from students, you can resume anytime;'),
    statusRejectedDesc: T(' – not visible, contact admin to re-submit.'),

    // Apply state legend
    applyLabel: T('Apply'),
    applyWithin: T(' = apply within ForgeCircle'),
    applyExternallyDesc: T(" = redirects to employer's site"),
    quickLinkLabel: T('Quick Link'),
    quickLinkDesc: T(' = external job posting'),
    closedLabel: T('Closed'),
    closedDesc: T(' = no longer accepting applications'),

    // Source headings
    campusPlacement: T('Campus Placement'),
    employerJobs: T('Employer Jobs'),
    alumniReferrals: T('Alumni / Referrals'),
    findYourNextOpportunity: T('Find Your Next Opportunity'),
    campusSubheading: T('Institution and Placement Cell opportunities linked to placement drives'),
    employerSubheading: T('Opportunities posted by verified employers'),
    alumniSubheading: T('Leads and referrals shared by alumni'),

    // Source presentation
    eyebrowAlumni: T('Alumni network'),
    badgeCommunity: T('Community-shared opportunities'),
    eyebrowPlacement: T('Placement opportunities'),
    eyebrowVerified: T('Verified employers'),
    eyebrowSearch: T('Opportunity search'),

    // Job card / list static strings
    companyLogo: T('Company logo'),
    logoFallback: T('Logo'),
    sharedBy: T('Shared by'),
    alumni: T('alumni'),
    shareJob: T('Share job'),
    quickLink: T('Quick link'),
    inApp: T('In-app'),
    placementDrive: T('Placement Drive'),
    externalListingNotice: T("External listing. You will be redirected to the employer's site to apply."),
    noDescription: T('No description provided.'),
    noSkillsListed: T('No specific skills listed'),
    skillsRequired: T('Skills required'),

    // Job card / list actions
    messageAlumni: T('Message Alumni'),
    askEmployer: T('Ask employer'),
    viewDetails: T('View details'),
    applyExternally: T('Apply Externally'),
    viewInstructions: T('View Instructions'),
    manageApplications: T('Manage applications'),
    acceptingApplications: T('Accepting applications'),
    applicationsClosed: T('Applications closed'),
    applicationSubmitted: T('Application submitted'),
    applyOnEmployerSite: T('Apply on employer site'),

    // Visibility dialog
    pauseListingConfirm: T('Pause this listing?'),
    resumeListingConfirm: T('Resume this listing?'),
    pauseListingBody: T('Applicants will no longer see Apply on this listing.'),
    resumeListingBody: T('This listing will become visible again to eligible candidates.'),
    pauseListing: T('Pause listing'),
    resumeListing: T('Resume listing'),

    // Toasts / notifications
    listingPaused: T('Listing paused.'),
    listingResumed: T('Listing resumed.'),
    failedToPauseListing: T('Failed to pause listing'),
    failedToResumeListing: T('Failed to resume listing'),
    connectionRequestFailed: T('Connection request failed. Please try again.'),
    failedToFetchJobs: T('Failed to fetch jobs.'),
    newJobPosted: T('A new job has been posted. Refresh to see the latest listings.'),
    jobListingUpdated: T('A job listing has been updated. Refresh to see the latest details.'),
    jobListingRemoved: T('A job listing has been removed. Refresh to update the list.'),
    loginToBookmark: T('Please login to bookmark jobs'),
    bookmarkLimitReached: T('You can only bookmark up to 3 jobs.'),
    bookmarkUpdateFailed: T('Failed to update bookmark: {{error}}'),
    listingsRefreshed: T('Job listings have been refreshed!'),
    employerNotApproved: T('Your employer profile is not approved. Please contact the admin to get approved.'),
    employerNotApprovedTooltip: T('Your employer profile is not approved. Please contact the admin.'),
    allFiltersCleared: T('All filters cleared'),

    // Empty state
    noJobsFoundTitle: T('No Jobs Found'),
    noJobsMatchEducation: T('No jobs match your education right now. Try turning off "Match my education" or clearing filters.'),
    adjustSearchFilters: T('Try adjusting your search or filters.'),
    clearAllFilters: T('Clear all filters'),
    createJobAlert: T('Create Job Alert'),
    browsePlacementDrives: T('Browse Placement Drives'),

    // Pagination
    paginationAria: T('Pagination'),
    previousPage: T('Go to previous page'),
    nextPage: T('Go to next page'),

    // Dynamic strings with interpolation / plurals
    salaryRange: T('₹{{min}} – ₹{{max}}'),
    salaryMinPlus: T('₹{{min}}+'),
    salaryUpTo: T('Up to ₹{{max}}'),
    deadline: T('Deadline: {{date}}'),
    driveTitle: T('Drive: {{title}}'),
    matchedEducation: T('Matched your education: {{label}}'),
    alumniWorkAtCompany: T('{{count}} alumni work at this company'),

    alumniHere: T('{{count}} alumni here'),
    alumniHere_one: T('{{count}} alumni here'),
    alumniHere_other: T('{{count}} alumni here'),

    applicantCount: T('{{count}} applicant'),
    applicantCount_one: T('{{count}} applicant'),
    applicantCount_other: T('{{count}} applicants'),

    opportunityCount: T('{{count}} opportunity'),
    opportunityCount_one: T('{{count}} opportunity'),
    opportunityCount_other: T('{{count}} opportunities'),

    showingOnPage: T('Showing {{count}} on this page'),
    pagination: T('Page {{current}} of {{total}}'),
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
