import React, { useState, useEffect, useRef } from 'react';
import { getProfileFieldTemplates } from '../../services/templateService';

/**
 * Renders a profile form dynamically from profile_field_templates rows.
 * Field types: text, email, number, select, multiselect, boolean, url, textarea, date, phone
 */
export default function DynamicProfileForm({ discipline = 'generic', initialValues = {}, onSubmit, onCancel }) {
  const [fields, setFields] = useState([]);
  const [values, setValues] = useState(initialValues);
  const [errors, setErrors] = useState({});
  const initialValuesRef = useRef(initialValues);

  useEffect(() => {
    getProfileFieldTemplates(discipline).then((data) => {
      setFields(data);
      const initial = initialValuesRef.current || {};
      const defaults = {};
      data.forEach((field) => {
        if (initial[field.field_key] !== undefined) {
          defaults[field.field_key] = initial[field.field_key];
        } else if (field.default_value && Object.keys(field.default_value).length > 0) {
          const stored = Object.values(field.default_value)[0];
          defaults[field.field_key] = stored;
        } else if (field.field_type === 'boolean') {
          defaults[field.field_key] = false;
        } else if (field.field_type === 'multiselect') {
          defaults[field.field_key] = [];
        } else {
          defaults[field.field_key] = '';
        }
      });
      setValues((prev) => ({ ...defaults, ...prev }));
    });
  }, [discipline]);

  const handleChange = (key, value) => {
    setValues((prev) => ({ ...prev, [key]: value }));
    setErrors((prev) => ({ ...prev, [key]: null }));
  };

  const validate = () => {
    const nextErrors = {};
    fields.forEach((field) => {
      if (field.is_required && !values[field.field_key]) {
        nextErrors[field.field_key] = `${field.label} is required`;
      }
      if (field.validation_rule?.pattern && values[field.field_key]) {
        const regex = new RegExp(field.validation_rule.pattern);
        if (!regex.test(values[field.field_key])) {
          nextErrors[field.field_key] = field.validation_rule.message || `${field.label} is invalid`;
        }
      }
    });
    setErrors(nextErrors);
    return Object.keys(nextErrors).length === 0;
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    if (validate()) {
      onSubmit?.(values);
    }
  };

  const renderInput = (field) => {
    const { field_key, field_type, label, placeholder, options } = field;
    const commonClass =
      'w-full rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-4 py-2.5 text-sm text-[var(--fc-text-heading)] focus:outline-none focus:ring-2 focus:ring-[var(--fc-primary)]';
    const optionsList = options || (field.validation_rule?.options ? field.validation_rule.options : []);
    const isRequired = field.is_required;
    const isInvalid = !!errors[field_key];
    const errorId = `${field_key}-error`;
    const inputProps = { required: isRequired, 'aria-invalid': isInvalid, 'aria-describedby': isInvalid ? errorId : undefined };
    const checkboxProps = { 'aria-required': isRequired, 'aria-invalid': isInvalid, 'aria-describedby': isInvalid ? errorId : undefined };

    switch (field_type) {
      case 'email':
        return (
          <input
            type="email"
            id={field_key}
            value={values[field_key] || ''}
            placeholder={placeholder}
            onChange={(e) => handleChange(field_key, e.target.value)}
            {...inputProps}
            className={commonClass}
          />
        );
      case 'number':
        return (
          <input
            type="number"
            id={field_key}
            value={values[field_key] || ''}
            placeholder={placeholder}
            onChange={(e) => handleChange(field_key, e.target.value)}
            {...inputProps}
            className={commonClass}
          />
        );
      case 'boolean':
        return (
          <input
            type="checkbox"
            id={field_key}
            checked={!!values[field_key]}
            onChange={(e) => handleChange(field_key, e.target.checked)}
            {...checkboxProps}
            className="h-5 w-5 rounded border-[var(--fc-border)] text-[var(--fc-primary)]"
          />
        );
      case 'url':
        return (
          <input
            type="url"
            id={field_key}
            value={values[field_key] || ''}
            placeholder={placeholder}
            onChange={(e) => handleChange(field_key, e.target.value)}
            {...inputProps}
            className={commonClass}
          />
        );
      case 'date':
        return (
          <input
            type="date"
            id={field_key}
            value={values[field_key] || ''}
            onChange={(e) => handleChange(field_key, e.target.value)}
            {...inputProps}
            className={commonClass}
          />
        );
      case 'textarea':
        return (
          <textarea
            id={field_key}
            value={values[field_key] || ''}
            placeholder={placeholder}
            onChange={(e) => handleChange(field_key, e.target.value)}
            {...inputProps}
            className={`${commonClass} min-h-[100px]`}
          />
        );
      case 'select':
        return (
          <select
            id={field_key}
            value={values[field_key] || ''}
            onChange={(e) => handleChange(field_key, e.target.value)}
            {...inputProps}
            className={commonClass}
          >
            <option value="">Select {label}</option>
            {optionsList.map((opt) => (
              <option key={opt} value={opt}>
                {opt}
              </option>
            ))}
          </select>
        );
      case 'multiselect':
        return (
          <select
            id={field_key}
            multiple
            value={Array.isArray(values[field_key]) ? values[field_key] : []}
            onChange={(e) => {
              const selected = Array.from(e.target.selectedOptions).map((o) => o.value);
              handleChange(field_key, selected);
            }}
            {...inputProps}
            className={`${commonClass} min-h-[100px]`}
          >
            {optionsList.map((opt) => (
              <option key={opt} value={opt}>
                {opt}
              </option>
            ))}
          </select>
        );
      case 'phone':
        return (
          <input
            type="tel"
            id={field_key}
            value={values[field_key] || ''}
            placeholder={placeholder}
            onChange={(e) => handleChange(field_key, e.target.value)}
            {...inputProps}
            className={commonClass}
          />
        );
      case 'text':
      default:
        return (
          <input
            type="text"
            id={field_key}
            value={values[field_key] || ''}
            placeholder={placeholder}
            onChange={(e) => handleChange(field_key, e.target.value)}
            {...inputProps}
            className={commonClass}
          />
        );
    }
  };

  if (fields.length === 0) {
    return (
      <div className="p-4 text-[var(--fc-text-muted)]">Loading discipline profile fields…</div>
    );
  }

  return (
    <form onSubmit={handleSubmit} className="space-y-5">
      {fields.map((field) => (
        <div key={field.field_key}>
          <label
            htmlFor={field.field_key}
            className="block text-sm font-semibold text-[var(--fc-text-heading)] mb-1"
          >
            {field.label}
            {field.is_required && <span className="text-[var(--fc-error)] ml-1">*</span>}
          </label>
          {renderInput(field)}
          {field.help_text && (
            <p className="mt-1 text-xs text-[var(--fc-text-muted)]">{field.help_text}</p>
          )}
          {errors[field.field_key] && (
            <p id={`${field.field_key}-error`} role="alert" className="mt-1 text-xs text-[var(--fc-error)]">{errors[field.field_key]}</p>
          )}
        </div>
      ))}
      <div className="flex gap-3 pt-2">
        <button type="submit" className="fc-btn-primary">
          Save Profile
        </button>
        {onCancel && (
          <button type="button" onClick={onCancel} className="fc-btn-secondary">
            Cancel
          </button>
        )}
      </div>
    </form>
  );
}
