// Fake MLBB nickname check. Returns a made-up name; IDs ending in 404 are "not found".
// There is no official public Moonton API: in production use your supplier's
// "check username / cek ID" endpoint (copy _template.js).
const A = ['Shadow', 'Crimson', 'Silent', 'Lunar', 'Iron', 'Storm', 'Frost', 'Blaze'];
const B = ['Hunter', 'Fang', 'Knight', 'Ranger', 'Mage', 'Tiger', 'Viper', 'Wolf'];

module.exports = {
  name: 'mock',
  // Return { found: true, nickname } or { found: false }
  async check({ game, userId, zoneId }) {
    if (userId.endsWith('404')) return { found: false };
    const n = Number(userId.slice(-6)) + (Number(zoneId) || 0);
    return { found: true, nickname: `${A[n % 8]}${B[(n >> 3) % 8]}${userId.slice(-2)}` };
  },
};
