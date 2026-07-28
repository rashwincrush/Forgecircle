/**
 * validationSchemas.js
 *
 * Centralized Zod validation schemas for the most critical ForgeCircle forms.
 * These schemas are the canonical source of truth for field-level validation
 * rules and are intended to be consumed via the `useZodForm` hook
 * (see src/hooks/useZodForm.js).
 *
 * Existing forms are NOT modified — they can migrate to these schemas
 * gradually. This module is purely additive.
 *
 * Exports:
 *   - Zod schema objects (loginSchema, registrationSchema, passwordResetSchema,
 *     groupCreationSchema, jobPostingSchema)
 *   - Inferred types via `z.infer` (LoginInput, RegistrationInput,
 *     PasswordResetInput, GroupCreationInput, JobPostingInput)
 */

import { z } from 'zod';

/* -------------------------------------------------------------------------- */
/*  Shared primitives                                                          */
/* -------------------------------------------------------------------------- */

const emailField = z
  .string()
  .min(1, { message: 'Email is required' })
  .email({ message: 'Please enter a valid email address' });

const passwordField = z
  .string()
  .min(8, { message: 'Password must be at least 8 characters' });

/**
 * Returns true when the given date string represents a birth date that makes
 * the user at least `minYears` years old (relative to today). Accepts any value
 * that `new Date()` can parse; invalid input is rejected upstream by Zod.
 */
function isAtLeastYearsOld(dateString, minYears) {
  const date = new Date(dateString);
  if (Number.isNaN(date.getTime())) return false;

  const today = new Date();
  const minBirthDate = new Date(
    today.getFullYear() - minYears,
    today.getMonth(),
    today.getDate()
  );
  return date <= minBirthDate;
}

/* -------------------------------------------------------------------------- */
/*  Login                                                                       */
/* -------------------------------------------------------------------------- */

export const loginSchema = z.object({
  email: emailField,
  password: passwordField,
});

/* -------------------------------------------------------------------------- */
/*  Registration                                                               */
/* -------------------------------------------------------------------------- */

export const registrationSchema = z
  .object({
    email: emailField,
    password: passwordField,
    firstName: z
      .string()
      .min(1, { message: 'First name is required' })
      .max(50, { message: 'First name must be 50 characters or fewer' }),
    lastName: z
      .string()
      .min(1, { message: 'Last name is required' })
      .max(50, { message: 'Last name must be 50 characters or fewer' }),
    dateOfBirth: z
      .string()
      .min(1, { message: 'Date of birth is required' })
      .refine((val) => !Number.isNaN(new Date(val).getTime()), {
        message: 'Please enter a valid date',
      })
      .refine((val) => isAtLeastYearsOld(val, 13), {
        message: 'You must be at least 13 years old to register',
      }),
    role: z.enum(['alumni', 'student', 'employer'], {
      errorMap: () => ({
        message: 'Please select a valid role (alumni, student, or employer)',
      }),
    }),
  });

/* -------------------------------------------------------------------------- */
/*  Password reset                                                             */
/* -------------------------------------------------------------------------- */

export const passwordResetSchema = z.object({
  email: emailField,
});

/* -------------------------------------------------------------------------- */
/*  Group creation                                                             */
/* -------------------------------------------------------------------------- */

export const groupCreationSchema = z.object({
  name: z
    .string()
    .min(3, { message: 'Group name must be at least 3 characters' })
    .max(100, { message: 'Group name must be 100 characters or fewer' }),
  description: z
    .string()
    .max(500, { message: 'Description must be 500 characters or fewer' })
    .optional()
    .or(z.literal('')),
  category: z
    .string()
    .min(1, { message: 'Category is required' }),
});

/* -------------------------------------------------------------------------- */
/*  Job posting                                                                */
/* -------------------------------------------------------------------------- */

export const jobPostingSchema = z.object({
  title: z
    .string()
    .min(3, { message: 'Job title must be at least 3 characters' })
    .max(200, { message: 'Job title must be 200 characters or fewer' }),
  description: z
    .string()
    .min(50, { message: 'Description must be at least 50 characters' }),
  location: z
    .string()
    .min(1, { message: 'Location is required' }),
  jobType: z.enum(
    ['full-time', 'part-time', 'contract', 'internship', 'temporary'],
    {
      errorMap: () => ({
        message:
          'Please select a valid job type (full-time, part-time, contract, internship, or temporary)',
      }),
    }
  ),
});

/* -------------------------------------------------------------------------- */
/*  Inferred types (re-exported for consumers that want static typing)        */
/* -------------------------------------------------------------------------- */

export const LoginInput = /** @type {z.infer<typeof loginSchema>} */ (null);
export const RegistrationInput =
  /** @type {z.infer<typeof registrationSchema>} */ (null);
export const PasswordResetInput =
  /** @type {z.infer<typeof passwordResetSchema>} */ (null);
export const GroupCreationInput =
  /** @type {z.infer<typeof groupCreationSchema>} */ (null);
export const JobPostingInput =
  /** @type {z.infer<typeof jobPostingSchema>} */ (null);

const validationSchemas = {
  loginSchema,
  registrationSchema,
  passwordResetSchema,
  groupCreationSchema,
  jobPostingSchema,
};

export default validationSchemas;
