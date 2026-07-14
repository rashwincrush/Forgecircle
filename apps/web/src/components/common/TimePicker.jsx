import React from 'react';

// Stub: TimePicker was removed. Minimal placeholder to keep imports working.
const TimePicker = ({ value, onChange, label, name, id, disabled, className, ...rest }) => (
  <input
    type="time"
    id={id}
    name={name}
    value={value || ''}
    onChange={(e) => onChange?.(e.target.value)}
    disabled={disabled}
    className={`border border-gray-300 rounded-md px-3 py-2 text-sm ${className || ''}`}
    {...rest}
  />
);

export default TimePicker;
