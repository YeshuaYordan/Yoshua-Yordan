// TEMPLATE for a real nickname check. Many top-up suppliers offer a
// "check username / cek ID" endpoint for MLBB (User ID + Zone ID). Copy this file,
// fill it in from your supplier's OFFICIAL docs, then set NICKNAME=<name> in .env.
// Do not call other shops' internal endpoints.
module.exports = {
  name: 'template',
  async check({ game, userId, zoneId }) {
    throw new Error('Nickname check not set up: see adapters/nickname/_template.js');
    // return { found: true, nickname } or { found: false };
  },
};
