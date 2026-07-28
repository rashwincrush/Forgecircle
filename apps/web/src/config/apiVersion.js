// P2-CONTRACT: Canonical API version for the web client.
// This is sent on every Edge Function invocation and RPC call so the backend
// can enforce semantic version compatibility via the api_versions table.
export const API_VERSION = '1.0';
