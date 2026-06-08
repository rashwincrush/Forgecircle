import React from 'react';
import { Grid, TextField } from '@mui/material';

/**
 * Step 1: Job Content
 * Collects job description, responsibilities, and skills
 */
export default function JobContentStep({ formData, errors, fieldRefs, handleChange }) {
  return (
    <Grid container spacing={3}>
      <Grid item xs={12}>
        <div ref={(el) => fieldRefs.current.description = el}>
          <TextField
            fullWidth
            multiline
            rows={3}
            name="description"
            label="Job Description"
            value={formData.description}
            onChange={handleChange}
            error={!!errors.description}
            helperText={errors.description || 'Add your required qualification inside the description.'}
            inputProps={{ 'aria-describedby': errors.description ? 'description-error' : undefined }}
            FormHelperTextProps={{ id: 'description-error', 'aria-live': 'polite' }}
          />
        </div>
      </Grid>
      <Grid item xs={12}>
        <TextField 
          fullWidth 
          multiline 
          rows={5} 
          name="requirements" 
          label="Responsibilities" 
          value={formData.requirements} 
          onChange={handleChange} 
          placeholder="" 
        />
      </Grid>
      <Grid item xs={12}>
        <TextField 
          fullWidth 
          name="nice_to_have_skills" 
          label="Nice-to-have Skills (comma-separated)" 
          value={formData.nice_to_have_skills} 
          onChange={handleChange} 
          placeholder="e.g., AutoCAD, Project Management" 
        />
      </Grid>
    </Grid>
  );
}
