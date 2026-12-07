// Nexora shared UI: i18n, header, footer, game art, toasts, modals, order history, animation.
(function () {
  const store = {
    get(k) { try { return localStorage.getItem(k); } catch { return null; } },
    set(k, v) { try { localStorage.setItem(k, v); } catch { /* private mode */ } },
    del(k) { try { localStorage.removeItem(k); } catch { /* private mode */ } },
  };

  // ---------- i18n (EN default, ID available) ----------
  const L = {
    en: {
      'nav.home': 'Home', 'nav.games': 'Games', 'nav.promos': 'Promotions', 'nav.help': 'Help Center',
      search: 'Search', signin: 'Sign In', account: 'Account', menu: 'Menu', close: 'Close', language: 'Language',
      'search.title': 'Search games', 'search.ph': 'Type a game name', 'search.none': 'No games match your search.',
      'signin.title': 'Sign in', 'signin.body': 'Accounts are not available yet. You can buy without an account: orders you place on this device appear in My Orders.',
      'signin.orders': 'Open My Orders', dev: 'Development placeholder',
      demo: 'Demo mode: payments and deliveries are simulated. No real money moves.',
      'art.ph': 'Artwork placeholder',
      'f.about': 'Nexora is a digital game store for game currencies and in-game items.',
      'f.popular': 'Popular games', 'f.support': 'Support', 'f.legal': 'Legal', 'f.track': 'Track an order', 'f.contact': 'Contact support',
      'f.faq': 'FAQ', 'f.orders': 'My Orders', terms: 'Terms of Service', privacy: 'Privacy Policy', refund: 'Refund Policy',
      'f.contactInfo': 'Contact', 'f.ph': 'Social media links are placeholders.',
      'f.rights': '© 2026 Nexora. Game names and trademarks belong to their owners.',
      'hero.h': 'Your Game. Your Power.', 'hero.p': 'Top up your favorite games with a smooth, secure, and simple experience.',
      'hero.explore': 'Explore Games', 'hero.promos': 'View Promotions',
      'trust.1': 'Account check before you pay', 'trust.2': 'QRIS, e-wallets and bank transfer', 'trust.3': 'Live order tracking',
      'pop.h': 'Popular Games', 'pop.p': 'Find your favorite game and get back to playing.', 'pop.all': 'View All Games',
      'promo.h': 'More Value. More Gaming.', 'promo.p': 'Discover available deals and special offers.', 'promo.btn': 'See Promotions',
      'why.h': 'Why Choose Nexora',
      'why.1': 'Fast Processing', 'why.1p': 'Get your purchases processed efficiently.',
      'why.2': 'Secure Payments', 'why.2p': 'Complete your purchases through trusted payment providers.',
      'why.3': 'Easy Top-Up', 'why.3p': 'Find your game and follow a simple checkout process.',
      'why.4': 'Responsive Support', 'why.4p': 'Get help whenever you need assistance.',
      'games.h': 'All Games', 'games.p': 'Choose a game to start your top-up.', all: 'All',
      'games.empty': 'No games found', 'games.emptyp': 'Try another name or category.',
      's1': 'Enter player information', 's2': 'Select product', 's3': 'Select payment method', 's4': 'Review order',
      check: 'Check account', checking: 'Checking…', 'acc.found': 'Account found:', 'acc.sure': 'Make sure this is your account.',
      'acc.none': 'Account not found. Check your player information.', 'acc.nocheck': 'This game has no account check. Double-check your details before you pay.',
      'g.qr': 'QR payment', 'g.ewallet': 'E-wallets', 'g.bank': 'Bank transfer', fee: 'Fee', nofee: 'No fee',
      contact: 'Email or WhatsApp', 'contact.hint': 'For your receipt and order updates.',
      'sum.game': 'Game', 'sum.player': 'Player', 'sum.product': 'Product', 'sum.price': 'Price', 'sum.fee': 'Fees',
      'sum.method': 'Payment', 'sum.total': 'Total', 'sum.account': 'Account',
      cont: 'Continue to Payment', processing: 'Processing…', total: 'Total',
      'after': 'After the payment provider confirms your payment, your order is sent to the game automatically. You can follow it on the order page.',
      'demo.prices': 'Demo prices: placeholders until real prices are set.',
      'err.player': 'Check your player information.', 'err.product': 'Choose a product.', 'err.method': 'Choose a payment method.',
      'err.contact': 'Enter a valid email or WhatsApp number.', 'err.email': 'Enter a valid email.', 'err.category': 'Choose a category.',
      'err.message': 'Write at least 10 characters.', 'err.orderId': 'This order number looks wrong.', 'err.load': 'Could not load. Check your connection and try again.',
      retry: 'Try again', 'g.notfound': 'Game not found', 'g.notfoundp': 'This game is not in our store.', browse: 'Browse games',
      'o.title': 'Order status', 'o.number': 'Order number', 'o.date': 'Date', 'o.ref': 'Delivery reference',
      'o.pay': 'Continue payment', 'o.again': 'Top up again', 'o.help': 'Get help', 'o.save': 'Save your order number. This page updates automatically.',
      'o.notfound': 'Order not found', 'o.notfoundp': 'Check the order number and try again.',
      'st.pending': 'Pending', 'st.paid': 'Processing', 'st.processing': 'Processing', 'st.success': 'Completed', 'st.failed': 'Failed', 'st.expired': 'Expired', 'st.refunded': 'Refunded',
      'sh.pending': 'Waiting for payment', 'sh.processing': 'Payment confirmed', 'sh.success': 'Top-up delivered', 'sh.failed': 'Delivery failed', 'sh.expired': 'Order expired', 'sh.refunded': 'Payment refunded',
      'sp.pending': 'We are waiting for the payment provider to confirm your payment.',
      'sp.processing': 'Your payment is confirmed. Your top-up is being delivered to the game.',
      'sp.success': 'Your top-up was delivered. It can take a few minutes to show in the game.',
      'sp.failed': 'We could not deliver this top-up. Contact support with your order number for a refund.',
      'sp.expired': 'This order was not paid in time. If money left your account, contact support with your order number.',
      'sp.refunded': 'This payment was refunded.',
      't.pay': 'Payment', 't.proc': 'Processing', 't.done': 'Delivered',
      'pd.title': 'Demo payment', 'pd.p': 'This page exists only in development. A real payment provider page replaces it.',
      'pd.ok': 'Simulate successful payment', 'pd.cancel': 'Simulate cancelled payment',
      'a.h': 'My Account', 'a.profile': 'Profile', 'a.profilep': 'Sign-in is not available yet. Your orders are saved on this device only.',
      'a.orders': 'Order history', 'a.ordersp': 'Orders placed on this device.', 'a.empty': 'No orders yet', 'a.emptyp': 'Orders you place on this device appear here.',
      'a.settings': 'Settings', 'a.clear': 'Clear order history on this device', 'a.clearSure': 'Tap again to clear. Orders are not cancelled.',
      'a.cleared': 'Order history cleared.', 'a.support': 'Support', 'a.supportp': 'Questions about an order or a payment?',
      'th.order': 'Order', 'th.game': 'Game', 'th.product': 'Product', 'th.total': 'Total', 'th.status': 'Status', 'th.date': 'Date', view: 'View',
      'h.h': 'Help Center', 'h.p': 'Track an order, find answers, or contact our support team.',
      'tr.h': 'Track your order', 'tr.ph': 'Order number, e.g. INV2612…', 'tr.btn': 'Track', 'tr.bad': 'Enter your order number.',
      'faq.h': 'Frequently asked questions',
      'faq.q1': 'How long does a top-up take?', 'faq.a1': 'Your order is sent to the game as soon as the payment provider confirms your payment. You can follow each step on the order page.',
      'faq.q2': 'Where do I find my player ID?', 'faq.a2': 'Each game page explains where to find the ID in that game, under the player information fields.',
      'faq.q3': 'I paid but did not get my item.', 'faq.a3': 'Open the order page first. If it says Failed, or it stays on Processing for more than an hour, contact support with your order number.',
      'faq.q4': 'Can I get a refund?', 'faq.a4': 'If an order fails after payment, the full amount is refunded. Top-ups delivered to the account you entered cannot be refunded, so check your player information before you pay.',
      'faq.q5': 'Do I need an account?', 'faq.a5': 'No. You can buy without an account. Keep your order number to track your order.',
      'pa.h': 'Payment assistance', 'pa.p': 'Only pay on the payment page opened from Nexora. Unpaid orders expire after 60 minutes. If money left your account but the order still says Pending, contact support with your order number and proof of payment.',
      'rf.h': 'Refund information', 'rf.p': 'Failed orders are refunded in full. Read the Refund Policy for how and when refunds are made.',
      'cs.h': 'Contact support', 'cs.p': 'Send us a message and we will reply by email.',
      'cs.order': 'Order number (optional)', 'cs.email': 'Email address', 'cs.cat': 'Issue category', 'cs.msg': 'Message', 'cs.send': 'Send message', 'cs.sending': 'Sending…',
      'cs.choose': 'Choose a category', 'cat.order': 'Order problem', 'cat.payment': 'Payment problem', 'cat.refund': 'Refund', 'cat.account': 'Account', 'cat.other': 'Other',
      'cs.sent': 'Message received. Your ticket number is', 'cs.sentp': 'We will reply to your email.',
      'pr.h': 'Promotions', 'pr.p': 'Deals and special offers on Nexora.', 'pr.empty': 'No promotions right now',
      'pr.emptyp': 'Real deals will appear here when they are available. Prices on game pages are always the current prices.',
      'lg.tpl': 'Template text. Review it with a legal adviser before launch.',
    },
    id: {
      'nav.home': 'Beranda', 'nav.games': 'Game', 'nav.promos': 'Promo', 'nav.help': 'Pusat Bantuan',
      search: 'Cari', signin: 'Masuk', account: 'Akun', menu: 'Menu', close: 'Tutup', language: 'Bahasa',
      'search.title': 'Cari game', 'search.ph': 'Ketik nama game', 'search.none': 'Tidak ada game yang cocok.',
      'signin.title': 'Masuk', 'signin.body': 'Akun belum tersedia. Kamu bisa beli tanpa akun: pesanan dari perangkat ini muncul di Pesanan Saya.',
      'signin.orders': 'Buka Pesanan Saya', dev: 'Placeholder pengembangan',
      demo: 'Mode demo: pembayaran dan pengiriman disimulasikan. Tidak ada uang asli.',
      'art.ph': 'Placeholder artwork',
      'f.about': 'Nexora adalah toko game digital untuk mata uang game dan item dalam game.',
      'f.popular': 'Game populer', 'f.support': 'Bantuan', 'f.legal': 'Legal', 'f.track': 'Lacak pesanan', 'f.contact': 'Hubungi bantuan',
      'f.faq': 'FAQ', 'f.orders': 'Pesanan Saya', terms: 'Syarat Layanan', privacy: 'Kebijakan Privasi', refund: 'Kebijakan Refund',
      'f.contactInfo': 'Kontak', 'f.ph': 'Link media sosial masih placeholder.',
      'f.rights': '© 2026 Nexora. Nama game dan merek dagang milik pemiliknya masing-masing.',
      'hero.h': 'Game Kamu. Kekuatan Kamu.', 'hero.p': 'Top up game favoritmu dengan pengalaman yang lancar, aman, dan simpel.',
      'hero.explore': 'Jelajahi Game', 'hero.promos': 'Lihat Promo',
      'trust.1': 'Cek akun sebelum bayar', 'trust.2': 'QRIS, e-wallet dan transfer bank', 'trust.3': 'Lacak pesanan langsung',
      'pop.h': 'Game Populer', 'pop.p': 'Temukan game favoritmu dan kembali bermain.', 'pop.all': 'Lihat Semua Game',
      'promo.h': 'Lebih Hemat. Lebih Banyak Main.', 'promo.p': 'Temukan penawaran dan promo yang tersedia.', 'promo.btn': 'Lihat Promo',
      'why.h': 'Kenapa Nexora',
      'why.1': 'Proses Cepat', 'why.1p': 'Pembelianmu diproses dengan efisien.',
      'why.2': 'Pembayaran Aman', 'why.2p': 'Bayar lewat penyedia pembayaran terpercaya.',
      'why.3': 'Top Up Mudah', 'why.3p': 'Pilih game dan ikuti langkah checkout yang simpel.',
      'why.4': 'Bantuan Responsif', 'why.4p': 'Dapatkan bantuan kapan pun kamu butuh.',
      'games.h': 'Semua Game', 'games.p': 'Pilih game untuk mulai top up.', all: 'Semua',
      'games.empty': 'Game tidak ditemukan', 'games.emptyp': 'Coba nama atau kategori lain.',
      's1': 'Masukkan data pemain', 's2': 'Pilih produk', 's3': 'Pilih metode pembayaran', 's4': 'Tinjau pesanan',
      check: 'Cek akun', checking: 'Mengecek…', 'acc.found': 'Akun ditemukan:', 'acc.sure': 'Pastikan ini akun kamu.',
      'acc.none': 'Akun tidak ditemukan. Periksa data pemain.', 'acc.nocheck': 'Game ini tidak punya cek akun. Periksa lagi datamu sebelum bayar.',
      'g.qr': 'Pembayaran QR', 'g.ewallet': 'E-wallet', 'g.bank': 'Transfer bank', fee: 'Biaya', nofee: 'Tanpa biaya',
      contact: 'Email atau WhatsApp', 'contact.hint': 'Untuk bukti dan info pesanan.',
      'sum.game': 'Game', 'sum.player': 'Pemain', 'sum.product': 'Produk', 'sum.price': 'Harga', 'sum.fee': 'Biaya',
      'sum.method': 'Pembayaran', 'sum.total': 'Total', 'sum.account': 'Akun',
      cont: 'Lanjut ke Pembayaran', processing: 'Memproses…', total: 'Total',
      'after': 'Setelah penyedia pembayaran mengonfirmasi pembayaranmu, pesanan dikirim ke game secara otomatis. Kamu bisa memantaunya di halaman pesanan.',
      'demo.prices': 'Harga demo: placeholder sampai harga asli diatur.',
      'err.player': 'Periksa data pemain.', 'err.product': 'Pilih produk.', 'err.method': 'Pilih metode pembayaran.',
      'err.contact': 'Masukkan email atau nomor WhatsApp yang valid.', 'err.email': 'Masukkan email yang valid.', 'err.category': 'Pilih kategori.',
      'err.message': 'Tulis minimal 10 karakter.', 'err.orderId': 'Nomor pesanan sepertinya salah.', 'err.load': 'Gagal memuat. Periksa koneksi lalu coba lagi.',
      retry: 'Coba lagi', 'g.notfound': 'Game tidak ditemukan', 'g.notfoundp': 'Game ini tidak ada di toko kami.', browse: 'Lihat game',
      'o.title': 'Status pesanan', 'o.number': 'Nomor pesanan', 'o.date': 'Tanggal', 'o.ref': 'Referensi pengiriman',
      'o.pay': 'Lanjutkan pembayaran', 'o.again': 'Top up lagi', 'o.help': 'Minta bantuan', 'o.save': 'Simpan nomor pesananmu. Halaman ini diperbarui otomatis.',
      'o.notfound': 'Pesanan tidak ditemukan', 'o.notfoundp': 'Periksa nomor pesanan lalu coba lagi.',
      'st.pending': 'Menunggu', 'st.paid': 'Diproses', 'st.processing': 'Diproses', 'st.success': 'Selesai', 'st.failed': 'Gagal', 'st.expired': 'Kedaluwarsa', 'st.refunded': 'Dikembalikan',
      'sh.pending': 'Menunggu pembayaran', 'sh.processing': 'Pembayaran diterima', 'sh.success': 'Top up terkirim', 'sh.failed': 'Pengiriman gagal', 'sh.expired': 'Pesanan kedaluwarsa', 'sh.refunded': 'Dana dikembalikan',
      'sp.pending': 'Kami menunggu konfirmasi dari penyedia pembayaran.',
      'sp.processing': 'Pembayaran sudah dikonfirmasi. Top up sedang dikirim ke game.',
      'sp.success': 'Top up sudah terkirim. Bisa butuh beberapa menit sampai muncul di game.',
      'sp.failed': 'Top up tidak bisa dikirim. Hubungi bantuan dengan nomor pesanan untuk refund.',
      'sp.expired': 'Pesanan tidak dibayar tepat waktu. Kalau uang sudah terpotong, hubungi bantuan dengan nomor pesanan.',
      'sp.refunded': 'Pembayaran ini sudah dikembalikan.',
      't.pay': 'Pembayaran', 't.proc': 'Diproses', 't.done': 'Terkirim',
      'pd.title': 'Pembayaran demo', 'pd.p': 'Halaman ini hanya ada saat pengembangan. Nanti diganti halaman penyedia pembayaran asli.',
      'pd.ok': 'Simulasikan pembayaran berhasil', 'pd.cancel': 'Simulasikan pembayaran batal',
      'a.h': 'Akun Saya', 'a.profile': 'Profil', 'a.profilep': 'Login belum tersedia. Pesananmu hanya tersimpan di perangkat ini.',
      'a.orders': 'Riwayat pesanan', 'a.ordersp': 'Pesanan dari perangkat ini.', 'a.empty': 'Belum ada pesanan', 'a.emptyp': 'Pesanan dari perangkat ini akan muncul di sini.',
      'a.settings': 'Pengaturan', 'a.clear': 'Hapus riwayat pesanan di perangkat ini', 'a.clearSure': 'Ketuk lagi untuk menghapus. Pesanan tidak dibatalkan.',
      'a.cleared': 'Riwayat pesanan dihapus.', 'a.support': 'Bantuan', 'a.supportp': 'Ada pertanyaan tentang pesanan atau pembayaran?',
      'th.order': 'Pesanan', 'th.game': 'Game', 'th.product': 'Produk', 'th.total': 'Total', 'th.status': 'Status', 'th.date': 'Tanggal', view: 'Lihat',
      'h.h': 'Pusat Bantuan', 'h.p': 'Lacak pesanan, cari jawaban, atau hubungi tim bantuan.',
      'tr.h': 'Lacak pesanan', 'tr.ph': 'Nomor pesanan, contoh INV2612…', 'tr.btn': 'Lacak', 'tr.bad': 'Masukkan nomor pesanan.',
      'faq.h': 'Pertanyaan umum',
      'faq.q1': 'Berapa lama top up diproses?', 'faq.a1': 'Pesanan dikirim ke game begitu penyedia pembayaran mengonfirmasi pembayaranmu. Kamu bisa memantau setiap langkah di halaman pesanan.',
      'faq.q2': 'Di mana menemukan ID pemain?', 'faq.a2': 'Setiap halaman game menjelaskan letak ID di game tersebut, di bawah kolom data pemain.',
      'faq.q3': 'Sudah bayar tapi item belum masuk.', 'faq.a3': 'Buka halaman pesanan dulu. Kalau tertulis Gagal, atau tetap Diproses lebih dari satu jam, hubungi bantuan dengan nomor pesanan.',
      'faq.q4': 'Apakah bisa refund?', 'faq.a4': 'Kalau pesanan gagal setelah dibayar, dana dikembalikan penuh. Top up yang sudah terkirim ke akun yang kamu masukkan tidak bisa direfund, jadi periksa data pemain sebelum bayar.',
      'faq.q5': 'Perlu punya akun?', 'faq.a5': 'Tidak. Kamu bisa beli tanpa akun. Simpan nomor pesanan untuk melacaknya.',
      'pa.h': 'Bantuan pembayaran', 'pa.p': 'Bayar hanya di halaman pembayaran yang dibuka dari Nexora. Pesanan yang belum dibayar kedaluwarsa setelah 60 menit. Kalau uang sudah terpotong tapi status masih Menunggu, hubungi bantuan dengan nomor pesanan dan bukti bayar.',
      'rf.h': 'Info refund', 'rf.p': 'Pesanan gagal dikembalikan penuh. Baca Kebijakan Refund untuk cara dan waktu pengembalian.',
      'cs.h': 'Hubungi bantuan', 'cs.p': 'Kirim pesan dan kami akan membalas lewat email.',
      'cs.order': 'Nomor pesanan (opsional)', 'cs.email': 'Alamat email', 'cs.cat': 'Kategori masalah', 'cs.msg': 'Pesan', 'cs.send': 'Kirim pesan', 'cs.sending': 'Mengirim…',
      'cs.choose': 'Pilih kategori', 'cat.order': 'Masalah pesanan', 'cat.payment': 'Masalah pembayaran', 'cat.refund': 'Refund', 'cat.account': 'Akun', 'cat.other': 'Lainnya',
      'cs.sent': 'Pesan diterima. Nomor tiketmu', 'cs.sentp': 'Kami akan membalas ke emailmu.',
      'pr.h': 'Promo', 'pr.p': 'Penawaran dan promo di Nexora.', 'pr.empty': 'Belum ada promo saat ini',
      'pr.emptyp': 'Promo asli akan muncul di sini saat tersedia. Harga di halaman game selalu harga terbaru.',
      'lg.tpl': 'Teks template. Tinjau bersama ahli hukum sebelum peluncuran.',
    },
  };
  let lang = store.get('nx-lang');
  if (!L[lang]) lang = 'en';
  document.documentElement.lang = lang;
  const t = (k) => (L[lang][k] ?? L.en[k] ?? k);
  function applyI18n(root = document) {
    root.querySelectorAll('[data-i18n]').forEach((el) => { el.textContent = t(el.dataset.i18n); });
    root.querySelectorAll('[data-i18n-ph]').forEach((el) => { el.placeholder = t(el.dataset.i18nPh); });
    root.querySelectorAll('[data-i18n-aria]').forEach((el) => { el.setAttribute('aria-label', t(el.dataset.i18nAria)); });
  }
  function setLang(l) { store.set('nx-lang', l); location.reload(); }

  // ---------- helpers ----------
  const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const rp = (n) => 'Rp ' + Number(n || 0).toLocaleString('id-ID');
  const qs = (k) => new URLSearchParams(location.search).get(k);
  const fmtDate = (ms) => new Date(ms).toLocaleString(lang === 'id' ? 'id-ID' : 'en-GB', { day: 'numeric', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit' });

  const I = {
    search: '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/></svg>',
    user: '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><circle cx="12" cy="8" r="4"/><path d="M4 21c1.2-4 4.3-6 8-6s6.8 2 8 6"/></svg>',
    menu: '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M4 7h16M4 12h16M4 17h16"/></svg>',
    x: '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M6 6l12 12M18 6 6 18"/></svg>',
    check: '<svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"><path d="m5 12 5 5 9-10"/></svg>',
    bolt: '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"><path d="M13 2 4 14h7l-1 8 9-12h-7l1-8Z"/></svg>',
    shield: '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"><path d="M12 3 4 6v6c0 5 3.4 8.4 8 9 4.6-.6 8-4 8-9V6l-8-3Z"/><path d="m9 12 2 2 4-4"/></svg>',
    tap: '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="6" y="2" width="12" height="20" rx="3"/><path d="M11 18h2"/></svg>',
    chat: '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"><path d="M4 5h16v11H9l-5 4V5Z"/></svg>',
    tag: '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"><path d="M3 12V4h8l10 10-8 8L3 12Z"/><circle cx="7.5" cy="7.5" r="1.5"/></svg>',
    box: '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"><path d="m3 7 9-4 9 4-9 4-9-4Z"/><path d="M3 7v10l9 4 9-4V7M12 11v10"/></svg>',
    gem: '<svg width="14" height="14" viewBox="0 0 24 24" fill="currentColor"><path d="M12 2 3 9l9 13 9-13-9-7Z"/></svg>',
  };

  function logo(size = 30) {
    return `<img src="assets/brand/nexora-mark.webp" width="${size}" height="${size}" alt="" style="border-radius:${Math.round(size / 4)}px">`;
  }

  // Abstract art tile per game (no licensed artwork yet).
  function gameArt(g, label = true) {
    if (g.img) return `<div class="art"><img src="${esc(g.img)}" alt="${esc(g.name)}" width="480" height="480" loading="lazy" decoding="async"></div>`;
    let s = [...g.slug].reduce((a, c) => a * 31 + c.charCodeAt(0), 7) % 2147483647 || 1;
    const rnd = () => (s = s * 16807 % 2147483647) / 2147483647;
    const [c1, c2] = g.colors; const id = 'a' + g.slug;
    let shapes = '';
    for (let i = 0; i < 5; i++) {
      const x = rnd() * 400, y = rnd() * 300, r = 40 + rnd() * 110, rot = rnd() * 90;
      shapes += `<rect x="${x - r / 2}" y="${y - r / 2}" width="${r}" height="${r}" rx="${r * 0.22}" transform="rotate(${rot} ${x} ${y})" fill="#fff" opacity="${0.04 + rnd() * 0.06}"/>`;
    }
    return `<div class="art"><svg viewBox="0 0 400 300" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
      <defs><linearGradient id="${id}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="${c1}"/><stop offset="1" stop-color="${c2}"/></linearGradient>
      <radialGradient id="${id}r" cx=".75" cy=".2" r=".9"><stop offset="0" stop-color="#fff" stop-opacity=".22"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs>
      <rect width="400" height="300" fill="url(#${id})"/><rect width="400" height="300" fill="url(#${id}r)"/>${shapes}
      <path d="M0 230 Q200 180 400 240 V300 H0Z" fill="#101116" opacity=".35"/>
      <text x="200" y="168" text-anchor="middle" font-family="Plus Jakarta Sans, system-ui, sans-serif" font-weight="800" font-size="96" fill="#fff" letter-spacing="-4">${esc(g.glyph)}</text>
    </svg>${label ? `<span class="tag">${esc(t('art.ph'))}</span>` : ''}</div>`;
  }
  function gameCard(g) {
    return `<a class="card game-card" href="game.html?g=${encodeURIComponent(g.slug)}" data-in>
      ${gameArt(g)}<div class="body"><h3>${esc(g.name)}</h3><p class="cat">${esc(g.category)} · ${esc(g.currency)}</p></div></a>`;
  }
  function badge(status) { return `<span class="badge st-${esc(status)}">${esc(t('st.' + status))}</span>`; }

  // ---------- order history on this device ----------
  const history = {
    list() { try { return JSON.parse(store.get('nx-orders') || '[]'); } catch { return []; } },
    add(id) { const l = history.list().filter((x) => x !== id); l.unshift(id); store.set('nx-orders', JSON.stringify(l.slice(0, 50))); },
    clear() { store.del('nx-orders'); },
  };

  // ---------- toast + modal ----------
  function toast(msg, kind = 'ok') {
    let box = document.querySelector('.toasts');
    if (!box) { box = document.createElement('div'); box.className = 'toasts'; box.setAttribute('role', 'status'); box.setAttribute('aria-live', 'polite'); document.body.appendChild(box); }
    const el = document.createElement('div'); el.className = 'toast ' + kind; el.textContent = msg;
    box.appendChild(el);
    if (window.Motion && !reduce) window.Motion.animate(el, { opacity: [0, 1], y: [12, 0] }, { duration: 0.2 });
    setTimeout(() => el.remove(), 4000);
  }
  let lastFocus = null;
  function modal(title, html, onOpen) {
    closeModal();
    lastFocus = document.activeElement;
    const m = document.createElement('div'); m.className = 'modal'; m.id = 'nx-modal';
    m.innerHTML = `<div class="modal-box" role="dialog" aria-modal="true" aria-labelledby="nx-mt"><div class="modal-head"><h2 id="nx-mt">${esc(title)}</h2>
      <button class="icon-btn" data-close aria-label="${esc(t('close'))}">${I.x}</button></div>${html}</div>`;
    m.addEventListener('click', (e) => { if (e.target === m || e.target.closest('[data-close]')) closeModal(); });
    document.body.appendChild(m);
    if (onOpen) onOpen(m);
    (m.querySelector('input, a, button:not([data-close])') || m.querySelector('button')).focus();
    if (window.Motion && !reduce) window.Motion.animate(m.querySelector('.modal-box'), { opacity: [0, 1], y: [10, 0] }, { duration: 0.2 });
  }
  function closeModal() { const m = document.getElementById('nx-modal'); if (m) { m.remove(); if (lastFocus) lastFocus.focus(); } }
  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') { closeModal(); closeDrawer(); }
    if (e.key === 'Tab') { // keep focus inside an open modal
      const m = document.getElementById('nx-modal') || document.getElementById('nx-drawer'); if (!m) return;
      const f = [...m.querySelectorAll('a, button, input, select, textarea')].filter((x) => !x.disabled);
      if (!f.length) return;
      if (e.shiftKey && document.activeElement === f[0]) { e.preventDefault(); f[f.length - 1].focus(); }
      else if (!e.shiftKey && document.activeElement === f[f.length - 1]) { e.preventDefault(); f[0].focus(); }
    }
  });

  let CFG = null;
  function openSearch() {
    modal(t('search.title'), `<label class="sr" for="nx-q">${esc(t('search.title'))}</label><input class="input" id="nx-q" type="search" autocomplete="off" placeholder="${esc(t('search.ph'))}"><div class="search-res" id="nx-res"></div>`, (m) => {
      const q = m.querySelector('#nx-q'), res = m.querySelector('#nx-res');
      const draw = () => {
        const v = q.value.trim().toLowerCase();
        const list = (CFG?.games || []).filter((g) => !v || g.name.toLowerCase().includes(v) || g.category.toLowerCase().includes(v));
        res.innerHTML = list.length ? list.map((g) => `<a href="game.html?g=${encodeURIComponent(g.slug)}">${gameArt(g, false)}<span><b>${esc(g.name)}</b><br><span class="muted small">${esc(g.category)}</span></span></a>`).join('')
          : `<p class="muted">${esc(t('search.none'))}</p>`;
      };
      q.addEventListener('input', draw); draw();
    });
  }
  function openSignIn() {
    modal(t('signin.title'), `<p class="devtag" style="margin-bottom:12px">${esc(t('dev'))}</p><p class="text2">${esc(t('signin.body'))}</p>
      <a class="btn btn-primary btn-block" style="margin-top:20px" href="account.html">${esc(t('signin.orders'))}</a>`);
  }
  function openDrawer() {
    const d = document.createElement('div'); d.className = 'drawer'; d.id = 'nx-drawer';
    d.innerHTML = `<nav class="drawer-panel" aria-label="${esc(t('menu'))}"><div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px"><span class="brand">${logo(26)}Nexora</span><button class="icon-btn" data-close aria-label="${esc(t('close'))}">${I.x}</button></div>
      ${navLinks()}<a href="account.html">${esc(t('f.orders'))}</a>
      <label class="small muted" style="margin-top:12px" for="nx-lang2">${esc(t('language'))}</label>${langSelect('nx-lang2')}</nav>`;
    d.addEventListener('click', (e) => { if (e.target === d || e.target.closest('[data-close]')) closeDrawer(); });
    document.body.appendChild(d);
    d.querySelector('#nx-lang2').addEventListener('change', (e) => setLang(e.target.value));
    d.querySelector('a').focus();
  }
  function closeDrawer() { document.getElementById('nx-drawer')?.remove(); }
  const NAV = [['index.html', 'nav.home', 'home'], ['games.html', 'nav.games', 'games'], ['promotions.html', 'nav.promos', 'promos'], ['support.html', 'nav.help', 'help']];
  const navLinks = () => NAV.map(([h, k, id]) => `<a href="${h}"${document.body.dataset.nav === id ? ' aria-current="page"' : ''}>${esc(t(k))}</a>`).join('');
  const langSelect = (id) => `<select class="lang" id="${id}" aria-label="${esc(t('language'))}"><option value="en"${lang === 'en' ? ' selected' : ''}>EN</option><option value="id"${lang === 'id' ? ' selected' : ''}>ID</option></select>`;

  function header() {
    const h = document.createElement('header'); h.className = 'hdr';
    h.innerHTML = `<div class="wrap"><a class="brand" href="index.html" aria-label="Nexora home">${logo()}<span>Nexora</span></a>
      <nav class="nav" aria-label="Main">${navLinks()}</nav>
      <div class="hdr-right">
        <button class="icon-btn" data-act="search" aria-label="${esc(t('search'))}">${I.search}</button>
        <span class="desk">${langSelect('nx-lang')}</span>
        <button class="btn btn-ghost desk" data-act="signin" style="min-height:38px;padding:0 14px;margin-left:4px">${esc(t('signin'))}</button>
        <a class="icon-btn mob" href="account.html" aria-label="${esc(t('account'))}">${I.user}</a>
        <button class="icon-btn mob" data-act="menu" aria-label="${esc(t('menu'))}">${I.menu}</button>
      </div></div>`;
    h.addEventListener('click', (e) => {
      const a = e.target.closest('[data-act]')?.dataset.act;
      if (a === 'search') openSearch(); if (a === 'signin') openSignIn(); if (a === 'menu') openDrawer();
    });
    h.querySelector('#nx-lang').addEventListener('change', (e) => setLang(e.target.value));
    document.body.prepend(h);
  }
  function footer(games) {
    const f = document.createElement('footer'); f.className = 'ftr';
    const soc = [['Instagram', '<rect x="4" y="4" width="16" height="16" rx="5"/><circle cx="12" cy="12" r="3.5"/>'], ['TikTok', '<path d="M14 4v10.5a3.5 3.5 0 1 1-3-3.46M14 4c.5 2.5 2 4 5 4"/>'], ['X', '<path d="M5 5l14 14M19 5 5 19"/>'], ['Discord', '<path d="M6 7c4-2 8-2 12 0l1.5 9c-2 1.5-4 2-4 2l-1-2h-5l-1 2s-2-.5-4-2L6 7Z"/>']];
    f.innerHTML = `<div class="wrap"><div class="ftr-grid">
      <div><a href="index.html" aria-label="Nexora home"><img src="assets/brand/nexora-logo.webp" width="112" height="112" alt="Nexora Game Top-Up Store" style="border-radius:50%" loading="lazy"></a><p class="about">${esc(t('f.about'))}</p>
        <div class="socials">${soc.map(([n, p]) => `<a href="#" aria-label="${n} (placeholder)" onclick="return false"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">${p}</svg></a>`).join('')}</div></div>
      <div><h4>${esc(t('f.popular'))}</h4><ul>${(games || []).slice(0, 4).map((g) => `<li><a href="game.html?g=${encodeURIComponent(g.slug)}">${esc(g.name)}</a></li>`).join('')}</ul></div>
      <div><h4>${esc(t('f.support'))}</h4><ul><li><a href="support.html">${esc(t('nav.help'))}</a></li><li><a href="support.html#track">${esc(t('f.track'))}</a></li><li><a href="support.html#contact">${esc(t('f.contact'))}</a></li><li><a href="account.html">${esc(t('f.orders'))}</a></li></ul></div>
      <div><h4>${esc(t('f.legal'))}</h4><ul><li><a href="legal.html?p=terms">${esc(t('terms'))}</a></li><li><a href="legal.html?p=privacy">${esc(t('privacy'))}</a></li><li><a href="legal.html?p=refund">${esc(t('refund'))}</a></li></ul>
        <h4 style="margin-top:20px">${esc(t('f.contactInfo'))}</h4><ul><li><a href="https://wa.me/6287862879496" target="_blank" rel="noopener">WhatsApp 0878-6287-9496</a></li><li><a href="mailto:joshdevs.support@gmail.com" style="overflow-wrap:anywhere">joshdevs.support@gmail.com</a></li></ul></div>
    </div><div class="ftr-bottom"><span>${esc(t('f.rights'))}</span><span>${esc(t('f.ph'))}</span></div></div>`;
    document.body.appendChild(f);
  }

  // ---------- animation (Lenis smooth scroll, GSAP word reveal, Motion fade-in) ----------
  const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
  let lenis = null;
  function animate() {
    if (reduce) return;
    if (window.Lenis) lenis = new window.Lenis({ lerp: 0.12 });
    if (window.gsap && window.ScrollTrigger) {
      gsap.registerPlugin(ScrollTrigger);
      if (lenis) { lenis.on('scroll', ScrollTrigger.update); gsap.ticker.add((x) => lenis.raf(x * 1000)); gsap.ticker.lagSmoothing(0); }
      document.querySelectorAll('[data-reveal]').forEach((el) => {
        el.innerHTML = el.textContent.trim().split(/\s+/).map((w) => `<span class="w">${esc(w)}</span>`).join(' ');
        gsap.from(el.querySelectorAll('.w'), { opacity: 0, y: 14, stagger: 0.05, duration: 0.45, ease: 'power2.out',
          scrollTrigger: { trigger: el, start: 'top 90%', once: true } });
      });
    } else if (lenis) { const raf = (x) => { lenis.raf(x); requestAnimationFrame(raf); }; requestAnimationFrame(raf); }
    observeIn(document);
    if (window.Motion) document.addEventListener('pointerdown', (e) => {
      const el = e.target.closest('.btn, .opt, .pill, .icon-btn');
      if (el && !el.disabled) window.Motion.animate(el, { scale: [0.95, 1] }, { type: 'spring', stiffness: 500, damping: 18 });
    });
  }
  function observeIn(root) {
    if (reduce || !window.Motion) return;
    const els = [...root.querySelectorAll('[data-in]')].filter((el) => !el.dataset.inDone);
    els.forEach((el) => { el.dataset.inDone = '1'; el.style.opacity = 0; });
    window.Motion.inView(els, (entry) => {
      const el = entry.target || entry; // Motion 11 passes an IntersectionObserverEntry
      const i = [...el.parentElement.children].indexOf(el) % 8;
      window.Motion.animate(el, { opacity: [0, 1], y: [16, 0] }, { duration: 0.35, delay: i * 0.04, ease: [0.2, 0.7, 0.2, 1] })
        .then(() => { el.style.transform = ''; });
    }, { margin: '0px 0px -5% 0px' });
  }

  // ---------- page boot ----------
  async function page(fn) {
    const go = async () => {
      applyI18n();
      header();
      try { CFG = await window.NX_API.config(); } catch { CFG = { games: window.NX_CATALOG?.games || [], methods: [], demo: false }; }
      if (CFG.demo && !document.body.dataset.nodemo) {
        const b = document.createElement('div'); b.className = 'note warn'; b.style.cssText = 'border-radius:0;border-left:0;border-right:0;justify-content:center;font-size:13px;padding:8px 16px';
        b.textContent = t('demo'); document.querySelector('.hdr').after(b);
      }
      try { await fn(CFG); } catch (e) { console.error(e); }
      footer(CFG.games);
      applyI18n();
      animate();
    };
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', go); else go();
  }
  // Hand-drawn mark (Rough Notation) on something important. Returns the annotation or null.
  function mark(el, type = 'underline', o = {}) {
    if (!el || !window.RoughNotation) return null;
    const a = window.RoughNotation.annotate(el, { type, color: '#A78BFA', strokeWidth: 2, padding: 4, iterations: 1, animationDuration: 700, ...o, animate: !reduce && o.animate !== false });
    a.show();
    return a;
  }
  // Anime.js: count a price from its last value to the new one.
  function countTo(el, to, start) {
    if (!el) return;
    const from = start ?? Number(el.dataset.v || 0); el.dataset.v = to;
    if (reduce || !window.anime || from === to) { el.textContent = rp(to); return; }
    const o = { v: from };
    window.anime({ targets: o, v: to, round: 1, duration: 520, easing: 'easeOutCubic', update: () => { el.textContent = rp(o.v); } });
  }
  // Anime.js: a burst of small diamonds from the middle of an element (order completed).
  function burst(el) {
    if (!el || reduce || !window.anime) return;
    const r = el.getBoundingClientRect();
    const box = document.createElement('div');
    box.style.cssText = `position:fixed;left:${r.left + r.width / 2}px;top:${r.top + r.height / 2}px;width:0;height:0;pointer-events:none;z-index:95`;
    const cols = ['#A78BFA', '#8B5CF6', '#C4B5FD', '#22D3EE', '#FFFFFF'];
    box.innerHTML = Array.from({ length: 22 }, (_, i) => `<svg width="14" height="14" viewBox="0 0 24 24" style="position:absolute;left:-7px;top:-7px"><path d="M12 2 3 9l9 13 9-13-9-7Z" fill="${cols[i % cols.length]}"/></svg>`).join('');
    document.body.appendChild(box);
    window.anime({
      targets: box.children,
      translateX: () => window.anime.random(-140, 140), translateY: () => window.anime.random(-150, 40),
      rotate: () => window.anime.random(-180, 180), scale: [{ value: [0.2, 1.3], duration: 300 }, { value: 0.6, duration: 700 }],
      opacity: [{ value: 1, duration: 100 }, { value: 0, duration: 600, delay: 500 }],
      easing: 'easeOutExpo', duration: 1200, delay: window.anime.stagger(12), complete: () => box.remove(),
    });
  }
  function scrollTop() { if (lenis) lenis.scrollTo(0, { immediate: true }); else scrollTo(0, 0); }

  window.NX = { t, lang, applyI18n, esc, rp, qs, fmtDate, I, logo, gameArt, gameCard, badge, history, toast, modal, closeModal, page, mark, reduce, countTo, burst, observeIn, scrollTop, get cfg() { return CFG; } };
})();
