import React, { useEffect, useRef } from 'react';
import { createPortal } from 'react-dom';
import { X } from 'lucide-react';
import { cn } from '../../lib/utils';
import { trapFocus } from '../../utils/a11y';

/**
 * Drawer - Accessible slide-out panel with focus trap
 *
 * @param {boolean} isOpen - Whether drawer is visible
 * @param {Function} onClose - Called when drawer should close
 * @param {string} title - Drawer header title
 * @param {React.ReactNode} children - Drawer content
 * @param {'left'|'right'} position - Slide direction
 * @param {string} className - Additional classes for panel
 * @param {number} width - Panel width in pixels (default: 384 = w-96)
 */
export function Drawer({
  isOpen,
  onClose,
  title,
  children,
  position = 'right',
  className,
  width = 384,
}) {
  const drawerRef = useRef(null);
  const previousActiveElement = useRef(null);

  // Focus management and body scroll lock
  useEffect(() => {
    if (isOpen) {
      previousActiveElement.current = document.activeElement;
      document.body.style.overflow = 'hidden';
      // Focus drawer after animation
      const timer = setTimeout(() => {
        if (drawerRef.current) {
          drawerRef.current.focus();
        }
      }, 50);
      return () => clearTimeout(timer);
    } else {
      document.body.style.overflow = '';
      if (previousActiveElement.current?.focus) {
        previousActiveElement.current.focus();
      }
    }
  }, [isOpen]);

  // Escape key handler
  useEffect(() => {
    const handleKeyDown = (e) => {
      if (e.key === 'Escape' && isOpen) {
        onClose();
      }
    };
    document.addEventListener('keydown', handleKeyDown);
    return () => document.removeEventListener('keydown', handleKeyDown);
  }, [isOpen, onClose]);

  // Focus trap
  useEffect(() => {
    if (isOpen && drawerRef.current) {
      const cleanup = trapFocus(drawerRef.current);
      return cleanup;
    }
  }, [isOpen]);

  if (!isOpen) return null;

  const positionClasses = {
    left: 'left-0',
    right: 'right-0',
  };

  const content = (
    <div className="fixed inset-0 z-[var(--fc-layer-drawer)]" aria-modal="true" role="dialog">
      {/* Backdrop */}
      <div
        className="fixed inset-0 bg-black/40 backdrop-blur-sm transition-opacity"
        onClick={onClose}
        aria-hidden="true"
      />
      {/* Panel */}
      <div
        ref={drawerRef}
        tabIndex={-1}
        style={{ width: `${width}px`, maxWidth: '100vw' }}
        className={cn(
          'fixed top-0 h-full bg-white shadow-2xl overflow-y-auto',
          'transform transition-transform duration-300 ease-out',
          'motion-reduce:transition-none',
          positionClasses[position],
          className
        )}
      >
        {/* Header */}
        <div className="sticky top-0 z-10 flex items-center justify-between px-6 py-4 border-b border-gray-200 bg-white">
          {title && (
            <h2 className="text-lg font-semibold text-gray-900" id="drawer-title">
              {title}
            </h2>
          )}
          <button
            onClick={onClose}
            className="ml-auto p-2 rounded-lg text-gray-400 hover:text-gray-600 hover:bg-gray-100
                       focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500"
            aria-label="Close drawer"
          >
            <X className="w-5 h-5" />
          </button>
        </div>
        {/* Content */}
        <div className="p-6" aria-labelledby={title ? 'drawer-title' : undefined}>
          {children}
        </div>
      </div>
    </div>
  );

  return createPortal(content, document.body);
}

export default Drawer;
