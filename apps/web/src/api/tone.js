import { supabase } from '../utils/supabase';
import { API_VERSION } from '../config/apiVersion';

export async function toneRewrite({ text, tone, userId, context }) {
  const { data, error } = await supabase.functions.invoke('tone-rewrite', {
    body: { text, tone, userId, context },
    headers: { 'x-api-version': API_VERSION },
  });
  if (error) throw error;
  if (data?.fallback) throw new Error(data.message || 'Tone rewrite unavailable');
  return data;
}
