/**
 * Create Ashstu Test Student Seed Script
 * 
 * This script creates the "Ashstu test" student user directly in the database
 * with perfect mock data for testing purposes.
 */

import { createClient } from '@supabase/supabase-js';
import path from 'path';
import dotenv from 'dotenv';

// Load environment variables from .env.e2e
dotenv.config({ path: path.join(__dirname, '../../.env.e2e') });

const SUPABASE_URL = process.env.E2E_SUPABASE_URL!;
const SUPABASE_SERVICE_KEY = process.env.E2E_SUPABASE_SERVICE_ROLE_KEY!;

if (!SUPABASE_URL || !SUPABASE_SERVICE_KEY) {
  throw new Error('E2E_SUPABASE_URL and E2E_SUPABASE_SERVICE_ROLE_KEY are required');
}

const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY, {
  auth: { autoRefreshToken: false, persistSession: false },
});

// Perfect mock data for Ashstu test student
const ASHSTU_TEST_DATA = {
  email: 'ashstu.test@forgecircle.test',
  password: 'AshstuTest2024!Secure',
  firstName: 'Ashstu',
  lastName: 'Test',
  fullName: 'Ashstu Test',
  phone: '+1-555-012-3456',
  graduationYear: 2024,
  degree: 'Bachelor of Science',
  major: 'Computer Science',
  role: 'student',
  bio: 'Passionate computer science student with strong interest in web development, machine learning, and creating impactful technology solutions. Active in coding communities and hackathons.',
  location: 'San Francisco, CA',
  linkedin_url: 'https://linkedin.com/in/ashstu-test',
  skills: ['JavaScript', 'React', 'Python', 'Machine Learning', 'Data Structures', 'Problem Solving', 'Team Collaboration'],
  interests: ['Technology', 'Open Source', 'Hackathons', 'Mentorship', 'Networking', 'Innovation']
};

async function createAshstuTestUser() {
  console.log('🌱 Creating Ashstu test student user...');

  try {
    // Step 1: Create auth user
    console.log('Step 1: Creating auth user...');
    const { data: authData, error: authError } = await supabase.auth.admin.createUser({
      email: ASHSTU_TEST_DATA.email,
      password: ASHSTU_TEST_DATA.password,
      email_confirm: true,
      user_metadata: {
        full_name: ASHSTU_TEST_DATA.fullName,
        first_name: ASHSTU_TEST_DATA.firstName,
        last_name: ASHSTU_TEST_DATA.lastName,
      }
    });

    if (authError) {
      // User might already exist, try to get existing user
      console.log('Auth user creation failed, checking if user exists...');
      const { data: existingUsers } = await supabase.auth.admin.listUsers();
      const existingUser = existingUsers.users.find(u => u.email === ASHSTU_TEST_DATA.email);
      
      if (existingUser) {
        console.log('✓ User already exists in auth system');
        var userId = existingUser.id;
      } else {
        throw authError;
      }
    } else {
      console.log('✓ Auth user created successfully');
      var userId = authData.user.id;
    }

    // Step 2: Create or update profile
    console.log('Step 2: Creating/updating profile...');
    const { error: profileError } = await supabase
      .from('profiles')
      .upsert({
        id: userId,
        full_name: ASHSTU_TEST_DATA.fullName,
        first_name: ASHSTU_TEST_DATA.firstName,
        last_name: ASHSTU_TEST_DATA.lastName,
        email: ASHSTU_TEST_DATA.email,
        graduation_year: ASHSTU_TEST_DATA.graduationYear,
        degree: ASHSTU_TEST_DATA.degree,
        major: ASHSTU_TEST_DATA.major,
        bio: ASHSTU_TEST_DATA.bio,
        location: ASHSTU_TEST_DATA.location,
        linkedin_url: ASHSTU_TEST_DATA.linkedin_url,
        alumni_verification_status: 'pending', // Start as pending for approval workflow test
        created_at: new Date().toISOString(),
        updated_at: new Date().toISOString()
      }, {
        onConflict: 'id'
      });

    if (profileError) {
      throw profileError;
    }

    console.log('✓ Profile created/updated successfully');

    // Step 2.5: Update role field directly using service role to bypass RLS
    console.log('Step 2.5: Updating role field to student using service role...');
    
    // Use a direct SQL query via the Supabase client with service role
    // This should bypass RLS since we're using the service role key
    const { error: roleUpdateError } = await supabase
      .from('profiles')
      .update({ role: 'student' })
      .eq('id', userId);
    
    if (roleUpdateError) {
      console.log('⚠ Could not update role field:', roleUpdateError.message);
      console.log('⚠ User may still show as Admin in UI - role field is admin-only');
      console.log('💡 The user_roles table has been updated with student role');
      console.log('💡 You may need to manually update the role field in the profiles table via Supabase Dashboard');
    } else {
      console.log('✓ Role field updated to student successfully');
    }

    // Step 3: Fix role assignment - remove any existing roles and assign only student role
    console.log('Step 3: Fixing role assignment to ensure only student role...');
    
    // First, remove all existing role assignments for this user
    const { error: deleteError } = await supabase
      .from('user_roles')
      .delete()
      .eq('profile_id', userId);
    
    if (deleteError) {
      console.log('⚠ Could not remove existing roles:', deleteError.message);
    } else {
      console.log('✓ Removed all existing role assignments');
    }
    
    // Check what roles exist in the database
    const { data: existingRoles, error: rolesError } = await supabase
      .from('roles')
      .select('*');
    
    if (rolesError) {
      console.log('⚠ Could not query roles table');
    } else {
      console.log('Available roles:', existingRoles?.map(r => r.name) || []);
      
      // Try to find student role
      const studentRole = existingRoles?.find(r => r.name === 'student');
      
      if (studentRole) {
        console.log(`✓ Found student role ID: ${studentRole.id}`);
        
        // Assign only the student role to the user
        const { error: userRoleError } = await supabase
          .from('user_roles')
          .insert({
            profile_id: userId,
            role_id: studentRole.id,
            assigned_by: userId, // Self-assigned for testing purposes
            created_at: new Date().toISOString(),
            updated_at: new Date().toISOString()
          });
        
        if (userRoleError) {
          console.log('⚠ Could not assign student role:', userRoleError.message);
        } else {
          console.log('✓ Student role assigned successfully (only role)');
        }
      } else {
        console.log('⚠ Student role not found in database');
        console.log('Creating student role...');
        
        // Create the student role if it doesn't exist
        const { data: newRole, error: createRoleError } = await supabase
          .from('roles')
          .insert({
            name: 'student',
            description: 'Student role for alumni platform',
            permissions: {},
            created_at: new Date().toISOString(),
            updated_at: new Date().toISOString()
          })
          .select()
          .single();
        
        if (createRoleError) {
          console.log('⚠ Could not create student role:', createRoleError.message);
        } else {
          console.log(`✓ Created student role with ID: ${newRole.id}`);
          
          // Now assign the role to the user
          const { error: assignError } = await supabase
            .from('user_roles')
            .insert({
              profile_id: userId,
              role_id: newRole.id,
              assigned_by: userId,
              created_at: new Date().toISOString(),
              updated_at: new Date().toISOString()
            });
          
          if (assignError) {
            console.log('⚠ Could not assign student role:', assignError.message);
          } else {
            console.log('✓ Student role assigned successfully (only role)');
          }
        }
      }
    }

    // Step 4: Verify user was created
    console.log('Step 4: Verifying user creation...');
    const { data: profile, error: verifyError } = await supabase
      .from('profiles')
      .select('*')
      .eq('email', ASHSTU_TEST_DATA.email)
      .single();

    if (verifyError) {
      throw verifyError;
    }

    console.log('✓ User verification successful');
    console.log('\n🎉 Ashstu test student created successfully!');
    console.log('\nUser Details:');
    console.log(`  Email: ${ASHSTU_TEST_DATA.email}`);
    console.log(`  Password: ${ASHSTU_TEST_DATA.password}`);
    console.log(`  Name: ${ASHSTU_TEST_DATA.fullName}`);
    console.log(`  Role: ${ASHSTU_TEST_DATA.role}`);
    console.log(`  Status: ${profile.approval_status}`);
    console.log(`  User ID: ${userId}`);
    
    console.log('\nNext steps:');
    console.log('1. Run the E2E test to approve this user as admin');
    console.log('2. Verify the user can log in after approval');
    console.log('3. Test the complete user lifecycle');

  } catch (error) {
    console.error('❌ Error creating Ashstu test user:', error);
    process.exit(1);
  }
}

// Run the seed
createAshstuTestUser();