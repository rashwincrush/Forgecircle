import { supabase } from '../utils/supabase';

export async function getCsvImportHistory() {
  const { data, error } = await supabase
    .from('csv_import_history')
    .select('*, import_batches(*)')
    .order('created_at', { ascending: false });
  if (error) throw error;
  return data || [];
}

export async function getTableColumns(tableName) {
  const { data, error } = await supabase.rpc('get_table_columns', { table_name: tableName });
  if (error) throw error;
  return data;
}

export async function uploadCsvFile(tenantId, fileName, file) {
  const path = `${tenantId}/imports/staging/${fileName}`;
  const { error } = await supabase.storage.from('csv_files').upload(path, file, {
    cacheControl: '3600',
    upsert: true,
  });
  if (error) throw error;
  return path;
}

export async function invokeImportProcessor(action, body) {
  const { data, error } = await supabase.functions.invoke('import-processor', {
    body: { action, ...body },
  });
  if (error) throw error;
  return data;
}

export async function getTableData(tableName, limit = 1000) {
  const { data, error } = await supabase
    .from(tableName)
    .select('*')
    .limit(limit);
  if (error) throw error;
  return data || [];
}
