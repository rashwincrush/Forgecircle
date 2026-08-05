import React, { useState, useEffect, useCallback, useRef } from 'react';
import {
  getCsvImportHistory,
  getTableColumns,
  uploadCsvFile,
  invokeImportProcessor,
  getTableData,
} from '../../api/csvImport';
import logger from '../../utils/logger';
import Papa from 'papaparse';
import { isBlockedExtension, getFileExtension } from '../../utils/blockedExtensions';
import {
  Box,
  Button,
  Typography,
  Paper,
  CircularProgress,
  Alert,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  FormControl,
  InputLabel,
  MenuItem,
  Select,
  Stepper,
  Step,
  StepLabel,
  Divider,
  Chip,
  Grid,
  Switch,
  FormControlLabel
} from '@mui/material';
import {
  Upload,
  Download,
  AlertTriangle,
  CheckCircle,
  XCircle,
  Info,
  RefreshCw,
  List
} from 'lucide-react';
import { useAuth } from '../../contexts/AuthContext';
import useDataActionGuard from '../../hooks/useDataActionGuard';
import { useTenantConfig, useTenant } from '../../contexts/TenantContext';
import {
  getProfileFieldTemplates,
  buildColumnMappingWithAliases,
} from '../../services/templateService';
import { ConfirmationDialog } from '../../components/shared/ConfirmationDialog';

const SUPPORTED_TABLES = [
  { value: 'profiles', label: 'User Profiles' },
  { value: 'events', label: 'Events' },
  { value: 'companies', label: 'Companies' },
  { value: 'jobs', label: 'Job Postings' }
];

const MAX_FILE_SIZE_MB = 5;

// Validation mode options
const VALIDATION_MODES = [
  { value: 'strict', label: 'Strict - Reject all invalid rows' },
  { value: 'lenient', label: 'Lenient - Skip invalid rows, import valid ones' },
  { value: 'preview', label: 'Preview Only - Validate without importing' },
];

// Duplicate handling strategies
const DUPLICATE_STRATEGIES = [
  { value: 'skip', label: 'Skip - Ignore duplicate records' },
  { value: 'update', label: 'Update - Overwrite existing records' },
  { value: 'error', label: 'Error - Fail on duplicates' },
];

const PII_KEYS = ['email', 'phone', 'mobile', 'contact'];

const CSVImportExport = () => {
  const { isAdmin } = useAuth();
  const { canExport, canImport, blockReason } = useDataActionGuard();
  const { data: tenantConfig } = useTenantConfig();
  const { tenant } = useTenant();
  const tenantId = tenantConfig?.id || 'default';
  const discipline = tenant?.settings?.discipline || tenantConfig?.discipline || 'generic';

  const [activeStep, setActiveStep] = useState(0);
  const [selectedFile, setSelectedFile] = useState(null);
  const [selectedTable, setSelectedTable] = useState('');
  const [previewData, setPreviewData] = useState({ header: [], dataRows: [], allRows: [] });
  const [tableColumns, setTableColumns] = useState([]);
  const [columnMapping, setColumnMapping] = useState({});
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');
  const [success, setSuccess] = useState('');
  const [importHistory, setImportHistory] = useState([]);
  const [historyLoading, setHistoryLoading] = useState(true);
  const [showHistory, setShowHistory] = useState(false);
  const [validationMode, setValidationMode] = useState('strict');
  const [duplicateStrategy, setDuplicateStrategy] = useState('skip');
  const [filePath, setFilePath] = useState('');
  const [dryRunResult, setDryRunResult] = useState(null);
  const [currentBatchId, setCurrentBatchId] = useState(null);
  const [currentHistoryId, setCurrentHistoryId] = useState(null);
  const [recordCount, setRecordCount] = useState(0);
  const [piiRevealed, setPiiRevealed] = useState(false);
  const [executed, setExecuted] = useState(false);
  const [profileFieldTemplates, setProfileFieldTemplates] = useState([]);
  const selectedFileRef = useRef(null);

  // Confirmation dialog state
  const [confirmDialog, setConfirmDialog] = useState(null);

  useEffect(() => {
    selectedFileRef.current = selectedFile;
  }, [selectedFile]);

  useEffect(() => {
    if (isAdmin) {
      fetchImportHistory();
    }
  }, [isAdmin]);

  const isPiiColumn = (columnName) => {
    if (!columnName) return false;
    return PII_KEYS.some(key => columnName.toLowerCase().includes(key));
  };

  const maskCell = (value, columnName) => {
    if (piiRevealed || !value || typeof value !== 'string') return value;
    if (!isPiiColumn(columnName)) return value;

    const lowerCol = columnName.toLowerCase();
    if (lowerCol.includes('email') && value.includes('@')) {
      const [local, domain] = value.split('@');
      return `${local.charAt(0)}***@${domain}`;
    }
    return '***';
  };

  const fetchImportHistory = async () => {
    setHistoryLoading(true);
    setError('');
    try {
      // V2 schema: csv_import_history is a child log of import_batches.
      const data = await getCsvImportHistory();
      setImportHistory(data);
    } catch (err) {
      logger.error('Error fetching import history:', err);
      setError('Failed to load import history');
    } finally {
      setHistoryLoading(false);
    }
  };

  const resetDryRun = useCallback(() => {
    setDryRunResult(null);
    setFilePath('');
    setCurrentBatchId(null);
    setCurrentHistoryId(null);
    setExecuted(false);
  }, []);

  const handleFileChange = async (event) => {
    setError('');
    setSuccess('');
    resetDryRun();

    const file = event.target.files[0];
    if (!file) return;

    if (!file.name.toLowerCase().endsWith('.csv')) {
      setError('Only CSV files are supported');
      return;
    }

    const fileSizeMB = file.size / (1024 * 1024);
    if (fileSizeMB > MAX_FILE_SIZE_MB) {
      setError(`File size exceeds the maximum allowed size (${MAX_FILE_SIZE_MB}MB)`);
      return;
    }

    setSelectedFile(file);
    selectedFileRef.current = file;
    if (selectedTable === 'profiles') {
      const fields = await loadProfileFieldTemplates();
      parseCSVPreview(file, fields, tableColumns);
    } else {
      parseCSVPreview(file, [], tableColumns);
    }
  };

  const parseCSVPreview = (file, fieldTemplates = profileFieldTemplates, columns = tableColumns) => {
    setLoading(true);
    setError('');

    Papa.parse(file, {
      header: true,
      skipEmptyLines: true,
      complete: (results) => {
        try {
          if (!results.meta.fields || results.meta.fields.length === 0) {
            throw new Error('CSV file must contain a header row');
          }
          if (!results.data || results.data.length === 0) {
            throw new Error('CSV file must contain at least one data row');
          }

          const header = results.meta.fields;
          const allRows = results.data;
          const dataRows = allRows.slice(0, 5).map(Object.values);

          setPreviewData({ header, dataRows, allRows });
          setRecordCount(allRows.length);

          const suggested = buildColumnMappingWithAliases(fieldTemplates, header, columns);

          const initialMapping = {};
          header.forEach((col, index) => {
            initialMapping[index] = suggested[col] || '';
          });
          setColumnMapping(initialMapping);

          setLoading(false);
        } catch (err) {
          logger.error('Error parsing CSV:', err);
          setError(`Error parsing CSV file: ${err.message}`);
          setLoading(false);
        }
      },
      error: (parseErr) => {
        logger.error('PapaParse error:', parseErr);
        setError(`CSV parse error: ${parseErr.message}`);
        setLoading(false);
      }
    });
  };

  const fetchTableColumns = async (tableName) => {
    setLoading(true);
    setError('');

    try {
      const data = await getTableColumns(tableName);

      const filteredColumns = (data || []).filter(col =>
        !['id', 'created_at', 'updated_at'].includes(col.column_name)
      );

      setTableColumns(filteredColumns);
      return filteredColumns;
    } catch (err) {
      logger.error('Error fetching table columns:', err);
      setError(`Failed to fetch columns for table ${tableName}`);
      return [];
    } finally {
      setLoading(false);
    }
  };

  const loadProfileFieldTemplates = async () => {
    const fields = await getProfileFieldTemplates(discipline);
    setProfileFieldTemplates(fields);
    return fields;
  };

  const handleTableChange = async (event) => {
    const tableName = event.target.value;
    setSelectedTable(tableName);
    resetDryRun();
    if (tableName) {
      const columns = await fetchTableColumns(tableName);
      const file = selectedFileRef.current;
      if (tableName === 'profiles') {
        const fields = await loadProfileFieldTemplates();
        if (file) parseCSVPreview(file, fields, columns);
      } else {
        setProfileFieldTemplates([]);
        if (file) parseCSVPreview(file, [], columns);
      }
    } else {
      setTableColumns([]);
    }
  };

  const handleColumnMappingChange = (csvColIndex, tableColumn) => {
    setColumnMapping(prev => ({
      ...prev,
      [csvColIndex]: tableColumn
    }));
  };

  const buildColumnMappingPayload = () => {
    const payload = {};
    previewData.header.forEach((colName, index) => {
      const dbField = columnMapping[index];
      if (dbField) {
        payload[colName] = dbField;
      }
    });
    return payload;
  };

  const uploadFileToStorage = async () => {
    // Block dangerous file extensions even if MIME type is spoofed
    if (isBlockedExtension(selectedFile.name)) {
      throw new Error('This file type is not allowed.');
    }
    // Validate CSV content — ensure it's actually a CSV, not a renamed executable
    try {
      const text = await selectedFile.slice(0, 4096).text();
      if (!text.includes(',') && !text.includes('\t') && !text.includes(';') && !text.includes('|')) {
        throw new Error('File does not appear to be a valid CSV (no delimiter found).');
      }
    } catch (e) {
      if (e.message?.includes('CSV')) throw e;
      throw new Error('Could not read file for validation.');
    }
    const fileExt = getFileExtension(selectedFile.name);
    const fileName = `${Date.now()}_${Math.random().toString(36).substring(2, 15)}.${fileExt}`;
    // Stage uploads under a temporary prefix; import-processor moves the file
    // to csv_files/{tenant_id}/imports/{batch_id}/{file_name} when it creates the batch.
    const path = await uploadCsvFile(tenantId, fileName, selectedFile);
    return path;
  };

  const handleDryRun = async () => {
    setLoading(true);
    setError('');
    setSuccess('');

    try {
      if (!selectedFile || !selectedTable) {
        throw new Error('Please select a CSV file and target table');
      }
      if (previewData.allRows.length === 0) {
        throw new Error('No rows to import');
      }

      const path = await uploadFileToStorage();
      setFilePath(path);

      const data = await invokeImportProcessor('dry-run', {
        filePath: path,
        targetTable: selectedTable,
        columnMapping: buildColumnMappingPayload(),
        validationMode,
        duplicateStrategy,
      });
      if (!data || !data.success) {
        const firstError = data?.errors?.[0]?.message || 'Dry run failed';
        throw new Error(firstError);
      }

      setDryRunResult(data);
      setCurrentBatchId(data.batchId || null);
      setCurrentHistoryId(data.historyId || null);
      setActiveStep(2);
    } catch (err) {
      logger.error('Error running dry run:', err);
      setError(`Dry run failed: ${err.message}`);
    } finally {
      setLoading(false);
    }
  };

  const handleSubmit = async () => {
    setLoading(true);
    setError('');
    setSuccess('');

    try {
      if (!filePath) {
        throw new Error('No uploaded file. Please run a dry run first.');
      }

      if (validationMode === 'preview') {
        setSuccess('Preview complete. No records were imported.');
        setLoading(false);
        return;
      }

      const data = await invokeImportProcessor('execute', {
        filePath,
        targetTable: selectedTable,
        columnMapping: buildColumnMappingPayload(),
        validationMode,
        duplicateStrategy,
        csvImportHistoryId: currentHistoryId || undefined,
      });
      if (!data || !data.success) {
        const firstError = data?.errors?.[0]?.message || 'Import failed';
        throw new Error(firstError);
      }

      setDryRunResult(data);
      setCurrentBatchId(data.batchId || currentBatchId);
      setExecuted(true);

      const s = data.summary || {};
      setSuccess(
        `Import completed. Total: ${s.total || 0}, Valid: ${s.valid || 0}, Invalid: ${s.invalid || 0}, ` +
        `Duplicates: ${s.duplicates || 0}, Inserted: ${s.inserted || 0}, Updated: ${s.updated || 0}, Skipped: ${s.skipped || 0}`
      );

      fetchImportHistory();
    } catch (err) {
      logger.error('Error executing CSV import:', err);
      setError(`Failed to import CSV: ${err.message}`);
    } finally {
      setLoading(false);
    }
  };

  const handleRollback = (batchId) => {
    if (!batchId) return;
    setConfirmDialog({
      title: 'Rollback Import Batch',
      description: `Rollback import batch ${batchId}? This cannot be undone.`,
      confirmText: 'Rollback',
      variant: 'danger',
      itemName: `Batch ${batchId}`,
      onConfirm: async () => {
        setConfirmDialog(null);
        setLoading(true);
        setError('');
        setSuccess('');

        try {
          const data = await invokeImportProcessor('rollback', { batchId });
          if (!data || !data.success) {
            throw new Error(data?.errors?.[0]?.message || 'Rollback failed');
          }

          setSuccess(`Batch ${batchId} rolled back successfully`);
          fetchImportHistory();
        } catch (err) {
          logger.error('Error rolling back import:', err);
          setError(`Rollback failed: ${err.message}`);
        } finally {
          setLoading(false);
        }
      },
    });
  };

  const handleExport = async (tableName) => {
    setLoading(true);
    setError('');

    try {
      const data = await getTableData(tableName);

      if (!data || data.length === 0) {
        setError(`No data found in table ${tableName}`);
        setLoading(false);
        return;
      }

      const headers = Object.keys(data[0]);
      const rows = data.map(row => headers.map(header => {
        const value = row[header];
        if (value === null || value === undefined) return '';
        if (typeof value === 'object') return JSON.stringify(value);
        // CSV injection prevention: prepend single quote to cells starting with formula characters
        const strValue = String(value);
        if (/^[=+\-@\t\r]/.test(strValue)) {
          return `'${strValue}`;
        }
        return strValue;
      }));

      const csvContent = Papa.unparse({ fields: headers, data: rows });

      const blob = new Blob([csvContent], { type: 'text/csv' });
      const url = URL.createObjectURL(blob);
      const link = document.createElement('a');
      link.href = url;
      link.download = `${tableName}_export_${new Date().toISOString().split('T')[0]}.csv`;
      document.body.appendChild(link);
      link.click();
      document.body.removeChild(link);
      URL.revokeObjectURL(url);

      setSuccess(`${tableName} data exported successfully`);
    } catch (err) {
      logger.error('Error exporting data:', err);
      setError(`Failed to export data: ${err.message}`);
    } finally {
      setLoading(false);
    }
  };

  const getStatusChip = (status) => {
    switch (status) {
      case 'pending':
      case 'queued':
        return <Chip icon={<RefreshCw size={16} />} label="Pending" color="warning" size="small" />;
      case 'success':
      case 'completed':
        return <Chip icon={<CheckCircle size={16} />} label="Completed" color="success" size="small" />;
      case 'failed':
      case 'error':
        return <Chip icon={<XCircle size={16} />} label="Failed" color="error" size="small" />;
      case 'dry_run':
        return <Chip icon={<Info size={16} />} label="Dry Run" color="info" size="small" />;
      case 'rolled_back':
        return <Chip icon={<RefreshCw size={16} />} label="Rolled Back" color="warning" size="small" />;
      case 'preview':
        return <Chip icon={<Info size={16} />} label="Preview" color="info" size="small" />;
      default:
        return <Chip label={status || 'Unknown'} size="small" />;
    }
  };

  const renderSummary = (summary) => {
    if (!summary || typeof summary !== 'object') return '-';
    return (
      <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 0.5 }}>
        {Object.entries(summary).map(([key, value]) => (
          <Chip key={key} label={`${key}: ${value}`} size="small" />
        ))}
      </Box>
    );
  };

  const getHistoryFilename = (item) => {
    return item.file_name || item.import_batches?.original_filename || '-';
  };

  const getHistoryTarget = (item) => {
    return item.import_batches?.metadata?.targetTable || item.import_batches?.metadata?.target_table || '-';
  };

  const getHistoryStatus = (item) => {
    return item.import_batches?.status || item.status;
  };

  const getHistoryBatchId = (item) => {
    return item.import_batch_id || item.import_batches?.id;
  };

  const isHistoryRollbackable = (item) => {
    const status = getHistoryStatus(item);
    return ['completed', 'success'].includes(status) && !!getHistoryBatchId(item);
  };

  const triggerFileInput = () => {
    const input = document.getElementById('csv-file-input');
    if (input) input.click();
  };

  const handleDropzoneKeyDown = (event) => {
    if (event.key === 'Enter' || event.key === ' ') {
      event.preventDefault();
      triggerFileInput();
    }
  };

  const steps = ['Select File & Table', 'Map Columns', 'Dry Run & Import'];

  if (!isAdmin) {
    return (
      <Box sx={{ p: 4 }}>
        <Alert severity="warning">
          You don't have permission to access this feature. Please contact an administrator.
        </Alert>
      </Box>
    );
  }

  return (
    <Box sx={{ maxWidth: 1200, mx: 'auto', p: 4 }}>
      <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', mb: 4 }}>
        <Typography variant="h4" sx={{ fontWeight: 'bold' }}>CSV Import & Export</Typography>
        <Box>
          <Button
            variant="outlined"
            startIcon={<List />}
            onClick={() => setShowHistory(!showHistory)}
            sx={{ mr: 2 }}
          >
            {showHistory ? 'Hide History' : 'Show History'}
          </Button>
          <Button
            variant="contained"
            startIcon={<Download />}
            onClick={() => {
              const dropdown = document.getElementById('export-dropdown');
              dropdown.style.display = dropdown.style.display === 'block' ? 'none' : 'block';
            }}
          >
            Export Data
          </Button>
          <Box
            id="export-dropdown"
            sx={{
              display: 'none',
              position: 'absolute',
              right: 0,
              mt: 1,
              zIndex: 1000,
              bgcolor: 'background.paper',
              boxShadow: 3,
              borderRadius: 1,
              p: 1
            }}
          >
            {SUPPORTED_TABLES.map(table => (
              <MenuItem key={table.value} onClick={() => canExport && handleExport(table.value)} disabled={!canExport} title={!canExport ? blockReason : ''}>
                {table.label}
              </MenuItem>
            ))}
          </Box>
        </Box>
      </Box>

      {error && <Alert severity="error" sx={{ mb: 3 }} role="alert">{error}</Alert>}
      {success && <Alert severity="success" sx={{ mb: 3 }} role="status" aria-live="polite">{success}</Alert>}

      {showHistory ? (
        <Paper sx={{ p: 3, mb: 4 }}>
          <Typography variant="h6" gutterBottom>Import History</Typography>
          {historyLoading ? (
            <Box display="flex" justifyContent="center" p={3}>
              <CircularProgress />
            </Box>
          ) : importHistory.length === 0 ? (
            <Alert severity="info">
              No import history found
              <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
                Import history will appear here after you run your first CSV import.
              </div>
            </Alert>
          ) : (
            <TableContainer>
              <Table>
                <TableHead>
                  <TableRow>
                    <TableCell>File Name</TableCell>
                    <TableCell>Target Table</TableCell>
                    <TableCell>Date</TableCell>
                    <TableCell>Status</TableCell>
                    <TableCell>Records</TableCell>
                    <TableCell>Summary</TableCell>
                    <TableCell>Actions</TableCell>
                  </TableRow>
                </TableHead>
                <TableBody>
                  {importHistory.map(item => (
                    <TableRow key={item.id}>
                      <TableCell>{getHistoryFilename(item)}</TableCell>
                      <TableCell>{getHistoryTarget(item)}</TableCell>
                      <TableCell>{new Date(item.created_at).toLocaleString()}</TableCell>
                      <TableCell>{getStatusChip(getHistoryStatus(item))}</TableCell>
                      <TableCell>{item.row_count || item.import_batches?.row_count || item.import_batches?.metadata?.validationSummary?.total || '-'}</TableCell>
                      <TableCell>{renderSummary(item.import_batches?.metadata?.validationSummary)}</TableCell>
                      <TableCell>
                        {isHistoryRollbackable(item) && (
                          <Button
                            size="small"
                            variant="outlined"
                            color="warning"
                            onClick={() => handleRollback(getHistoryBatchId(item))}
                            disabled={loading}
                          >
                            Rollback
                          </Button>
                        )}
                      </TableCell>
                    </TableRow>
                  ))}
                </TableBody>
              </Table>
            </TableContainer>
          )}
          <Box sx={{ mt: 2, display: 'flex', justifyContent: 'flex-end' }}>
            <Button
              startIcon={<RefreshCw size={18} />}
              onClick={fetchImportHistory}
              disabled={historyLoading}
            >
              Refresh
            </Button>
          </Box>
        </Paper>
      ) : (
        <Paper sx={{ p: 3, mb: 4 }}>
          <Stepper activeStep={activeStep} sx={{ mb: 4 }}>
            {steps.map((label) => (
              <Step key={label}>
                <StepLabel>{label}</StepLabel>
              </Step>
            ))}
          </Stepper>

          {activeStep === 0 && (
            <Box>
              <Typography variant="h6" gutterBottom>Step 1: Select a CSV file and target table</Typography>
              <Grid container spacing={3}>
                <Grid item xs={12} md={6}>
                  <Box
                    sx={{
                      border: '2px dashed #ccc',
                      borderRadius: 2,
                      p: 3,
                      textAlign: 'center',
                      mb: 2,
                      cursor: 'pointer',
                      '&:focus': {
                        outline: '2px solid #475569',
                        outlineOffset: '2px'
                      },
                      ...( !canImport ? { opacity: 0.5, cursor: 'not-allowed', pointerEvents: 'none' } : {} )
                    }}
                    onClick={canImport ? triggerFileInput : undefined}
                    onKeyDown={canImport ? handleDropzoneKeyDown : undefined}
                    tabIndex={canImport ? 0 : -1}
                    role="button"
                    aria-label="Choose CSV file to upload"
                  >
                    <input
                      id="csv-file-input"
                      type="file"
                      accept=".csv"
                      aria-label="Upload CSV file"
                      className="sr-only"
                      onChange={handleFileChange}
                    />
                    <Upload size={48} color="#666" style={{ marginBottom: '16px' }} />
                    <Typography variant="h6" gutterBottom>Drop CSV file here</Typography>
                    <Typography variant="body2" color="textSecondary">
                      or click to browse (max {MAX_FILE_SIZE_MB}MB)
                    </Typography>
                  </Box>
                  {!canImport && (
                    <Alert severity="warning" sx={{ mb: 2 }}>{blockReason}</Alert>
                  )}
                  {selectedFile && (
                    <Alert severity="info" sx={{ mb: 2 }}>
                      Selected file: {selectedFile.name} ({(selectedFile.size / 1024).toFixed(2)} KB) — {recordCount} records found
                    </Alert>
                  )}
                </Grid>
                <Grid item xs={12} md={6}>
                  <FormControl fullWidth sx={{ mb: 2 }}>
                    <InputLabel id="target-table-label">Target Table</InputLabel>
                    <Select
                      labelId="target-table-label"
                      id="target-table-select"
                      value={selectedTable}
                      label="Target Table"
                      onChange={handleTableChange}
                    >
                      <MenuItem value="">
                        <em>Select a table</em>
                      </MenuItem>
                      {SUPPORTED_TABLES.map(table => (
                        <MenuItem key={table.value} value={table.value}>
                          {table.label}
                        </MenuItem>
                      ))}
                    </Select>
                  </FormControl>
                  <Typography variant="body2" color="textSecondary">
                    Select the table where you want to import the CSV data
                  </Typography>
                </Grid>
              </Grid>
              <Divider sx={{ my: 3 }} />
              <Box sx={{ display: 'flex', justifyContent: 'flex-end' }}>
                <Button
                  variant="contained"
                  disabled={!selectedFile || !selectedTable || loading}
                  onClick={() => setActiveStep(1)}
                >
                  Next
                </Button>
              </Box>
            </Box>
          )}

          {activeStep === 1 && previewData.header && previewData.dataRows && (
            <Box>
              <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', mb: 2 }}>
                <Typography variant="h6" gutterBottom>Step 2: Map CSV columns to database fields</Typography>
                <FormControlLabel
                  control={
                    <Switch
                      checked={piiRevealed}
                      onChange={(e) => setPiiRevealed(e.target.checked)}
                      inputProps={{ 'aria-label': 'Reveal PII in preview' }}
                    />
                  }
                  label="Reveal PII"
                />
              </Box>
              <Alert severity="info" sx={{ mb: 3 }}>
                Map each column from your CSV file to the corresponding field in the database
              </Alert>
              <TableContainer sx={{ mb: 3 }}>
                <Table size="small">
                  <TableHead>
                    <TableRow>
                      <TableCell><strong>CSV Column</strong></TableCell>
                      <TableCell><strong>Preview</strong></TableCell>
                      <TableCell><strong>Database Field</strong></TableCell>
                    </TableRow>
                  </TableHead>
                  <TableBody>
                    {previewData.header.map((colName, index) => (
                      <TableRow key={index}>
                        <TableCell>{colName}</TableCell>
                        <TableCell>{maskCell(previewData.dataRows[0]?.[index], colName)}</TableCell>
                        <TableCell>
                          <FormControl fullWidth size="small">
                            <Select
                              value={columnMapping[index] || ''}
                              onChange={(e) => handleColumnMappingChange(index, e.target.value)}
                              displayEmpty
                            >
                              <MenuItem value="">
                                <em>Skip column</em>
                              </MenuItem>
                              {tableColumns.map(col => (
                                <MenuItem
                                  key={col.column_name}
                                  value={col.column_name}
                                >
                                  {col.column_name} ({col.data_type})
                                </MenuItem>
                              ))}
                            </Select>
                          </FormControl>
                        </TableCell>
                      </TableRow>
                    ))}
                  </TableBody>
                </Table>
              </TableContainer>

              <Grid container spacing={3} sx={{ mb: 3 }}>
                <Grid item xs={12} md={6}>
                  <FormControl fullWidth>
                    <InputLabel id="validation-mode-label">Validation Mode</InputLabel>
                    <Select
                      labelId="validation-mode-label"
                      value={validationMode}
                      label="Validation Mode"
                      onChange={(e) => setValidationMode(e.target.value)}
                    >
                      {VALIDATION_MODES.map(mode => (
                        <MenuItem key={mode.value} value={mode.value}>
                          {mode.label}
                        </MenuItem>
                      ))}
                    </Select>
                  </FormControl>
                  <Typography variant="caption" color="textSecondary" sx={{ mt: 1, display: 'block' }}>
                    How to handle rows that fail validation
                  </Typography>
                </Grid>
                <Grid item xs={12} md={6}>
                  <FormControl fullWidth>
                    <InputLabel id="duplicate-strategy-label">Duplicate Handling</InputLabel>
                    <Select
                      labelId="duplicate-strategy-label"
                      value={duplicateStrategy}
                      label="Duplicate Handling"
                      onChange={(e) => setDuplicateStrategy(e.target.value)}
                    >
                      {DUPLICATE_STRATEGIES.map(strategy => (
                        <MenuItem key={strategy.value} value={strategy.value}>
                          {strategy.label}
                        </MenuItem>
                      ))}
                    </Select>
                  </FormControl>
                  <Typography variant="caption" color="textSecondary" sx={{ mt: 1, display: 'block' }}>
                    What to do when a record already exists
                  </Typography>
                </Grid>
              </Grid>

              <Box sx={{ display: 'flex', justifyContent: 'space-between' }}>
                <Button
                  onClick={() => setActiveStep(0)}
                  disabled={loading}
                >
                  Back
                </Button>
                <Button
                  variant="contained"
                  onClick={handleDryRun}
                  disabled={loading || Object.values(columnMapping).filter(Boolean).length === 0}
                >
                  {loading ? <CircularProgress size={24} /> : 'Dry Run & Review'}
                </Button>
              </Box>
            </Box>
          )}

          {activeStep === 2 && (
            <Box>
              <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', mb: 2 }}>
                <Typography variant="h6" gutterBottom>Step 3: Review and Import</Typography>
                <FormControlLabel
                  control={
                    <Switch
                      checked={piiRevealed}
                      onChange={(e) => setPiiRevealed(e.target.checked)}
                      inputProps={{ 'aria-label': 'Reveal PII in preview' }}
                    />
                  }
                  label="Reveal PII"
                />
              </Box>

              <Alert severity="warning" sx={{ mb: 3 }}>
                <AlertTriangle size={16} style={{ marginRight: '8px' }} />
                Please review your import carefully. This action may modify existing data.
              </Alert>

              <Box sx={{ mb: 3 }}>
                <Typography variant="subtitle1" gutterBottom><strong>File:</strong> {selectedFile?.name}</Typography>
                <Typography variant="subtitle1" gutterBottom><strong>Target Table:</strong> {selectedTable}</Typography>
                <Typography variant="subtitle1" gutterBottom><strong>Records:</strong> {recordCount}</Typography>
                <Typography variant="subtitle1" gutterBottom><strong>Mapped Columns:</strong> {Object.values(columnMapping).filter(Boolean).length} of {Object.keys(columnMapping).length}</Typography>
                <Typography variant="subtitle1" gutterBottom><strong>Validation Mode:</strong> {validationMode}</Typography>
                <Typography variant="subtitle1" gutterBottom><strong>Duplicate Handling:</strong> {duplicateStrategy}</Typography>
                {currentBatchId && (
                  <Typography variant="subtitle1" gutterBottom><strong>Batch ID:</strong> {currentBatchId}</Typography>
                )}
              </Box>

              {dryRunResult && dryRunResult.summary && (
                <Box sx={{ mb: 3 }}>
                  <Typography variant="subtitle1" gutterBottom><strong>Dry Run Summary:</strong></Typography>
                  {renderSummary(dryRunResult.summary)}
                </Box>
              )}

              {dryRunResult && dryRunResult.errors && dryRunResult.errors.length > 0 && (
                <Box sx={{ mb: 3 }}>
                  <Typography variant="subtitle1" gutterBottom><strong>Errors:</strong></Typography>
                  <TableContainer>
                    <Table size="small">
                      <TableHead>
                        <TableRow>
                          <TableCell>Row</TableCell>
                          <TableCell>Message</TableCell>
                        </TableRow>
                      </TableHead>
                      <TableBody>
                        {dryRunResult.errors.map((err, idx) => (
                          <TableRow key={idx}>
                            <TableCell>{err.row || '-'}</TableCell>
                            <TableCell>{err.message}</TableCell>
                          </TableRow>
                        ))}
                      </TableBody>
                    </Table>
                  </TableContainer>
                </Box>
              )}

              <Typography variant="subtitle1" gutterBottom><strong>Column Mapping:</strong></Typography>
              <TableContainer sx={{ mb: 3 }}>
                <Table size="small">
                  <TableHead>
                    <TableRow>
                      <TableCell><strong>CSV Column</strong></TableCell>
                      <TableCell><strong>Database Field</strong></TableCell>
                    </TableRow>
                  </TableHead>
                  <TableBody>
                    {Object.entries(columnMapping).map(([csvIndex, dbField]) =>
                      dbField ? (
                        <TableRow key={csvIndex}>
                          <TableCell>{previewData.header[csvIndex]}</TableCell>
                          <TableCell>{dbField}</TableCell>
                        </TableRow>
                      ) : null
                    )}
                  </TableBody>
                </Table>
              </TableContainer>

              <Typography variant="subtitle1" gutterBottom><strong>Preview Rows:</strong></Typography>
              <TableContainer sx={{ mb: 3 }}>
                <Table size="small">
                  <TableHead>
                    <TableRow>
                      {previewData.header.map((col, i) => (
                        <TableCell key={i}><strong>{col}</strong></TableCell>
                      ))}
                    </TableRow>
                  </TableHead>
                  <TableBody>
                    {previewData.dataRows.map((row, rowIndex) => (
                      <TableRow key={rowIndex}>
                        {row.map((cell, cellIndex) => (
                          <TableCell key={cellIndex}>{maskCell(cell, previewData.header[cellIndex])}</TableCell>
                        ))}
                      </TableRow>
                    ))}
                  </TableBody>
                </Table>
              </TableContainer>

              <Box sx={{ display: 'flex', justifyContent: 'space-between' }}>
                <Button
                  onClick={() => setActiveStep(1)}
                  disabled={loading}
                >
                  Back
                </Button>
                <Box sx={{ display: 'flex', gap: 2 }}>
                  {currentBatchId && executed && (
                    <Button
                      variant="outlined"
                      color="warning"
                      onClick={() => handleRollback(currentBatchId)}
                      disabled={loading}
                    >
                      Rollback
                    </Button>
                  )}
                  <Button
                    variant="contained"
                    color="primary"
                    onClick={handleSubmit}
                    disabled={loading || validationMode === 'preview' || executed || Object.values(columnMapping).filter(Boolean).length === 0}
                  >
                    {loading ? <CircularProgress size={24} /> : (validationMode === 'preview' ? 'Preview Only' : 'Import Data')}
                  </Button>
                </Box>
              </Box>
            </Box>
          )}
        </Paper>
      )}

      <ConfirmationDialog
        isOpen={!!confirmDialog}
        onClose={() => setConfirmDialog(null)}
        onConfirm={confirmDialog?.onConfirm}
        title={confirmDialog?.title || ''}
        description={confirmDialog?.description || ''}
        confirmText={confirmDialog?.confirmText || 'Confirm'}
        variant={confirmDialog?.variant || 'danger'}
        itemName={confirmDialog?.itemName}
        loading={confirmDialog?.loading}
      >
        {confirmDialog?.children}
      </ConfirmationDialog>
    </Box>
  );
};

export default CSVImportExport;
