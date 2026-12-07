// Fake payment gateway. The "pay" page posts a signed callback exactly like a real
// gateway would, so the real callback code path gets tested.
const crypto = require('node:crypto');
const SECRET = process.env.MOCK_PAY_SECRET || 'mock-secret';
const sign = (s) => crypto.createHmac('sha256', SECRET).update(s).digest('hex');

module.exports = {
  name: 'mock',
  methods: [
    { code: 'QRIS', name: 'QRIS', fee: 0 },
    { code: 'DANA', name: 'DANA', fee: 0 },
    { code: 'OVO', name: 'OVO', fee: 0 },
    { code: 'BCAVA', name: 'BCA Virtual Account', fee: 0 },
  ],
  async createPayment({ orderId, amount, method }) {
    // A real gateway returns its own checkout URL / QR string here.
    const token = sign(`${orderId}:${amount}`);
    return { payRef: 'MOCK-' + orderId, payUrl: `/mock-pay.html?order=${orderId}&amount=${amount}&t=${token}` };
  },
  // Return { orderId, status: 'paid' | 'expired' | 'failed', amount } or null if the signature is wrong.
  verifyCallback({ headers, rawBody }) {
    const sig = String(headers['x-signature'] || '');
    const good = sign(rawBody);
    if (sig.length !== good.length || !crypto.timingSafeEqual(Buffer.from(sig), Buffer.from(good))) return null;
    const b = JSON.parse(rawBody);
    return { orderId: b.orderId, status: b.status, amount: Number(b.amount) };
  },
  // Only used by the mock pay page (the browser can't know the secret in real life).
  _signForMockPage(orderId, amount, t, body) {
    return t === sign(`${orderId}:${amount}`) ? sign(body) : null;
  },
};
