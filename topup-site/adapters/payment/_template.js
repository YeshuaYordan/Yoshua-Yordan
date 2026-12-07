// TEMPLATE for a real payment gateway (e.g. Tripay, Midtrans, Xendit, Duitku).
// Copy to adapters/payment/<name>.js, fill in using the gateway's OFFICIAL docs
// (sandbox first!), then set PAYMENT=<name> in .env.
module.exports = {
  name: 'template',
  // List the channels you enabled in the gateway dashboard. fee = extra Rp added to the price (or 0).
  methods: [{ code: 'QRIS', name: 'QRIS', group: 'qr', fee: 0 }], // group: qr | ewallet | bank
  // Create the invoice. Amount is already computed by the server. Set the gateway's
  // callback URL to  https://<your-domain>/api/callback/payment
  async createPayment({ orderId, amount, method, contact, itemName }) {
    throw new Error('Payment gateway not set up: see adapters/payment/_template.js');
    // return { payRef, payUrl };
  },
  // Verify the gateway's signature on the RAW body. Never trust an unsigned callback.
  // Return { orderId, status: 'paid' | 'expired' | 'failed', amount } or null if invalid.
  verifyCallback({ headers, rawBody }) {
    return null;
  },
};
