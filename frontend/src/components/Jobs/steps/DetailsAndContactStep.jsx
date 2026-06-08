import React from 'react';
import { Grid, TextField, MenuItem, Button, Avatar, Box, Typography, Divider } from '@mui/material';

/**
 * Step 2: Details & Contact
 * Collects department, industry, salary, deadline, education, logo, and contact info
 */
export default function DetailsAndContactStep({ 
  formData, 
  errors, 
  fieldRefs, 
  handleChange, 
  logoPreview, 
  handleLogoChange, 
  setLogoFile, 
  setLogoPreview 
}) {
  return (
    <Grid container spacing={3}>
      <Grid item xs={12} sm={6}>
        <TextField 
          fullWidth 
          name="department" 
          label="Department" 
          value={formData.department} 
          onChange={handleChange} 
          placeholder="e.g., Engineering" 
        />
      </Grid>
      <Grid item xs={12} sm={6}>
        <TextField 
          fullWidth 
          name="industry" 
          label="Industry" 
          value={formData.industry} 
          onChange={handleChange} 
          placeholder="e.g., Industry" 
        />
      </Grid>
      <Grid item xs={12} sm={6}>
        <div ref={(el) => fieldRefs.current.salary_min = el}>
          <TextField 
            fullWidth 
            name="salary_min" 
            label="Salary Minimum" 
            type="number" 
            value={formData.salary_min} 
            onChange={handleChange}
            error={!!errors.salary_min}
            helperText={errors.salary_min}
            inputProps={{ 'aria-describedby': errors.salary_min ? 'salary_min-error' : undefined }}
            FormHelperTextProps={{ id: 'salary_min-error', 'aria-live': 'polite' }}
          />
        </div>
      </Grid>
      <Grid item xs={12} sm={6}>
        <div ref={(el) => fieldRefs.current.salary_max = el}>
          <TextField 
            fullWidth 
            name="salary_max" 
            label="Salary Maximum" 
            type="number" 
            value={formData.salary_max} 
            onChange={handleChange}
            error={!!errors.salary_max}
            helperText={errors.salary_max}
            inputProps={{ 'aria-describedby': errors.salary_max ? 'salary_max-error' : undefined }}
            FormHelperTextProps={{ id: 'salary_max-error', 'aria-live': 'polite' }}
          />
        </div>
      </Grid>
      <Grid item xs={12} sm={6}>
        <div ref={(el) => fieldRefs.current.deadline = el}>
          <TextField 
            fullWidth 
            type="date" 
            name="deadline" 
            label="Application Deadline" 
            value={formData.deadline} 
            onChange={handleChange} 
            InputLabelProps={{ shrink: true }}
            error={!!errors.deadline}
            helperText={errors.deadline}
            inputProps={{ 'aria-describedby': errors.deadline ? 'deadline-error' : undefined, 'aria-required': true }}
            FormHelperTextProps={{ id: 'deadline-error', 'aria-live': 'polite' }}
          />
        </div>
      </Grid>
      <Grid item xs={12} sm={6}>
        <TextField 
          select 
          fullWidth 
          name="education_requirements" 
          label="Minimum Education Required" 
          value={formData.education_requirements} 
          onChange={handleChange}
        >
          <MenuItem value="">Not specified</MenuItem>
          <MenuItem value="other">High School</MenuItem>
          <MenuItem value="diploma">Diploma</MenuItem>
          <MenuItem value="bachelors">Bachelor's Degree</MenuItem>
          <MenuItem value="masters">Master's Degree</MenuItem>
          <MenuItem value="phd">Ph.D.</MenuItem>
          <MenuItem value="other">Professional Certification</MenuItem>
        </TextField>
      </Grid>
      <Grid item xs={12}>
        <Divider sx={{ my: 2 }}><Typography variant="overline">Job Logo</Typography></Divider>
      </Grid>
      <Grid item xs={12}>
        <Typography variant="subtitle1" gutterBottom>Job Logo (optional)</Typography>
        <Box sx={{ display: 'flex', alignItems: 'center', gap: 2 }}>
          <Avatar
            src={logoPreview || formData.logo_url || ''}
            alt="Job Logo Preview"
            sx={{ width: 60, height: 60, border: '1px solid #ddd' }}
          />
          <Button variant="outlined" component="label">
            Upload Job Logo
            <input
              type="file"
              hidden
              accept="image/png, image/jpeg, image/jpg, image/gif, image/svg+xml, image/webp"
              onChange={handleLogoChange}
            />
          </Button>
          {logoPreview && (
            <Button
              size="small"
              onClick={() => {
                setLogoFile(null);
                setLogoPreview('');
              }}
            >
              Remove
            </Button>
          )}
        </Box>
        <Typography variant="caption" color="text.secondary">
          This logo is stored only on this job post and is not linked to any company profile.
        </Typography>
      </Grid>
      <Grid item xs={12}>
        <Divider sx={{ my: 2 }}><Typography variant="overline">Contact Information</Typography></Divider>
      </Grid>
      <Grid item xs={12} sm={6}>
        <TextField 
          fullWidth 
          name="contact_name" 
          label="Hiring Manager Name" 
          value={formData.contact_name} 
          onChange={handleChange} 
          placeholder="e.g., John Smith" 
        />
      </Grid>
      <Grid item xs={12} sm={6}>
        <div ref={(el) => fieldRefs.current.contact_email = el}>
          <TextField 
            fullWidth 
            name="contact_email" 
            type="email" 
            label="Hiring Contact Email" 
            value={formData.contact_email} 
            onChange={handleChange} 
            error={!!errors.contact_email} 
            helperText={errors.contact_email}
            inputProps={{ 'aria-describedby': errors.contact_email ? 'contact_email-error' : undefined, 'aria-required': true }}
            FormHelperTextProps={{ id: 'contact_email-error', 'aria-live': 'polite' }}
          />
        </div>
      </Grid>
      <Grid item xs={12} sm={6}>
        <TextField 
          fullWidth 
          name="contact_phone" 
          label="Hiring Contact Phone" 
          value={formData.contact_phone} 
          onChange={handleChange} 
          placeholder="e.g., +91 98765 43210" 
        />
      </Grid>
    </Grid>
  );
}
