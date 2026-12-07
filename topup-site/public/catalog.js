// Nexora catalog: games, their player-info fields, and demo packages.
// Shared by the server (require) and the browser preview (window.NX_CATALOG).
// Package prices are DEMO PLACEHOLDERS: replace them with real supplier prices in /admin.
(function (root) {
  const C = {
    games: [
      {
        slug: 'mlbb', img: 'assets/games/mlbb.webp', name: 'Mobile Legends: Bang Bang', category: 'MOBA', currency: 'Diamonds', region: 'Indonesia',
        desc: { en: '5v5 mobile MOBA. Diamonds buy heroes, skins and passes.', id: 'MOBA 5v5 di HP. Diamond untuk beli hero, skin dan pass.' },
        nick: true, colors: ['#2563eb', '#8b5cf6'], glyph: 'ML',
        fields: [
          { key: 'userId', label: 'User ID', kind: 'digits', min: 4, max: 12, ph: '12345678' },
          { key: 'zoneId', label: 'Zone ID', kind: 'digits', min: 1, max: 6, ph: '1234' },
        ],
        hint: { en: 'Open your profile in the game. The numbers under your name look like 12345678 (1234): the number in brackets is the Zone ID.', id: 'Buka profil di game. Angka di bawah nama contohnya 12345678 (1234): angka dalam kurung adalah Zone ID.' },
      },
      {
        slug: 'ff', img: 'assets/games/ff.webp', name: 'Free Fire', category: 'Battle Royale', currency: 'Diamonds', region: 'Indonesia',
        desc: { en: 'Fast 10-minute battle royale. Diamonds buy characters, pets and bundles.', id: 'Battle royale cepat 10 menit. Diamond untuk karakter, pet dan bundle.' },
        nick: true, colors: ['#ea580c', '#8b5cf6'], glyph: 'FF',
        fields: [{ key: 'userId', label: 'Player ID', kind: 'digits', min: 6, max: 12, ph: '123456789' }],
        hint: { en: 'Tap your avatar in the top-left corner of the lobby to see your Player ID.', id: 'Ketuk avatar di pojok kiri atas lobby untuk melihat Player ID.' },
      },
      {
        slug: 'pubgm', img: 'assets/games/pubgm.webp', name: 'PUBG Mobile', category: 'Battle Royale', currency: 'UC', region: 'Global',
        desc: { en: 'Battle royale on mobile. UC buys Royale Pass, outfits and crates.', id: 'Battle royale di HP. UC untuk Royale Pass, outfit dan crate.' },
        nick: true, colors: ['#ca8a04', '#6d28d9'], glyph: 'PM',
        fields: [{ key: 'userId', label: 'Character ID', kind: 'digits', min: 6, max: 12, ph: '5123456789' }],
        hint: { en: 'Your Character ID is on your profile page, under your name.', id: 'Character ID ada di halaman profil, di bawah nama.' },
      },
      {
        slug: 'genshin', img: 'assets/games/genshin.webp', name: 'Genshin Impact', category: 'RPG', currency: 'Genesis Crystals', region: 'Global',
        desc: { en: 'Open-world action RPG. Genesis Crystals convert to Primogems and outfits.', id: 'RPG aksi dunia terbuka. Genesis Crystal bisa ditukar Primogem dan outfit.' },
        nick: false, colors: ['#0891b2', '#7c3aed'], glyph: 'GI',
        fields: [
          { key: 'userId', label: 'UID', kind: 'digits', min: 9, max: 10, ph: '812345678' },
          { key: 'zoneId', label: 'Server', kind: 'select', options: ['Asia', 'America', 'Europe', 'TW, HK, MO'] },
        ],
        hint: { en: 'Your UID is in the bottom-right corner of the game screen.', id: 'UID ada di pojok kanan bawah layar game.' },
      },
    ],
    // [name, amount, cost, price] per game. DEMO PLACEHOLDERS.
    packages: {
      mlbb: [['Diamonds', 5, 1450, 1600], ['Diamonds', 12, 3400, 3700], ['Diamonds', 19, 5300, 5800], ['Diamonds', 28, 7800, 8500], ['Diamonds', 44, 12100, 13200], ['Diamonds', 59, 16200, 17600], ['Diamonds', 85, 23300, 25300], ['Diamonds', 170, 46500, 50500], ['Diamonds', 240, 65700, 71400], ['Diamonds', 296, 81000, 88000], ['Diamonds', 408, 111700, 121400], ['Diamonds', 568, 155400, 168900], ['Diamonds', 875, 239400, 260000], ['Diamonds', 2010, 545000, 592000]],
      ff: [['Diamonds', 5, 800, 900], ['Diamonds', 12, 1800, 2000], ['Diamonds', 50, 7100, 7800], ['Diamonds', 70, 9500, 10400], ['Diamonds', 140, 19000, 20800], ['Diamonds', 355, 47500, 52000], ['Diamonds', 720, 95000, 104000], ['Diamonds', 1450, 190000, 208000]],
      pubgm: [['UC', 60, 14200, 15500], ['UC', 325, 71000, 77500], ['UC', 660, 142000, 155000], ['UC', 1800, 355000, 387000], ['UC', 3850, 710000, 775000], ['UC', 8100, 1420000, 1549000]],
      genshin: [['Genesis Crystals', 60, 14500, 16000], ['Genesis Crystals', 330, 73000, 79000], ['Genesis Crystals', 1090, 230000, 249000], ['Genesis Crystals', 2240, 470000, 509000], ['Genesis Crystals', 3880, 730000, 790000], ['Genesis Crystals', 8080, 1460000, 1580000], ['Blessing of the Welkin Moon', 1, 73000, 79000]],
    },
    // Payment methods used in DEMO mode. Real ones come from the payment adapter.
    demoMethods: [
      { code: 'QRIS', name: 'QRIS', group: 'qr', fee: 0 },
      { code: 'DANA', name: 'DANA', group: 'ewallet', fee: 1000 },
      { code: 'OVO', name: 'OVO', group: 'ewallet', fee: 1000 },
      { code: 'GOPAY', name: 'GoPay', group: 'ewallet', fee: 1000 },
      { code: 'BCAVA', name: 'BCA Virtual Account', group: 'bank', fee: 4000 },
      { code: 'BRIVA', name: 'BRI Virtual Account', group: 'bank', fee: 4000 },
    ],
  };
  if (typeof module !== 'undefined' && module.exports) module.exports = C; else root.NX_CATALOG = C;
})(this);
