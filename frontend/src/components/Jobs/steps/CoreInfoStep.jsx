import React from 'react';
import { Grid, TextField, MenuItem } from '@mui/material';

/**
 * Step 0: Core Information
 * Collects basic job details: title, company, location, type, experience level
 */
export default function CoreInfoStep({ formData, errors, fieldRefs, handleChange }) {
  return (
    <Grid container spacing={3}>
      <Grid item xs={12}>
        <div ref={(el) => fieldRefs.current.title = el}>
          <TextField 
            required 
            fullWidth 
            name="title" 
            label="Job Title" 
            value={formData.title} 
            onChange={handleChange} 
            error={!!errors.title} 
            helperText={errors.title}
            placeholder="e.g., Mechanical Engineer – Shipyard" 
            inputProps={{ 'aria-describedby': errors.title ? 'title-error' : undefined }}
            InputProps={{ 'aria-required': true }}
            FormHelperTextProps={{ id: 'title-error', 'aria-live': 'polite' }}
          />
        </div>
      </Grid>
      <Grid item xs={12}>
        <div ref={(el) => fieldRefs.current.company_name = el}>
          <TextField 
            required 
            fullWidth 
            name="company_name" 
            label="Company Name" 
            value={formData.company_name} 
            onChange={handleChange} 
            error={!!errors.company_name} 
            helperText={errors.company_name}
            inputProps={{ 'aria-describedby': errors.company_name ? 'company_name-error' : undefined }}
            InputProps={{ 'aria-required': true }}
            FormHelperTextProps={{ id: 'company_name-error', 'aria-live': 'polite' }}
          />
        </div>
      </Grid>
      <Grid item xs={12}>
        <div ref={(el) => fieldRefs.current.location = el}>
          <TextField 
            required 
            fullWidth 
            name="location" 
            label="Location" 
            value={formData.location} 
            onChange={handleChange} 
            error={!!errors.location} 
            helperText={errors.location}
            placeholder="e.g., Mumbai, Maharashtra, India"
            inputProps={{ 'aria-describedby': errors.location ? 'location-error' : undefined }}
            InputProps={{ 'aria-required': true }}
            FormHelperTextProps={{ id: 'location-error', 'aria-live': 'polite' }}
          />
        </div>
      </Grid>
      <Grid item xs={12} sm={6}>
        <div ref={(el) => fieldRefs.current.job_type = el}>
          <TextField 
            select 
            fullWidth 
            required 
            name="job_type" 
            label="Job Type" 
            value={formData.job_type} 
            onChange={handleChange}
            inputProps={{ 'aria-describedby': errors.job_type ? 'job_type-error' : undefined, 'aria-required': true }}
            FormHelperTextProps={{ id: 'job_type-error', 'aria-live': 'polite' }}
            error={!!errors.job_type}
            helperText={errors.job_type}
          >
            <MenuItem value="Full-time">Full-time</MenuItem>
            <MenuItem value="Part-time">Part-time</MenuItem>
            <MenuItem value="Contract">Contract</MenuItem>
            <MenuItem value="Internship">Internship</MenuItem>
            <MenuItem value="Temporary">Temporary</MenuItem>
          </TextField>
        </div>
      </Grid>
      <Grid item xs={12} sm={6}>
        <div ref={(el) => fieldRefs.current.experience_level = el}>
          <TextField 
            select 
            fullWidth 
            required 
            name="experience_level" 
            label="Experience Level" 
            value={formData.experience_level} 
            onChange={handleChange}
            inputProps={{ 'aria-required': true }}
          >
            <MenuItem value="Entry">Entry</MenuItem>
            <MenuItem value="Mid">Mid-level</MenuItem>
            <MenuItem value="Senior">Senior</MenuItem>
            <MenuItem value="Director+">Director+</MenuItem>
          </TextField>
        </div>
      </Grid>
    </Grid>
  );
}
