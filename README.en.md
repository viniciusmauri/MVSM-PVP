<p align="center"><img src="MVSM-UI/Logo.png" width="256" alt="MVSM UI"></p>

# MVSM UI

All-in-one interface and PvP addon for World of Warcraft Retail (12.1.7, Interface 120107): arena (voice alerts, frames, DR, healer out of range and rating), a flat interface look, bags, friends, messages and the auction house.

[Português](README.md) | **English**

Author: Vimanael. Version: 1.9.1.

## Screenshots

![Interface with the Comic book theme](media/01-interface.jpg)

| | |
|---|---|
| ![Arena frames, in test mode](media/02-frames-de-arena.jpg)<br>Arena frames, in test mode | ![Window and portrait borders](media/03-molduras.jpg)<br>Window and portrait borders |
| ![Theme, font and textures](media/04-visual.jpg)<br>Theme, font and textures | ![Character and stat panel](media/05-personagem.jpg)<br>Character and stat panel |
| ![Transmog sets](media/06-conjuntos.jpg)<br>Transmog sets | ![Bags](media/07-bolsas.jpg)<br>Bags |
| ![Group Finder](media/08-group-finder.jpg)<br>Group Finder |   |

## New in 1.9.1

- The addon author is now shown as Vimanael.

## New in 1.9.0

- Low mana alert: blinking text when your team's healer is low on mana, in arena. It starts at 30% and you choose the limit in the Healer tab.
- Borders in more places: chat, action bars, micro menu and bags. The Borders page is now in the Interface tab, and each place can be left without one.
- New border, Horde: iron, a red band and spikes. The counterpart of Alliance; Spikes stays.
- Reload now works again: the game was blocking the reload asked by the addon.
- The on-screen critical hit callout and its shout were removed. The kill streak stays.

## New in 1.8.0

- Leveling guide rebuilt: a numbered route from where you are, by distance, XP, turn-ins and campaign, with the next quests of the same storyline right below.
- The guide starts when you accept a quest, and the arrow moves to the next step by itself when you complete or turn one in. If you track another quest, it waits.
- Zones tab in the guide: the continent's zones with level, story and quests to pick up. When a zone runs out, the guide points to the next one.

## New in 1.7.1

- The MVSM UI borders (Ink, Comic panel, Metal, Gold, Stone, Neon, Corners, Spikes and Alliance) now on the bars too: Frames tab, Border option, for my frame, target, focus, arena, party and raid. The portrait one is chosen in the same tab.
- New border, Alliance: blue with gold trim. For bars, windows, portraits and the minimap.
- Easier to read text on the frames, with outline, shadow and a larger size. The Frames > Text tab changes font, outline, size and how much the bar darkens behind it.
- Resource bar: health uses your class color, and a button puts the bar in the center, below your character. If you never moved it, you are asked on login.
- Critical hit animation: the switch that turns it all off and the one that removes only the animation now have clear names, in PvP > Kills and crits.

## New in 1.7.0

- Frames tab under Interface: size and style of your own frame, target, focus, arena, party and raid, all in one place.
- Target and focus have their own bars like yours, with a button to match your frame. If you already used My frame, both start that way. The Big health on target and focus option became this.
- The game's party and raid frames accept 72 × 36 to 144 × 72, the game's own limit. For the party, the MVSM UI frames go from 80 × 28 to 300 × 120.

## New in 1.6.0

- Kill streak: Double Kill, Triple Kill, Multi Kill and Monster Kill when you land the killing blow on a player, with a burst on screen and an announcer. Under PvP, Kills tab.

## New in 1.5.2

- Cooldown seconds on the bar buttons: the game's own option now comes turned on. To turn it off: Options > Action Bars > Show Numbers for Cooldowns.
- Game options: the raid frame preview has its own space, with no lines running behind it.

## New in 1.5.1

- My frame, under Interface: health and resource bars on your unit frame in any size, pulling the corner on screen, with a choice of border, color, text and portrait.
- The guide opens by itself when you accept a quest. In combat it waits for the fight to end; you can turn it off in the Guide tab.
- Borders on the minimap too: the eight designs, under Interface > Borders.
- Fixed the blocked action and unit frame health errors in combat: the addon code no longer touches the game menu, tooltips and character screen.
- Clicking honor or currencies on the info bar opens the character screen, no longer the currency tab directly.

## New in 1.5.0

- Copy profile: each character has a profile that saves itself, and one click copies the whole interface, with bars, keys and macros, to another. Changes apply to that character only or to the account.
- Match analysis (`/mvsm matches`): Solo Shuffle, 2v2 and 3v3 by enemy spec, comp, ally and map, plus the rating of all your characters.
- Class resource bar: the game's own, with the addon's look.
- Bar buttons change color when out of range or out of resource.
- Game patches (`/mvsm patch`): what changed in each Midnight patch, PvP first.
- Info bar: WoW Token price in gold, with the latest change, and a new whisper notice.
- Cursor ring with the global cooldown and your cast.
- Talent examples: save the build of a player you inspect.
- New menu: Action Bars, with everything about the bars.

## New in 1.4.1

- About button at the top of the window, also `/mvsm about`: the idea behind the project, who made it, what's in the version and the credits.

## New in 1.4.0

- Full auction house tools: history, batch selling and buying, categories and crafting orders.
- Leveling, profession and farming guides (`/mvsm guide`), weekly panel, graphics profiles by location and a gold goal.
- Burst alert with your ready defensives, kicks and trinkets, party and pet cast bars.
- Visuals: Comic and Pixel themes, window background texture, outlined rows and 8 frames for windows and portraits.
- Quick travel, reputation and dailies, world quest route and short channel names in chat.
- Draggable addon windows, with a lock.

## Companion folders

- `MVSM-UI_Waypoint`: copy of WaypointUI 1.7.7 (AdaptiveX, GPLv3). Options button on the Waypoints tab.
- `MVSM-UI_BGE`: copy of BattleGroundEnemiesFixed 12.1.7.3 (RBGDEV, GPL v2/v3). Button on the Frames tab, or /bge. The Brazilian Portuguese texts were completed.
- Do not enable them with the originals. CurseForge will not update them.
- The game's addon list is shown sorted.
- Installer: the first `/mvsm` asks which modules you want; later, the "Choose modules" button or `/mvsm install`.
- Collections: cleaner mounts and toys, a list of the PvP mounts you own (Vicious, Gladiator, honor and others) and favorite toys first.
- Transmog sets: "MVSM sets" button in Collections and at the transmogrifier, or Open sets on the Sets tab. Filters (PvP, PvE, collected, favorites), search, sorting, collection list with alert (Shift-click), favorite (right-click) and a 3D preview with the pieces and where each one comes from (boss, instance and difficulty, vendor, quest...). In Collections it opens in place of the Appearances tab, with a button back to the game's. Game sets only.

## What the addon does

- Voice alerts: when an arena enemy gains an important buff (offensive or defensive), it plays the corresponding sound, spoken in Portuguese or English (pick it in the Voice tab). It only announces applied auras; it does not announce casts, kicks or trinkets. The audio files are not included: generate them as shown in How to install. Without them, the alerts stay silent.
- Burst alert: when an arena enemy has a big offensive buff up, shows the buff icon with its time, the enemy's number and your defensives that are ready, in the order you choose per spec (Burst tab). Defensives cast on an ally are marked. Information only: it never casts anything.
- Kicks used and ally trinkets: in arena, shows the cooldown of kicks that interrupted a cast (enemy and team) and of your two allies' PvP trinket. Your own kick shows whenever you use it. When the game hides who interrupted and more than one spell is possible, the icon becomes "?" and counts the longest cooldown; a kick that interrupts nothing is not seen. Only tested in simulation.
- Portrait and nameplate extras (new options): no-portrait layout, healer mark on target, focus and enemy nameplates, racial icon on target and focus, an icon on your cast bar and nameplate names without the realm. The racial is an icon only, with no cooldown. Only tested in simulation; with BetterBlizzFrames and BetterBlizzPlates enabled, these modules stay off.
- Party (party1 and party2) and pet cast bars: off by default, under Portraits > Extras. They are moved in the addon's edit mode. Only tested in simulation.
- Item upgrades: compares each piece with the one you wear, for your current spec, in PvP or PvE. Alerts you when you loot a better one (outside combat), with an equip button, and marks bags, bank, tooltips and quest rewards. Shows the stat order on the character screen and the suggested gem. The initial PvP order comes from guides, dated on screen; you can change the weights or paste your own.
- Healer out of range: writes HEALER OUT OF RANGE (HEALER FORA DE ALCANCE when the addon is set to Portuguese) in the center of the screen when the arena group healer is out of range. It also warns, blinking, when their mana is low (below 30%, or the limit you choose in the Healer tab). It only works in the arena and only if you are not the healer. It stays off automatically if another addon with the same job is active.
- Healing frames: for groups of up to 5, only on a healer spec unless you choose otherwise. Health, incoming heals, shields, your HoTs, what you can dispel and range. To heal by clicking, use the game's own Click Casting. Off while another addon with the same job is enabled.
- Action bars: when each bar shows, texts, and keybinds set by hovering a button. Position, size and rows stay in the game's Edit Mode.
- Copy profile: each character and spec has a profile that saves itself a few seconds after each change (there is also a Save profile now button). One click copies to another character the whole addon configuration, the Edit Mode layout, the enabled bars, the game settings the addon changed, the bars, the keys and the macros used on them, and you choose what goes. At first the whole account shares one interface; a character that is separated, or receives a separated one's, gets its own, and its changes stay with it until you choose The whole account. Bars within the same class are an exact copy; on another class, kick, defensives, stun, CC, mobility, dispel, purge and burst go to the same buttons. Gold, history and prices are not copied. Undo restores what was there before. Tested only in simulation.
- Kills: counts your killing blows on players until you die (or only quick ones, up to 15 seconds apart). Only tested in simulation.
- Button colors: the icon turns red when out of range and blue when out of resource, on bars 1 to 8, with colors of your choice. Tested only in simulation. Turns itself off when another addon with the same function is active.
- Resource bar: the game's own personal bar (health, resource and combo points, runes, Holy Power, Chi, essence or soul shards), with the addon's texture and font. It is switched on once; after that your choice stands. Size and when it shows live in the MVSM UI layout in Edit Mode. Tested only in simulation. Turns itself off when another addon with the same function is active.
- Cursor ring: a circle to find the mouse in a fight, with the global cooldown and your cast around it. In combat, also in arena and BG, or always. Tested only in simulation. Turns itself off when another addon with the same function is active.
- Rating and MMR panel: rating, MMR and match history (2v2, 3v3, Solo Shuffle, Blitz, RBG) per character, plus the last rating seen for players on your match scoreboards (allies and enemies) or players you inspected. Opens with /mvsm with no arguments.
- Match analysis (/mvsm matches): keeps your rated Solo Shuffle, 2v2 and 3v3 matches (up to 500) and shows how often you win against each spec and comp, with each ally and on each map, plus the rating, MMR and streak of all your characters. The scoreboard is read only at the end, when the game allows it; each Shuffle round's result is deduced from every player's total, and doubtful ones are left out. Counting starts when you install it. Tested only in simulation. Turns itself off when another addon with the same function is active.
- Arena frames: health, spec, cast and trinket of the three enemies. Left click targets, right click sets focus. Test with /mvsm test and lock with /mvsm lock. It stays off automatically if another addon with the same job is active.
- Restricted Tab: in the arena, battlegrounds and open-world PvP combat, Tab and Shift-Tab target only players; otherwise they target any enemy. It does not save anything to your keybinds. It stays off automatically if another addon with the same job is active.
- Arena combat log: if the log option is on, turns the combat log on when you enter the arena and, when you leave, turns off what the addon itself turned on. The game's advancedCombatLogging setting stays enabled afterwards.
- Minimap icon: click opens the window, right click opens a bag that collects other addons' minimap buttons (off automatically when another addon does the same). The icon can be dragged.
- Nameplates: game settings (plates, class color, pets, totems, scales) plus, on top of the plates, texture, color, health text, arena number and target/focus marks. Enemy debuffs can be highlighted or hidden by spell ID; the game does not allow that for enemy buffs. Off while another known nameplate addon is enabled.
- Waypoints: /way x y name, /way clear, up to 8 saved spots, an arrow with distance and coordinates. The arrow also follows the tracked quest, such as the one from the Guide; with the Waypoint pack enabled, its arrow is the one used. Off while another addon with the same job is enabled.
- Cooldown ready pulse: the ability icon flashes mid screen when it comes off cooldown, pet abilities included. Size, duration, opacity, position, name and ignore list. Trinkets and items are not tracked.
- Conveniences: sells junk and repairs at the vendor, fast loot and, if you turn them on, guild repair, quests, declining duels and releasing in BGs. Shift skips the automation once.
- PvP queue: wait time on screen, accept countdown and a sound on pop and near the end.
- Arena time: how long until the match ends and when Shadow Sight appears (about 90 seconds).
- Talents: applies the game's saved loadouts together with the PvP talents saved with them, and reminds you of the build chosen for arena, BG, dungeon or world. Under Examples, by spec and content (Solo Shuffle, 2v2, 3v3, Rated Battleground and PvE): a link to look up, and codes you paste, with date and patch, become new loadouts in the game with one click. You can also copy the build of a player near you, with their PvP talents noted. No ready-made builds are included: the sources checked do not allow distributing them in an addon.
- Party order: you on top, in the middle or at the bottom of the game's raid-style party frames, with keybinds to target each position. The order changes out of combat only.
- Group filter: panel next to the group search, by leader rating, M+ score, age, spot for your role, healer, tank and class.
- Group region: Brazil, Latin America, US Central, US West or Oceania in the group search and on applicants to yours, with a region filter (Americas realms).
- Damage meter: the game's own, with flat bars, a clean header and the addon's texture, font and colour.
- Chat window: clickable links, copy chat, hide buttons, 1000 lines of history, short channel names ([2] instead of [2. Trade]; off by default), timestamps and font size.
- Nameplates, extras: icon on important totems, class icon, arrow on party members, colored casts, focus color, dimmed minions and the game's aura, cast, style and size settings. Totems and minions depend on what the game reveals in each place.
- Gold farming: session with gold, loot, repair and value per hour (/mvsm farm), a list of looted items with amount and value, herb and ore spots on the map and minimap, and a zone route. Prices from an auction addon if one is enabled; otherwise the last price saved by the auction module, or the vendor price.
- Guide (/mvsm guide), in four tabs. Leveling: a numbered route of the quests you have and the ones the zone offers, in path order (distance between stops, XP, turn-ins and campaign), with the next ones of the same storyline; the arrow moves to the next step by itself, and when the zone runs out it points to another at your level. Shows the zone story and the time to the next level. Zones: level, story and quests to pick up in each zone of the continent. It opens by itself when you accept a quest, outside combat and instances (you can turn it off). Profession: recipes that still skill up, cheapest first (prices from the auction module; the chance on yellow and green ones is an estimate), first crafts, and where to learn the missing ones. Farm: materials the marked recipes still need and the zone where you have already gathered each one. Everything comes from the game's data, with no written route or drop list. Only tested in simulation. Off while Zygor is enabled.
- Quick travel (/mvsm viagem): hearthstone, house, toys, class and racial spells, mage teleports and portals and dungeon teleports in one window, with cooldowns. Shows only what the character already has, with this season's dungeons on top. Works out of combat. Only tested in simulation. Off while TeleportMenu is enabled.
- Reputation and dailies (/mvsm rep): what each faction of the current expansion (or all of them) still needs, with ready rewards first, and the open daily and weekly quests with the reputation they give. Only tested in simulation.
- World quests: list next to the windowed map (/mvsm wq) with reward, zone and time left, for the open continent or zone, with a reward filter and sorting. A click follows it in the game's tracker. Route: Ctrl + click picks the quests (or use the whole list), the order follows the shortest straight-line path and the marker moves to the next one when you finish one. Only tested in simulation.
- Dialogue and quests: in the game's NPC windows, numbered answers (1 to 9, 0), one key to accept and turn in (Space, Enter or interact), larger text, a flat background and rewards showing the best sale and the item levels gained. Ctrl + C copies the text.
- Delves: panel (/mvsm delves) with keys and shards, the Great Vault row and today's remaining Bountiful Delves, with a click to mark the entrance; key reminder on the difficulty window. Off while another addon with the same job is enabled.
- Mythic+: timer with +2 and +3 cutoffs, each boss time compared to your best run, deaths and enemy forces, in place of the game's block; slots the keystone. Off while another addon with the same job is enabled.
- Move windows: drag the game windows, resize with Ctrl + wheel and go back with Ctrl + right-click. The place is remembered. Leaves alone what Edit Mode already controls.
- The addon's own windows: all of them can be dragged anywhere, and the place is remembered. The padlock at the top locks and unlocks each one; Ctrl + right-click on it returns the window to its starting place. Works even with Move windows off. Only tested in simulation.
- Game patches (button in the side menu, under General): our own summary of the official notes for each Midnight patch, PvP and classes first, then content and interface, with the link to copy. It ships with the addon and is updated with each version; if the game is on a newer patch, the page says so. Hotfixes are not included.
- One-click profiles for DPS, healer (PvP) and tank (PvE): set up the game and the addon and keep what you had so you can go back.
- Graphics by place: Light, Balanced and Pretty profiles in one click, or an automatic switch on entering an arena, BG, dungeon, raid, Delve or the world, and back to your own settings. Changes shadows, water, SSAO, depth, effects, distance and ground clutter, in both the normal and the raid and BG options of the game. Leaves ground effects, spells, particles, outline, textures and resolution alone. No place is set by default: the suggestion button uses Light in arenas, BGs and dungeons and your own settings elsewhere. Only tested in simulation. Off while another addon with the same job is enabled.
- Characters' week: panel (/mvsm week) with one row per character: item level, Solo Shuffle rating and rounds this week, Honor, Conquest, Great Vault and Mythic+ key; other brackets show on hover. Each character has to log in once. Only tested in simulation. Off while another addon with the same job is enabled.
- Gold target: when you open the bank, deposits what exceeds the chosen amount to the Warband Bank and withdraws what is missing, per character or for all. Acts once per opening; Shift skips; with no amount set it does nothing. Only tested in simulation. Off while another addon with the same job is enabled.
- Messages: keeps up to 30 whisper conversations (character and Battle.net) and replies from the window. Text the game hides inside instances is not stored. Off while another addon with the same job is enabled.
- Friends: list by groups using the "text#Group" friend note, with whisper, invite and group editing. Off while another addon with the same job is enabled.
- Big debuffs: crowd control as a large icon on you, your party and the arena frames, plus the enemy's big defensive. Off while another addon with the same job is enabled.
- Bags: search items and gold across characters, tooltip counts and a switch for the game's combined bags. It has a single bag window (opens whenever the bags would, or with /mvsm bags) with search, sort, gold, free slots, and offline views of the bank, Warband bank and other characters. No guild bank. Off while another addon with the same job is enabled.
- Item expansion: a tooltip line, an optional tag on the icon and a filter in the bags and banks.
- Auction house: panel next to the auction house. Full scan in pages, with the lowest price of each item saved and shown on the tooltip; history with the lowest price of up to 14 days per item and what you posted; several shopping lists with maximum price, level, quality and category, and a whole-list search; selling with a suggested price 1 silver below the lowest, deposit and a warning on prices that are too low; batch selling, with all prices checked at once and one click per auction, as the game requires; a check of your auctions and cancelling of undercut ones, one per click; cost and profit on recipes and on crafting orders, both the ones you fill and the ones you place. Buying uses the game's own screen. Turn on and off with /mvsm auction.
- Arena DR: shows enemy diminishing returns on their nameplates and, if you turn them on, in target and focus bars, with ½ or immune, countdown and the trinket on the plate. My DRs shows the crowd control applied to you. Arena DR tab, with a test button. Enemy data comes from the game's own arena frames, which must stay on.
- Edit mode (/mvsm unlock): drag the addon elements on a grid. Unit frames, action bars, party, minimap and other game elements move too: positions are saved into an MVSM UI Edit Mode layout copied from your current one (the original layout button switches back). Resize them in Esc > Edit Mode.
- The game's friends list is split into your groups (collapsible), showing each friend's current character in class colour, level, class and faction icons, realm, status, zone, race and note. Click a friend to whisper, invite or edit groups. The Filter button shows only online friends and sorts by name, status or game.
- Character stats: a side panel, pick which stats show, decimals, ratings, and item level, durability, bar and repair cost on each slot. Off while another addon with the same job is enabled. The C key opens the game's own screen, without the ornaments and with titles in the accent color; the » button in the title bar opens the side panel. Uncommon or better items get a glow in the rarity color, also in the bag window (option on the Modern interface screen).
- Frames, under Interface > Frames: own health and resource bars on your unit frame, the target and the focus, with the width and height you choose (with buttons or by pulling the corner on screen), border, color, texts and an optional portrait. The arena frames, the party and raid frames also change size and border there; the game's own party and raid frames accept 72 × 36 to 144 × 72 and are saved to Edit Mode. The game's bars stay underneath, transparent, and take the click. The click area only changes out of combat. Only tested in simulation.
- Game unit frames: class-coloured health, texture, dark borders, class portraits, scale, hiding decorations and cast bar timers. Optional extras: absorb amount, combat icon on target and focus, no objectives in the arena and no world tooltip in combat. Off while another addon with the same job is enabled.
- Info bar at the top or bottom: gold, WoW Token price (asked from the game itself every 5 minutes, with the latest change and how much the character is missing), new whisper notice (pink bubble with the count; click to open the conversation), Honor, Conquest, backpack-tracked currencies, bags, durability, location, FPS and latency, experience and clock. Off while another addon with the same job is enabled.
- Addon errors: stores errors with stack, chat and sound alerts, minimap icon and a searchable window per session (/mvsm bugs). Off while another addon with the same job is enabled. No sending to other players.
- Themes, under Interface > Look: the MVSM one; Comic book (ink outlines, halftone dots, comic lettering, four comic bar textures and an optional POW! on every honorable kill); and Pixel, in the style of ElvUI (1 pixel black outline, neutral gray and narrow type). Own code and textures. Switching takes effect after Apply (reload), and going back to MVSM restores your font and texture. Only tested in simulation.
- Window background texture, under the Modern interface button: pick one of 20 original textures from thumbnails, tinted with the accent color, in three strengths. It applies right away to every window MVSM UI styles, both the game's (including the character window, C key) and the addon's, with any theme. By default it follows the bar texture when that is one of ours; you can pick another one or none. Only tested in simulation.
- Separate rows and columns in the game's and the addon's windows: each list row becomes an outlined block, the left menu gets its own color and margin, and the selected item takes the accent color (your class color by default). On the character screen each stat has its own block. Part of the Modern interface. Icon grids, large cards, the talent tree, the map and long text stay as they are. Only tested in simulation.
- Borders, under Interface > Borders: ten original designs (Ink, Comic panel, Metal, Gold, Stone, Neon, Corners, Spikes, Alliance and Horde) around the windows, the player, target and focus portraits, the minimap, and the chat, action bars, micro menu and bags, each place on its own. In their own color or the accent color. Takes effect right away and is off by default. Only tested in simulation.
- Visual identity: presets, font, bar texture, dark borders and accent color. Off while another addon with the same job is enabled.
- Own bar textures plus the ones shared by libraries, on unit frames, power, party and raid, pet, target of target, cast bars, nameplates and arena frames.
- Combat text: number font, size and motion, and what shows. Your own fonts as Fonts\custom1.ttf to custom3.ttf.
- Clicking the Friends, Bags or Character tab also opens the game window.
- Bundles third-party libraries (licenses in Libs\LICENCAS.txt).

Bar texture, health color and dark borders are set once, in the Visual identity tab, for arena frames, unit frames and nameplates.

## Modern interface

The Modern interface button at the top of the addon window gives the game interface a dark flat look: windows, buttons, tabs, lists, text boxes, tooltips, menus and popups, plus the micro menu. You can pick the accent color and the opacity. General > Windows turns off everything or a single group of windows. Windows are styled when they open, out of combat, and nothing runs while they are closed. The MVSM BGE menu uses the same look, with its options and other addons' menus untouched. Off while another full interface skin is enabled.

## Requirements

- World of Warcraft Retail, version 12.1.7 (Interface 120107).
- The client must expose C_UnitAuras.AddAuraSound for voice alerts; if it does not, voice stays off with a chat message.
- For voice alerts, a Sounds\ folder with the .mp3 files, which you generate.

## How to install

1. Copy the MVSM-UI, MVSM-UI_Waypoint and MVSM-UI_BGE folders to `_retail_\Interface\AddOns` in World of Warcraft.
2. Optional, for voice alerts, inside the MVSM-UI folder: for English, create a Sounds\ folder and run powershell -File gerar-sons.ps1 (Windows default voice); for Portuguese, run pip install edge-tts and then python gerar-sons-pt.py.
3. Close and reopen the game (a /reload is not enough for new files).

## How to use

The main command is /mvsm.

| Command | What it does |
|---|---|
| /mvsm | Opens or closes the window, with a background in your class color. The side menu groups the modules in General, PvP, PvE, On screen, and Social and items. Each one has on/off and settings, and some have a test. The language is under General. In the Frames tab you pick size, font, cast color and the text on enemy bars; texture and health color are in Visual identity. For the healer warning you choose message, size, height and color. Bar position, size and rows stay in the game's Edit Mode. |
| /mvsm test | Turns arena frame test mode on or off. |
| /mvsm lock | Locks frame position and exits test mode. |
| /mvsm inspect | Asks the server for the PvP rating of the selected target (must be from your faction, nearby and out of combat). |
| /mvsm som | Plays a voice sample (Ice Block) to check the volume. |
| /mvsm voice | Turns voice alerts on or off. |
| /mvsm healer | Turns the out-of-range healer alert on or off. |
| /mvsm frames | Turns arena frames on or off. |
| /mvsm tab | Turns restricted Tab targeting on or off. |
| /mvsm log | Turns automatic arena combat log on or off. |
| /mvsm install | Opens the install menu to choose modules. |
| /mvsm unlock | Opens edit mode to move screen elements. |
| /mvsm way x y name | Adds a waypoint (ex.: /mvsm way 45.2 60.1 Name). |
| /mvsm bars | Turns action bar adjustments on or off. |
| /mvsm plates | Turns nameplates on or off. |
| /mvsm pulse | Turns cooldown ready pulse on or off. |
| /mvsm chat | Turns message storage on or off. |
| /mvsm friends | Turns friend groups on or off. |
| /mvsm debuffs | Turns big debuffs on or off. |
| /mvsm burst | Turns the burst alert on or off. |
| /mvsm kicks | Turns the kicks-used display on or off. |
| /mvsm allytrinket | Turns ally trinkets on or off. |
| /mvsm upgrade | Turns item upgrades on or off. |
| /mvsm bags | Opens the single bag window. |
| /mvsm character | Turns the character stats and slot info on or off. |
| /mvsm gameframes | Turns game unit frames on or off. |
| /mvsm infobar | Turns the info bar on or off. |
| /mvsm bugs | Opens the addon errors window. |
| /mvsm patch | Opens the game patch summary. |
| /mvsm about | Opens the About page: idea behind the project, version, news and credits. |
| /mvsm auction | Turns the auction house module on or off. |
| /mvsm healframes | Turns healing frames on or off. |
| /mvsm conv | Turns conveniences on or off. |
| /mvsm queue | Turns the PvP queue timer on or off. |
| /mvsm arenatime | Turns the arena timer on or off. |
| /mvsm talents | Turns the talents module on or off. |
| /mvsm meter | Turns the damage meter look on or off. |
| /mvsm chatbox | Turns the chat window improvements on or off. |
| /mvsm lfg | Turns the group filter on or off. |
| /mvsm party | Turns the party order on or off. |
| /mvsm gold | Turns the gold farming module on or off. |
| /mvsm move | Turns moving windows on or off. |
| /mvsm collections | Turns the collections module on or off. |
| /mvsm era | Turns the item expansion module on or off. |
| /mvsm delves | Opens the Delves panel. |
| /mvsm guide | Opens the leveling, profession and farming guide. |
| /mvsm viagem | Opens quick travel. |
| /mvsm rep | Opens reputation and dailies. |
| /mvsm matches | Opens the match analysis. |
| /mvsm wq | Opens the world quest list. |
| /mvsm week | Opens the characters' week. |
| /mvsm graphics | Turns graphics by place on or off. |
| /mvsm goldbank | Turns the gold target on or off. |
| /mvsm farm | Opens the gold farming session. |
| /bge | Opens the MVSM BGE options. |
| /gg | Surrenders the arena, when the game allows it. |

After turning a module on or off with `/mvsm module`, type /reload to apply.

The panel shows, per character: current rating, best rating, wins and matches, win percentage and the last matches with rating, delta, MMR and wins over matches (over rounds in Solo Shuffle). A player tooltip shows the last PvP rating seen for that player.

## Limitations (checked against the code)

- Barely tested in-game: most of it only in simulation, and Arena DR has not been seen in a real arena yet. The auction house module has never been opened in-game.
- Modules stay off while a known addon with the same job is active. An addon we do not know about is not detected.
- Voice (Portuguese or English) only announces buffs (applied auras); it does not announce casts, kicks or trinkets.
- Item upgrades add up stats with estimated weights; this is not a simulation, and trinket effects and set bonuses are left out. In PvP, stats are estimated at the PvP item level. Specs without a verified guide start neutral.
- The spells for each role in Copy profile were written by hand and not yet checked in the game: a wrong one is simply not moved.
- The burst alert shows the buffs the game classifies as important, minus the defensives: the addon cannot read which buff it is, so one that is not a burst may appear. Not seen in a real arena yet.
- In Midnight the game hides part of the combat data from addons. Some information depends on what the game reveals.
- No data on players you never met: it only records ratings of players who appeared on the scoreboard of matches you played or whom you inspected with /mvsm inspect, and ratings/MMR only of your own characters.
- Voice sounds are not included: they must be generated on your computer.

## Troubleshooting

- Nothing shows or the panel does not open: check that the addon is enabled on the character addons screen and type /reload.
- Voice does not play: confirm that Sounds\ contains the generated .mp3 files and that the client has C_UnitAuras.AddAuraSound (otherwise the addon prints a chat message). Use /mvsm som to test the volume.
- Arena frames do not appear: with another arena frames addon active, these stay off. Disable the other one and type /reload.
- Healer does not warn: with another addon doing the same, the module stays off. Also, the warning only appears in the arena and only if you are not the healer.
- Tab does not restrict targets: with another Tab targeting addon active, the module stays off.
- Module change had no effect: type /reload after `/mvsm module`.

## Credits

The companion folders are copies of GPL addons, with notices in CREDITS-MVSM.txt: WaypointUI (AdaptiveX, GPLv3) and BattleGroundEnemiesFixed (RBGDEV, GPL v2/v3), based on BattleGroundEnemies.

MVSM UI is by Vimanael, under the GPLv3. Licenses for the bundled libraries and fonts are in Libs\LICENCAS.txt and Fonts\LICENCAS.txt.
