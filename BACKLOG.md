# Backlog

Work to pick from. One line per item: `- [ ] P3 **Title:** what and why (source; level)`.

## Inbox

## Next

- [ ] P2 **CurseForge relation: LagLens (optional dependency):** add LagLens (project 1888231) as an Optional Dependency on the CurseForge project, through the approval page and a backup (wow-mod-seo curseforge-ui.md). After #59 merges, with the 1.3.1 Beta (LagLens session, 2026-12-21; level: small)
- [ ] P2 **Trades fit the recipient's level:** "highest water" and "2nd highest" mean the highest the person you trade can use, by default (today a lowbie can get water they can't drink yet). Trades with anyone, plus the + group's trades count in party loadouts. A fix: 1.1.1 (user, 2026-11-30; level: small)
- [ ] P3 **Raids: summoners, not clickers:** with + group's trades in a raid, low-level warlocks (summoners) get water they can use; other low-level members (clickers on alts) get nothing, by default. Open: what counts as low level (below the mage, below the raid's usual level?), and a setting to turn it off. A feature: 1.2.0 (user, 2026-11-30; level: medium)

- [ ] P3 **Auto-trade by who it is:** separate switches in the settings to fill trades automatically for guild members, friends, and party or raid members (anyone else: the trade panel). Next release (user, 2026-11-30; level: small)
- [ ] P4 **Auto-trade backoff:** after a trade with someone that included water or food, don't auto-fill their trades again for a while (default about 90 minutes to 2 hours, adjustable); the trade panel still offers Add to trade. Next release (user, 2026-11-30; level: small)
- [ ] P3 **Listing tune (CurseForge SEO audit 2026-12-21):** 142 downloads, 9th for "mage water"; every listing above it has Mage/Water/Food in its name. Plan: (1) rename the CurseForge project to the TOC title "Waterboy Reimagined (Mage Water & Food)", keeping the slug; (2) one summary everywhere, the TOC ## Notes (proposed: "Fills the trade window with the water and food each class or friend wants, and conjures your loadout one macro press at a time."); (3) TOC ## Category Other -> Inventory; (4) feature-status.js --write; (5) a "More by ViperXpyro" footer (Opportunist and related mods); (6) Wago/WoWInterface cross-posting only if the user wants it. Code parts on a branch; CurseForge parts through the approval checklist (Mod adoption organic growth session, 2026-12-22; level: small)

## Later

- [ ] P3 **Screenshot retakes** #screenshot-retake: 1 minor shot from the 2026-12-18 listing sweep. Do it while working on this mod, or in the next broad screenshot sweep (screenshot sweep 2026-12-18; level: none)
  - [ ] `docs/screenshots/loadouts-profile.png`: bright orange-red world shows around and below the Conjure now panel, between the tabs and beside the close button. Staging: WaterboyReimagined only, on a mage out of combat in a dark indoor spot; `/wbr demo loadouts`, then `/wbr demo shots clean`; Conjure now panel docked right of the window; capture the window plus the panel with the cursor off it; `/wbr demo off` after.

## Done

- [x] P0 **Mana gems block water and food (1.3.0):** at level 28 the macro keeps asking for a second Mana Agate and never makes water or food, and every gem is cast with a rank it doesn't have, so gem casts fail. Fixed in #60; waits on the in-game test (2.2.60.1), which needs the user's mage at level 28 (user, 2026-12-23; level: small) Released in 1.3.2.
- [x] P1 **Trim deletes what Make extra made:** once extra mode ends, Trim (and the macro, with trim on press) deletes the extra stacks. It should only take part stacks and leave temporary extras alone. Fixed in #61; waits on the in-game test (user, 2026-12-23; level: small) Released in 1.3.2.
