-- PostgREST cannot disambiguate the no-argument get_my_permissions() RPC when an
-- overloaded get_my_permissions(uuid) function also exists. The frontend calls
-- get_my_permissions() without parameters, so the overload breaks canonical
-- permission resolution and causes ProtectedRoute to deny all authenticated
-- access. Drop the unused overload and keep the no-argument version.
DROP FUNCTION IF EXISTS public.get_my_permissions(uuid);
