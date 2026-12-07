// Talks to the Nexora server. The browser-only preview swaps this file for api-mock.js.
window.NX_API = (function () {
  async function call(path, body) {
    const r = await fetch(path, body
      ? { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) }
      : { cache: 'no-store' });
    const d = await r.json().catch(() => ({}));
    if (!r.ok) { const e = new Error(d.error || 'Something went wrong. Please try again.'); e.field = d.field; e.status = r.status; throw e; }
    return d;
  }
  return {
    mode: 'server',
    config: () => call('api/config'),
    packages: (game) => call('api/packages?game=' + encodeURIComponent(game)),
    checkNickname: (game, fields) => call('api/check-nickname', { game, fields }),
    createOrder: (body) => call('api/orders', body),
    order: (id) => call('api/orders/' + encodeURIComponent(id)),
    mockPay: (body) => call('api/mock-pay', body),
    support: (body) => call('api/support', body),
  };
})();
