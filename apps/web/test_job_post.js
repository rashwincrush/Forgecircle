const { createClient } = require('@supabase/supabase-js');
const supabase = createClient('http://127.0.0.1:54321', 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZS1kZW1vIiwicm9sZSI6ImFub24iLCJleHAiOjE5ODM4MTI5OTZ9.CRXP1A7WOeoJeXxjNni43kdQwgnWNReilDMblYTn_I0', { realtime: { enabled: false } });

(async () => {
  const { data, error } = await supabase.auth.signInWithPassword({
    email: 'acme.owner@forgecircle.test',
    password: 'ForgeP1lot2026!'
  });
  if (error) { console.error('sign in error', error); return; }
  const userId = data.user.id;
  const payload = {
    title: 'Test RPC Job ' + Date.now(),
    company_name: 'Acme-RPC-' + Date.now(),
    location: 'Bangalore, India',
    job_type: 'Full-time',
    description: 'V2 pilot job',
    contact_email: 'hiring@example.com',
    deadline: '2026-08-01',
    status: 'published',
    is_approved: true,
    is_active: true,
    approval_status: 'approved',
    job_origin: 'admin_posted',
    application_management_enabled: true,
    created_by: userId,
    user_id: userId
  };
  const { data: result, error: rpcErr } = await supabase.schema('public').rpc('create_job_safe', { p_job_data: payload });
  console.log('result', result, 'error', rpcErr);
})();
