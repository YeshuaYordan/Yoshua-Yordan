# ViceTopia — Game Plan

Status: **planning** — nothing is built yet. Building starts only when the owner says "start".
Last updated: 2026-12-01

## 1. Idea
A realistic city on Roblox where players work jobs, earn the game's own currency,
and buy, use and sell items. The fun comes from players interacting with each other
(e.g. one player is the cashier, another is the customer).

Core loop: **work → earn Cash → buy / sell items → upgrade → earn more**

## 2. Decided so far
- Game name: **ViceTopia**
- Setting: **realistic modern city**
- Own in-game currency (working name: **Cash**), saved between visits (DataStores)
- First job to build: **Mart cashier** (player-to-player checkout, see section 4)
- All money and item changes happen **on the server only** — the client only *asks*

## 3. Currency
- One main currency: Cash
- Earned by working jobs; spent at shops
- Saved per player with DataStores
- Optional later: premium currency bought with Robux (keep it fair for free players)

## 4. Job #1 — Mart cashier

### Checkout flow
1. Buyer takes items from shelves → items go into their **basket** (not inventory yet)
2. Buyer goes to a checkout counter
3. Cashier (another player) scans each item → a **receipt screen** both players see
   shows the items and running total
4. Cashier presses **Finish** → buyer gets popup: "Pay $X? [Pay] [Cancel]"
5. Buyer presses Pay → server, in **one step**:
   - checks buyer has enough Cash
   - removes Cash from buyer
   - moves items from basket to buyer's inventory
   - pays cashier their wage
   - saves
6. Counter is free for the next customer

### Key rule
Nothing (money or items) moves until the buyer presses **Pay**. Before that the
checkout is only "pending" and can be cancelled safely.

### Edge cases
| Situation | What happens |
|---|---|
| Cashier leaves/disconnects before payment | Checkout cancelled; buyer keeps basket and Cash; message "Your cashier left — use another counter or self-checkout"; counter freed |
| Cashier leaves right after payment | Sale already complete; if cashier's wage save failed, save it when they rejoin |
| Buyer leaves mid-checkout | Checkout cancelled, nothing charged, counter freed |
| Buyer never presses Pay | Pay popup times out (~30 s) → checkout cancelled |
| Buyer doesn't have enough Cash | "Not enough cash"; cashier can remove items |
| AFK cashier | No scan for ~60 s with a waiting customer → customer can "Leave line"; a few minutes idle → cashier auto taken off shift |
| Server crash during payment | Payment is one server step, so no paying without items and no item duplication |

### Open questions (to decide)
- [ ] Prices: set by the game automatically (**recommended**, prevents scams) or by cashier/store owner?
- [ ] Cashier pay: wage per customer (**recommended**, e.g. $20), % of sale, or per minute on shift?
- [ ] Self-checkout backup when no cashier is working (slower or a bit pricier)? (**recommended: yes**)
- [ ] Does the cashier get anything if the buyer leaves mid-checkout? (recommended: no)
- [ ] What bought items are for: food (hunger bar), resell, or ingredients for other jobs?
- [ ] Anti-farming: cooldown / cap on cashier pay so friends can't farm each other

## 5. First version (MVP) scope
1. 2–3 jobs (Mart cashier first)
2. Cash that saves
3. One shop for buying and selling items
4. Simple inventory
5. Small town map (not a whole city)

## 6. Later ideas (not in first version)
- More jobs: delivery driver, chef, miner, police, doctor
- Player-to-player trading (needs two-side confirmation + anti-duplication)
- Player shops / market with player-set prices
- Houses to buy and decorate, cars
- Levels / XP, phone UI, daily rewards
- Robux: game passes, cash packs

## 7. Still to decide (general)
- [ ] Players per server (suggested 20–30)
- [ ] Platforms: PC only, or mobile too (needs touch buttons)?
- [ ] Sell anything for Robux at launch?

## 8. Decision log
- 2026-12-01: Realistic city life game; own currency; player cashier ↔ player buyer
  checkout at a mart; nothing moves until buyer pays; disconnect/AFK cases handled as above.
- 2026-12-01: Game named **ViceTopia**.
