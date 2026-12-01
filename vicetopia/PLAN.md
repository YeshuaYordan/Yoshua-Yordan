# ViceTopia — Game Plan

Status: **planning** — nothing is built yet. Building starts only when the owner says "start".
Last updated: 2026-12-01

## 1. Idea
A realistic city on Roblox where players work jobs, earn the game's own currency,
and buy, use and sell items. The fun comes from players interacting with each other
(e.g. one player is the cashier, another is the customer).

Core loop: **work → earn VC → buy / sell items → upgrade → earn more**

## 2. Decided so far
- Game name: **ViceTopia**
- Setting: **realistic modern city**
- In-game currency: **ViceCredit (VC)**, saved between visits (DataStores)
- First job to build: **Mart cashier** (player-to-player checkout, see section 4)
- Prices are **set by the game**; the cashier only scans
- Cashier earns **1 VC per buyer served** (changed from 100 VC) — kept on purpose: many buyers, many with only 1–2 items
- Mart has **6 cashier counters**; **no self-checkout**. If a cashier leaves, buyers go to another counter
- Buyer cart holds **max 15 items**; every single item uses 1 slot (2 bread = 2 slots); full cart shows "Cart full (15/15)"
- Groceries have **multiple uses**: eat to fill a **hunger bar**, and use as **ingredients for other jobs** (e.g. a future bakery job)
- All money and item changes happen **on the server only** — the client only *asks*

## 3. Currency
- One main currency: **ViceCredit (VC)**
- VC works **like real dollars** (realistic prices)
- Grocery price list (draft — can be changed any time). Refill = how much hunger it fills.
  "Ingredient only" items can't be eaten directly; they're for jobs like the bakery.

  | Item | Price | Refill |
  |---|---|---|
  | Apple | 1 VC | +5% |
  | Banana | 1 VC | +5% |
  | Water bottle | 2 VC | +3% |
  | Soda can | 2 VC | +3% |
  | Chocolate bar | 2 VC | +6% |
  | Instant noodles | 2 VC | +15% |
  | Chips | 3 VC | +8% |
  | Yogurt | 3 VC | +8% |
  | Eggs (6) | 3 VC | ingredient only |
  | Milk (1 L) | 4 VC | +10% |
  | Sugar | 4 VC | ingredient only |
  | Flour | 5 VC | ingredient only |
  | Butter | 5 VC | ingredient only |
  | Cheese | 6 VC | +10% |
  | Cereal | 6 VC | +15% |
  | Rice | 6 VC | ingredient only |
  | Sandwich (ready-made) | 7 VC | +25% |
  | Bread (loaf) | 8 VC | +25% |
  | Meat (pack) | 10 VC | ingredient only |
  | Frozen pizza | 12 VC | +50% (full meal) |
  | Boxed meal | 12 VC | +50% (full meal) |

- VC uses **whole numbers only** (no cents)
- Earned by working jobs; spent at shops
- Saved per player with DataStores
- Optional later: premium currency bought with Robux (keep it fair for free players)

## 4. Job #1 — Mart cashier

### Checkout flow
1. Buyer takes items from shelves → items go into their **cart** (not inventory yet).
   Cart has **15 slots**; each item unit uses 1 slot (2 bread = 2 slots). A full cart can't take more and shows **"Cart full (15/15)"**.
2. Buyer goes to a checkout counter
3. Cashier (another player) scans each item (price comes from the game, cashier can't change it) → a **receipt screen** both players see
   shows the items and running total
4. Cashier presses **Finish** → buyer gets popup: "Pay X VC? [Pay] [Cancel]"
5. Buyer presses Pay → server, in **one step**:
   - checks buyer has enough VC
   - removes VC from buyer
   - moves items from cart to buyer's inventory
   - pays cashier **1 VC** for this buyer
   - saves
6. Counter is free for the next customer

### Key rule
Nothing (money or items) moves until the buyer presses **Pay**. Before that the
checkout is only "pending" and can be cancelled safely.

### Edge cases
| Situation | What happens |
|---|---|
| Cashier leaves/disconnects before payment | Checkout cancelled; buyer keeps cart and VC; message "Your cashier left — please go to another counter"; counter freed |
| Cashier leaves right after payment | Sale already complete; if cashier's wage save failed, save it when they rejoin |
| Buyer leaves mid-checkout | Checkout cancelled, nothing charged, counter freed |
| Buyer never presses Pay | Pay popup times out (~30 s) → checkout cancelled |
| Buyer doesn't have enough VC | "Not enough VC"; cashier can remove items |
| AFK cashier | No scan for ~60 s with a waiting customer → customer can "Leave line"; a few minutes idle → cashier auto taken off shift |
| Server crash during payment | Payment is one server step, so no paying without items and no item duplication |

### Open questions (to decide)
- [ ] Does the cashier get anything if the buyer leaves mid-checkout? (recommended: no)
- [ ] Anti-farming: less urgent at 1 VC/buyer, but still check once item prices are set (a buyer could repeat 1-item purchases). Options if needed: minimum purchase, same-buyer cooldown, hourly cap

## 4a. Mart building and interior
- The city map shows the **mart building outside**
- Player clicks / touches the **door** → is moved to the **mart interior**
- Leaving (exit door) → back to the city, in front of the mart
- How (recommended, waiting for owner's OK): the interior is built **in the same place/server**,
  hidden far away from the city (or underground). The door instantly moves the player there.
  - Same server → cashiers and buyers are always together, no loading screen,
    cart/VC don't need to be transferred, nothing lost on disconnect
  - Not chosen: a **separate Roblox place** for the interior (TeleportService) → loading screen
    every time, players split across different servers, cashier may not be in the same mart server
    as the buyer, data must be saved/loaded on every trip
- [ ] Can buyers leave the mart with unpaid items in the cart? (recommended: no — exit door
      is blocked/asks to put items back or pay first)

## 4d. Server size and map loading (chunks)
- Goal: **up to 200 players per server** (Roblox maximum)
- Use Roblox's built-in **StreamingEnabled** = chunk loading: each player's device only loads
  the area near them; far parts unload. Interiors (mart etc.) are placed far from the city, so
  only players inside them load them.
- Build rules because of streaming:
  - Client scripts must wait for parts to load (WaitForChild), never assume the whole map is there
  - Important things (doors, spawn, counters) can be set to always load (Persistent)
  - All money/item/job logic stays on the server (the server always has the full map)
- Things to check for 200 players:
  - [ ] Enough jobs/workplaces for 200 (6 cashier counters is small) — more marts, more counters,
        or more job types
  - [ ] Test on a phone / weak PC for lag (fewer moving parts, simple models)
  - [ ] Start testing with ~30–50 and raise the max step by step

## 4b. Hunger and groceries
- Every player has a **hunger bar** from **100% to 0%**; eating groceries fills it
- Drops from 100% to 0% in **4 hours of play time** (about 1% every 2.4 minutes, 25% per hour)
  - Reason: real people are active ~12 h/day and eat 3x/day → 12 ÷ 3 = 4 h per meal
- Food refill is tied to price (see price list): e.g. bread +25%, apple +5%, full meal +50%
- Groceries can also be **ingredients** for jobs (e.g. bakery: flour + milk + eggs → bread/cake)
- At **0% hunger the player walks very slowly** until they eat
- Hunger **saves** when the player leaves

## 4c. Phone and JOB app
- **Every player has a phone** (on-screen phone UI, opened with a button/key)
- Inside the phone: an app called **JOB**
- Player opens JOB → sees the list of jobs → picks the job they want to do today
  (e.g. Mart Cashier; Bakery later)
- Picking a job = how a player becomes a cashier (no application needed)
- Open questions:
  - [ ] After choosing, does the player teleport to the workplace or walk there (with a GPS marker)?
  - [ ] Limited spots per job? (Mart Cashier: 6 spots = 6 counters → "Job full" when taken)
  - [ ] Can players quit / switch job any time, or only once per in-game day?
  - [ ] Does the game have an in-game day/night clock, and how long is one in-game day?
  - [ ] Other phone apps later? (e.g. Bank/balance, Map, Messages, Shop)

## 5. First version (MVP) scope
1. 2–3 jobs (Mart cashier first)
2. ViceCredit (VC) that saves
3. One shop for buying and selling items
4. Simple inventory
5. Small town map (not a whole city)

## 6. Later ideas (not in first version)
- More jobs: **bakery** (uses groceries as ingredients — likely next job), delivery driver, chef, miner, police, doctor
- Player-to-player trading (needs two-side confirmation + anti-duplication)
- Player shops / market with player-set prices
- Houses to buy and decorate, cars
- Levels / XP, more phone apps, daily rewards
- Robux: game passes, cash packs

## 7. Still to decide (general)
- [ ] Platforms: PC only, or mobile too (needs touch buttons)?
- [ ] Sell anything for Robux at launch?

## 8. Decision log
- 2026-12-01: Realistic city life game; own currency; player cashier ↔ player buyer
  checkout at a mart; nothing moves until buyer pays; disconnect/AFK cases handled as above.
- 2026-12-01: Game named **ViceTopia**.
- 2026-12-01: Currency **ViceCredit (VC)**; prices set by the game, cashier only scans; cashier paid 100 VC per buyer; cart max 15 items, 1 slot per item unit.
- 2026-12-01: Cashier pay changed to **1 VC per buyer served** (was 100 VC).
- 2026-12-01: "Cart full (15/15)" message; groceries used for hunger bar and as ingredients for other jobs (bakery idea).
- 2026-12-01: VC works like dollars; bread = 8 VC.
- 2026-12-01: VC whole numbers only; hunger 100% → 0% over 4 hours of play time.
- 2026-12-01: Food refill tied to price; 0% hunger = walk very slowly; hunger saves; cashier pay stays 1 VC/buyer; draft grocery price list; 6 cashier counters, no self-checkout.
- 2026-12-01: Every player has a phone with a JOB app to choose the job for the day.
- 2026-12-01: Mart shown outside in the city; door moves player to the mart interior and back (same server recommended).
- 2026-12-01: Aim for up to 200 players/server; use StreamingEnabled (chunk loading); interiors placed far away in the same server.
