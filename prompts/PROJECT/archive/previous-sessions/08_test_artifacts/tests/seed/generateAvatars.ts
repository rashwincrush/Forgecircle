/**
 * Avatar Generation Utility
 * Generates SVG placeholder avatars with initials
 * No real photos - synthetic/illustrated avatars only
 */

import fs from 'fs';
import path from 'path';

interface AvatarConfig {
  initials: string;
  backgroundColor: string;
  textColor: string;
}

// Color palette for avatars (distinct, accessible colors)
const COLORS = [
  '#3B82F6', // Blue
  '#10B981', // Emerald
  '#8B5CF6', // Violet
  '#F59E0B', // Amber
  '#EF4444', // Red
  '#06B6D4', // Cyan
  '#EC4899', // Pink
  '#6366F1', // Indigo
];

function getRandomColor(): string {
  return COLORS[Math.floor(Math.random() * COLORS.length)];
}

function generateSVGAvatar(config: AvatarConfig): string {
  const { initials, backgroundColor, textColor } = config;
  
  return `<?xml version="1.0" encoding="UTF-8"?>
<svg width="200" height="200" viewBox="0 0 200 200" xmlns="http://www.w3.org/2000/svg">
  <rect width="200" height="200" fill="${backgroundColor}" rx="20"/>
  <text x="100" y="100" 
        font-family="Arial, sans-serif" 
        font-size="72" 
        font-weight="bold" 
        fill="${textColor}" 
        text-anchor="middle" 
        dominant-baseline="central">${initials}</text>
</svg>`;
}

function generateAvatarSVG(firstName: string, lastName: string): string {
  const initials = `${firstName.charAt(0)}${lastName.charAt(0)}`.toUpperCase();
  const backgroundColor = getRandomColor();
  const textColor = '#FFFFFF';
  
  return generateSVGAvatar({ initials, backgroundColor, textColor });
}

function generateCompanyLogoSVG(companyName: string): string {
  const initials = companyName
    .split(' ')
    .map(word => word.charAt(0))
    .join('')
    .toUpperCase()
    .substring(0, 3);
  
  const backgroundColor = getRandomColor();
  const textColor = '#FFFFFF';
  
  return generateSVGAvatar({ initials, backgroundColor, textColor });
}

function saveAvatarSVG(svg: string, filename: string, outputDir: string): void {
  const filePath = path.join(outputDir, filename);
  fs.writeFileSync(filePath, svg, 'utf-8');
  console.log(`[Avatar Gen] Saved: ${filename}`);
}

// Generate all avatars for E2E users
export function generateAllAvatars(outputDir: string, e2eRunId: string): void {
  console.log(`[Avatar Gen] Generating avatars for E2E_RUN_ID: ${e2eRunId}`);
  
  // Ensure output directory exists
  if (!fs.existsSync(outputDir)) {
    fs.mkdirSync(outputDir, { recursive: true });
  }
  
  // Student avatars
  const students = [
    { first: 'Arjun', last: 'Kumar' },
    { first: 'Priya', last: 'Sharma' },
    { first: 'Rahul', last: 'Verma' },
    { first: 'Sneha', last: 'Patel' },
    { first: 'Vikram', last: 'Singh' },
  ];
  
  students.forEach((student, index) => {
    const svg = generateAvatarSVG(student.first, student.last);
    saveAvatarSVG(svg, `student-${index}.svg`, outputDir);
  });
  
  // Alumni avatars
  const alumni = [
    { first: 'Ananya', last: 'Rao' },
    { first: 'Karthik', last: 'Nair' },
    { first: 'Divya', last: 'Menon' },
    { first: 'Aravind', last: 'Krishnan' },
    { first: 'Lakshmi', last: 'Iyer' },
  ];
  
  alumni.forEach((alum, index) => {
    const svg = generateAvatarSVG(alum.first, alum.last);
    saveAvatarSVG(svg, `alumni-${index}.svg`, outputDir);
  });
  
  // Employer avatars
  const employers = [
    { first: 'Rajesh', last: 'Mehta' },
    { first: 'Neha', last: 'Kapoor' },
    { first: 'Amit', last: 'Jain' },
    { first: 'Sunita', last: 'Agarwal' },
    { first: 'Vikas', last: 'Sharma' },
  ];
  
  employers.forEach((employer, index) => {
    const svg = generateAvatarSVG(employer.first, employer.last);
    saveAvatarSVG(svg, `employer-${index}.svg`, outputDir);
  });
  
  // Admin avatars
  const admins = [
    { first: 'System', last: 'Admin' },
    { first: 'Support', last: 'Admin' },
  ];
  
  admins.forEach((admin, index) => {
    const svg = generateAvatarSVG(admin.first, admin.last);
    saveAvatarSVG(svg, `admin-${index}.svg`, outputDir);
  });
  
  // Super admin avatar
  const superAdmin = { first: 'Super', last: 'Admin' };
  const saSvg = generateAvatarSVG(superAdmin.first, superAdmin.last);
  saveAvatarSVG(saSvg, 'superadmin-0.svg', outputDir);
  
  // Company logos
  const companies = [
    'TechCorp E2E',
    'DataInc E2E',
    'StartupXYZ E2E',
    'PendingCo',
    'RejectedCo',
  ];
  
  companies.forEach((company, index) => {
    const svg = generateCompanyLogoSVG(company);
    saveAvatarSVG(svg, `company-${index}.svg`, outputDir);
  });
  
  console.log(`[Avatar Gen] Generated ${students.length + alumni.length + employers.length + admins.length + 1 + companies.length} avatars`);
}

// CLI interface
if (require.main === module) {
  const e2eRunId = process.env.E2E_RUN_ID || 'e2e-test';
  const outputDir = process.env.AVATAR_OUTPUT_DIR || './tests/assets/avatars';
  generateAllAvatars(outputDir, e2eRunId);
}
