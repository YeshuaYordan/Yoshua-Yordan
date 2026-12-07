# Nexora: Your Digital Game Store

A game top-up website (Mobile Legends, Free Fire, PUBG Mobile, Genshin Impact). The buyer enters only the player fields that game needs, checks the account name where the game supports it, picks a product and payment method, pays, and the top-up is sent automatically. You earn **sell price − supplier price** on every order.

It runs in **demo mode** right now (fake payment, fake supplier, fake nickname check), so you can try the whole flow without any accounts or real money.

## Run it

Needs Node.js 22.13 or newer. Nothing else to install.

```bash
cp .env.example .env        # then set ADMIN_PASSWORD
npm start                   # http://localhost:3000
```

- Shop: `http://localhost:3000` (home, games, game top-up, order status, my orders, help center, promotions, legal)
- Admin (orders, profit, prices, support tickets): `/admin`

Demo test IDs: any number works. User IDs ending in **404** say "not found". User IDs starting with **9999** fail at delivery, so you can test retry and refund.

## How an order works

1. The buyer checks their nickname and the server checks it again when the order is created.
2. The server takes the price from the database, never from the browser, and creates the payment.
3. The payment gateway calls `/api/callback/payment`. The signature and the amount are checked, and only then is the order sent to the supplier. The buyer's return page never triggers delivery.
4. Duplicate callbacks are ignored, because each status change is atomic. Each delivery attempt has its own reference, so the supplier can't charge you twice.
5. A background check asks the supplier about orders still processing. Failed orders show up in admin with **Retry** and **Mark refunded** buttons.

## Going live (what you need to do)

1. **Sign up with a top-up supplier** (Indonesian examples: Digiflazz, VIP Reseller, Apigames). Compare their MLBB prices and check that they have a **nickname check** ("cek ID") API. Deposit some balance.
2. **Sign up with a payment gateway** (examples: Tripay, Midtrans, Xendit, Duitku). Most need KTP and a bank account. Start in their **sandbox**.
3. Copy `adapters/supplier/_template.js`, `adapters/payment/_template.js` and `adapters/nickname/_template.js`, fill them in from the provider's official docs, and set `SUPPLIER`, `PAYMENT` and `NICKNAME` in `.env`. Put API keys only in `.env`.
4. In `/admin`, enter each package's real **SKU** (the supplier's product code), **cost** and your **price**.
5. Pick a **brand name** (`SITE_NAME` in `.env`) and a domain. Use your own logo. Don't use official game logos or copy another shop's look.
6. **Host it on a VPS or any host with a persistent disk** (for example a small VPS, Railway or Render with a disk). The orders are saved in a SQLite file, so serverless hosts like Vercel would lose them unless you move to a hosted database. Use HTTPS, and set the gateway callback URL to `https://<your-domain>/api/callback/payment`.
7. Test a few real small orders yourself before you advertise.

## Front end

- Pages are built from `tools/pages/*.html` by `python3 tools/pages.py` (shared head and scripts). Edit the files in `tools/pages/`, not the generated ones in `public/`.
- `public/nx.css`: design tokens (colours, 4px spacing, radii) and all components.
- `public/app.js`: English/Indonesian text, header, footer, game art, toasts, modals, order history on this device, animation (Lenis smooth scroll, GSAP word reveal on headings, Motion fade-in). Animation is off when the device asks for reduced motion.
- `public/catalog.js`: games, their player fields and demo packages (used by the server and the preview).
- `public/api.js` talks to the server. `public/api-mock.js` is a browser-only fake API used only for the preview link.
- Placeholders to replace before launch: game artwork (no licensed images yet), contact details, social links, sign-in (no accounts yet), legal texts (templates), demo prices.

## Files

- `server.js`: the API, order flow, admin API and static files.
- `db.js`: the database tables and the sample packages. The prices are **placeholders**.
- `adapters/`: supplier, payment and nickname providers. `mock.js` is the demo; `_template.js` is for the real ones.
- `public/`: the shop pages, admin page and the demo payment page (`pay-demo.html`, only served in demo mode).
