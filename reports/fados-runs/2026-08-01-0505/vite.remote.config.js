import baseConfig from '/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/vite.config.js';
import dotenv from 'dotenv';
import path from 'path';

const webDir = '/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web';

// Force-load the production .env and override any local .env values that may be in process.env
dotenv.config({ path: path.join(webDir, '.env'), override: true });

const processEnv = {
  NODE_ENV: 'development',
};

for (const [key, value] of Object.entries(process.env)) {
  if (key.startsWith('REACT_APP_') || key.startsWith('VITE_')) {
    processEnv[key] = value;
  }
}

// Map VITE_* to REACT_APP_* so the bundle matches the original Vite config logic
processEnv.REACT_APP_SUPABASE_URL =
  processEnv.VITE_SUPABASE_URL || processEnv.REACT_APP_SUPABASE_URL || '';
processEnv.REACT_APP_SUPABASE_ANON_KEY =
  processEnv.VITE_SUPABASE_ANON_KEY || processEnv.REACT_APP_SUPABASE_ANON_KEY || '';
processEnv.REACT_APP_SUPABASE_KEY =
  processEnv.VITE_SUPABASE_KEY || processEnv.REACT_APP_SUPABASE_KEY || '';
processEnv.REACT_APP_SENTRY_DSN =
  processEnv.VITE_SENTRY_DSN || processEnv.REACT_APP_SENTRY_DSN || '';
processEnv.REACT_APP_SENTRY_ENVIRONMENT =
  processEnv.VITE_SENTRY_ENVIRONMENT || processEnv.REACT_APP_SENTRY_ENVIRONMENT || '';
processEnv.REACT_APP_SENTRY_TRACES_SAMPLE_RATE =
  processEnv.VITE_SENTRY_TRACES_SAMPLE_RATE || processEnv.REACT_APP_SENTRY_TRACES_SAMPLE_RATE || '';
processEnv.REACT_APP_SENTRY_ENABLED_IN_DEV =
  processEnv.VITE_SENTRY_ENABLED_IN_DEV || processEnv.REACT_APP_SENTRY_ENABLED_IN_DEV || '';
processEnv.REACT_APP_RELEASE_VERSION =
  processEnv.VITE_RELEASE_VERSION || processEnv.REACT_APP_RELEASE_VERSION || '';
processEnv.REACT_APP_APP_VERSION =
  processEnv.VITE_APP_VERSION || processEnv.REACT_APP_APP_VERSION || '';
processEnv.REACT_APP_SLO_ALERT_WEBHOOK_URL =
  processEnv.VITE_SLO_ALERT_WEBHOOK_URL || processEnv.REACT_APP_SLO_ALERT_WEBHOOK_URL || '';
processEnv.REACT_APP_SLO_ALERT_SOURCE =
  processEnv.VITE_SLO_ALERT_SOURCE || processEnv.REACT_APP_SLO_ALERT_SOURCE || '';

export default async (args) => {
  const base = await (typeof baseConfig === 'function' ? baseConfig(args) : baseConfig);
  base.root = webDir;
  base.server = { ...base.server, port: 3002, open: false };
  base.define = { 'process.env': JSON.stringify(processEnv) };
  return base;
};
