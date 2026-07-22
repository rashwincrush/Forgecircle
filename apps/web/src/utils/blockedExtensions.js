// Shared blocklist of dangerous file extensions that should never be uploaded
export const BLOCKED_EXTENSIONS = new Set([
  'exe', 'bat', 'cmd', 'sh', 'bash', 'ps1', 'scr', 'com', 'csh', 'zsh',
  'js', 'mjs', 'jar', 'war', 'class', 'dll', 'so', 'dylib', 'app',
  'vbs', 'vba', 'wsf', 'wsh', 'hta', 'msi', 'reg', 'inf',
  'php', 'phtml', 'php5', 'php7', 'phps', 'asp', 'aspx', 'jsp',
  'py', 'rb', 'pl', 'lua', 'sql', 'db', 'sqlite',
]);

export function isBlockedExtension(filename) {
  if (!filename || typeof filename !== 'string') return true;
  const ext = filename.split('.').filter(Boolean).pop()?.toLowerCase() || '';
  return BLOCKED_EXTENSIONS.has(ext);
}

// Robust file extension extraction
export function getFileExtension(filename) {
  if (!filename || typeof filename !== 'string') return 'bin';
  const parts = filename.split('.').filter(Boolean);
  if (parts.length < 2) return 'bin';
  return parts.pop().toLowerCase();
}
