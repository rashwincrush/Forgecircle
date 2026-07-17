import React, { forwardRef } from 'react';
import { MessageSquare, UserMinus, Loader2, Check, AlertCircle } from 'lucide-react';
import logger from '../../utils/logger';

// ============================================
// BUTTON VARIANT CLASSES
// ============================================

// Primary CTAs: solid primary (Connect, Message, key actions)
export const primaryButtonClasses = `
  inline-flex items-center justify-center gap-2 tap-target
  rounded-lg px-4 py-2.5 text-sm font-semibold
  bg-[var(--fc-primary)] text-[var(--fc-text-on-primary)] shadow-sm
  hover:bg-[var(--fc-primary-hover)]
  focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-primary)] focus-visible:ring-offset-2
  disabled:opacity-60 disabled:cursor-not-allowed disabled:hover:bg-[var(--fc-primary)]
  active:scale-[0.98] transition-all duration-150
`;

// Secondary CTAs: neutral surface (Cancel, secondary actions)
export const secondaryButtonClasses = `
  inline-flex items-center justify-center gap-2 tap-target
  rounded-lg px-4 py-2.5 text-sm font-semibold
  bg-[var(--fc-surface-soft)] text-[var(--fc-text-body)] border border-[var(--fc-border)]
  hover:bg-[var(--fc-border-soft)] hover:border-[var(--fc-border-strong)]
  focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-primary)] focus-visible:ring-offset-2
  disabled:opacity-60 disabled:cursor-not-allowed
  active:scale-[0.98] transition-all duration-150
`;

// Outline CTAs: transparent with border
export const outlineButtonClasses = `
  inline-flex items-center justify-center gap-2 tap-target
  rounded-lg px-4 py-2.5 text-sm font-semibold
  bg-transparent border border-[var(--fc-border)] text-[var(--fc-text-body)]
  hover:bg-[var(--fc-surface-soft)] hover:border-[var(--fc-border-strong)]
  focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-primary)] focus-visible:ring-offset-2
  disabled:opacity-60 disabled:cursor-not-allowed
  active:scale-[0.98] transition-all duration-150
`;

// Danger CTAs: red for destructive actions (semantic red kept in both themes on purpose)
export const dangerButtonClasses = `
  inline-flex items-center justify-center gap-2 tap-target
  rounded-lg px-4 py-2.5 text-sm font-semibold
  bg-[var(--fc-error)] text-[var(--fc-text-on-primary)] shadow-sm
  hover:bg-[var(--fc-error)]
  focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-error)] focus-visible:ring-offset-2
  disabled:opacity-60 disabled:cursor-not-allowed
  active:scale-[0.98] transition-all duration-150
`;

// Ghost CTAs: minimal styling
export const ghostButtonClasses = `
  inline-flex items-center justify-center gap-2 tap-target
  rounded-lg px-4 py-2.5 text-sm font-semibold
  bg-transparent text-[var(--fc-text-body)]
  hover:bg-[var(--fc-surface-soft)] hover:text-[var(--fc-text-heading)]
  focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-primary)] focus-visible:ring-offset-2
  disabled:opacity-60 disabled:cursor-not-allowed
  active:scale-[0.98] transition-all duration-150
`;

// Success state classes (semantic green kept in both themes on purpose)
const successClasses = `
  bg-[var(--fc-success)] text-[var(--fc-text-on-primary)] hover:bg-[var(--fc-success)]
  focus-visible:ring-[var(--fc-success)]
`;

// Error state classes (semantic red kept in both themes on purpose)
const errorClasses = `
  bg-[var(--fc-error)] text-[var(--fc-text-on-primary)] hover:bg-[var(--fc-error)]
  focus-visible:ring-[var(--fc-error)]
`;

// Size variants
const sizeClasses = {
  sm: 'px-3 py-1.5 text-xs min-h-[36px] min-w-[36px] gap-1.5',
  md: 'px-4 py-2.5 text-sm min-h-[44px]',
  lg: 'px-6 py-3 text-base min-h-[48px]',
};

// ============================================
// MAIN BUTTON COMPONENT
// ============================================

/**
 * Universal Button Component with full state coverage
 *
 * @param {object} props
 * @param {'primary'|'secondary'|'outline'|'danger'|'ghost'} props.variant - Button style variant
 * @param {'sm'|'md'|'lg'} props.size - Button size
 * @param {boolean} props.loading - Shows loading spinner and disables button
 * @param {boolean} props.success - Shows success state (green with checkmark)
 * @param {boolean} props.error - Shows error state (red with alert icon)
 * @param {string} props.loadingText - Text to show while loading
 * @param {string} props.successText - Text to show on success
 * @param {string} props.errorText - Text to show on error
 * @param {React.ReactNode} props.leftIcon - Icon to show on the left
 * @param {React.ReactNode} props.rightIcon - Icon to show on the right
 * @param {boolean} props.fullWidth - Makes button full width
 * @param {string} props.className - Additional CSS classes
 */
export const Button = forwardRef(function Button({
  variant = 'primary',
  size = 'md',
  loading = false,
  success = false,
  error = false,
  loadingText,
  successText,
  errorText,
  leftIcon,
  rightIcon,
  fullWidth = false,
  disabled = false,
  className = '',
  children,
  type = 'button',
  'aria-label': ariaLabel,
  ...props
}, ref) {
  // Determine which variant classes to use
  const variantClassMap = {
    primary: primaryButtonClasses,
    secondary: secondaryButtonClasses,
    outline: outlineButtonClasses,
    danger: dangerButtonClasses,
    ghost: ghostButtonClasses,
  };

  let baseClasses = variantClassMap[variant] || primaryButtonClasses;

  // Override with state-specific classes
  if (success) {
    baseClasses = baseClasses.replace(/bg-\w+-\d+/g, '').replace(/hover:bg-\w+-\d+/g, '') + ' ' + successClasses;
  } else if (error) {
    baseClasses = baseClasses.replace(/bg-\w+-\d+/g, '').replace(/hover:bg-\w+-\d+/g, '') + ' ' + errorClasses;
  }

  // Determine content based on state
  let content = children;
  let icon = leftIcon;

  if (loading) {
    icon = <Loader2 className="h-4 w-4 animate-spin" aria-hidden="true" />;
    content = loadingText || children;
  } else if (success) {
    icon = <Check className="h-4 w-4" aria-hidden="true" />;
    content = successText || children;
  } else if (error) {
    icon = <AlertCircle className="h-4 w-4" aria-hidden="true" />;
    content = errorText || children;
  }

  // Compute final class string
  const finalClasses = [
    baseClasses,
    sizeClasses[size] || sizeClasses.md,
    fullWidth ? 'w-full' : '',
    className,
  ].filter(Boolean).join(' ');

  // Determine aria attributes
  const ariaAttributes = {
    'aria-busy': loading ? 'true' : undefined,
    'aria-disabled': disabled || loading ? 'true' : undefined,
    'aria-label': ariaLabel,
  };

  return (
    <button
      ref={ref}
      type={type}
      disabled={disabled || loading}
      className={finalClasses}
      {...ariaAttributes}
      {...props}
    >
      {icon}
      {content && <span>{content}</span>}
      {rightIcon && !loading && !success && !error && rightIcon}
    </button>
  );
});

// ============================================
// SPECIALIZED BUTTON COMPONENTS
// ============================================

/**
 * Message Button - for initiating conversations
 */
export function MessageButton({ onClick, disabled, loading, className = '' }) {
  return (
    <Button
      variant="primary"
      onClick={onClick}
      disabled={disabled}
      loading={loading}
      loadingText="Opening…"
      leftIcon={!loading && <MessageSquare className="h-4 w-4" aria-hidden="true" />}
      className={className}
      aria-label="Send message"
    >
      Message
    </Button>
  );
}

/**
 * Remove Button - for destructive actions like removing connections
 */
export function RemoveButton({ onClick, disabled, loading, className = '' }) {
  return (
    <Button
      variant="danger"
      onClick={onClick}
      disabled={disabled}
      loading={loading}
      loadingText="Removing…"
      leftIcon={!loading && <UserMinus className="h-4 w-4" aria-hidden="true" />}
      // Solid red pill that keeps the same visual on hover
      className={`border border-[var(--fc-error)] bg-[var(--fc-error)] text-[var(--fc-text-on-primary)] hover:bg-[var(--fc-error)] hover:border-[var(--fc-error)] hover:text-[var(--fc-text-on-primary)] ${className}`}
      aria-label="Remove connection"
    >
      Remove
    </Button>
  );
}

/**
 * Connect Button - for sending connection requests
 */
export function ConnectButton({ onClick, disabled, loading, success, className = '' }) {
  return (
    <Button
      variant="primary"
      onClick={onClick}
      disabled={disabled}
      loading={loading}
      success={success}
      loadingText="Connecting…"
      successText="Request Sent"
      className={className}
      aria-label={success ? "Connection request sent" : "Send connection request"}
    >
      Connect
    </Button>
  );
}

/**
 * Submit Button - for form submissions
 */
export function SubmitButton({
  onClick,
  disabled,
  loading,
  success,
  error,
  children = 'Submit',
  loadingText = 'Submitting…',
  successText = 'Saved!',
  errorText = 'Failed',
  className = ''
}) {
  return (
    <Button
      type="submit"
      variant="primary"
      onClick={onClick}
      disabled={disabled}
      loading={loading}
      success={success}
      error={error}
      loadingText={loadingText}
      successText={successText}
      errorText={errorText}
      className={className}
    >
      {children}
    </Button>
  );
}

/**
 * Cancel Button - for canceling actions
 */
export function CancelButton({ onClick, disabled, className = '' }) {
  return (
    <Button
      variant="ghost"
      onClick={onClick}
      disabled={disabled}
      className={className}
    >
      Cancel
    </Button>
  );
}

/**
 * Icon Button - for icon-only buttons with proper accessibility
 */
export function IconButton({
  icon,
  onClick,
  disabled,
  loading,
  variant = 'ghost',
  size = 'md',
  'aria-label': ariaLabel,
  className = ''
}) {
  if (!ariaLabel) {
    logger.warn('IconButton requires an aria-label for accessibility');
  }

  return (
    <Button
      variant={variant}
      size={size}
      onClick={onClick}
      disabled={disabled}
      loading={loading}
      leftIcon={!loading && icon}
      className={`!p-2 ${className}`}
      aria-label={ariaLabel}
    />
  );
}

// ============================================
// LEGACY EXPORTS (for backward compatibility)
// ============================================

export function PrimaryButton({ className = '', children, loading, ...props }) {
  return (
    <Button
      variant="primary"
      loading={loading}
      className={className}
      {...props}
    >
      {children}
    </Button>
  );
}

export function SecondaryButton({ className = '', children, loading, ...props }) {
  return (
    <Button
      variant="secondary"
      loading={loading}
      className={className}
      {...props}
    >
      {children}
    </Button>
  );
}
