import React, { useState } from 'react';
import {
  Paper, Typography, Button, TextField, Dialog, DialogTitle,
  DialogContent, DialogContentText, DialogActions, Alert, Box
} from '@mui/material';
import { DeleteForever, Warning } from '@mui/icons-material';
import { supabase } from '../../utils/supabase';
import toast from 'react-hot-toast';
import logger from '../../utils/logger';

/**
 * GDPR Article 17 — Right to Erasure (Right to be Forgotten)
 * User-initiated account deletion request component.
 *
 * Flow:
 * 1. User clicks "Delete My Account"
 * 2. Modal opens with warnings and confirmation input
 * 3. User types "DELETE" to confirm
 * 4. Backend RPC `request_account_deletion` creates a pending request
 * 5. Admin executes deletion via `execute_account_deletion` RPC within 30 days
 */
export default function DeleteAccount() {
  const [open, setOpen] = useState(false);
  const [confirmText, setConfirmText] = useState('');
  const [loading, setLoading] = useState(false);
  const [requested, setRequested] = useState(false);

  const handleOpen = () => setOpen(true);
  const handleClose = () => {
    setOpen(false);
    setConfirmText('');
  };

  const handleDelete = async () => {
    if (confirmText !== 'DELETE') {
      toast.error('Please type DELETE to confirm');
      return;
    }
    setLoading(true);
    try {
      const { data, error } = await supabase.rpc('request_account_deletion', {
        p_reason: 'User self-requested deletion'
      });
      if (error) throw error;
      if (!data?.success) {
        throw new Error(data?.error || 'Deletion request failed');
      }
      toast.success(data.message || 'Account deletion requested');
      setRequested(true);
      handleClose();
    } catch (err) {
      logger.error('Account deletion request failed:', err);
      toast.error(err.message || 'Failed to submit deletion request');
    } finally {
      setLoading(false);
    }
  };

  return (
    <Paper sx={{ p: 3, mt: 3, border: '1px solid #fee2e2', bgcolor: '#fef2f2' }}>
      <Typography variant="h6" gutterBottom color="error">
        <Warning sx={{ mr: 1, verticalAlign: 'middle' }} />
        Delete My Account
      </Typography>
      <Typography variant="body2" color="text.secondary" sx={{ mb: 2 }}>
        Request permanent deletion of your account and personal data.
        This action will anonymize your profile, remove PII from posts and messages,
        and delete your data in accordance with GDPR Article 17.
        You have 30 days to cancel this request by contacting support.
      </Typography>

      {requested && (
        <Alert severity="warning" sx={{ mb: 2 }}>
          Your account deletion request has been submitted.
          Your account will be anonymized within 30 days.
          Contact support immediately if you wish to cancel.
        </Alert>
      )}

      <Button
        variant="outlined"
        color="error"
        startIcon={<DeleteForever />}
        onClick={handleOpen}
        disabled={requested || loading}
      >
        {requested ? 'Deletion Pending' : 'Request Account Deletion'}
      </Button>

      <Dialog open={open} onClose={handleClose} maxWidth="sm" fullWidth>
        <DialogTitle sx={{ color: 'error.main' }}>Confirm Account Deletion</DialogTitle>
        <DialogContent>
          <DialogContentText sx={{ mb: 2 }}>
            This action will initiate the permanent deletion of your account.
            Your profile will be anonymized, your email and personal information removed,
            and your content anonymized across the platform.
          </DialogContentText>
          <Alert severity="error" sx={{ mb: 2 }}>
            This cannot be undone. You will lose access to all data, jobs, events,
            mentorships, and group memberships.
          </Alert>
          <Box sx={{ mb: 1 }}>
            <Typography variant="body2" sx={{ mb: 1 }}>
              To confirm, type <strong>DELETE</strong> below:
            </Typography>
            <TextField
              fullWidth
              value={confirmText}
              onChange={(e) => setConfirmText(e.target.value)}
              placeholder="Type DELETE"
              size="small"
              autoFocus
            />
          </Box>
        </DialogContent>
        <DialogActions>
          <Button onClick={handleClose} disabled={loading}>Cancel</Button>
          <Button
            onClick={handleDelete}
            color="error"
            variant="contained"
            disabled={confirmText !== 'DELETE' || loading}
          >
            {loading ? 'Processing...' : 'Permanently Delete Account'}
          </Button>
        </DialogActions>
      </Dialog>
    </Paper>
  );
}
