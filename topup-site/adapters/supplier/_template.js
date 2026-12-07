// TEMPLATE for a real top-up supplier (e.g. Digiflazz, VIP Reseller, Apigames).
// Copy to adapters/supplier/<name>.js, fill in using the supplier's OFFICIAL API docs,
// then set SUPPLIER=<name> in .env. Not implemented on purpose: each supplier signs
// requests differently, and this must be written against their current docs.
module.exports = {
  name: 'template',
  // Place the order. `ref` is unique per attempt: send it as the supplier's ref/trx id
  // so the supplier rejects a duplicate instead of charging you twice.
  // customer number for MLBB is usually userId + zoneId (check the supplier's docs).
  async topup({ ref, sku, userId, zoneId }) {
    throw new Error('Supplier not set up: see adapters/supplier/_template.js');
    // return { status: 'success' | 'pending' | 'failed', sn, message };
  },
  // Ask the supplier for the status of `ref` (most suppliers: re-send the same ref).
  async checkStatus(ref) {
    throw new Error('Supplier not set up');
  },
  // Verify the supplier's webhook (signature header / secret) using the RAW body.
  // Return { ref, status: 'success' | 'failed' | 'pending', sn, message } or null if invalid.
  verifyCallback({ headers, rawBody }) {
    return null;
  },
};
