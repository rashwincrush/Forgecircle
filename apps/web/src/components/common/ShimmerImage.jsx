import React, { useState } from 'react';

export default function ShimmerImage({
  src,
  alt = '',
  containerClassName = '',
  className = '',
  loading = 'lazy',
  ...rest
}) {
  const [loaded, setLoaded] = useState(false);
  const [errored, setErrored] = useState(false);

  return (
    <div className={`relative overflow-hidden bg-slate-200 ${containerClassName}`}>
      {!loaded && !errored && (
        <div className="absolute inset-0 animate-pulse bg-gradient-to-r from-slate-200 via-slate-100 to-slate-200" />
      )}
      {errored ? (
        <div className="absolute inset-0 flex items-center justify-center text-slate-400 text-xs">
          Failed to load
        </div>
      ) : (
        <img
          src={src}
          alt={alt}
          loading={loading}
          onLoad={() => setLoaded(true)}
          onError={() => setErrored(true)}
          className={`w-full h-full object-cover ${loaded ? 'opacity-100' : 'opacity-0'} transition-opacity duration-300 ${className}`}
          {...rest}
        />
      )}
    </div>
  );
}
