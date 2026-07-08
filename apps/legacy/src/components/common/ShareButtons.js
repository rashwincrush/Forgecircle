import React, { useState } from 'react';
import { X, Facebook, Linkedin, Link, Check } from 'lucide-react';
import { SOCIAL_ENABLED, ENABLE_PLATFORMS } from '../../constants/social';

const ShareButtons = ({ url, title }) => {
  const [copied, setCopied] = useState(false);

  const platforms = {
    twitter: `https://twitter.com/intent/tweet?url=${encodeURIComponent(url)}&text=${encodeURIComponent(title)}`,
    facebook: `https://www.facebook.com/sharer/sharer.php?u=${encodeURIComponent(url)}`,
    linkedin: `https://www.linkedin.com/sharing/share-offsite/?url=${encodeURIComponent(url)}`,
  };

  const handleCopy = () => {
    navigator.clipboard.writeText(url).then(() => {
      setCopied(true);
      setTimeout(() => setCopied(false), 2000);
    });
  };

  if (!SOCIAL_ENABLED) return null;

  return (
    <div className="flex items-center gap-3">
      <span className="text-sm font-medium text-gray-600">Share:</span>
      <div className="flex items-center gap-2">
        {ENABLE_PLATFORMS.twitter !== false && (
          <a
            href={platforms.twitter}
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex items-center justify-center w-9 h-9 rounded-full bg-gray-100 text-gray-500 hover:bg-gray-800 hover:text-white transition-colors"
            title="Share on X"
          >
            <X className="w-[18px] h-[18px]" />
          </a>
        )}
        {ENABLE_PLATFORMS.facebook !== false && (
          <a
            href={platforms.facebook}
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex items-center justify-center w-9 h-9 rounded-full bg-gray-100 text-gray-500 hover:bg-blue-50 hover:text-blue-600 transition-colors"
            title="Share on Facebook"
          >
            <Facebook className="w-[18px] h-[18px]" />
          </a>
        )}
        {ENABLE_PLATFORMS.linkedin !== false && (
          <a
            href={platforms.linkedin}
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex items-center justify-center w-9 h-9 rounded-full bg-gray-100 text-gray-500 hover:bg-indigo-50 hover:text-indigo-600 transition-colors"
            title="Share on LinkedIn"
          >
            <Linkedin className="w-[18px] h-[18px]" />
          </a>
        )}
        <button
          onClick={handleCopy}
          className="inline-flex items-center justify-center w-9 h-9 rounded-full bg-gray-100 text-gray-500 hover:bg-gray-200 hover:text-gray-700 transition-colors"
          title="Copy link"
        >
          {copied ? <Check className="w-[18px] h-[18px] text-green-600" /> : <Link className="w-[18px] h-[18px]" />}
        </button>
      </div>
    </div>
  );
};

export default ShareButtons;
