import { useState, useCallback } from 'react';
import { cn } from '../../lib/utils';

/**
 * Image with CSS shimmer placeholder and smooth fade-in.
 * Pure frontend — no external deps.
 */
export default function ShimmerImage({
  src,
  alt = '',
  className,
  containerClassName,
  fallbackIcon: FallbackIcon,
  onError,
  ...imgProps
}) {
  const [loaded, setLoaded] = useState(false);
  const [error, setError] = useState(false);

  const handleLoad = useCallback(() => {
    setLoaded(true);
  }, []);

  const handleError = useCallback(() => {
    setError(true);
    setLoaded(true);
    onError?.();
  }, [onError]);

  if (error && FallbackIcon) {
    return (
      <div className={cn('flex items-center justify-center bg-gray-50', containerClassName)}>
        <FallbackIcon className="w-10 h-10 text-gray-200" />
      </div>
    );
  }

  return (
    <div className={cn('relative overflow-hidden', containerClassName)}>
      {/* Shimmer skeleton */}
      {!loaded && (
        <div className="absolute inset-0 animate-shimmer bg-gradient-to-r from-gray-100 via-gray-200 to-gray-100 bg-[length:200%_100%]" />
      )}
      <img
        src={src}
        alt={alt}
        className={cn(
          'w-full h-full object-cover transition-opacity duration-500',
          loaded ? 'opacity-100' : 'opacity-0',
          className
        )}
        onLoad={handleLoad}
        onError={handleError}
        {...imgProps}
      />
    </div>
  );
}
