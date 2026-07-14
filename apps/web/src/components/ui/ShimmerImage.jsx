import React from 'react';

// Stub: ShimmerImage was removed. Minimal placeholder with shimmer effect.
const ShimmerImage = ({ src, alt, className, fallbackSrc, ...rest }) => (
  <img
    src={src || fallbackSrc || '/default-avatar.svg'}
    alt={alt || ''}
    className={className}
    onError={(e) => { if (fallbackSrc && e.target.src !== fallbackSrc) e.target.src = fallbackSrc; }}
    {...rest}
  />
);

export default ShimmerImage;
