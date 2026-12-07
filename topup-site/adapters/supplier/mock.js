// Fake supplier for testing. Delivers after ~4 s.
// User IDs starting with 9999 fail, so you can test the failed/refund path.
const results = new Map();

module.exports = {
  name: 'mock',
  // Must return { status: 'success' | 'pending' | 'failed', sn?, message? }
  async topup({ ref, sku, userId, zoneId }) {
    const fail = userId.startsWith('9999');
    results.set(ref, { at: Date.now() + 4000, fail });
    return { status: 'pending', message: `Mock order ${sku} for ${userId}(${zoneId})` };
  },
  // Called by the poller for orders still processing. Same ref = same order, never a new purchase.
  async checkStatus(ref) {
    const r = results.get(ref);
    if (!r) return { status: 'failed', message: 'Unknown ref (server restarted?)' };
    if (Date.now() < r.at) return { status: 'pending' };
    return r.fail
      ? { status: 'failed', message: 'Mock failure (user ID starts with 9999)' }
      : { status: 'success', sn: 'MOCK-' + ref.slice(-6) };
  },
  // Real suppliers POST results to /api/callback/supplier. Return null if the request is not genuine.
  verifyCallback() { return null; },
};
