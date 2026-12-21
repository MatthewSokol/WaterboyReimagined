# Release testing checklist

The standing checklist for the next CurseForge release (see [RELEASING.md](RELEASING.md)). It fills as work
happens: each change gets its own group under 2.2 when the work starts, so you can see the list grow and cut a
release when it gets too long. Claude keeps it on the Waterboy Release Checklist page, where you tick rows and
note problems. Every in-game action here is a click or key press of yours: nothing is automated.

**Waiting since 1.3.2:** 1 change, 3 rows (the page counts them for you).

**Build under test:** `<commit>` (`<git describe>`), stamped `<date>`. A fix restamps it: untick stage 1, the
smoke rows and every row the fix touches, and start again from stage 1.

## How the list works

- **Standing sections** stay across releases: 1 automated, 2.1 smoke, 2.3 core features, 2.4 gate, 3 upload.
- **Change groups** (2.2.n, one per unit of work, with its PR or issue) are added when the work starts and kept
  current as its PRs change; once it merges, its candidate version goes in the header. A dropped unit's group is
  removed. Every changelog entry in the release has a group.
- **After a release ships,** its change groups are removed and the standing rows unticked.
- Each section folds open and closed (click its title). Every row starts with an outline id (`2.3.1.2`), so you
  can say "2.3.1.2 is in trouble"; Fix and Re-test rows go under their step as `2.3.1.2.fix` and
  `2.3.1.2.retest`. Ids only need to hold for the pass under way.

## Tiers: what each row blocks

When a new candidate is made, clean install (2.1.1), upgrade (2.1.6) and hidden names (3.5) go back to `[release]`.

Every candidate ships as a CurseForge **Beta** once its beta rows pass; a **Release** promotes that same file
(with your go-ahead). Each row says which bar it belongs to:

- **`[beta]`** (about 5) the minimum for a Beta: a clean install, the upgrade from the last release, one quick
  solo test of the core feature (the macro to Loadout complete), one of the newest feature, and screenshots
  when the change shows in them. None needs another player.
- **`[release]`** (3 to 8) the minimum to promote to Release: the new features' main rows (plus upgrade rows for
  a major that changes saved data). That, with no open problem and a few days in Beta without a new bug, is the
  bar.
- **`[backlog]`** everything else, including rows that can't be tested yet (mana gems, with no mage that knows
  one). It never blocks; a failure becomes a fix and the next Beta.
- Claude's own rows (auto executed: prep, install, snapshot, the gate, the zip, the tag push) run in every pass
  whatever their tag, so they're tagged backlog and don't count toward your bars.

Feature ideas aren't test rows: they're in [BACKLOG.md](BACKLOG.md).

## Who does a row, and who ticks it

- **auto executed · trigger:** Claude runs the row without being asked as soon as the trigger is met, and ticks it
  when the run succeeds.
- **auto validated · proof:** a check proves the row (the test journal, the gate, a script), not anyone's word.
  You can't tick it: Claude ticks it when the proof passes. If the proof fails or can't run, you can press
  **Override** with a note; the row then shows "overridden: known issue" and the note goes into the release
  notes' known issues. Only you override.
- **Both tags:** a row Claude runs that proves itself, such as the gate.
- **No tag:** yours to do and tick, because it needs eyes in game.

`wow-env` is `node <wow-mod-dev>/scripts/wow-env.js ... --client _forever_`, run only with the game fully closed
(it snapshots first; `wow-env restore` undoes a pass).

## Problems

Press **Problem** on any row and note what happened: that's a failed test. Claude triages every open problem the
next time it reads the page (when you finish a pass, or ask):

- **Blocks the release (the default):** Claude adds a **Fix** row (find the cause with wow-mod-debug, fix it on a
  branch, restamp the build) and **Re-test** rows for you: that row, the smoke rows and every row the fix touches,
  unticked. The problem clears only when the re-test passes.
- **Deferred, only on your word:** it goes to `BACKLOG.md` or a GitHub issue with your note, and into the release
  notes' known issues.
- **The row was wrong:** Claude fixes the row's text and you re-check that row.

The gate needs zero open problems.

You need a mage of level 40 or more (higher ranks to compare), a second character, and someone to trade with (a
friend or an alt on another account). Keep BugSack and Mechanic (`/mech`) enabled unless a row says otherwise.

<details open>
<summary><b>1 Automated checks</b> (standing)</summary>

- [ ] 1.1 `[backlog]` `[P3]` `pipeline.js prep x.y.z` passed, and `node tools/verify.js --release` is GREEN
      `[auto executed · when you say you're ready]` `[auto validated · verify.js]`
- [ ] 1.2 `[backlog]` `[P3]` `install.ps1`, and the installed copy matches (`pipeline.js run tryout verify`)
      `[auto executed · after prep passes]` `[auto validated · install.js --verify]`
- [ ] 1.3 `[backlog]` `[P3]` `wow-env snapshot pre-smoke` `[auto executed · game closed, before the smoke pass]`
- [ ] 1.4 `[backlog]` `[P3]` SEO tuned for this release (wow-mod-seo): the keywords re-checked against what's new since the last
      release and what players search on CurseForge now; name, summary, description, categories and screenshot
      captions refreshed in `docs/listing.md`, the README and the TOC; out-of-date screenshots and the GIF
      listed for 3.3–3.4. You OK the changes `[auto executed · after prep passes]`
- [ ] 1.5 `[backlog]` `[P3]` The listing draft (`docs/listing.md`) matches the TOC and README and lints clean (wow-mod-seo)
      `[auto executed · after the SEO tune]` `[auto validated · lint-listing.js]`

</details>

<details open>
<summary><b>2.1 Smoke</b> (standing)</summary>

- [ ] 2.1.1 `[backlog]` `[P2]` **Clean install:** `wow-env profile clean --addon WaterboyReimagined` (Claude, game closed); start the
      game, log in on the mage: no Lua errors, the minimap button is there `[auto validated · journal: install-clean]`
- [ ] 2.1.2 `[backlog]` `[P3]` Self-tests pass at login `[auto validated · journal: selftest]`
- [ ] 2.1.3 `[backlog]` `[P3]` `/wbr list` shows the default class settings; `/wbr test priest` says what a priest gets
- [ ] 2.1.4 `[backlog]` `[P3]` **Without Mechanic:** exit the game; Claude runs `wow-env profile disable !Mechanic Mechanic`; log in:
      no Lua errors, spot-check a trade and a macro press `[auto validated · journal: install-no-mechanic]`
- [ ] 2.1.5 `[backlog]` `[P3]` Gate without Mechanic: `release-check.js --no-mechanic` is GREEN
      `[auto executed · when the game exits]` `[auto validated · gate]`
- [ ] 2.1.6 `[backlog]` `[P2]` **Upgrade:** Claude runs `wow-env restore`, then `wow-env profile upgrade --addon WaterboyReimagined
      --from v<previous>`; log in: settings, loadouts and the macro icon are kept `[auto validated · journal: install-upgrade]`
- [ ] 2.1.7 `[backlog]` `[P3]` `/reload` a few times: no errors
- [ ] 2.1.8 `[backlog]` `[P3]` **Chat logging:** a fresh install starts at Off; your saved Basic or Verbose stays after updates. On
      the release zip the General tab's dropdown says Off and lists Off and Basic only; a macro press and a trade
      put only warnings in chat; `/wbr log basic` brings the Casting / Conjured lines back; `/wbr log off` again
      `[auto validated · selftest: chatlog]`
- [ ] 2.1.9 `[backlog]` `[P3]` **Bare command and help:** `/wbr` alone opens the config window; `/wbr help` lists the commands;
      `/wbr nonsense` says in one line that `/wbr help` lists them
- [ ] 2.1.10 `[backlog]` `[P3]` `wow-env restore` `[auto executed · when you say the smoke pass is done]`

</details>

## 2.2 Changes since 1.0.0

<details open>
<summary><b>2.2.1 Optional Mechanic support (#9)</b> · merged</summary>

- [ ] 2.2.1.1 `[backlog]` `[P3]` `/mech`, **Tests**, **Run all** shows 9 passing (a warning such as "no macro yet" is fine)
- [ ] 2.2.1.2 `[backlog]` `[P3]` **Console** tab shows the addon's chat messages and debug lines from this session

</details>

<details open>
<summary><b>2.2.2 Version from the tag, test journal and release gate (#10–#14)</b> · open PRs</summary>

- [ ] 2.2.2.1 `[backlog]` `[P3]` Mechanic, **Tests**: Addon loaded shows the release version (vX.Y.Z from the tag, not
      `@project-version@`) `[auto validated · gate]`
- [ ] 2.2.2.2 `[backlog]` `[P3]` The gate lists this pass's journal steps (logins, self-tests, trades, conjures) for this build
      `[auto validated · gate]`

</details>

<details open>
<summary><b>2.2.3 AddOn list name and summary (#15)</b> · open PR</summary>

- [ ] 2.2.3.1 `[backlog]` `[P3]` At the character screen, **AddOns** lists "Waterboy Reimagined (Mage Water & Food)" with the drop
      icon, and hovering it shows the one-sentence summary

</details>

<details open>
<summary><b>2.2.4 Conjure order (#16)</b> · open PR</summary>

- [ ] 2.2.4.1 `[backlog]` `[P3]` Loadouts tab: each row has an **Order** dropdown. Solo lists By ratio and By category; party
      and raid add By character. Hovering a choice in the open list says what it does
- [ ] 2.2.4.2 `[backlog]` `[P2]` **By ratio** (the default), solo with 2 water and 1 food: from empty bags (or after handing some
      out), the presses keep about 2 water stacks to 1 food stack, and `/wbr loadout` says "by ratio"
      `[auto validated · journal: conjure-cast]` (proves the casts; the mix needs your eyes)
- [ ] 2.2.4.3 `[backlog]` `[P3]` **By category:** all the water first, then the food
- [ ] 2.2.4.4 `[backlog]` `[P3]` **By character,** in a party with **+ group's trades**: your own stacks first, then the healer's
      water, then the tank's food, then the others'

</details>

<details open>
<summary><b>2.2.5 Mana gems (#17)</b> · open PR</summary>

- [ ] 2.2.5.1 `[backlog]` `[P3]` Loadouts tab: **Gem** and **Gem -1** columns (0 or 1; typing 2 becomes 1), and your saved loadouts
      now show Gem 1. The **Mana gems** dropdown picks Before water and food / After water and food
- [ ] 2.2.5.2 `[backlog]` `[P3]` With gems **before** (the default) and no gem in your bags, the first press conjures your top gem,
      then water and food `[auto validated · journal: conjure-gem]`
- [ ] 2.2.5.3 `[backlog]` `[P3]` With gems **after**: water and food first, the gem once they're done
- [ ] 2.2.5.4 `[backlog]` `[P3]` Extra rounds (Temporary) make more water and food, never a second gem
- [ ] 2.2.5.5 `[backlog]` `[P3]` **Conjure now** shows Mana Ruby, Citrine, Jade and Agate (unlearned ranks greyed out); a click
      casts that gem once, and the label says whether it's in your bags

</details>

<details open>
<summary><b>2.2.6 Fast presses (#18)</b> · open PR</summary>

- [ ] 2.2.6.1 `[backlog]` `[P2]` Press the macro again right as each cast bar ends: every press keeps the loadout's mix, never
      repeating the last item because its items weren't in the bags yet
- [ ] 2.2.6.2 `[backlog]` `[P3]` Press during the last moment of a cast: chat says `Next: …` and the queued cast is the right one;
      an earlier press mid-cast does nothing
- [ ] 2.2.6.3 `[backlog]` `[P3]` Interrupt a cast (move): the next press makes that item again

</details>

<details open>
<summary><b>2.2.7 Order dropdowns (#19)</b> · open PR</summary>

- [ ] 2.2.7.1 `[backlog]` `[P3]` Loadouts tab: **Order** (each row) and **Mana gems** are dropdowns; the current choice is ticked,
      picking one changes it at once, and on a character profile an inherited one stays faded until you pick

</details>

<details open>
<summary><b>2.2.8 Defaults and a tighter window (#20)</b> · open PR</summary>

- [ ] 2.2.8.1 `[backlog]` `[P2]` Loadouts tab fits on one screen at 540 wide: each group is one line (name, Order, + trades box,
      stacks, Reset), Mana gems sits under the rows, and nothing overlaps (status lines, macro section)
- [ ] 2.2.8.2 `[backlog]` `[P3]` **Reset** on each Default row gives solo 2 water 1 food, party 3 water 1 food + trades, raid
      4 water 2 food + trades, all with Gem and Gem -1 at 1
- [ ] 2.2.8.3 `[backlog]` `[P3]` The Trades and General tabs still fit the smaller window

</details>

<details open>
<summary><b>2.2.9 Chat logging levels (#22, #28)</b> · open PR</summary>

- [ ] 2.2.9.1 `[backlog]` `[P2]` After updating, your own game's General tab still says **Chat logging** Basic (saved once for an
      install that never chose a level; a fresh install starts at Off): a macro press says Casting / Conjured, a
      trade says what it got; warnings and "Loadout complete" show at every level
- [ ] 2.2.9.2 `[backlog]` `[P3]` Set **Off** (dropdown or `/wbr log off`): only warnings and command replies. Back to **Basic**, then
      `/wbr debug` (Verbose) adds the debug lines, and `/wbr debug` again goes back to Basic
- [ ] 2.2.9.3 `[backlog]` `[P3]` `/wbr log` says the level; the self-test "Chat logging" passes `[auto validated · selftest: chatlog]`

</details>

<details open>
<summary><b>2.2.10 Conjure next keybinding (#23)</b> · open PR</summary>

- [ ] 2.2.10.1 `[backlog]` `[P2]` Key Bindings > AddOns > Waterboy Reimagined lists **Conjure next**; bind a key
- [ ] 2.2.10.2 `[backlog]` `[P3]` Each key press casts one conjure (never two), with "cast on key down" on and off
      (Interface > Combat, or `/console ActionButtonUseKeyDown 1` / `0`)

</details>

<details open>
<summary><b>2.2.11 Conjure now without the panel (#24)</b> · open PR</summary>

- [ ] 2.2.11.1 `[backlog]` `[P3]` Right after login, without opening `/wbr`: a macro with `/click WaterboyReimaginedManual5` casts
      your top gem (or the rank it names)
- [ ] 2.2.11.2 `[backlog]` `[P3]` Key Bindings lists **Conjure now: Water** … **Mana Agate**; a bound key casts that one once

</details>

<details open>
<summary><b>2.2.12 Make extra button and command (#25)</b> · open PR</summary>

- [ ] 2.2.12.1 `[backlog]` `[P3]` Loadouts tab: **Make extra** starts the countdown bar and the next presses make extra rounds
- [ ] 2.2.12.2 `[backlog]` `[P3]` `/wbr extra` does the same; again while it's on says "Already making extra"

</details>

<details open>
<summary><b>2.2.13 Trade panel: more ways to leave a slot out (#26)</b> · open PR</summary>

- [ ] 2.2.13.1 `[backlog]` `[P3]` With auto-fill off, on the trade panel: Shift-click a slot, and click another slot's **x**; both
      are left out of this trade, a plain click does nothing, and the saved setting is unchanged
- [ ] 2.2.13.2 `[backlog]` `[P3]` Empty slots have no x, and the names still fit beside the x

</details>

<details open>
<summary><b>2.2.14 Test a trade from the Trades tab (#27)</b> · open PR</summary>

- [ ] 2.2.14.1 `[backlog]` `[P2]` Trades tab: select a class, click **Test**: chat says what it gets, from which setting, and
      whether your bags have it; with a player selected, their own setting
- [ ] 2.2.14.2 `[backlog]` `[P3]` `/wbr test priest` says the same, bag check included

</details>

<details open>
<summary><b>2.2.15 Profiles (#29, #30, #31, #39)</b> · open PR</summary>

- [ ] 2.2.15.1 `[backlog]` `[P2]` Always on: there's a **Profiles** tab, and the Profile dropdown lists Profiles (Max level,
      Levelling), then Characters; Max level has your old Default settings
- [ ] 2.2.15.2 `[backlog]` `[P3]` `/wbr profiles` lists them and says which one this character uses `[auto validated · journal: profiles]`
- [ ] 2.2.15.3 `[backlog]` `[P3]` On a mage below 60, the Profiles tab says it uses Levelling (automatic). On a fresh install
      Loadouts shows 2 water, 1 food, Gem 1 and Gem -1 at 0, and a priest's trade gets 1 water; upgraded from 1.0.0,
      Levelling is a copy of the old Default, so trades are as before
- [ ] 2.2.15.4 `[backlog]` `[P2]` **Reset to** Max level: a priest gets 4 water and the tab says it changed; **Cancel**: back on
      Automatic. `/wbr profile max` and `/wbr profile auto` do the same in chat
- [ ] 2.2.15.5 `[backlog]` `[P3]` **Reset to** "Same as" another mage, then **Save**: its trades and loadouts match, and your player
      settings are unchanged; a change on the Trades tab, then **Cancel**, undoes only that change
- [ ] 2.2.15.6 `[backlog]` `[P3]` **Save as...** asks for a name: the mage then uses the new profile (top left shows it); from a
      profile with a change, the new one has it and the old one is back as saved; **Delete** asks first, and
      its mages go back to Automatic
- [ ] 2.2.15.7 `[backlog]` `[P3]` Pick Levelling top left and change a class on the Trades tab: every mage on Levelling gets it, and a
      mage's own change (marked *) still wins
- [ ] 2.2.15.8 `[backlog]` `[P3]` Self-test **Profiles** passes `[auto validated · selftest: profiles]`

</details>

<details open>
<summary><b>2.2.16 Help command (#33)</b> · open PR</summary>

- [ ] 2.2.16.1 `[backlog]` `[P2]` `/wbr help` and `/wbr ?` list every command, one line each, the last one being help itself
- [ ] 2.2.16.2 `[backlog]` `[P3]` `/wbr nonsense` prints one line, not the whole list; `/wbr test` alone prints only its own usage line

</details>

<details open>
<summary><b>2.2.17 What makes this Waterboy different (#34)</b> · open PR</summary>

- [ ] 2.2.17.1 `[backlog]` `[P3]` Read the README's new section on GitHub: each bullet is true in your game, and none names or runs
      down another addon. At the SEO tune (1.4) Claude re-checks it against the top Forever water addons

</details>

<details open>
<summary><b>2.2.18 Upgrade from 1.0.0 and screenshot names (#35)</b> · open PR</summary>

- [ ] 2.2.18.1 `[backlog]` `[P3]` `wow-env profile upgrade` with 1.0.0's saved settings (Claude, game closed), log in: a priest's trade,
      this mage's own settings and loadouts are as before `[auto validated · journal: install-upgrade]`
- [ ] 2.2.18.2 `[backlog]` `[P3]` On a mage below 60 too: it uses Levelling, a copy of the old Default, so its trades are the same

</details>

<details open>
<summary><b>2.2.19 General tab mage list scrolls (#36)</b> · open PR</summary>

- [ ] 2.2.19.1 `[backlog]` `[P3]` General tab with more mages than fit (about five): the list scrolls with the mouse wheel and its
      scroll bar, and nothing overlaps Commands; with only a few mages there's no scroll bar

</details>

<details open>
<summary><b>2.2.46 Served players drop out of group loadouts (#46)</b> · open PR</summary>

- [ ] 2.2.46.1 `[backlog]` `[P2]` In a party with **+ group's trades**: trade someone their water or food; the macro's tooltip (or
      `/wbr loadout`) then says 1 already served and the party target drops by their share `[auto validated · journal: served]`
- [ ] 2.2.46.2 `[backlog]` `[P3]` `/wbr served` lists them with the minutes left; `/wbr served clear` counts them again

</details>

<details open>
<summary><b>2.2.47 Trim extra water and food (#47)</b> · open PR</summary>

- [ ] 2.2.47.1 `[backlog]` `[P2]` Solo with a part stack of water beyond the loadout: **Trim** on the Loadouts tab deletes that
      stack and chat says what; again until it says nothing's beyond the loadout `[auto validated · journal: trim]`
- [ ] 2.2.47.2 `[backlog]` `[P2]` **Trim extras on macro press** on (General tab): with the loadout complete and an extra part stack,
      a Waterboy macro press deletes a stack instead of saying Loadout complete
- [ ] 2.2.47.3 `[backlog]` `[P3]` **Trim macro** (Loadouts tab) or `/wbr trim macro`: the **Waterboy Trim** macro, one stack per press; Key Bindings > AddOns
      lists Trim, one stack per key press
- [ ] 2.2.47.4 `[backlog]` `[P3]` A mana gem and the loadout's own stacks are never deleted; nothing goes with a trade open

</details>

<details open>
<summary><b>2.2.48 Ledger tab (#48)</b> · open PR</summary>

- [ ] 2.2.48.1 `[backlog]` `[P2]` `/wbr` → **Ledger**: trades in columns (When, Where, Who, Water, Food, Tip), newest at the
      bottom, no group goal rows, with Totals for This session, Today and Last 7 days under them; the filter buttons
      narrow the rows and totals; **By person** lists players, best tippers first; `/wbr ledger` prints the totals
- [ ] 2.2.48.2 `[backlog]` `[P2]` Trade someone water and food for a tip: a new bottom row shows who, how much and the tip
      (water); the totals go up `[auto validated · journal: tip]`
- [ ] 2.2.48.3 `[backlog]` `[P2]` In a party with **+ group's trades** (chat logging Basic): someone joining prints "Group
      goal +..." in chat; serving them prints a minus line; neither adds a Ledger row
- [ ] 2.2.48.5 `[backlog]` `[P2]` Trade a guildie, a friend and someone in a group of 4 or more: their rows say Guild,
      Friend and Group
- [ ] 2.2.48.4 `[backlog]` `[P3]` A tip with nothing conjured, then a Portal within 2 minutes: it counts as a port tip

</details>

<details open>
<summary><b>2.2.56 Auto-trade limits (#56)</b> · released in 1.3.0 (unplayed rows: known issues, queued in Mod Todo)</summary>

- [ ] 2.2.56.1 `[backlog]` `[P3]` General tab: **Only for party and raid members** and **Limit automatic trades per session to
      [1] per player** sit under Fill trades automatically, both ticked; untick Fill and they grey out
- [ ] 2.2.56.2 `[backlog]` `[P3]` In a party: a member's first trade fills itself; after it completes, their next trade shows
      the trade panel and chat says "already traded 1 time this session" (Basic) `[auto validated · journal: trade-held]`
- [ ] 2.2.56.3 `[backlog]` `[P3]` Someone outside your party or raid opens a trade: the trade panel, not filled
- [ ] 2.2.56.4 `[backlog]` `[P3]` Set the limit to 2, or untick it: a member's second trade fills itself again; a /reload
      keeps the count, logging in starts it over

</details>

<details open>
<summary><b>2.2.57 Tour and What's new (#57)</b> · released in 1.3.0 (unplayed rows: known issues, queued in Mod Todo)</summary>

- [ ] 2.2.57.1 `[backlog]` `[P3]` `/wbr demo`: click Next through all 8 steps. Each shows its window with DEMO, the panel
      sits beside it, chat repeats the lines; on the trade panel step, Add to trade says "Not during the tour"
- [ ] 2.2.57.2 `[backlog]` `[P3]` During the tour, press the Waterboy macro, a Conjure now button and `/wbr trim`: nothing is
      cast or deleted. End tour: your own settings, players and Ledger are back
- [ ] 2.2.57.3 `[backlog]` `[P3]` `/wbr whatsnew`: the window lists 1.3.0's highlights; Take the tour starts the tour
- [ ] 2.2.57.4 `[backlog]` `[P3]` After installing the 1.3.0 Beta over 1.2.0, the What's new window shows once a few
      seconds after login; it doesn't show again after `/reload`
- [ ] 2.2.57.5 `[backlog]` `[P3]` `/wbr test` (or Mechanic's Tests tab) passes "Tour: nothing is traded, conjured or
      deleted" and "What's new highlights" `auto validated`

</details>

<details open>
<summary><b>2.2.60 Mana gems at level 28 (#60)</b> · released in 1.3.2 (P0 fix)</summary>

- [x] 2.2.60.1 `[beta]` `[P0]` On your level 28 mage with no Mana Agate in the bags: press the Waterboy macro. It casts
      Conjure Mana Agate, and the next presses make water and food, not Agate again
- [ ] 2.2.60.2 `[backlog]` `[P3]` With the Agate made, `/wbr` → Conjure now: the Agate button casts it (the game says
      you can't carry more), and the macro's tooltip shows the next water or food

</details>

<details open>
<summary><b>2.2.61 Trim keeps what Make extra made (#61)</b> · released in 1.3.2</summary>

- [x] 2.2.61.1 `[beta]` `[P1]` With the loadout complete, **Make extra** (or `/wbr extra`) and conjure one or two extra.
      Wait until chat says it stopped making extra, then `/wbr trim`: nothing you made is deleted
- [ ] 2.2.61.2 `[backlog]` `[P3]` A part stack of an older water or food rank: `/wbr trim` deletes it; a full stack stays

</details>

<details open>
<summary><b>2.2.59 LagLens reports (#59)</b> · open PR</summary>

- [ ] 2.2.59.1 `[beta]` `[P1]` With LagLens on, log in on a mage: no Lua errors, and `/laglens api` lists
      WaterboyReimagined with its numbers (mage, casts on the way, ledger rows, auto-fill)
- [ ] 2.2.59.2 `[release]` `[P2]` After a few days of play, LagLens's saved data shows no slow frames from Waterboy and no
      Lua errors from it `[auto validated · LagLens.lua and BugGrabber]`
- [ ] 2.2.59.3 `[backlog]` `[P3]` Press the Waterboy macro and open a trade, then `/laglens snap test` and `/laglens`:
      the seconds before show WaterboyReimagined:updates (and trades, items_placed)

</details>

## 2.3 Core features (standing)

<details open>
<summary><b>2.3.1 Trades (on the mage)</b></summary>

- [ ] 2.3.1.1 `[backlog]` `[P3]` A priest opens a trade with you: their default stacks go in, highest rank first
      `[auto validated · journal: trade-auto]`
- [ ] 2.3.1.2 `[backlog]` `[P3]` A player override (`/wbr set <name> 1 1`) beats their class setting
      `[auto validated · journal: trade-override]`
- [ ] 2.3.1.3 `[backlog]` `[P3]` With too few stacks of a rank, the next rank down is used
- [ ] 2.3.1.4 `[backlog]` `[P3]` **Fill trades automatically** off (General tab, or `/wbr off`): a trade shows the panel beside the
      trade window instead; **Add to trade** fills it `[auto validated · journal: trade-panel]`
- [ ] 2.3.1.5 `[backlog]` `[P3]` On the panel, right-click a slot: it's left out of this trade only
- [ ] 2.3.1.5.a `[backlog]` `[P3]` Leave out, way 2: Shift-click a slot
- [ ] 2.3.1.5.b `[backlog]` `[P3]` Leave out, way 3: the slot's **x**
- [ ] 2.3.1.6 `[backlog]` `[P3]` **Edit setting** on the panel opens the config on that player or class
- [ ] 2.3.1.6.a `[backlog]` `[P3]` Check a trade, way 1: **Test** on the Trades tab
- [ ] 2.3.1.6.b `[backlog]` `[P3]` Check a trade, way 2: `/wbr test <class or player>`
- [ ] 2.3.1.7 `[backlog]` `[P3]` On a non-mage character, a trade is left alone and `/wbr list` says settings still save

</details>

<details open>
<summary><b>2.3.2 Config window (<code>/wbr</code>)</b></summary>

- [ ] 2.3.2.1 `[backlog]` `[P3]` Opens with `/wbr` and `/wb`, the minimap button (left-click) and Esc closes it
- [ ] 2.3.2.2 `[backlog]` `[P3]` Trades tab: drag a palette item onto a slot, click one to fill the next slot, drag slots to swap,
      drag one off or right-click it to remove it
- [ ] 2.3.2.3 `[backlog]` `[P3]` Profile dropdown lists Default and every mage on the account; a mage's overrides are marked `*`, Use
      default removes them
- [ ] 2.3.2.4 `[backlog]` `[P3]` Players: add by name, from your Target and from an open Trade; the list scrolls past five players
- [ ] 2.3.2.5 `[backlog]` `[P3]` Reset, Delete player and Give nothing do what they say

</details>

<details open>
<summary><b>2.3.3 Conjuring (on the mage)</b></summary>

- [ ] 2.3.3.1 `[backlog]` `[P3]` **Put macro on cursor** (or `/wbr macro`) gives the Waterboy macro; drop it on a bar
- [ ] 2.3.3.1.a `[backlog]` `[P3]` Conjure next, way 2: the **Conjure next** keybinding does what a macro press does
- [ ] 2.3.3.2 `[backlog]` `[P3]` Each press restacks part stacks, then casts one conjure: water before food, highest rank first; chat
      says what it's casting, then your stack counts once the items land `[auto validated · journal: conjure-cast]`
- [ ] 2.3.3.3 `[backlog]` `[P2]` When the loadout is full a press says so `[auto validated · journal: loadout-complete]`
- [ ] 2.3.3.4 `[backlog]` `[P3]` Three more presses ask about making extra: Cancel, Temporary (countdown bar, ends after a minute
      without conjuring, right-click stops it) and Update loadout
- [ ] 2.3.3.4.a `[backlog]` `[P3]` Make extra, way 2: the **Make extra** button on the Loadouts tab
- [ ] 2.3.3.4.b `[backlog]` `[P3]` Make extra, way 3: `/wbr extra`
- [ ] 2.3.3.5 `[backlog]` `[P3]` In a party with **+ group's trades**, the target grows by each member's trade setting
- [ ] 2.3.3.6 `[backlog]` `[P3]` With full bags, a press casts nothing and says why
- [ ] 2.3.3.7 `[backlog]` `[P3]` In combat, a press repeats the last cast and says so; the loadout is rechecked after combat
- [ ] 2.3.3.8 `[backlog]` `[P3]` Macro icon: each choice on the Loadouts tab shows on the bar (drop, cooler, buckets, next conjure);
      the macro fades when you can't cast (out of mana)
- [ ] 2.3.3.9 `[backlog]` `[P3]` **Conjure now** buttons cast one of each rank; unlearned ranks are greyed out
- [ ] 2.3.3.9.a `[backlog]` `[P3]` Conjure now, way 2: `/click WaterboyReimaginedManualN` in a macro, panel closed
- [ ] 2.3.3.9.b `[backlog]` `[P3]` Conjure now, way 3: its keybindings (Key Bindings > AddOns)
- [ ] 2.3.3.10 `[backlog]` `[P3]` After conjuring and trading, open the bank, the auction house and talents: no "AddOn has been
      blocked" `[auto validated · journal: no-taint]`

</details>

<details open>
<summary><b>2.3.4 Minimap button</b></summary>

- [ ] 2.3.4.1 `[backlog]` `[P3]` Left-click opens the window, right-click the Loadouts tab, hover shows your loadout
- [ ] 2.3.4.2 `[backlog]` `[P3]` Drag it around the minimap; its spot is kept after `/reload`
- [ ] 2.3.4.3 `[backlog]` `[P3]` `/wbr minimap` (and the General tab box) hides and shows it

</details>

<details open>
<summary><b>2.4 Gate</b> (standing)</summary>

- [ ] 2.4.1 `[backlog]` `[P3]` `node tools/release-check.js` is GREEN `[auto executed · when the game exits]` `[auto validated · gate]`
- [ ] 2.4.2 `[backlog]` `[P3]` No row is still flagged as a Problem `[auto validated · checklist page]`

</details>

<details open>
<summary><b>3 Upload</b> (standing)</summary>

- [ ] 3.1 `[backlog]` `[P3]` `release.ps1` builds the zip from the tag, and `tools/check-zip.js` passes
      `[auto executed · after you OK the release and the tag]` `[auto validated · check-zip.js]`
- [ ] 3.2 `[backlog]` `[P3]` `wow-env profile zip dist\WaterboyReimagined-x.y.z.zip` (Claude, game closed); log in once: no errors,
      self-tests pass `[auto validated · journal: selftest]`
- [ ] 3.3 `[backlog]` `[P3]` `wow-env restore` `[auto executed · when the game exits after the zip test]`
- [ ] 3.4 `[backlog]` `[P3]` Record a 5–15 second GIF of a trade filling itself (open a trade, the stacks go in), every name hidden
- [ ] 3.5 `[backlog]` `[P2]` Screenshots and the GIF: every character, player, guild and realm name is hidden, in every frame
      (README Screenshots says so); recheck each image you add
- [ ] 3.6 `[backlog]` `[P3]` Push the tag: the Release workflow uploads to CurseForge (RELEASING.md)
      `[auto validated · the Release workflow's run]`
- [ ] 3.7 `[backlog]` `[P3]` Update the CurseForge listing from `docs/listing.md`: name, summary, description (paste the README), the
      screenshots' titles, and the GIF
- [ ] 3.8 `[backlog]` `[P3]` The GitHub repo's description and topics match `docs/listing.md`
      `[auto executed · after you OK the listing update]`

</details>
