import React from 'react';
import { Box, Typography } from '@mui/material';
import './LoadingSpinner.css';

const LoadingSpinner = ({ message = 'Loading...' }) => {
  return (
    <Box 
      display="flex" 
      flexDirection="column" 
      alignItems="center" 
      justifyContent="center" 
      py={6}
    >
      <div
        className="loading-spinner-logo h-[60px] w-[60px] mb-4 rounded-full border-4 border-ocean-200 border-t-ocean-600 animate-spin"
        role="status"
        aria-label="Loading"
      />
      <Typography color="text.secondary">{message}</Typography>
    </Box>
  );
};

export default LoadingSpinner;
