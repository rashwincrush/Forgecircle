import { useEffect, useRef } from 'react';

/**
 * Warns the user before closing/reloading the page if the form is dirty.
 * @param {boolean} isDirty - Whether the form has unsaved changes
 */
export function useBeforeUnload(isDirty) {
  const isDirtyRef = useRef(isDirty);

  useEffect(() => {
    isDirtyRef.current = isDirty;
  }, [isDirty]);

  useEffect(() => {
    const handler = (e) => {
      if (isDirtyRef.current) {
        e.preventDefault();
        e.returnValue = '';
      }
    };

    window.addEventListener('beforeunload', handler);
    return () => window.removeEventListener('beforeunload', handler);
  }, []);
}
