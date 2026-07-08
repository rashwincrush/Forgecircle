import React, { useState } from 'react';
import { Eye, EyeOff, Copy, Check } from 'lucide-react';
import { cn } from '../../lib/utils';

/**
 * MaskedToken - Displays sensitive tokens/keys with show/hide and copy
 *
 * @param {string} value - The token/value to display
 * @param {string} label - Label above the token
 * @param {number} visibleChars - Characters to show at start/end when masked
 * @param {string} className - Additional classes
 */
export function MaskedToken({
  value = '',
  label = 'Token',
  visibleChars = 4,
  className,
}) {
  const [isVisible, setIsVisible] = useState(false);
  const [copied, setCopied] = useState(false);

  if (!value) return null;

  const maskValue = (val) => {
    if (val.length <= visibleChars * 2 + 3) return '•'.repeat(val.length);
    return `${val.slice(0, visibleChars)}${'•'.repeat(val.length - visibleChars * 2)}${val.slice(-visibleChars)}`;
  };

  const handleCopy = async () => {
    try {
      await navigator.clipboard.writeText(value);
      setCopied(true);
      setTimeout(() => setCopied(false), 2000);
    } catch (err) {
      // Fallback: silently fail
    }
  };

  const displayValue = isVisible ? value : maskValue(value);

  return (
    <div className={cn('w-full', className)}>
      {label && (
        <label className="block text-sm font-medium text-gray-700 mb-1">
          {label}
        </label>
      )}
      <div className="flex items-center gap-2">
        <code
          className={cn(
            'flex-1 px-3 py-2 bg-gray-50 border border-gray-200 rounded-lg',
            'text-sm font-mono text-gray-800 select-all',
            'break-all min-h-[40px] flex items-center'
          )}
          aria-label={`${label} ${isVisible ? 'visible' : 'masked'}`}
        >
          {displayValue}
        </code>
        <button
          type="button"
          onClick={() => setIsVisible((v) => !v)}
          className="p-2 rounded-lg text-gray-500 hover:text-gray-700 hover:bg-gray-100
                     focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500
                     transition-colors"
          aria-label={isVisible ? 'Hide token' : 'Show token'}
          title={isVisible ? 'Hide' : 'Show'}
        >
          {isVisible ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
        </button>
        <button
          type="button"
          onClick={handleCopy}
          className="p-2 rounded-lg text-gray-500 hover:text-gray-700 hover:bg-gray-100
                     focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500
                     transition-colors"
          aria-label="Copy token"
          title="Copy"
        >
          {copied ? <Check className="w-4 h-4 text-green-600" /> : <Copy className="w-4 h-4" />}
        </button>
      </div>
    </div>
  );
}

export default MaskedToken;
