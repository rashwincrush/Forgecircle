/**
 * useZodForm.js
 *
 * Thin wrapper around react-hook-form's `useForm` that automatically wires up
 * the Zod resolver. Pass a Zod schema and (optionally) any additional
 * `useForm` options — the resolver is configured for you.
 *
 * Usage:
 *   import { loginSchema } from '../utils/validationSchemas';
 *   const { register, handleSubmit, formState: { errors } } = useZodForm(
 *     loginSchema,
 *     { mode: 'onBlur' }
 *   );
 *
 * This hook is purely additive — existing forms are unaffected and can adopt
 * it gradually during migration.
 */

import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';

/**
 * @param {import('zod').ZodTypeAny} schema - A Zod schema describing the form.
 * @param {import('react-hook-form').UseFormProps} [options] - Extra useForm
 *   options (mode, defaultValues, etc.). `resolver` is set automatically and
 *   should not be overridden.
 * @returns {import('react-hook-form').UseFormReturn} The react-hook-form
 *   instance bound to the Zod resolver.
 */
export function useZodForm(schema, options = {}) {
  return useForm({
    resolver: zodResolver(schema),
    ...options,
  });
}

export default useZodForm;
