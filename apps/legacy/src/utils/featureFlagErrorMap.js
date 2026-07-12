// frontend/src/utils/featureFlagErrorMap.js
// Shared error mapping for feature-flag and tier-gate denials from backend RPCs.
// Used across all services to show user-friendly messages instead of raw errors.

function toLower(str) {
  return String(str || '').toLowerCase();
}

/**
 * Checks if an error is a feature-flag denial from the backend.
 * Backend pattern: RAISE EXCEPTION 'Feature % is not enabled', p_key;
 * @param {Error|object} error
 * @returns {{isFlagDenied: boolean, isTierDenied: boolean, code: string, message: string}}
 */
export function mapFeatureFlagError(error) {
  if (!error) {
    return { isFlagDenied: false, isTierDenied: false, code: null, message: null };
  }

  const rawMessage = toLower(error.message || error.error_description || error.details || '');

  // Feature flag disabled: "Feature X is not enabled" or "X is not enabled"
  if (
    rawMessage.includes('is not enabled') ||
    (rawMessage.includes('feature') && rawMessage.includes('not enabled'))
  ) {
    return {
      isFlagDenied: true,
      isTierDenied: false,
      code: 'FEATURE_DISABLED',
      message: 'This feature is currently disabled for your institution. Please contact your administrator.',
    };
  }

  // Tier gate denied: "requires a higher plan tier" or "plan tier"
  if (
    rawMessage.includes('higher plan tier') ||
    rawMessage.includes('plan tier') ||
    rawMessage.includes('requires a higher plan') ||
    rawMessage.includes('tier not available')
  ) {
    return {
      isFlagDenied: false,
      isTierDenied: true,
      code: 'TIER_DENIED',
      message: 'Your current plan does not include this feature. Consider upgrading to access it.',
    };
  }

  // Module-specific disabled messages
  if (rawMessage.includes('alumni giving') && rawMessage.includes('not enabled')) {
    return {
      isFlagDenied: true,
      isTierDenied: false,
      code: 'FEATURE_DISABLED',
      message: 'Contributions is currently disabled. Please contact your administrator.',
    };
  }

  if (rawMessage.includes('groups') && rawMessage.includes('not enabled')) {
    return {
      isFlagDenied: true,
      isTierDenied: false,
      code: 'FEATURE_DISABLED',
      message: 'Groups feature is currently disabled. Please contact your administrator.',
    };
  }

  if (rawMessage.includes('messaging') && rawMessage.includes('not enabled')) {
    return {
      isFlagDenied: true,
      isTierDenied: false,
      code: 'FEATURE_DISABLED',
      message: 'Messaging is currently disabled. Please contact your administrator.',
    };
  }

  if (rawMessage.includes('events') && rawMessage.includes('not enabled')) {
    return {
      isFlagDenied: true,
      isTierDenied: false,
      code: 'FEATURE_DISABLED',
      message: 'Events feature is currently disabled. Please contact your administrator.',
    };
  }

  if (rawMessage.includes('group campaigns') && rawMessage.includes('not enabled')) {
    return {
      isFlagDenied: true,
      isTierDenied: false,
      code: 'FEATURE_DISABLED',
      message: 'Group campaigns are currently disabled. Please contact your administrator.',
    };
  }

  return { isFlagDenied: false, isTierDenied: false, code: null, message: null };
}

/**
 * Wraps an async API call and maps feature-flag/tier errors to user-friendly messages.
 * If the error is not a flag/tier error, re-throws the original error.
 * @param {Promise} promise
 * @returns {Promise<*>}
 */
export async function withFlagErrorMapping(promise) {
  try {
    return await promise;
  } catch (error) {
    const { isFlagDenied, isTierDenied, message } = mapFeatureFlagError(error);
    if (isFlagDenied || isTierDenied) {
      const friendlyError = new Error(message);
      friendlyError.originalError = error;
      friendlyError.code = isFlagDenied ? 'FEATURE_DISABLED' : 'TIER_DENIED';
      throw friendlyError;
    }
    throw error;
  }
}
