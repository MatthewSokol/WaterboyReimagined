Fills the trade window with the water and food each class or friend wants, and conjures your mage's loadout one macro press at a time. Mage water and food, handed out and kept in stock, on WoW Forever, inspired by Gello's original Waterboy from 2005.

![The trade panel beside the trade window: the stacks a warlock gets, with Add to trade](https://raw.githubusercontent.com/MatthewSokol/WaterboyReimagined/main/docs/screenshots/trade-panel.png)

## What makes this Waterboy different

*   **Settings per player, not just per class:** a friend who only wants 1 water and 1 food gets exactly that, whatever their class.
*   **Per-mage overrides on one shared default:** every mage on the account uses the same class settings, and each can change just the ones it needs.
*   **Settings by rank, not by spell:** "highest water" or "2nd highest" works on a mage of any level, and moves up as you learn new ranks.
*   **One macro for your whole stock:** each press conjures what your solo, party or raid loadout is short of, keeping your water-to-food mix, or your own stacks first, then the healers' and the tanks'.
*   **Automatic or manual trades, your choice:** let trades fill themselves, or use the panel beside the trade window, which shows exactly what they'll get and lets you leave a slot out of one trade.

## Features

*   **Trades fill themselves:** when someone opens a trade with your mage, the stacks of water and food their class wants go in, highest rank first. You check them and press Trade.
*   **One conjure macro, or a key:** each press (or its key binding) restacks, then conjures one thing your solo, party or raid loadout is short of (water, food and a mana gem), by ratio, by category or by character, until it says Loadout complete.
*   **One setup for all your mages:** a default for every mage on the account, and per-mage overrides, set up by dragging water and food onto a fake trade window.
*   **Conjure now and a minimap button:** cast your top two ranks of water and food, or any mana gem, with one click, and see your loadout on hover.

## How to use it

1.  On your mage, type `/wbr` or click the minimap button.
2.  **Trades** tab: keep the class defaults, or drag water and food onto a class's slots. Add friends under Players.
3.  **Loadouts** tab: click **Put macro on cursor**, drop the Waterboy macro on a bar, and press it until chat says Loadout complete.
4.  When someone opens a trade, their water and food are already in it: press Trade.

## Game version and the rules

WoW Forever. Every conjure is one press of the macro or a button, as Blizzard requires, and the addon never presses Trade for you: it only puts the stacks in the trade window. With **Fill trades automatically** off, a panel beside the trade window shows what they'd get, and **Add to trade** puts it in.

## Screenshots

|                                                                                                                                                                    |                                                                                                                                                                 |
| ------------------------------------------------------------------------------------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| <img src="https://raw.githubusercontent.com/MatthewSokol/WaterboyReimagined/main/docs/screenshots/general.png" alt="General tab">                                  | <img src="https://raw.githubusercontent.com/MatthewSokol/WaterboyReimagined/main/docs/screenshots/loadouts-profile.png" alt="Loadouts tab on a mage's profile"> |
| General tab                                                                                                                                                        | Loadouts on a mage's profile, with the macro and its icon picker                                                                                                |
| <img src="https://raw.githubusercontent.com/MatthewSokol/WaterboyReimagined/main/docs/screenshots/loadouts-default.png" alt="Loadouts tab on the default profile"> | <img src="https://raw.githubusercontent.com/MatthewSokol/WaterboyReimagined/main/docs/screenshots/trades-profile.png" alt="Trades tab on a mage's profile">     |
| Loadouts on the default profile                                                                                                                                    | Trades: a class setting on a mage's profile                                                                                                                     |
| <img src="https://raw.githubusercontent.com/MatthewSokol/WaterboyReimagined/main/docs/screenshots/trades-default.png" alt="Trades tab on the default profile">     | <img src="https://raw.githubusercontent.com/MatthewSokol/WaterboyReimagined/main/docs/screenshots/trade-panel.png" alt="Trade panel next to the trade window">  |
| Trades: the same class on the default profile                                                                                                                      | With auto-fill off: the panel beside the trade window                                                                                                           |

Every character, player and realm name in these screenshots is blurred. "Grimbold" is the addon's own made-up example.

## Conjuring

The **Loadouts** tab of `/wbr` sets how many **stacks** to keep in your bags, per profile:

| Loadout | Default                                                                                   |
| ------- | ----------------------------------------------------------------------------------------- |
| Solo    | 2 highest water, 1 highest food, your top two mana gems                                   |
| Party   | 3 highest water, 1 highest food, your top two mana gems <strong>+ group's trades</strong> |
| Raid    | 4 highest water, 2 highest food, your top two mana gems <strong>+ group's trades</strong> |

Columns are the highest and 2nd highest rank of water and food the mage knows, and the highest and 2nd highest mana gem (**Gem** and **Gem -1**: 0 or 1, since you can only carry one of each). **\+ group's trades** adds what everyone in the group would get in a trade (their class or player setting) on top of the row's stacks. Once someone's trade with you completes and gave them water or food, they're **served**: their share drops out for 90 minutes, so the macro doesn't make it twice (`/wbr served` lists them, `/wbr served clear` forgets them).

**Order:** each row's **Order** dropdown picks what the macro makes next:

*   **By ratio** (the default): whatever keeps your bags closest to the row's mix, so 2 water to 1 food stays 2:1 as you go. It counts what's in your bags, so it works however much one conjure makes at your level.
*   **By category:** all the water, then the food, highest rank first.
*   **By character** (party and raid, with **\+ group's trades**): your own stacks first, then each healer's, then each tank's, then everyone else's. Roles are guessed: the game's role if one is set, a raid's main tanks, then by class (bear-form druids, and warriors in a party, tank; priests, other druids, paladins and shamans heal).

**Mana gems** (the **Mana gems** dropdown, per profile) go **before water and food** by default: one or two quick casts, and a gem in your bags can refill your mana during a long conjuring session. Switch it to **after water and food** to make them last. Gems are never part of the ratio, and extra rounds don't make more of them.

**Macro:** click **Put macro on cursor** (or `/wbr macro`) to create the account macro "Waterboy" and drop it on a bar. Its text, shown in the Loadouts tab, is:

```
/click WaterboyReimaginedConjure LeftButton 1
/click WaterboyReimaginedConjure
```

(Two lines so it works whether "cast on key down" is on or off.)

**Keybinding:** instead of (or as well as) the macro, bind a key under Key Bindings > AddOns > Waterboy Reimagined > **Conjure next**. It clicks the same button, so a key press works just like a macro press.

Each press merges partial stacks, then casts one conjure for the next thing you're short of, in the row's order. It says `Casting water (rank 7)...` on the press, and once the cast finishes and the items land, how many stacks you have of how many (plus "Loadout complete" when nothing is left). When everything's there a press just says the loadout is complete. `/wbr loadout` prints the current targets. With no bag space for the next conjure, a press casts nothing and says `Bags full: no room for water (rank 7)...`; if a conjure still adds nothing, it says so.

The macro the button makes has a `#showtooltip` line that the addon keeps on the next conjure, so on your bar it fades like that spell when you can't cast it (out of mana, say). Hovering it shows the spell, then the next press and the loadout's stack counts. Pick its icon under **Macro icon** on the Loadouts tab: the glowing drop (the default), an arcane water cooler, water buckets, or **Next conjure**, which shows the water or food spell the next press casts. (If your client can't use the addon's own pictures for a macro, it shows the next conjure's icon instead.)

**In combat** the addon can't re-aim the macro, so every press repeats whatever it was set to when combat started; chat says so (`In combat: casting water (rank 7) again...`), and the loadout is rechecked when combat ends.

**Conjure now:** on a mage, a small panel beside the `/wbr` window has a button each for your highest and 2nd highest water and food, with how many you're carrying, and one for every mana gem rank (Ruby, Citrine, Jade, Agate; ranks you haven't learned are greyed out). One click casts it once; it doesn't change your loadout. The same casts work without the panel: bind them under Key Bindings > AddOns > Waterboy Reimagined (**Conjure now: Water**, … **Conjure now: Mana Agate**), or put `/click WaterboyReimaginedManual1` in a macro (1 Water, 2 Water -1, 3 Food, 4 Food -1, 5 Mana Ruby, 6 Mana Citrine, 7 Mana Jade, 8 Mana Agate).

**Trimming extras:** to get rid of conjured water or food you no longer need, delete one stack per press:

*   the **Trim** button on the Loadouts tab, or `/wbr trim`;
*   the **Waterboy Trim** macro (the **Trim macro** button on the Loadouts tab or `/wbr trim macro` puts it on your cursor; it runs `/click WaterboyReimaginedTrim`), or its key under Key Bindings > AddOns;
*   or the Waterboy macro itself, with **Trim extras on macro press** on (General tab, `/wbr trim on`): once the loadout is complete, each press trims instead of saying so.

A stack goes only when all of it is beyond your current loadout (solo, party or raid, + group's trades and extra rounds counted), ranks the loadout doesn't use first. It never takes you below the loadout, never deletes a mana gem, and never runs in combat or with a trade open.

**Making more than the loadout:** click **Make extra** on the Loadouts tab, type `/wbr extra`, or press the macro 3 more times once the loadout is complete (it counts `Keep pressing to override 1/3`, `2/3`) and pick Temporary. The first two switch Temporary on straight away. The 3-press prompt asks whether to keep making stuff in the same ratio:

*   **Cancel:** nothing changes.
*   **Temporary:** each press keeps conjuring extra rounds in the same ratio (loadout x2, then x3…). It stops once you go a minute without conjuring, and the macro goes back to your normal loadout. A small bar on screen counts the minute down ("Making extra (round 1): 0:47"); every conjure refills it. Drag it to move it, right-click it to stop early.
*   **Update loadout:** opens the Loadouts tab on this character's profile to change the loadout by hand. That change is permanent (Use default undoes it).

## Trades

On a mage, when a trade opens the addon puts in the stacks set up for the other player. Each setting is up to 6 trade slots, each holding one rank of conjured water or food. If you have no stack of that rank, the next rank down is used, then higher ranks.

With **Fill trades automatically** off (General tab of `/wbr`, or `/wbr off`), opening a trade on a mage shows a panel next to the trade window instead: who you're trading with, which setting applies and its 6 slots. **Add to trade** puts the stacks in; right-click or Shift-click a slot, or click its **x**, to leave it out of this trade; **Edit setting** opens the config on that setting. **Vend** is a placeholder until the vending machine lands.

First match wins:

1.  this character's profile, player override
2.  default profile, player override
3.  this character's profile, class setting
4.  default profile, class setting

A slot can be a **relative rank** (highest, 2nd highest, 3rd highest: counted down from the highest rank the mage knows, so the same default works for a level 30 and a level 60 mage) or an **exact rank**.

Default stacks of the highest rank (water / food): warrior 0/2, rogue 0/2, hunter 2/2, warlock 2/1, paladin 3/1, shaman 3/1, druid 3/1, priest 4/0, mage 0/0.

Settings can be changed on any character; trades are only filled on mages.

### Config window (`/wbr`)

Five tabs along the bottom: **General** (fill trades automatically, chat logging, the minimap button, this character and the mages on this account), **Trades** (below), **Loadouts** (see Conjuring), **Profiles** (see Profiles) and **Ledger** (see Ledger). On the Trades tab:

*   **Profile:** a dropdown with Default and every mage on this account (each mage is added the first time it logs in with the addon), listed by full name, level, ruleset and faction ("Aldren Brightwater, level 60 - PvP Horde"). A mage's profile overrides the default key by key; overridden entries are marked `*`.
*   **Classes / Players:** pick what to edit. Add a player override by typing a name (Add), or from your current **Target** or the player you have a **Trade** open with. Target and Trade use the full name ("Grimbold Stonebrook"); a setting under just a first name still applies to everyone with that first name. If the player already has a setting, Add, Target and Trade just select it. The Players list shows five at a time: scroll it with the mouse wheel or the arrows beside it.
*   **Fake trade window:** the 6 slots that player or class gets. On a mage's profile, settings it doesn't override show the default's slots dimmed; changing a slot makes that mage's own copy.
*   **Palette:** water (left) and food (right): highest / 2nd / 3rd highest on top (badges `top`, `-1`, `-2`), then each exact rank 7 to 1. Drag one onto a slot, or click it to add it to the next empty slot. You can also drag a real conjured item from your bags onto a slot.
*   Drag a slot onto another to swap, drag it off the window or right-click it to remove it.
*   **Reset** (default class) restores the built-in setting, **Delete player** removes a player override (on a mage's profile too, for a player only that mage has), **Use default** drops this character's override, **Give nothing** empties the slots.

| Command                                                                                 |                                                                                                                                                                                                                                                                       |
| --------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| <code>/wbr</code> (or <code>config</code>, <code>settings</code>, <code>options</code>) | open the config window                                                                                                                                                                                                                                                |
| <code>/wbr help</code>                                                                  | list the commands                                                                                                                                                                                                                                                     |
| <code>/wbr list</code>                                                                  | show the default profile and this character's overrides                                                                                                                                                                                                               |
| <code>/wbr set [me] &lt;class\|player&gt; &lt;water&gt; &lt;food&gt;</code>             | stacks to hand out; <code>me</code> = this character only                                                                                                                                                                                                             |
| <code>/wbr clear [me] &lt;class\|player&gt;</code>                                      | remove a setting                                                                                                                                                                                                                                                      |
| <code>/wbr test &lt;class\|player&gt;</code>                                            | show what a trade would get, and whether your bags have it (also <strong>Test</strong> on the Trades tab)                                                                                                                                                             |
| <code>/wbr on</code> / <code>off</code>                                                 | fill trades or not                                                                                                                                                                                                                                                    |
| <code>/wbr macro</code>                                                                 | put the Waterboy conjure macro on your cursor                                                                                                                                                                                                                         |
| <code>/wbr loadout</code>                                                               | what the macro is aiming for right now                                                                                                                                                                                                                                |
| <code>/wbr extra</code>                                                                 | make extra past the loadout in the same ratio, until a minute without conjuring                                                                                                                                                                                       |
| <code>/wbr ledger</code>                                                                | water and food given, and tips for water and ports, for this session, today and the last 7 days                                                                                                                                                                       |
| <code>/wbr trim</code>                                                                  | delete one stack of water or food beyond the loadout; <code>/wbr trim on</code> / <code>off</code>: trim on macro presses; <code>/wbr trim macro</code>: the Trim macro                                                                                               |
| <code>/wbr minimap</code>                                                               | show or hide the minimap button                                                                                                                                                                                                                                       |
| <code>/wbr log off\|basic\|verbose</code>                                               | chat logging: <strong>off</strong> shows only warnings and replies to your commands; <strong>basic</strong> adds what each trade got and what the macro casts and makes; <strong>verbose</strong> adds debugging detail. <code>/wbr log</code> says the current level |
| <code>/wbr debug</code>                                                                 | verbose chat logging on or off                                                                                                                                                                                                                                        |
| <code>/wbr served</code> / <code>clear</code>                                           | who got their trade lately (left out of group loadouts for 90 minutes), or forget them                                                                                                                                                                                |
| <code>/wbr help</code> (or <code>?</code>)                                              | lists the commands                                                                                                                                                                                                                                                    |
| <code>/wbr profiles</code>                                                              | the profiles (Max level, Levelling and your own) and the one this character uses                                                                                                                                                                                      |
| <code>/wbr profile &lt;name&gt;</code> / <code>auto</code>                              | the profile this character builds on                                                                                                                                                                                                                                  |

`/wb` works too. Example: `/wbr set Grimbold 1 1`.

## Ledger

The **Ledger** tab of `/wbr` (or `/wbr ledger` in chat) keeps track of your water business: half fun accounting, half finding the generous people and the leeches.

*   **Trades,** one row each, oldest at the top and newest at the bottom (the mouse wheel scrolls): when, where the other player stood, who, the water and food you gave, and their tip (a red **no tip** when they gave nothing).
*   **Where they stood:** **Group** (your party of 4 or more: dungeon groups rarely tip), **Raid**, **Real ID** friend, **Friend**, **Guild**, or **Others** (everyone else). The buttons along the top filter the rows and the totals to one of them.
*   **By person:** one row per player with their trades, water, food and tips in all: the best tippers on top, and at the bottom those who never tipped (a red **none**).
*   **Totals,** under the rows: water and food given and water, port and other tips, for this session (since you logged in), today and the last 7 days.

With chat logging at Basic, chat tells you when your group goal moves (with **\+ group's trades**: someone joins or leaves, or you serve them).

A tip is gold someone put in a trade with you. Gold with your water or food is a **water tip**. Gold with nothing conjured is a **port tip** when you cast a Portal in the 10 minutes before it or the 2 minutes after (people often pay first); anything else is **other**. The ledger keeps 35 days, up to 1000 entries.

## Profiles

Named profiles, like Bartender's:

*   **Max level:** your Default profile, renamed. Its settings are made for level 60.
*   **Levelling:** one stack per class in trades (a priest gets 1 water, a warrior or rogue 1 food, the rest 1 of each), and 2 water, 1 food and your top mana gem for yourself in solo, party and raid. It starts with Max level's player settings, so your friends keep theirs. If you're upgrading from 1.0.0, Levelling starts as a copy of your old Default instead, so no mage's trades change; **Reset to** Levelling's starting set when you want it.
*   **Your own:** set a mage or a profile up the way you like, then **Save as…** to make one.

Each mage **uses** one of them: the one you pick, or **Automatic**, which is Levelling below level 60 and Max level at it. A mage's own changes still go on top, marked `*`, as before. The Profile dropdown at the top left lists the profiles, then your characters, so you can edit either. The **Profiles** tab has:

*   **Reset to:** for a mage, Automatic or a profile (it then uses that one, and later changes to the profile reach it), or the same setup as another character. For a profile, a starting set (Levelling's or Max level's), a copy of another profile, or what a character uses now. Player settings are never touched. `/wbr profile <name>` or `auto` picks a mage's profile in chat.
*   **Save**, **Save as…** and **Cancel:** changes on every tab apply as you make them. **Cancel** puts back what the profile at the top left had when you picked it (or last saved), and **Save** keeps it as it is now. **Save as…** asks for a name and makes a new profile of it: a mage then uses the new profile, and a profile goes back to how it was when last saved. Closing the window keeps your changes.
*   **Delete**, for profiles you made: it asks first, and mages that used it go back to Automatic.

## Coming soon

Planned, in no particular order:

*   **Blocklist:** players who never get an automatic trade, whatever their class or setting. Not only for people you'd rather not serve: handy for levelling buddies who don't need your water.
*   **Auto-fill by situation:** turn automatic trades on or off depending on where you are, e.g. on in cities and off in dungeons and raids.
*   **Block levels:** choose how far a block goes: no automatic trade, no trade panel either, or decline their trades altogether.
*   **WoW Classic support:** the same addon on the Classic clients.
*   **Vending machine:** a Vend mode with a minimum tip per stack. While the tip is too low, a stack comes back out of the trade every 3 seconds.
*   **Water expiration timer (hopefully):** how long your conjured water has left.
*   **Your requests (maybe):** ideas are welcome as [GitHub issues](https://github.com/MatthewSokol/WaterboyReimagined/issues). No promises.

## Feature status

### Released

*   **Ledger:** a new tab (and `/wbr ledger`) with who you handed water and food, their tip, and where they stood (your group, raid, Real ID friend, friend, guild or others), filtered by that; a **By person** view with the best tippers on top and those who never tipped at the bottom; tips for water and for ports; and totals for this session, today and the last 7 days. Chat says when the group goal moves (Basic).
*   **Trim extras:** delete one stack of conjured water or food beyond your loadout per press: the **Trim** button (Loadouts tab), `/wbr trim`, a **Waterboy Trim** macro (the **Trim macro** button) and its keybinding, or the Waterboy macro itself with **Trim extras on macro press** on (General tab). Never below the loadout, never a mana gem.
*   **Served players:** once a trade gave someone your water or food, the party and raid loadouts' + group's trades leave their share out for 90 minutes, so the macro doesn't conjure it again. `/wbr served` lists them, `/wbr served clear` forgets them.
*   **Profiles:** named profiles like Bartender's. **Max level** is your Default profile, **Levelling** gives one stack per class and keeps 2 water, 1 food and your top gem for yourself, and you can make your own. Each mage uses one (Automatic: Levelling below 60), with its own changes on top. A new **Profiles** tab has **Reset to** (a profile, or the same setup as another character) and **Save**, **Save as…** and **Cancel**. Upgrading from 1.0.0, Levelling starts as a copy of your Default, so no mage's trades change until you reset it.
*   **Test a trade:** a **Test** button on the Trades tab says what a trade with the selected class or player gets, and whether your bags have it right now; `/wbr test` says the same.
*   **Leave a slot out:** Shift-click a slot or click its **x** to leave it out of the trade (right-click still works).
*   **Make extra, two more ways:** a **Make extra** button on the Loadouts tab and `/wbr extra` switch on making extra rounds right away, without the three extra presses.
*   **Conjure now without the panel:** keybindings for each Conjure now button, and `/click WaterboyReimaginedManual1` to `8` in your own macros.
*   **Conjure next keybinding:** Key Bindings > AddOns > Waterboy Reimagined > Conjure next does what a macro press does, so you can conjure without the macro.
*   **Conjure order:** each loadout row's Order dropdown picks what the macro conjures next. **By ratio** (the new default) keeps your bags at the loadout's mix, counting what's in them, so 2 water to 1 food stays 2:1 at any level. **By category** is the old order: all the water, then the food. **By character** (party and raid, with + group's trades) makes your own stacks first, then the healers', then the tanks', then everyone else's.
*   **Mana gems:** loadouts keep your top two mana gems (Gem and Gem -1 columns, 0 or 1 each), conjured before the water and food by default or after them (the Mana gems dropdown). Conjure now has a button for every gem rank.
*   **Trades:** when someone opens a trade with your mage, it puts in the stacks of water and food their class wants, or their own player setting (e.g. a friend who only wants 1 water and 1 food).
*   **Per-mage settings:** a Default profile, plus one per mage on the account that overrides it setting by setting.
*   **Relative ranks:** settings can say "highest water" or "2nd highest", so one default works for mages of any level.
*   **Config window (`/wbr`, `/wb`):** General, Trades and Loadouts tabs. Trades are set up by dragging water and food onto a fake trade window.
*   **Trade panel:** with auto-fill off, a panel next to the trade window shows what the player would get, with Add to trade.
*   **Loadouts and macro:** how many stacks to keep for solo, party and raid (optionally plus the group's trades). The Waterboy macro restacks, then conjures one missing item per press. It says what it's casting, then reports your stacks once the cast finishes. Three presses after the loadout is complete ask whether to keep going: temporarily (until a minute without conjuring, with a countdown bar on screen), or by opening the Loadouts tab to change the loadout for good.
*   **The macro on your bar:** your pick of icon (Loadouts tab: the glowing drop, an arcane water cooler, water buckets, or the next conjure's own spell icon), faded like the next conjure's spell when you can't cast it (out of mana, say); its tooltip shows the next press and your stacks. In combat it says each press repeats the last cast until combat ends, and with no bag space it says so instead of casting.
*   **Conjure now:** buttons beside the config window for your highest and 2nd highest water and food, one cast per click. Ranks you haven't learned yet are greyed out.
*   **Minimap button:** left-click opens the window, right-click the Loadouts tab, hover for your loadout; drag it around the minimap, or hide it (General tab, `/wbr minimap`).
*   **WoW Forever names:** mages and players go by their full name (first name and surname), and mages show their ruleset and faction instead of the realm's long name.

## Support

Bugs and ideas: [GitHub issues](https://github.com/MatthewSokol/WaterboyReimagined/issues) or the comments on [CurseForge](https://www.curseforge.com/wow/addons/waterboy-reimagined).

## Credits

### Why this addon

Back in vanilla, in 2005 and 2006, I played a mage and was my guild's waterboy, and I really liked the original Waterboy addon. It fell out of support, and the addons that copied it later were missing features. Waterboy Reimagined is strongly inspired by that first version and by my time handing out water to the guild, rebuilt for WoW Forever.

### Thank you, Gello

The original Waterboy was written by **Gello** and came out on WoWInterface in August 2005, after a [beta on the WoWInterface forums](https://www.wowinterface.com/forums/showthread.php?t=1400). The download is long gone, but its page survives in the Internet Archive: [Waterboy 1.1, as archived in 2007](https://web.archive.org/web/20070423035115/http://www.wowinterface.com:80/downloads/info4118-Waterboy.html). You set up your usual handout once and every trade handed it over; a Make button conjured whatever the handout was short of; it merged part stacks as you went; and it lived in a bucket on the minimap, with `/wb` to open it. Those ideas are the heart of Waterboy Reimagined. Thank you, Gello, for Waterboy, and for the many addons since ([Gello on WoWInterface](https://www.wowinterface.com/downloads/author-2953.html)).

Waterboy Reimagined is written from scratch and isn't affiliated with Gello or the original Waterboy.

## License

MIT (see `LICENSE`).
