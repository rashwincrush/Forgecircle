// Shared blocklist of dangerous file extensions that should never be uploaded
export const BLOCKED_EXTENSIONS = new Set([
  // Executables
  'exe', 'bat', 'cmd', 'sh', 'bash', 'ps1', 'scr', 'com', 'csh', 'zsh',
  'dll', 'so', 'dylib', 'app', 'lnk', 'pif', 'scf', 'url',
  // Scripts
  'js', 'mjs', 'cjs', 'vbs', 'vba', 'wsf', 'wsh', 'hta', 'py', 'rb', 'pl', 'lua',
  'php', 'phtml', 'php5', 'php7', 'phps', 'asp', 'aspx', 'jsp', 'jspx', 'cgi',
  'pyc', 'pyo', 'swf', 'xap',
  // Java
  'jar', 'war', 'class',
  // System/Config
  'msi', 'reg', 'inf', 'deb', 'rpm', 'dmg', 'pkg', 'appimage', 'elf',
  // Server config / secrets
  'env', 'htaccess', 'htpasswd',
  // SVG (can carry embedded JavaScript — XSS vector)
  'svg',
  // Linux desktop entry (can execute commands)
  'desktop',
  // Office Macros
  'docm', 'xlsm', 'pptm',
  // Archives (can contain executables)
  'iso', 'img', 'vhd', 'zip', 'rar', '7z', 'tar', 'gz', 'bz2',
  // Database
  'sql', 'db', 'sqlite',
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
