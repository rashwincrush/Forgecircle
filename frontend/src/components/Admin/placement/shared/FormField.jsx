import React from 'react';

export default function FormField({
  label,
  name,
  required,
  children,
  hint,
  error,
  className = '',
}) {
  return (
    <div className={`space-y-1.5 ${className}`}>
      <label htmlFor={name} className="block text-sm font-medium text-gray-700">
        {label}
        {required && <span className="text-red-500 ml-1">*</span>}
      </label>
      {children}
      {hint && !error && <p className="text-xs text-gray-500">{hint}</p>}
      {error && <p className="text-xs text-red-600">{error}</p>}
    </div>
  );
}

export function FormInput({
  label,
  name,
  type = 'text',
  required,
  placeholder,
  hint,
  error,
  className = '',
  ...props
}) {
  return (
    <FormField label={label} name={name} required={required} hint={hint} error={error} className={className}>
      <input
        id={name}
        name={name}
        type={type}
        placeholder={placeholder}
        className={`w-full rounded-lg border-2 border-ocean-200 bg-white px-3 py-2 text-sm text-gray-900 placeholder-gray-400 transition-all focus:border-ocean-500 focus:ring-2 focus:ring-ocean-500 focus:ring-offset-1 focus:outline-none min-h-[44px] ${error ? 'border-red-300 focus:border-red-500 focus:ring-red-500' : ''}`}
        {...props}
      />
    </FormField>
  );
}

export function FormSelect({
  label,
  name,
  required,
  options,
  hint,
  error,
  className = '',
  placeholder,
  ...props
}) {
  return (
    <FormField label={label} name={name} required={required} hint={hint} error={error} className={className}>
      <select
        id={name}
        name={name}
        className={`w-full rounded-lg border-2 border-ocean-200 bg-white px-3 py-2 text-sm text-gray-900 transition-all focus:border-ocean-500 focus:ring-2 focus:ring-ocean-500 focus:ring-offset-1 focus:outline-none min-h-[44px] ${error ? 'border-red-300 focus:border-red-500 focus:ring-red-500' : ''}`}
        {...props}
      >
        {placeholder && (
          <option value="" disabled>
            {placeholder}
          </option>
        )}
        {options.map((option) => (
          <option key={option.value} value={option.value}>
            {option.label}
          </option>
        ))}
      </select>
    </FormField>
  );
}

export function FormTextarea({
  label,
  name,
  required,
  placeholder,
  hint,
  error,
  className = '',
  rows = 4,
  ...props
}) {
  return (
    <FormField label={label} name={name} required={required} hint={hint} error={error} className={className}>
      <textarea
        id={name}
        name={name}
        placeholder={placeholder}
        rows={rows}
        className={`w-full rounded-lg border-2 border-ocean-200 bg-white px-3 py-2 text-sm text-gray-900 placeholder-gray-400 transition-all focus:border-ocean-500 focus:ring-2 focus:ring-ocean-500 focus:ring-offset-1 focus:outline-none ${error ? 'border-red-300 focus:border-red-500 focus:ring-red-500' : ''}`}
        {...props}
      />
    </FormField>
  );
}

export function FormCheckbox({
  label,
  name,
  checked,
  onChange,
  hint,
  className = '',
  ...props
}) {
  return (
    <label className={`flex items-start gap-3 cursor-pointer ${className}`}>
      <input
        id={name}
        name={name}
        type="checkbox"
        checked={checked}
        onChange={onChange}
        className="mt-0.5 h-4 w-4 rounded border-2 border-ocean-300 text-ocean-600 focus:ring-ocean-500 focus:ring-offset-1"
        {...props}
      />
      <div className="space-y-0.5">
        <span className="text-sm font-medium text-gray-700">{label}</span>
        {hint && <p className="text-xs text-gray-500">{hint}</p>}
      </div>
    </label>
  );
}
