// Re-export connection helpers from the API boundary layer.
export {
  getLatestEdge,
  fetchRel,
  idempotentConnect,
  connectTo,
  updateEdge,
  acceptPending,
  declinePending,
  cancelPending,
  removeConnection,
  requestConnectionForJob,
  requestConnectionForEvent,
} from '../api/connections';
