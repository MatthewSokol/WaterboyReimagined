# Changelog

Newest first. Each release is `## [version] - date` (the format Mechanic's `changelog.add` and `tools/verify.js --release` expect); `release.ps1` copies the top entry into `dist/` as the CurseForge release notes.

## [Unreleased]

### Added

- **Works with LagLens:** with LagLens installed, its lag snapshots show what Waterboy was doing in the seconds
  before (bag updates, trades, restacks), its state and its tooltip time. Optional: nothing changes without it.

## [1.3.2] - 2026-12-23

### Fixed

- **Trim keeps what you made on purpose:** water and food from Make extra (the temporary extra rounds) is no longer
  trimmed, also after extra mode ends. Trimming only deletes part-filled stacks now, never a full one.

## [1.3.1] - 2026-12-23

### Fixed

- **Mana gems:** a mage who knows only Mana Agate (level 28) got stuck: the macro kept asking for a second Agate
  and never made water or food. One of each gem is enough now. Every gem is also cast by its plain name, so
  Conjure Mana Agate, Jade, Citrine and Ruby work from the macro and the Conjure now buttons.

## [1.3.0] - 2026-12-19

### Added

- **Tour:** `/wbr demo` walks you through every feature in the real windows, with made-up players, trades and
  tips. A small panel has Back, Next and End tour; nothing is traded, conjured or deleted, and your settings and
  ledger aren't touched. Every window shows DEMO while it runs.
- **Welcome and What's new:** a small window once after a fresh install, or after an update with the highlights
  since the version you last saw, with a **Take the tour** button. `/wbr whatsnew` shows it again.
- **Auto-trade limits:** two options under **Fill trades automatically**, both on by default: **Only for party
  and raid members**, and **Limit automatic trades per session** (1 per player by default). A trade they hold back
  shows the trade panel (Add to trade) instead, and chat says why (Basic).

## [1.2.0] - 2026-12-10

**Beta:** trimming extras and the macro are tested in game; the Ledger tab, served players and the group goal
going down are new and not yet confirmed in game. Please report anything odd on the CurseForge page.

### Added

- **Ledger:** a new tab (and `/wbr ledger`) with who you handed water and food, their tip, and where they stood
  (your group, raid, Real ID friend, friend, guild or others), filtered by that; a **By person** view with the
  best tippers on top and those who never tipped at the bottom; tips for water and for ports; and totals for this
  session, today and the last 7 days. Chat says when the group goal moves (Basic).
- **Trim extras:** delete one stack of conjured water or food beyond your loadout per press: the **Trim** button
  (Loadouts tab), `/wbr trim`, a **Waterboy Trim** macro (the **Trim macro** button) and its keybinding, or the Waterboy macro itself with
  **Trim extras on macro press** on (General tab). Never below the loadout, never a mana gem.
- **Served players:** once a trade gave someone your water or food, the party and raid loadouts' + group's
  trades leave their share out for 90 minutes, so the macro doesn't conjure it again. `/wbr served` lists them,
  `/wbr served clear` forgets them.

## [1.1.0] - 2026-11-30

**Beta:** the upgrade from 1.0.0, trades and the conjure macro are tested; the rest of what's new isn't fully
tested yet. Please report anything odd on the CurseForge page.

### Added

- **Profiles:** named profiles like Bartender's. **Max level** is your Default profile, **Levelling** gives one
  stack per class and keeps 2 water, 1 food and your top gem for yourself, and you can make your own. Each mage
  uses one (Automatic: Levelling below 60), with its own changes on top. A new **Profiles** tab has **Reset to**
  (a profile, or the same setup as another character) and **Save**, **Save as...** and **Cancel**. Upgrading from
  1.0.0, Levelling starts as a copy of your Default, so no mage's trades change until you reset it.
- **Test a trade:** a **Test** button on the Trades tab says what a trade with the selected class or player gets,
  and whether your bags have it right now; `/wbr test` says the same.
- **Leave a slot out:** Shift-click a slot or click its **x** to leave it out of the trade (right-click still works).
- **Make extra, two more ways:** a **Make extra** button on the Loadouts tab and `/wbr extra` switch on making
  extra rounds right away, without the three extra presses.
- **Conjure now without the panel:** keybindings for each Conjure now button, and `/click
  WaterboyReimaginedManual1` to `8` in your own macros.
- **Conjure next keybinding:** Key Bindings > AddOns > Waterboy Reimagined > Conjure next does what a macro
  press does, so you can conjure without the macro.
- **Conjure order:** each loadout row's Order dropdown picks what the macro conjures next. **By ratio** (the new default) keeps
  your bags at the loadout's mix, counting what's in them, so 2 water to 1 food stays 2:1 at any level. **By
  category** is the old order: all the water, then the food. **By character** (party and raid, with + group's
  trades) makes your own stacks first, then the healers', then the tanks', then everyone else's.
- **Mana gems:** loadouts keep your top two mana gems (Gem and Gem -1 columns, 0 or 1 each), conjured before the water
  and food by default or after them (the Mana gems dropdown). Conjure now has a button for every gem rank.

### Changed

- **Addon page:** a "What makes this Waterboy different" section near the top, and a note that every name in
  the screenshots is blurred.
- **Help:** `/wbr help` (or `/wbr ?`) lists the commands. A mistyped command says so in one line instead of
  printing the whole list, and a command missing its details shows just its own usage line.
- **Chat logging levels:** **Off** (the default), **Basic** (what each trade got, and the macro's Casting, Next
  and Conjured lines) or **Verbose** (debugging detail), on the General tab or with `/wbr log`. Warnings, a short
  trade, a finished loadout and replies to your commands always show. `/wbr debug` now switches Verbose on and off.
- **Loadout defaults:** party makes 3 water to 1 food, and raid 4 water to 2 food with + group's trades on (it
  was 8 + 4 water and 2 food without them). Loadouts you saved stay as they are; Reset brings the new ones.
- **Loadouts tab:** each group fits on one line again, so the window is back to about its 1.0.0 size.
- **AddOn list:** the addon shows as "Waterboy Reimagined (Mage Water & Food)", its tooltip says what it does in
  one sentence, and it links to its CurseForge page.

### Fixed

- **General tab:** a long list of the account's mages scrolls in its own box instead of running over the
  Commands section.
- **Fast presses:** pressing the conjure macro right as a cast ends (or in the game's spell queue window) no
  longer conjures the same thing again; the items still on their way to your bags now count.

### For developers

- **Optional Mechanic support:** with the Mechanic developer addon installed, Waterboy Reimagined logs to its
  console and adds 9 self-tests to its Tests tab. Nothing changes without it.

### Known issues

- **Mana gems** are untested in game so far (no mage of the author's is high enough to conjure them).

## [1.0.0] - 2026-11-12

First release.

### Added

- **Trades:** when someone opens a trade with your mage, it puts in the stacks of water and food their class wants, or their own player setting (e.g. a friend who only wants 1 water and 1 food).
- **Per-mage settings:** a Default profile, plus one per mage on the account that overrides it setting by setting.
- **Relative ranks:** settings can say "highest water" or "2nd highest", so one default works for mages of any level.
- **Config window (`/wbr`, `/wb`):** General, Trades and Loadouts tabs. Trades are set up by dragging water and food onto a fake trade window.
- **Trade panel:** with auto-fill off, a panel next to the trade window shows what the player would get, with Add to trade.
- **Loadouts and macro:** how many stacks to keep for solo, party and raid (optionally plus the group's trades). The Waterboy macro restacks, then conjures one missing item per press. It says what it's casting, then reports your stacks once the cast finishes. Three presses after the loadout is complete ask whether to keep going: temporarily (until a minute without conjuring, with a countdown bar on screen), or by opening the Loadouts tab to change the loadout for good.
- **The macro on your bar:** your pick of icon (Loadouts tab: the glowing drop, an arcane water cooler, water buckets, or the next conjure's own spell icon), faded like the next conjure's spell when you can't cast it (out of mana, say); its tooltip shows the next press and your stacks. In combat it says each press repeats the last cast until combat ends, and with no bag space it says so instead of casting.
- **Conjure now:** buttons beside the config window for your highest and 2nd highest water and food, one cast per click. Ranks you haven't learned yet are greyed out.
- **Minimap button:** left-click opens the window, right-click the Loadouts tab, hover for your loadout; drag it around the minimap, or hide it (General tab, `/wbr minimap`).
- **WoW Forever names:** mages and players go by their full name (first name and surname), and mages show their ruleset and faction instead of the realm's long name.

### Look

- **Icon:** a glowing drop over a rune circle, in the AddOns list and in each window's corner.
