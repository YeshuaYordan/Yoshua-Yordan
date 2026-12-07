// Picks the supplier / payment / nickname adapters from .env.
// Every adapter starts as "mock" so the site works with no accounts.
function load(kind, name) {
  try { return require(`./${kind}/${name}`); }
  catch (e) { throw new Error(`Unknown ${kind} adapter "${name}" (create adapters/${kind}/${name}.js)`); }
}
module.exports = {
  supplier: load('supplier', process.env.SUPPLIER || 'mock'),
  payment: load('payment', process.env.PAYMENT || 'mock'),
  nickname: load('nickname', process.env.NICKNAME || 'mock'),
};
