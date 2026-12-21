# Changelog

What changed in each version of Master Options, as you notice it in game. Newest first.
Each version's section is also its release notes on GitHub.

Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Versions: [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [2.38.0] - 2026-12-21

### Added

- **Minimap look: WoW Forever** (with OpenMap MiniMap 2). The game's own round minimap: its bronze ring, and the zone bar
  above with the tracking button, clock and calendar. Style > Minimap look; WoW classic stays the default. Picking
  Blizzard bronze under UI style now switches the minimap to it too (only when you pick it, never at a login).

### Fixed

- **Automatic Greed asked nobody about your alts.** GearMatic 7.1.0 only looks at characters you set as alts (its Settings >
  Ignore Characters > Set as alt), and none is until you do. Greed on gear none of your characters wants now leaves the
  roll to you while you have other characters and none is set. (Off by default, as before.)
- **OpenMap MiniMap's named profiles.** Its version 2 keeps the profile you pick by name: Master Options' minimap settings
  now read and change the one in use, not always the Default one.

## [2.37.0] - 2026-12-12

### Added

- **Macros that always use your best.** This character's macros MO Potion, MO Mana, MO Food, MO Drink, MO Bandage
  (on yourself) and, for a rogue, MO Lockbox (Pick Lock on a locked box in your bags) are written again after every bag
  change with the best you have, as the KeepFood module ranks it. Drag them onto your bars from /macro. With none left
  a macro keeps the last one, so its count shows 0. A macro you delete isn't made again until `/mo macros`. In a fight
  the change waits till it's over.
- **The shortest way through a zone's Legacy objectives** (with Legacy Forever and Shortest Path). `/mo legacy`, or Legacy
  route through this zone in OpenMap's menu: the unfinished Legacy objectives that have a place, as one journey in the
  shortest order. Legacy Forever hands out five at a time: one done comes off the journey and the next ones join it.
- **Your best farming spots** (with FarmLog). `/mo farm` lists FarmLog's zones, most gold an hour first, with [Go]: a
  Shortest Path journey back to where you farmed there. While a FarmLog session runs, where you are is noted, and kept
  for the zone when you stop it.
- **Routes from the minimap button.** Right-click Master Options' minimap button for the routes the running modules
  bring: Explore this zone, Legacy route through this zone, Quests of the dungeons you track and Library book route
  (ticked while one is under way; untick to stop it), Back to where you farmed (your best zones), and Way to the
  Fishing trainer. Open Master Options and Hide this button are there too (right-click used to hide the button).

### Changed

- **Trainer stars follow your talents, in two colours.** A gold star is especially for you: your spec's own spells and
  now also the ones your talents use (a talent you've put points in that is the spell, or names it: Improved Eviscerate
  stars Eviscerate, Dirty Deeds stars Cheap Shot and Garrote). A silver star is what the whole class wants (armour,
  resurrection, cures); blue is still your off-spec. The tooltip says which. A talent naming many spells (Lethality)
  counts for none of them.
- **How old the prices are, on the auction house tabs.** Cheap Consumables and Pattern Market write their prices' age
  in green while fresh and in yellow with "old: scan again" once they're older than Crafter's Journal says prices go old
  (its own option, Auction house; an hour unless you change it).

### Fixed

- **A Main spec picked in GearMatic's settings reached Cheap Upgrades only later.** GearMatic 6.21.0's settings page
  sets it its own way: Cheap Upgrades now follows the pick wherever you make it, and GearMatic's weights changing as you
  reach or lose the hit cap.
- **Cheap Upgrades and GearMatic disagreed while you level.** Cheap Upgrades counts hit, crit and Agility's crit for less
  below level 60, on top of the GearMatic weights it gets, which are for your level already: at 47 a ring GearMatic called
  a 7% downgrade (it gave up 0.4% hit) was Cheap Upgrades' "small upgrade". The GearMatic profile now counts as
  GearMatic does, and is shown against your main stat (Agility for a rogue, not Strength).

## [2.36.0] - 2026-12-10

### Added

- **Modules: style.** The modules that change how things look (the game's and addons' windows in classic grey, matching minimap
  buttons, the action bar border round the minimap, Forever Fishing's bar) now have their own page in /mo.
- **Pick up every quest for the dungeons you track** (with Dungeon Journal and Shortest Path). Track dungeons in Dungeon Journal,
  then click Pick up all beside its Track button, or type `/mo djquests`. One journey takes you to every quest giver in the
  shortest order:
  - Quests you've done or have in your log are skipped. If a quest needs an earlier one first, you go to that one.
  - Givers standing together are one stop. A stop leaves the journey once you have its quests.
  - Chat says what was left out: quests picked up inside the dungeon, started by an item, or above your level.
- **Matching minimap buttons.** Addons drew their minimap buttons in different sizes, and some put a square icon in the round ring.
  Now every button has the same ring, with its icon centred and cut round. Each addon keeps its own picture, clicks and tooltip.
  To have them as before: Style > Minimap button style > Each addon's own. It changes at once.
- **One page for styles: /mo > Style** (it was Look). UI style is now a preset, and under it every addon's window style has a row
  of its own:
  - Windows: the game's, Master Options, Baganator, Chattynator, Details, DeleteCheapestItem, Dungeon Journal, Extended Vendor Forever and Spoken.
  - BetterBlizzFrames: unit frames, cast bars, the colour of the action bars and cast bars, and its dark mode.
    The unit frames and cast bars are different frames, not just another colour, so no preset changes them.
    Pick them on their own rows.
  - Pick a preset and change what you like after it. UI style then says Mixed, and your change stays.
- **UI style: Blizzard bronze.** The bronze frames WoW Forever draws its own windows with, in every addon that lets you choose.
  It's the recommended style for a new setup; the style you have stays until you pick another.
- **The game's windows in classic grey.** Style > Game windows takes the bronze off the border of the game's own windows, and of addons
  that use the game's frame (OpenMap, Baganator's Blizzard skin, Shortest Path Forever). It changes at once.
- **Classic grey for addons without a skin setting.** Style > Addon windows turns the gold, bronze and brown that Dungeon Journal,
  Crafter's Journal, the flight map, Forever Fishing and Sparkles paint into grey. What's picked or pointed at still stands out.
  Dungeon Journal keeps each dungeon's background colour. It changes at once, and WoW classic picks it.
  Also Forever Fishing's fishing bar (its gold border and dark blue surfaces; the coloured status stripe stays) and the bronze
  bag frame round GearMatic's windows, and FarmLog's folded bar (its gold border).
- **OpenMap or Legacy Forever on the world map.** With both installed, each marked the same dungeon entrances and the same
  places left to explore, so you saw two marks on one spot. Two rows under /mo > Maps pick one:
  - **Dungeon entrance icons:** OpenMap's (with their levels and Dungeon entrance click) or Legacy Forever's pins.
  - **Places left to explore:** OpenMap's places to explore and darkening, or Legacy Forever's shading and outlines.
    OpenMap's "Hide unexplored areas" stays as you set it, and Explore this zone works with either.
  Where both show, OpenMap is picked for you; where only one does, nothing changes.

- **The game's icons on Forever Fishing's bar.** Its tackle bag, gems, sack, chef's hat, book, cog and gold fish are now the
  game's own icons: a fishing pole, a Shiny Bauble, a bag, Cooking, a book, a gear and Fishing. The icon of the lure you carry
  stays. The bar itself looks like a loot roll: the game's dark dialog background inside its gold border in place of the navy
  and teal, the icon in a slot, the key in a red game button. Ctrl-drag the bar or the tools to make them smaller.
  Switch: Modules: more (needs a game restart the first time).
- **Item level and durability on your gear slots.** The character window shows each item's level at the bottom of its slot, in its
  quality colour, and a bar up the slot's edge once it's worn: green, yellow below half, red below a quarter. An inspected
  player's slots show the item levels too. Your average item level sits after your level at the top of the window.
  Choose what shows under /mo > Upgrade markers > Gear slots show.

### Changed

- **UI style WoW is now called WoW classic,** and your choice is kept. Pick it again to also get the grey game windows.
- **Details' bars get the game's font** when you pick Blizzard bronze or WoW classic. Change it in Details and it stays changed.

### Fixed

- **Questie's ? on a librarian shows again.** The library book icon on the librarian you carry a book for sat right over them, on
  the world map and the minimap, and hid Questie's turn-in ?. It now sits up and to the right of the librarian.

## [2.35.0] - 2026-12-08

### Added

- **Cheap Consumables: For you.** One pick of each kind for your class, spec and weapon, and how many you have:
  - The buff food, elixir, flask and scroll worth the most to your spec, by CheapUpgrades' stat weights.
  - A sharpening stone or weightstone for the weapon you hold, or an oil for a caster or healer. No stone where it wouldn't
    help: for a rogue with poisons, a shaman, a druid, or a hunter who shoots.
  - For a rogue, the poisons to make: the best Instant Poison and Deadly Poison you can use.
  - What's made for your class, ammo, potions, food, drink and a bandage. A mage who conjures food and drink isn't told to buy any.
- **Restock everything you keep.** Restock in Cheap Consumables had food, drink and potions. Now it also has the buff food, bandages,
  cures and class consumables (Thistle Tea) you normally carry, up to the numbers in Vendor and bank:
  - What's in your bank isn't bought again. Chat says what to take out.
  - Where making it yourself is cheaper, or nobody sells it, Auctionator's list has the reagents you're missing. Chat says what
    to buy from a vendor and what to make.
  - It works anywhere: type `/mo restock`, or click [Restock list] at the end of the running low line.
- **The next Fishing rank, and the way there** (with Forever Fishing). A chat line says when you can learn it, and again when
  you're at your cap: a trainer, the Expert book in Booty Bay, or Nat Pagle's quest with the fish still to catch. Click
  [Take me there] for a Shortest Path journey, to the trainer you reach soonest. `/mo fishing` says where you are and what the
  next rank needs.
- **Shift-click on a Questie icon starts a journey there,** as on the map around it. Before, it asked whether to hide the quest.
  To hide a quest in Questie: Alt-Shift-click.
- **Spells for your spec marked at the class trainer,** for every class and spec: a yellow star on what your spec uses, a blue one
  on what only your off-spec uses. Their tooltips say so too. The lists come from Method's and Warcraft Tavern's WoW Forever
  guides, plus what the whole class wants (armour, resurrection, cures). A spell you ignore in What's Training gets no star.
- **Rogue poisons in Cheap Consumables.** The Class list has every poison you can make, with its reagents.
- **The Legacy perk Reagent Economy counts,** for all seven classes it helps: druid, mage, paladin, priest, rogue, shaman and
  warlock. Poisons are shown as free to make. On Extended Vendor's Restock list, only 2 of each reagent your spells no longer
  need are kept, because the perk can stop working after you die until you log in again. Ankhs and Blinding Powder stay at
  their full number. If the perk isn't detected right: Vendor and bank > Legacy perk Reagent Economy.

- **Problems finds dead keys.** A key still bound to an addon you removed does nothing. /mo > Problems names it and frees it with one
  click. A key that opened LFG - How It Should Be can open LFG Forever instead.

### Fixed

- **Every choice in /mo works, not only the recommended one.** Every value of every setting was tried. These didn't work:
  - **Repair waits for upgrades in your bags** couldn't be turned off.
  - **Minimap look:** Action bar and OpenMap's own went back to WoW classic at the next login, because of UI style. Now only picking a
    UI style moves the minimap.
  - **UI style:** a skin you changed in one addon was set back at every login.
  - **Quest reward marker:** Both couldn't be picked, and GearMatic showed nothing while GearMatic's automatic detection was off.
  - **GearMatic vendor badge:** it went off again at the next login while Crafter's Journal's advice icons were on. And turning those
    icons off didn't bring GearMatic's badges back.
  - **CheapUpgrades follows GearMatic's spec:** off did nothing while Spec for Pawn and CheapUpgrades was on Follow GearMatic.
  - **Upgrade % per spec and Auction price:** picking CheapUpgrades for one could turn on its line for the other.
  - **Annoying mode:** on did nothing when everything it covers had been off before, or with only Questie installed.
  - Choices that can't work without an addon you don't have, such as Pawn's arrow without Pawn, are no longer offered.
- **Annoying mode off also stops GearMatic's travel steps.** While you followed its Drop Map arrow, GearMatic posted each step
  ("Fly to ...", "Take the boat to ...") to your party, or as an emote when you were alone. It has no setting for that. The arrow
  still shows the step.
- **One quest icon on your target's frame.** Questie draws its icon there even with its nameplate icons off, so with BetterBlizzFrames'
  a mob had two, and Master Options didn't notice. Where both are on, Questie's goes off once. A choice you made stays.
- **Bag sorting can't take an item for junk by mistake.** When judging an item ran into an error, Baganator's sort put it with the
  junk. Now such an item is never junk, and the error is listed in /mo > Problems.

### Removed

- **Library books: The Liminal and the Arcane** (Feralas). It isn't in the game, so it's off the map, the route and the count: 39
  books now.

## [2.34.0] - 2026-12-08

### Added

- **Library books: how to get each one.** Hover a book on the map or the minimap: which building and floor, what it lies on,
  and what guards it. Shortest Path's stops on the book route say it too. The Liminal and the Arcane, which the guides don't
  have for Forever, is there too, at its place on the map.
- **Library books: the second copy of Rumi of Gnomeregan.** It lies in Loch Modan as well as in Westfall. Both have an icon now,
  and the book route goes to one of them: the nearer as it gets there.
- **Skip a library book for now.** On the book route, Shift-click a book's icon, or type `/mo books skip` for the next one.
  It moves at least two books later where there's room, to where it costs the least extra travel, and stays ahead of the
  books in higher-level zones if it can. A book you reached but didn't pick up counts as the next one.
- **Explore a zone by the shortest way** (with OpenMap and Shortest Path Forever; module OpenMap_ExploreRoute). `/mo explore`,
  or Explore this zone in OpenMap's menu, takes the places the zone's Explore achievement still wants from you and starts
  one journey through them, in the shortest order by travel time. Each is ticked off as soon as the game counts it, often
  at its edge. `/mo explore stop` ends it. OpenMap's own Show places to explore draws the same places on the map.
- **Your journey's flight on OpenMap Flightmap** (with Shortest Path Forever; module ShortestPathForever_OpenMapFlightmap). At
  a flight master, its map shows the flight your journey wants next: the destination lit and named, the route drawn, both
  ends in view. Until now Shortest Path marked it only on the game's own flight map.
- **The NPC your journey goes to is marked** (module ShortestPathForever_NpcMark). Shortest Path has two arrows for that NPC's
  nameplate, but friendly NPCs usually have none. Within 60 yards their nameplates are turned on now, and off again when the
  journey ends or you walk away. BetterBlizzPlates doesn't save it as your choice. With Questie, its waypoints to an NPC are
  marked too.
- **A level up says which gear you can wear now** (module LevelUpGear). If gear in your bags needed this level and is an
  upgrade, a chat line links it and says how big: "(upgrade +12%)", or "(+8% Resto)" for your off-spec. Switch: Upgrade
  markers > Tell me which gear a new level unlocks.
- **No GearMatic alerts for your fishing gear** (module GearMatic_FishingQuiet). When Forever Fishing puts your pole on, and your
  weapons back after, GearMatic says nothing: no banner, chat line, sound or guild post. The same for the hat, boots and
  the rest it swaps, and for a pole you put on yourself. A new weapon is still announced.
- **Library books in the zone you come into.** A chat line names the ones you're missing there, once a session for each zone.
  With Shortest Path, its [Take me there] link starts a journey through them. Switch: Maps > Tell me about library books in
  a zone.
- **Portals from a mage in your group** (Routes and waypoints, on by default). Shortest Path's journeys may have you ask a
  mage in your group for a portal, but only while that mage is level 40 or higher: Shortest Path by itself asks any mage.
- **Three more settings from your addons in `/mo`:** Mark what you can't use in red (Baganator) and Dungeon Journal: track
  Reals, both on by default, and Nearby services: only my professions (Shortest Path), which is left as you have it.
- **Bandages, cures, buff food and your class's consumables are kept too** (Vendor and bank). They aren't sold or offered for
  deletion, the best first, up to 20 of each unless you pick another number:
  - Bandages you have the First Aid for, a healthstone, and what cures poisons, diseases or bleeds.
  - Food whose buff helps your spec: Triage Tea for a healer.
  - What's made for your class: Thistle Tea for a rogue or druid, rage potions, a rogue's poisons.
- **A chat line when you're running low** (module RunningLow). Come into a city or open the auction house, and it names what you
  normally carry and have nearly used up: "Thistle Tea: 3 left (you keep 20, 40 in your bank)". It goes by your keep numbers
  for food, drink, potions, ammo, bandages and the rest, and stops about something you don't restock. Switch: Vendor and
  bank > Tell me when I'm running low.
- **Cheap Consumables: elixirs, flasks and scrolls.** The new Elixirs list ranks them by what they're worth to your spec, as buff
  food is. What gives no stats, like water breathing, comes last.
- **Cheap Consumables: First aid and Class.** Two new lists at the auction house, for those bandages and cures, and for
  Thistle Tea and the like.
- **Cheap Consumables: what making it yourself costs.** For everything listed whose recipe you know, from any profession, you see
  what the reagents cost beside the price, and the cheaper one counts. What you can make is listed even when nobody sells it.
  Ctrl-click puts the reagents on Crafter's Journal's shopping list.

### Changed

- **Less work while you play:**
  - When your bags change, GearMatic is asked once for each item, not for each stack, whether a quest needs it (for
    DeleteCheapestItem's protection).
  - Your best food, drink, ammo and potions are found in one look through your bags, not two.
  - Baganator's junk coin: your equipment sets are no longer read for every grey item, only for those you can wear.
  - The never-sell list no longer runs something every frame, only its look every 3 seconds.
  - The NPC names for the mark on your journey's NPC take less memory.

### Fixed

- **Shortest Path's route on OpenMap's minimap, zoomed far out.** Past the game's widest zoom the route line was cut off a
  short way from you, and the goal sat there too. Both now use the whole minimap, at its scale.
- **Shortest Path's goal on OpenMap's minimap** could stay invisible on your first journey after logging in.
- **The quest reward selected for you could be the wrong one.** With several upgrades to choose from and GearMatic judging,
  the first was selected. It's now the one GearMatic's arrow is on. And an upgrade was selected while another choice was
  still loading; now nothing is until every choice is judged.
- **Materials of a Crafter's Journal route you have open but haven't started** stopped being kept after a skill point, a new
  scan or a change in your bags, until you opened Crafter's Journal again. They could be sold or offered for deletion. They're
  kept now, counted from your skill. If Crafter's Journal fails to answer, what it needed last stays kept.
- **Cheap Consumables and Pattern Market listed what was sold out.** After a newer Auctionator scan, an item no longer on the
  auction house stayed listed at its old price, and Restock could pick it. It's gone from the list now.
- **Cheap Consumables, Cooking:** a recipe with a reagent nobody has a price for looked like the biggest saving and came first
  in Best value. It comes last now, and no saving is claimed.
- **Cheap Disenchants stuck on Scanning.** Closing the auction house during a scan blocked the next one for up to 10 minutes.
  Changing the max price during a scan confused it too.
- **Cheap Disenchants, smaller ones:** sorting by item could fail with several items of the same name; a scan that came in
  during another one wasn't read until you opened the tab again; values didn't follow Crafter's Journal's new prices for up
  to 10 minutes.
- **Baganator's junk coin on things GearMatic doesn't sell.** With GearMatic as the junk source, items it keeps still had the
  coin: greys a quest needs, recipes you can learn, profession tools you need, and what your keep amounts hold back. The
  coin is now only on what it will sell. An item with a keep amount has none on any of its stacks, so sorting never shuffles them.
- **Shift-click on Dungeon Journal's eye, for a dungeon outside your level,** searched every dungeon in LFG Forever. It searches
  that one now. And the dungeon no longer replaces what you had picked in LFG Forever for your next session.
- **Questie's quest links, Shift-clicked in Chattynator:** the new link was added next to the old one instead of replacing it.
- **Upgrades in LFG Forever's list** could stay too low: with several groups waiting for item data it stopped looking after one
  second. It now looks for up to ten.
- **Problems:** errors from the moment Master Options loads were listed oldest first, and chat didn't mention them.
- **Take mats in the game's own bank window** always looked in your bank, also with the account's bank open.
- **To Auctionator** wasn't placed on Auctionator's page when Crafter's Journal's own buttons weren't there.

Thanks to the authors of the library book guides this is built on: Serenal (Wowhead), Method, Warcraft Tavern, Vektor
(ForeverChanges), Geery (ForeverSpec), Miisuto (WarcraftMaps) and Kevin Link (SPACE4GAMES).

## [2.33.0] - 2026-12-07

### Added

- **Library books: your next reward.** A book's and a librarian's tooltip say what you're working towards: "Next reward at
  20: Field Researcher's Loop or Philanthropist's Ring". So does `/mo books`. One that's an upgrade says so: "(upgrade
  +12%)" in green for you, "(+8% Resto)" in blue for your off-spec, "(from level 30)" when you can't wear it yet.
- **Ammo for a better ranged weapon in your bags.** With a gun in your bags that's an upgrade for the bow you wear (or the
  other way round), its ammo is on Extended Vendor's Restock list too, isn't sold or offered for deletion, and is listed
  in Cheap Consumables. Wear it, and the old kind goes.

### Fixed

- **A new character set your choices back to recommended.** Logging in on a new character, or one you hadn't played since an
  older version, applied the recommended setup to the settings all your characters share: automatic selling you had turned
  off came back on, and so did modules. Those settings are now set up once for the account. If you made a character
  recently, look through `/mo` once.
- **Resetting one addon could empty the never-sell list in all of them.** Extended Vendor's Reset (or a deleted settings
  file) was taken for you removing every item. The list stays now, and the reset addon gets it back. Clearing the list in
  GearMatic or DeleteCheapestItem still clears it everywhere.
- **Repair waits for upgrades could let your gear break.** An upgrade you carry but don't equip, such as one you mean to
  sell, held GearMatic's repair back at every vendor. Once something you wear is below 30% durability, it repairs.
- **Map pins someone shared with you** were deleted when a Shortest Path journey to them ended. They stay, and so do Dungeon
  Journal's pins you wrote your own note on.
- **Annoying mode turned on from another character** could turn on posts you had off before, such as upgrades in /guild. It
  puts back what you had.
- **Library books: the reward at 35** was missing from the tooltips.
- **Restock your best ammo after changing weapon type.** With a bow swapped for a gun, a vendor that sells arrows but no
  bullets left the arrows on Extended Vendor's Restock list. They're taken off now.

## [2.32.1] - 2026-12-07

### Fixed

- **Items a quest needs could be sold.** Also sell what Crafter's Journal says to vendor (on by default) marked them for
  GearMatic, which then no longer asked whether a quest needs them. They're kept now, and so is what starts a quest or
  teaches you something: at Extended Vendor and from DeleteCheapestItem too.
- **Gear with a random suffix could be sold with its twin.** With Goods and gear, "of the Bear" and "of the Monkey" count as
  one item, and a verdict on one went for both. Neither is sold now while one of them is kept.
- **GearMatic's own gear selling** keeps every upgrade for you or an alt: its rule goes by item level alone.
- **Gear for your next few levels** (greens and better, up to 5 levels above you) is kept from selling and deletion.
- **Greed on gear none of your characters wants** leaves gear you can't use yet to you, and rolls on nothing while
  GearMatic's alt checks are off. Such a roll says "For level 43: can't be judged yet", not "Not an upgrade".
- **Take mats took too many** when a route you started also had its saved shopping list: both were counted.
- **Switching talent sets** could leave CheapUpgrades, Pawn or What's Training's ignore list on the old spec when GearMatic
  was slow to notice. They look again a few seconds later.

## [2.32.0] - 2026-12-07

### Added

- **Cheap Consumables: Restock.** One click puts what you're short of on an Auctionator shopping list, "Consumables": food,
  drink, health and mana potions, up to how many you keep (Vendor and bank). It takes the first of each section, in the
  order you have lit (Best or Best value). Food and potions much weaker than that don't count as stock.
- **Your other characters in Crafter's Journal's Shopping list.** What's still to buy says "40 on your Warrior" when one of
  them has some (Baganator's record), so you can mail it instead. The tooltip names each. It's a note only: how many to
  buy doesn't change.

### Changed

- **Less work while you play:**
  - Looting with your bags open redraws Baganator's corner icons only, without sorting every item into its categories again.
  - A loot roll is judged once, not again for every item the game loads while it's up.
  - Crafter's Journal's Shopping list looks up your bank once a second at most, and your other characters only for the
    rows you see.
  - Dungeon Journal, LFG Forever and Pattern Market update only what was still waiting while upgrades are worked out, and
    Dungeon Journal's numbers fill in sooner.
  - Looting anything that isn't a library book no longer has the books looked at again.
- **Quest rewards: your off-spec before gold.** When no reward is an upgrade for the spec you play, the biggest upgrade for
  your off-spec is pre-selected instead of the one worth most at a vendor. Chat says which and why.

## [2.31.0] - 2026-12-07

### Added

- **Your off-spec's upgrades, in blue, in more places.** With an off-spec (Upgrades > Your off-spec):
  - Dungeon Journal's loot says "+8% Resto" on what's an upgrade for that spec only, and its dungeon cards and boss
    list have a second number for it.
  - LFG Forever's groups say "3 upgrades, 2 for Resto".
  - Pattern Market's Upgrades order puts them after your own and before your alts'.
- **Keep your best potions** (Vendor and bank, 10 by default). Your strongest health potions, and mana potions if you
  use mana, aren't sold or offered for deletion, as for your best food. Other potions aren't counted.
- **Crafter's Journal counts your bank** (Vendor and bank, on by default; with Baganator's Syndicator). Its routes,
  batches and assistant say "Take 20x Linen Cloth from the bank" first and have you buy only the rest. At the bank a
  click on that step takes them out; elsewhere it leads to the nearest banker (with Questie). Its Shopping list has only
  the rest left to buy and says "20 in your bank" on the row. To Auctionator leaves out what's in your bank and says so.
  Your bank and the account bank count, as this computer last saw them: an item's tooltip says how long ago when it's a
  day or more. What you can craft now still counts your bags only.
- **Pattern Market: a recipe's materials on your shopping list.** Ctrl-click a recipe and what it takes goes on Crafter's
  Journal's shopping list; again for one more. From then on it's kept from selling, and To Auctionator and your bank
  count for it too.
- **Library books on the minimap.** Come near a book you're missing and its icon is on the minimap, OpenMap MiniMap's or
  the game's, with the same tooltip and click as on the world map. So is a librarian you carry a book for. It needs
  GearMatic or Questie, for the pin library they bring. Turn it off in OpenMap's menu, under Show, or with
  `/mo books minimap`.

### Fixed

- **Upgrades missed while GearMatic was busy.** GearMatic works on gear for only a moment per frame and answered "not an
  upgrade" for the rest, which Master Options took as its verdict. So Dungeon Journal's and LFG Forever's counts could
  be too low, a loot roll could say "Not an upgrade" (and Greed on gear none of your characters wants could roll on it),
  and an upgrade you had just looted could go unprotected from selling or deletion. They now wait for the real
  verdict, so the counts fill in over a few seconds the first time.
- **"Upgrade for your other spec" on gear you can't wear.** Loot rolls only say it for gear you can wear now.
- **Dungeon Journal's yellow arrow** on what's an upgrade for one of your alts never showed.

## [2.30.0] - 2026-12-07

### Added

- **Pattern Market: Upgrades.** A third order beside Best and Best value. Recipes whose item is an upgrade for you
  come first, biggest first: GearMatic's verdict, and CheapUpgrades' percent, which follows GearMatic's weights.
  Next come upgrades for one of your alts, then the rest as in Best. Each row says "upgrade +12%" or "upgrade for an
  alt". An item that binds when made only counts for you if you're the one missing the recipe.

- **A search box on Cheap Consumables and Pattern Market**, bottom left. As you type, the list keeps only what
  matches, in any case: the item's name, and on Pattern Market also the profession, who's missing it, where else it
  comes from, or "upgrade". Cheap Consumables also matches a buff's stats and a recipe's name.
- **Cheap Consumables: Per stack.** Prices for a whole stack (20 bread, 200 arrows) instead of one. On Cooking it
  applies to both costs and the saving. A row's tooltip always shows both prices.

- **What's Training: everything left to train** (module WhatsTraining_TotalCost). Beside "Available total" on What's
  Training's What can I train? page: "Everything left: X", the cost of every spell still to learn, now and at the
  levels to come. It uses What's Training's own prices, with its reputation discount. Hover it for the split: now,
  next level, later levels. Ranks of talents you don't have are listed but not counted. Ignored spells and weapon
  skills aren't counted.

- **Loot rolls say what the item is to you** (module GearMatic_LootRolls). On every Need / Greed roll, a line under
  the item's name: "Upgrade +12%" (and "best in slot") for you, by the same judge as the rest of Master Options;
  "Upgrade for an alt" (greyed when it binds on pickup, so no alt can have it); a recipe you or an alt don't know;
  what your Crafter's Journal plans need; else "Not an upgrade - sells for X". No more hovering while the timer
  runs. It works wherever ForeverLootRollMover puts the rolls.
- **Greed on gear none of your characters wants** (Upgrade markers, off by default). Rolls Greed for you on gear that
  is no upgrade for you or an alt, isn't best in slot, a recipe or a plan's material, and doesn't bind on pickup.
  Chat says what it rolled on.

- **LFG Forever's groups say how many upgrades their dungeon drops** (module LFGForever_Upgrades). After each
  group's dungeon in LFG Forever's list: "3 upgrades" (", best in slot" when one is), the upgrades for you in that
  dungeon's loot, counted as on Dungeon Journal's dungeon cards. A group for several dungeons counts them together.
  Raids aren't counted.
- **Tell me when there's something to train** (Vendor and bank, on by default). When you level up, and at login once
  per level: "3 spells to train (1g 20s), you have enough." (or how much you're missing), from What's Training. Its
  [Take me to my trainer] link starts a ShortestPathForever journey to your nearest class trainer.
- **What's Training keeps an ignore list for each spec** (module WhatsTraining_SpecIgnore). Ignore the spells your
  spec doesn't need in What's Training (right-click: Ignore), once per spec. When your spec changes (GearMatic's,
  from your talents), the spec you leave keeps its list and the new spec's comes back, so What's Training's lists,
  its Available total, Everything left and the chat line follow your spec. The first time in a spec it starts from
  what you have. Ignored recipes aren't switched.
- **Keep what your Cooking still levels from** (module KeepCooking; Vendor and bank, on by default). The raw fish,
  meat and other materials the Cooking recipes you know still give skill-ups from (orange or yellow, Crafter's
  Journal's data) aren't sold or offered for deletion: enough for a craft per point up to green, at most 20 crafts.
  Raw fish count as food in the game, so Never auto-sell crafting materials didn't keep them. Crafter's Journal's
  bag ticks and tooltips say why ("your Cooking still levels from it (Longjaw Mud Snapper)").
- **Shift-click Dungeon Journal's eye to find a group in LFG Forever** (module LFGForever_FindGroup). The eye on a
  dungeon page opens Blizzard's group finder; shift-click it and LFG Forever opens instead, with that dungeon picked
  in its dropdowns and searched. A plain click is Dungeon Journal's as before; the eye's tooltip says so. Not in
  combat (Dungeon Journal's eye isn't either).
- **Loot rolls: an upgrade for your other spec.** When an item isn't an upgrade for the spec you play but is for
  another of yours, the roll says "Upgrade for your Holy spec +8%" (blue), from GearMatic's evaluation for that
  spec. Greed on gear none of your characters wants leaves those alone.
- **Your off-spec** (Upgrades, per character). CheapUpgrades watches exactly the spec you play and your off-spec, a
  third one unticked, and loot rolls name only your off-spec. By default it's your other talent set's spec (dual
  spec), known once you have used both sets, so switching sets swaps the two; or pick one, or None. Bag badges and
  every "+N%" show the spec you play (CheapUpgrades 0.18.21's bag slot spec, set for each talent set).
- **Your Earn money batch's materials are kept.** Crafter's Journal 0.77's Start batch: what the crafts still to do
  take isn't sold or offered for deletion, and Take mats brings it from the bank.

- **Library books on the map** (with OpenMap; module OpenMap_LibraryBooks). The 40 library books show as book icons on
  OpenMap's world map, each with its zone and levels, what it looks like and which librarian takes it. A book you
  carry or have handed in is gone from the map. One above your level or in an enemy city is red. Click an icon and
  Shortest Path takes you there. Turn the icons off in OpenMap's menu, under Show.
- **The shortest way through the books you're missing** (with Shortest Path Forever). `/mo books route` works it out
  from Shortest Path's own travel times (walks, flights, boats, zeppelins) and starts it as one journey with numbered
  stops, ending at your librarian. Books above your level and in enemy cities are left out; `/mo books route all`
  takes them too. `/mo books stop` ends it, and `/mo books` says how many are left.
- **Library books in your bags.** A book you haven't handed in yet has a yellow question mark on its slot in Baganator's
  bags and bank (Bags > Library book mark in bags, on by default). Its tooltip says which librarian takes it, where
  they are, and how many books you've handed in.
- **Potions in Cheap Consumables.** Three new sections: **Health potions** and **Mana potions**, by how much they
  restore, and **Other potions** (Swiftness, Free Action, protection and the like) with what each does. Best and Best
  value work as for food; for other potions, Best value is the cheapest first. A character without mana gets no mana
  potions.

### Changed

- **Auction prices follow Crafter's Journal 0.77.** Where it uses the community's newer prices instead of your own
  scan, so do Cheap Consumables, Pattern Market and the disenchant values, and the tabs say so.
- **Cheap Consumables rates buff food for your spec.** A buff's stats are scored at your spec's stat weights, the
  ones CheapUpgrades rates gear with (GearMatic's). So 20 Agility beats 20 Spirit on a rogue. Stamina always counts
  for a little. Best puts the most useful first, and Best value ranks by what it's worth per gold. Without
  CheapUpgrades, buff food is ranked by the level it needs, as before.
- **Bag icon size** (tooltip): since GearMatic 6.16, GearMatic's upgrade arrow and best-in-slot skull are always
  Medium, and its Bag icon size, which this row sets, sizes only its corner badge. Left as GearMatic chose.
- **Less work while you play:**
  - Looting coins no longer has Crafter's Journal's whole bag list worked out again and your open bags redrawn.
  - An item tooltip you keep open reads Crafter's Journal once a second, not five times.
  - The minimap's coordinates plate is laid out again only when a button gets in its way, not every second.
  - Loot is checked faster for what DeleteCheapestItem must not offer when you carry several stacks of an item.

## [2.29.0] - 2026-12-06

### Added

- **Cheap Consumables at the auction house** (with Crafter's Journal; module CraftersJournal_CheapConsumables). A
  new tab beside Cheap Disenchants lists the food, drink, buff food and ammo you can use at your level. Ammo is only
  the kind your ranged weapon fires, and a character without mana gets no drinks. Two lists:
  - **Best:** the strongest first, at the cheapest listing of each.
  - **Best value:** what you get per gold, among what's at least half as good as the best.

  With Cooking, a **Cooking** section lists the recipes you know or can learn now and where to learn each one
  (trainer and fee, recipe vendor, quest, drop, auction house). It compares what the reagents cost, each at the
  cheaper of vendor and auction house, with buying the food itself. Click a row to open it in Buy. The tab doesn't
  scan anything itself: it reads Crafter's Journal's last scan and Auctionator's quick scan.
- **Pattern Market at the auction house** (with Crafter's Journal; module CraftersJournal_PatternMarket). A tab of
  its own listing the recipes, patterns and plans on the auction house that you, or another of your characters with
  the profession, don't know yet. It goes by Crafter's Journal, as its tooltip line does.
  - **Best:** the ones you can learn now first, then yours that need more skill, then your alts'.
  - **Best value:** the cheapest first.

  Each row says who's missing it and where else it comes from (a vendor of your faction and its price, a quest, a
  drop). One a vendor sells for less goes last, in red. Untick **Alts too** to see only yours. Click a row to open it
  in Buy. Like Cheap Consumables, it reads the scans Master Options already has.
- **Restock your best ammo** (Vendor and bank, with Extended Vendor Forever; module ExtendedVendor_AmmoRestock).
  Extended Vendor's Restock list keeps an entry for your ammo: as a vendor opens, the best ammo it sells for your
  ranged weapon and level, up to Keep your best ammo's number (better ammo you carry counts toward it). Its Restock
  button buys it - nothing is bought without that click. An entry of your own stays yours.
- **Restock your class reagents** (Vendor and bank, with Extended Vendor Forever). The Restock list also keeps an
  entry for each reagent your spells use: Flash Powder for Vanish (20), Blinding Powder for Blind (10), Arcane Powder
  and runes, candles, symbols, an Ankh, Infernal Stones. Gift of the Wild and Rebirth get the reagent for the highest
  rank you know. Change an entry's number in Extended Vendor and it's yours. Take one off the list and it stays off.
  A spell you no longer know, or the row turned off, takes its entry away.
- **Deleting a journey's pin in OpenMap ends the journey.** Alt-click it, or delete it in the pin list: Shortest
  Path's journey stops with it, instead of going on with its own goal marker back in the pin's place.
- **Shortest Path's journey key** (Shift or Alt, in its Guidance settings) is the one that journeys from OpenMap's
  flight masters. On OpenMap's own pins it stays Shift, since Alt-click deletes them there.

### Fixed

- **Shift-click on a flight master on the world map starts a Shortest Path journey there.** OpenMap's flight master
  icons took the Shift-click as a plain click: they picked the flight master for OpenMap's route planner and left its
  gold ring on (it looked like a pin you couldn't remove - a right-click on the map clears it). A plain click still
  picks it for a route.
- **CheapUpgrades' and GearMatic's upgrade percentages agree again.** Two causes:
  - With Pawn uninstalled, GearMatic kept scoring with the copy of Pawn's scale it made while Pawn was there
    (Master Options' "GearMatic stat weights: Pawn", a row that went with Pawn). At login it now goes back to
    GearMatic's own weights, on every character with such a copy. A Pawn string you imported yourself stays.
  - CheapUpgrades / GearMatic skipped a spec whose GearMatic line was an imported scale, so CheapUpgrades used its
    own weights there (a rogue's Combat). It now takes the weights GearMatic really scores the spec with.

### Changed

- **Cheap Disenchants and Cheap Consumables share the auction house's scans.** Master Options listens once to
  Auctionator's scans and Crafter's Journal's scan, and hands each one to both tabs. Nothing is scanned twice, and
  neither tab asks the auction house for what another addon has just read.

## [2.28.0] - 2026-12-05

### Added

- **Upgrades counted on Dungeon Journal's dungeons and bosses** (module DungeonJournal_Upgrades). Each dungeon card
  on Dungeon Journal's home page and each boss in its boss list shows the upgrade arrow and how many upgrades for you
  its loot holds, with GearMatic's skull when one is best in slot - by the same judge as the arrows on the loot rows
  (Pawn with Pawn Forever, else GearMatic). See at a glance which runs, and which bosses' rolls, are worth it. A
  dungeon Dungeon Journal's RPG mode still locks shows nothing.
- **Keep your fishing gear and lures** (Vendor and bank, with Forever Fishing). The pole, hat and other gear you
  picked in Forever Fishing, and the lures it knows, wait in your bags between casts; GearMatic's and Extended
  Vendor's selling, Crafter's Journal's "sell to a vendor" and DeleteCheapestItem now leave them alone, and Crafter's
  Journal's tooltip says why.
- **Keep your best ammo** (Vendor and bank; 1000 by default). The arrows or bullets your ranged weapon fires are kept
  like your best food: the most damage per second first (GearMatic's Forever ammo table, else the tooltip), ammo you
  can use at your level, until the number is covered. A hunter with no bow, crossbow or gun worn keeps both kinds.

### Fixed

- **Dungeon Journal's Show on Map puts an OpenMap pin down again.** Dungeon Journal 3.0.2 dropped its own waypoint
  arrow, which Master Options followed to place the pin; it now places it without.

## [2.27.0] - 2026-12-04

### Added

- **One sale total** (Vendor and bank, on by default). GearMatic says one grand total for your vendor visit when you
  leave, Extended Vendor Forever's sales included; Extended Vendor's own "sold N stacks / N items for X" after each of
  its sell buttons repeated part of it and is left out of your chat now (its window's status line still shows it).
  Since GearMatic 6.15.4 its total is what you gained over the visit (repairs and purchases taken off), and it says
  nothing when you spent as much or more - then Extended Vendor's line shows after all as you close the vendor.
- **Never auto-sell crafting materials** (Vendor and bank, on by default). Trade goods and reagents - cloth, ore,
  herbs, leather and the rest the game counts as crafting materials - aren't sold by GearMatic's automatic selling
  or by Master Options' selling of what Crafter's Journal says to vendor (its Goods are the rest now), nor greyed as
  junk in the bags. Extended Vendor Forever keeps them already. Greys still go with your junk, and selling one
  yourself is up to you.
- **Auctionator's price beats Crafter's Journal's vendor** (Vendor and bank, on by default). When Crafter's Journal
  says to sell something to a vendor but Auctionator's price, after the 5% cut, is at least half as much again as the
  vendor pays (and no older than a week), it's an auction house item instead - its bag icon, its tooltip ("Auctionator's
  price - a vendor pays only ..."), the grey junk look and Master Options' vendor selling all agree. Greys still go to
  the vendor.
- **GearMatic: missing enchants and gems** (Upgrade markers, on as GearMatic has it): GearMatic 6.15's marks on
  character pane slots missing an enchant or a gem, and the enchant line in a worn item's tooltip, switched from /mo.
- **CheapUpgrades follows GearMatic's spec** (Stat weights, on by default). CheapUpgrades' "Which spec do you play?"
  box on every new character is gone: its spec is the one GearMatic scores you as - your Main spec pick in GearMatic,
  else the talent tree you put points in (a Feral druid's cat or bear as GearMatic has it) - and it follows when that
  changes. A spec you pick in CheapUpgrades yourself stays; `/cu welcome` still asks. Until GearMatic knows (no
  talent points yet) CheapUpgrades uses its first spec.

## [2.26.0] - 2026-12-02

### Added

- **Keep recipes your characters don't know** (new module KeepRecipes; Vendor and bank, on by default). One copy of a
  recipe that you or one of your other characters with that profession doesn't know yet isn't sold (GearMatic,
  Crafter's Journal's vendor selling) or offered for deletion (DeleteCheapestItem), and shows as kept in Crafter's
  Journal's bag icons and tooltip ("Kept - a recipe Alt doesn't know yet"). A copy in your bank is the one kept; extra
  copies sell as before. GearMatic 6.13 already keeps one copy for your own profession; this adds the ones your alts
  need.
- **Missing-recipe scroll in bags** (Bags, on by default). The scroll from Dungeon Journal's loot, in the bottom-right
  corner of Baganator's bag and bank slots: a recipe you don't know yet; greyed when only an alt is missing it. A stack
  shows its count instead.
- **Extended Vendor Forever support.**
  - Its sell buttons (Sell Poor ... Epic+) and its auto-sell keep what Master Options protects, as GearMatic's selling
    does: the never-sell list, Crafter's Journal plan materials, your best food and drink, recipes your characters
    don't know, gear Pawn or GearMatic keeps, set and loadout pieces. Its sell preview counts them as skipped ("kept by
    Master Options: ...").
  - Its blacklist joins the one never-sell list (with GearMatic, Crafter's Journal and DeleteCheapestItem).
  - Vendor and bank > Sell junk automatically: GearMatic or Extended Vendor (greys only), one of them.
  - Vendor and bank > Extended Vendor keeps your bags open (on by default): it closed them at every vendor, hiding the
    greyed items about to be sold.

### Changed

- **The classic round minimap by default.** OpenMap_MiniMap's own classic minimap (its WOW Default border: the ring,
  the zone's name on a plate above it, the clock below, tracking, calendar and mail round the ring) is now the default:
  Look > Minimap look: WoW classic, and the WoW UI style. Master Options' action-bar frame round the square map, with its
  coordinates tab, stays a choice (Minimap look: Action bar), as does OpenMap's own square look. With the classic
  minimap the game's own coordinates are left as they are.

## [2.25.0] - 2026-12-01

### Added

- **Keep your best food** (new module KeepFood; Vendor and bank, 20 by default; Off, 5, 10, 20, 40 or 60). Your best
  food isn't sold at a vendor (GearMatic, or Crafter's Journal's vendor selling) or offered for deletion
  (DeleteCheapestItem), and shows as kept in Crafter's Journal's bag icons and tooltip. The best food you can eat at your
  level (the most health) is kept first until the number is covered. A worse food you carry more of than of every better
  one is kept too, so a big stack of bread isn't left unprotected by a few steaks.
- **Keep your best drink** (Vendor and bank, 20 by default): the same for drinks, by the mana they restore, only on a
  character that uses mana. A warrior or rogue keeps no drinks.
- **Missing recipes marked in Dungeon Journal's loot.** A recipe you don't know yet gets a scroll at the bottom right
  of its icon; greyed when only one of your other characters with that profession is missing it. Item tooltips say it
  too: "A Tailoring recipe you don't know yet" (and when your skill is still too low), "Not known by <alt>". From
  Crafter's Journal's recipe data; your alts' recipes as Crafter's Journal saved them when their profession window was
  last opened.

### Changed

- **What Crafter's Journal's selling will sell is greyed out in the bags.** With GearMatic as Baganator's junk plugin
  (Bags > Junk coin in bags: GearMatic) and Grey out junk in bags on, those items get the junk coin and the grey, as
  GearMatic's own junk does, away from the vendor too. Not in the bank, and not with the selling Off.
- **What shows the vendor icon is what gets sold.** Selling what Crafter's Journal says to vendor now follows its verdict
  as the bag icon shows it. Before, it also held back items Crafter's Journal had no auction house price for, or flagged
  as possibly worth more there, and items Auctionator priced above the vendor. Those got the vendor icon but were never
  sold. Route materials, your best food, never-sell items and kept gear are still never sold.
- **Selling what Crafter's Journal says to vendor is on by default (Goods).** At a vendor, GearMatic now sells with
  your junk what Crafter's Journal's Inventory sends to a vendor whole, unless you turned the row off (Vendor and bank >
  Also sell what Crafter's Journal says to vendor > Off). The same items as before are held back: route materials, what
  goes to the auction house or Auctionator prices higher, never-sell items, and gear (only with Goods and gear).

## [2.24.0] - 2026-12-01

### Changed

- **Equipment set pieces: DeleteCheapestItem's own protection.** DeleteCheapestItem 1.14.0 can hide equipment set
  items itself, so Master Options no longer puts them on its ignore list. The new row Vendor and bank >
  DeleteCheapestItem hides equipment set items turns that option on (recommended, applied once). Master Options still
  protects what DeleteCheapestItem doesn't know of: upgrades, GearMatic's best in slot and loadouts, profession tools,
  Crafter's Journal materials.
- **UI style WoW is the classic look, without Forever's newer bronze.** Where an addon lets the bronze go, WoW now
  takes it off: BetterBlizzFrames' action bars and cast bars (its Gray action bars), DeleteCheapestItem's window frame,
  and Spoken's windows (no bronze tint, the parchment small window). Dark also gives Spoken's small window its dark
  background, and leaves the bronze as it is. Pick WoW again under /mo > UI style to apply it (the row says Mixed
  until then); Spoken changes at once, the rest after a reload.
- **The modules are sorted into folders by theme** inside `Modules\` (Crafter's Journal, Auction house, Gear, Vendor,
  Dungeon Journal, Maps, Chat). Nothing changes in game; a manual install replaces the whole MasterOptions folder as
  always.

## [2.23.0] - 2026-11-29

### Added

- **Repair waits for upgrades in your bags** (new module GearMatic_RepairGuard; Vendor and bank, on by default).
  GearMatic's automatic repair is held back while you carry an upgrade, by Pawn or GearMatic, for a damaged piece
  you wear. Repairing a piece you're about to replace wastes money.
  - Chat names the upgrade. Equip it at the vendor and GearMatic repairs the rest.
  - An upgrade for an undamaged slot, or for a ring or trinket (they don't wear down), holds nothing back.

- **Sell what Crafter's Journal says to vendor, opt-in** (new module CraftersJournal_VendorSell; Vendor and bank >
  "Also sell what Crafter's Journal says to vendor", Off by default). At a vendor, GearMatic's junk selling also sells
  what Crafter's Journal's Inventory tab sends to a vendor:
  - Only items it sends there whole. Never anything it keeps some of for a route, puts on the auction house, or has
    no auction house price for, nor anything Auctionator prices above what the vendor pays.
  - Never the never-sell list, GearMatic's never-sell list, or what your Crafter's Journal plans need.
  - Goods means no gear. Goods and gear adds gear, but never upgrades, set pieces or loadout pieces.
  - `/mo cjvendor` explains each item.
- **Crafter's Journal's errors in Problems.** /mo > Problems shows what Crafter's Journal logged this week. These
  are actions the game blocked for it, which can be another addon's doing (ours too). Clear empties its log.
- **The route you're viewing in Crafter's Journal counts as needed, even when you haven't pressed Start.** That's
  the route open in a profession you have. Its materials are kept from selling and deletion, get the tick in the
  bags, and show in the tooltip as "Your Leatherworking route (not started) needs ...". Before, only started routes
  counted, as in Crafter's Journal's own Inventory.
  - Crafter's Journal still offers those materials for the auction house or a vendor. Master Options keeps what your
    plans need, the same way for your shopping lists, and only the rest is marked or sold.
- **Bag icons in Baganator's bank too.** An item you only have in the bank gets the tick when your Crafter's
  Journal plans need it. Crafter's Journal's other verdicts (auction house, vendor, disenchant) cover your bags only.

- **DeleteCheapestItem's auction prices** (Vendor and bank). DeleteCheapestItem 1.12.0 lets you choose where it
  gets auction prices. This row sets that choice:
  - **Auctionator**, the recommended choice and set once for every character: Auctionator's prices, the same ones
    Cheap Disenchants and CheapUpgrades read.
  - **Automatic**: DeleteCheapestItem picks the first auction addon it finds.

  It's the same setting as DeleteCheapestItem's own "Auction price source" and takes effect after a `/reload`.

- **Crafter's Journal's shopping list into Auctionator** (new module CraftersJournal_Auctionator). A "To
  Auctionator" button and `/mo cjlist` make an Auctionator shopping list called "Crafter's Journal". The button is
  on Auctionator's page (its Auctionator tab). Crafter's Journal's own Scan and Shopping list buttons move there too,
  from above the auction house window, so they no longer sit over the window. The list has:
  - what's still to buy on the auction house, from your started routes and the lists you saved
  - how many of each
  - the max price where Crafter's Journal has one

  The list is replaced each time, and Auctionator's Shopping tab searches it all at once. What you buy at a vendor
  isn't in it.
- **Cheap Disenchants reads Crafter's Journal's scans too.** When Crafter's Journal finishes an auction house scan,
  the list is read from it, the same as from Auctionator's scans. With the tab closed this happens in the background,
  and the heads-up comes in chat. Right after another read it isn't read again, because Crafter's Journal reading
  Auctionator's scan has the same auctions.
- **Take mats at the bank, back for Crafter's Journal** (new module CraftersJournal_BankMats). While the bank is
  open, a Take mats button takes out what your Crafter's Journal plans still need and you don't carry: the routes
  you started or have open, and your shopping lists. A stack is split when only part of it goes.
  - With Baganator, the button sits in the bank window's bottom bar, right of Deposit Reagents. With the game's
    bank window, it sits under the window, above the action bars.
  - The old Store mats button isn't back: Deposit Reagents already puts materials away.
- **Crafter's Journal's advice in Baganator's bags** (new module CraftersJournal_Baganator, and the Bags row
  "Crafter's Journal advice in bags"). An icon in the top-right corner of a bag slot says what Crafter's Journal's
  Inventory tab says to do with that item:
  - a green tick: kept for a route you started
  - the disenchant icon: disenchanting is worth more than selling, and you have the skill
  - the auctioneer: sell it on the auction house
  - the vendor's bag: sell it to a vendor. Where the junk coin already shows, this icon doesn't.

  It turns GearMatic's best-gold badges off, so each slot shows one verdict.
- **Crafter's Journal's advice in item tooltips** (new module CraftersJournal_Tooltip). Under a "Crafter's Journal"
  heading, an item's tooltip says:
  - how many your routes and shopping lists need, how many you carry, and how many are in your bank and the account
    bank. The bank count is Syndicator's (Baganator's) saved record, so it's known away from the bank too.
  - for what you carry, what to do with it: sell on the auction house (how many, and how much each after the cut),
    sell to a vendor, disenchant, or keep
  - what it disenchants into at Crafter's Journal's last scan's prices, and the Enchanting skill it needs when you
    don't have it

  Crafter's Journal shows these only in its own window. Nothing is added in a fight.

### Fixed

- **An old error no longer lingers in Problems after an update.** Errors logged by an older Master Options are
  dropped at login: the update probably fixed them, and if not, they're logged again. Each error now records the
  Master Options version it happened in.
- **The errors window (Problems > Copy) was see-through.** The /mo window and its rows showed through the text, and
  the rows' buttons drew over it. It now has a solid background and sits above the /mo window.

## [2.22.0] - 2026-11-29

### Added

- **Crafter's Journal support** (it takes over part of what Mastercraft did):
  - **Cheap Disenchants is back** (new module CraftersJournal_CheapDisenchants), valued by Crafter's Journal now.
    Same tab, lists and scans as before. The value is Crafter's Journal's disenchant value: Classic's disenchant
    table, the materials at its last auction house scan's prices after the cut, Auctionator's price for a material
    it hasn't priced. "Needs an enchanter" uses your Enchanting skill as Crafter's Journal reads it. Valuing is a
    plain calculation now, with no hidden tooltip reads, so a big scan is valued much faster.
  - **Materials your Crafter's Journal plans need are kept** (new module CraftersJournal_Keep). That's what the
    routes you started and your shopping lists there still need. GearMatic doesn't sell them (with
    GearMatic_SellGuard), DeleteCheapestItem doesn't offer them for deletion (with DeleteCheapestItem_Protect), and
    Dungeon Journal's loot gets the cog again.
  - **The never-sell list includes Crafter's Journal's marks** (its right-click "never sell"). An item marked in any
    of GearMatic, Crafter's Journal or DeleteCheapestItem is marked in all of them.

### Removed

- **Everything for Mastercraft.** Mastercraft has been discontinued, so Master Options no longer works with it. Its
  modules are gone:
  - selling and keeping: what Mastercraft says to VENDOR is sold, materials your guides need are never sold, its
    advice remembered
  - bags and bank: Store mats / Take mats, the advice icons and junk coin in Baganator's bags
  - auction house: the Cheap Disenchants tab, the scan button on Auctionator's page, the lines on CheapUpgrades'
    upgrades
  - maps: the recipe map markers, farming tours, the node rule for OpenMap_Tweaks' pins
  - the fishing view and the /played filter
- **Mastercraft's rows** are gone from /mo: Also sell what Mastercraft says to VENDOR, At the bank: store guide
  materials, guild bank repair, Which nodes show, When nodes show, Mastercraft advice in bags, Fishing bobber mark,
  and Mastercraft as a choice in the others. Sell junk, Repair, World map pins, Counts on your characters and
  Gathering pin size remain, for the addons that do them. `/mo vendor` and `/mo farm` are gone with their modules.
- **Mastercraft's guide materials:** Dungeon Journal's cog, DeleteCheapestItem's protection and GearMatic's sell
  guard no longer read them. They use Crafter's Journal's plans instead (see Added).
- **HereBeDragons** is no longer shipped. The recipe map was the only part that used it.

### Changed

- **Old Mastercraft leftovers:** /mo > Problems names any of the old Mastercraft patch addons still installed. It
  also offers to remove the entries Master Options' Mastercraft modules left in GearMatic's never-sell and "always
  sell" lists.

## [2.21.0] - 2026-11-28

### Added

- **Auction house tabs fit the window** (new module AuctionHouse_TabOverflow, on by default). The row of the game's
  and every addon's tabs (Auctionator, CheapUpgrades, Cheap Disenchants) was wider than the window. The tabs that
  would reach past its right edge now go into a last tab, More, which lists them. While one of them is open, the
  More tab bears its name. More's "Arrange tabs..." sets each tab to Auto (in the row while there's room), Always
  in row, or Always in More; saved. Turn the module off in Modules: more.
- **Cheap Disenchants: a heads-up in chat, as CheapUpgrades gives.** When Auctionator scans (its Scan button, or as
  the auction house opens) with the tab closed, the scan is read in the background and chat says how many items
  disenchant into more than they cost, and the best. "Tell me in chat" on the tab turns it off.
- **Cheap Disenchants: a second list, Cheapest.** Buttons Profitable / Cheapest at the top. Cheapest lists every
  item that can be disenchanted, the cheapest first, with what it disenchants into and the gain or loss (a loss in
  red): materials or Enchanting skill-ups for little gold. The choice is saved; switching reads nothing again.
- **Cheap Disenchants: Quick scan and Full scan.** With Auctionator, two buttons. Quick scan is Auctionator's quick
  scan (each item's lowest price, no wait). Full scan is Auctionator's full scan: every listing, "of the ..."
  variants too, your own auctions left out, once per 15 minutes, with its countdown on the button. Without
  Auctionator, one Scan AH as before.
- **Cheap Disenchants: Hide "needs an enchanter"**, applied at once.
- **OpenMap's Pins list window: Shift-click on a row starts a Shortest Path journey there**, as Shift-click on the
  pin itself does. With a chat box open it still shares the pin. The row's tooltip says so.

### Changed

- **Cheap Disenchants' tab is easier to read.** The top has two rows, clear of the auction house's portrait: the
  scans, the two lists and the status, then the options and the max price. A thin bar shows how far each step is, and the status names the step (1/4 reading, 2/4 looking at
  the items, 3/4 valuing, 4/4 checking the finds), so the counts no longer seem to jump. Every other row is a shade
  lighter. The profit shows its share of the price too ("+1g 20s 150%"). The empty list says what to do, or that
  nothing was found. The buttons and options explain themselves on mouse-over.
- **Your own auctions in Auctionator's quick scan:** an item where your listing is the only one isn't listed. Where
  yours is among others, the row says "you have one listed - the cheapest may be yours" (the quick scan can't tell
  whose the lowest price is; a Full scan can).

### Fixed

- **Cheap Disenchants' scan finishes again, and reuses Auctionator's scans.** The game sends "the auction house list
  changed" again for every listing whose item data comes in: tens of thousands of times after one scan. Since 2.20.0
  each of them started the read over, so it never got to the end, and its numbers jumped between the steps. Now it
  works as CheapUpgrades does:
  - With Auctionator: Scan AH starts Auctionator's own quick scan (no 15-minute wait), and the tab lists from
    Auctionator's scans when they complete, its quick scan and its full scan alike. Your Auctionator prices update
    from the same scan, and nothing is read twice. Auctionator's scan as the auction house opens is shown when you
    open the tab.
  - Without it: our own full read, read once when the server answers. Another addon's read is picked up only once its
    events have stopped, never the same list twice, and our own read's echoes are ignored.
  - Items whose data the game hasn't sent yet are loaded first (for at most 10 seconds) rather than dropped. The
    footer says where the list came from and how long ago.

## [2.20.0] - 2026-11-28

### Added

- **Cheap Disenchants: Max price.** A "Max price:" field on the tab, as in CheapUpgrades' auction house tab: the
  game's own gold / silver / copper input, applied a moment after you stop typing or at Enter (0: no max). What
  costs more isn't listed, and isn't valued during a scan either, so a scan with a max price reads less. Changing it
  lists the last scan again at once (no new scan; values already read are kept). Saved between sessions.

### Fixed

- **Cheap Disenchants no longer lags the game while it scans.** Each item's value was read from Mastercraft's
  tooltip, and every such hidden tooltip runs every addon's tooltip hooks, a few milliseconds each. A scan had
  thousands of them, so the game lagged for a minute or more. What an item disenchants into is the same for every
  item of one quality, item level and weapon or armour (Mastercraft works it out that way), so now one tooltip is
  read per such group, and then only the items cheaper than their group's value are read on their own, to be sure.
  An item that can't be disenchanted, one Mastercraft says to keep, and "needs an enchanter" are all caught there.
  The list is the same, with a fraction of the reads: a couple of hundred groups and a few dozen finds instead of
  every green on the auction house. Shirts and tabards aren't read at all. The auction house list arriving twice
  during a scan no longer starts a second read alongside the first.

- **Navigation arrow: "Game's marker only" left nothing to follow.** Since ShortestPathForever 1.49.4, turning its
  arrow off also hides the game's waypoint marker, so with that choice nothing on screen pointed the way on a journey.
  The choice is now **Destination pin only**: Shortest Path's arrow off and its pin over the destination ("Show a pin
  over the destination") on, so one marker leads. Going back to Shortest Path's arrow turns the pin off again, if
  Master Options was the one that turned it on. If your arrow is off with no pin and no TomTom, /mo > Problems says so
  and turns the pin on in one click.

## [2.19.0] - 2026-11-28

### Added

- **Share setup** (/mo > Share setup): every choice Master Options shows - its rows, its modules on / off - and the
  never-sell list as one code. Make code, copy it, and on another account or computer paste it and Use this code:
  what can be set there is set (a choice whose addons aren't loaded there is left as it is), and it says how many.
  Codes are made with LibDeflate and AceSerializer, which Master Options now ships.
- **Mastercraft's numbers on CheapUpgrades' upgrades**: on the tooltip of an item CheapUpgrades calls an upgrade
  (in its tab, the auction house, a chat link), up to three lines:
  - "Replaces Wolf Bracers: ~1g 20s back (disenchant)" - what the piece it replaces brings in, by Mastercraft's
    own pick (vendor, auction or disenchant). Of two rings, trinkets or weapons, the weaker. "Fills an empty slot"
    when nothing is worn there.
  - "You have one: Anathar (bank)" - which of your characters already has it (bags, bank or mail).
  - "You can craft it: Bob (Leatherworking) - materials ~2g 10s" - a recipe one of your characters knows, its
    materials at Auctionator's prices (* when some have no price).
- **Cheap Disenchants**, a tab in the auction house next to Auctionator's and CheapUpgrades', in the auction
  house's own look: Scan AH reads the whole auction house and lists the green gear (blues too if you tick it) that
  disenchants into more than its buyout, by Mastercraft's Disenchant value (its materials at their auction prices,
  after the cut) - item, buyout, what it disenchants into and the profit, biggest first (a column header sorts by
  it). Click a row to open it in Buy and buy it there; Shift-click links it in chat; "needs an enchanter" is
  marked. The server allows one full read every 15 minutes - a read another addon (CheapUpgrades) just made is
  used too. Your own auctions aren't listed. Its tab is made through LibAHTab, which Master Options now ships
  (plusmouse, MIT): one tab row with Auctionator's and CheapUpgrades' tabs even without Auctionator, and no taint
  from the auction house. Light on the game: the reading and valuing are spread over frames a few
  milliseconds at a time, values are kept 10 minutes (a scan again reads only new items), and nothing is learned
  from items that aren't yours (no remembered advice, no never-sell entries from the auction house).
- **Store mats and Take mats** at the bank: two buttons under the bank window (the game's or Baganator's), with
  as many of each material as Mastercraft's advice says (a stack is split when only part of it goes).
  - Store mats: what your guides need goes into the bank. Of a material you have more of ("Keep 5 ... the other
    3 can go"), only the 5 - the rest stays in your bags to be sold. Shift-click: what you track too.
  - Take mats: what your guides need and what you track comes back out, only as many as you don't carry.
    Shift-click: what Mastercraft says to auction - for a material a guide needs some of, only the rest.
- **One townsfolk menu (new module OpenMap_QuestieTownsfolk):** Questie's townsfolk menu and OpenMap's Townsfolk
  menu both had repair, innkeepers, bankers, mailboxes, auctioneers, stable masters, class trainers and spirit
  healers, so a kind ticked in both showed twice on the world map. Those kinds are taken out of OpenMap's menu and
  its "Find a place" townsfolk search. You pick them in Questie's menu, which draws them on the world map and the
  minimap. OpenMap keeps what Questie hasn't got: its vendors, profession trainers and rare mobs. A kind you had on
  in OpenMap is turned on in Questie's menu instead. With "Town NPC icons" on "OpenMap + game's tracking", OpenMap's
  are all back. Only OpenMap's list of kinds is changed, in memory; nothing in its saved settings.

### Changed

- Storing guide materials by itself when you open the bank is off now (the setting stays: Vendor and bank > At
  the bank: store guide materials by itself). Of a material you have more of than a guide needs, it now stores
  the part the guide needs (that kind stayed in your bags before).

### Fixed

- The recipe map's markers use Master Options' own copy of HereBeDragons (now shipped), not Questie's private one:
  a change in Questie can't make them vanish again (Questie's copy stays the fallback).
- Mastercraft's advice is learned only from items you have (bags, bank or worn): looking at an item on the auction
  house, in a chat link, a quest reward or Dungeon Journal's loot no longer adds it to the remembered advice, and
  a KEEP item you don't have no longer goes on GearMatic's never-sell list.

## [2.18.0] - 2026-11-28

### Changed

- **Lighter on the minimap with OpenMap_Tweaks' ore and herb pins:** OpenMap_Tweaks shows every node pin on the
  minimap on every frame, and each time Master Options worked out again whether Mastercraft's node settings want
  it. The answer is now kept per node until something it depends on changes (Mastercraft's Show and When settings,
  farming, tracking, your skill). After that, each pin on each frame is one lookup.
- **Minimap coordinates:** no new text is made five times a second while you stand still.
- **Shift-click on OpenMap's pins:** finding the pin buttons (a look through every frame of the game) happens only
  with the world map open, and only until they're found. Before, it could run each time a pin was added before the
  map was first opened.

### Fixed

- **Shift-click on an OpenMap pin starts a Shortest Path journey:** on the map, Shift-click plans a journey, but on
  an OpenMap pin (your own, Dungeon Journal's Show on Map pins, shared ones) OpenMap used Shift-click to share the
  pin in chat, and Alt-click deletes it, so no click on a pin could start a journey there. Shift-click on a pin now
  journeys there, named after the pin's note. With a chat box open it still shares the pin, as Shift-click does
  everywhere else in the game. The pin's tooltip says so.

- **OpenMap_MiniMap's "Snap to the screen's edge":** with the map flush against the screen, the action-bar border
  around it went partly off the screen. OpenMap_MiniMap only leaves room for its own thinner border. The map is now
  moved in from the screen's edge by the border's width, so the whole border shows and no map is past it. When
  OpenMap_MiniMap places the map again, it's moved in again on the next frame. In a fight, where the map can't be
  moved, the border's line sits on the screen's edge instead.

## [2.17.0] - 2026-11-27

### Added

- **Questie quest links re-linked in Chattynator** (new module): shift-click a Questie quest link in Chattynator's
  chat and the chat box gets Questie's fresh link (current title and level), as it does in the game's own chat.
  What you typed around it stays.
- **Problems: Sparkles' corpse plates and BetterBlizzPlates.** Sparkles' "Enemy plates at corpses" switches enemy
  nameplates on for a moment, and BetterBlizzPlates saves every change to them as your choice. A logout or reload
  during a fight at a corpse could leave enemy plates on for good. Problems now flags it, only when BetterBlizzPlates
  keeps enemy plates off somewhere, and "Turn off" switches Sparkles' option off.

- **Minimap coordinates "Inside, top right"** (now recommended, applied with this update): just the numbers in the
  minimap's top-right corner, outlined, with no tab or background, and never in the way of the addon buttons round
  the edge. The tab on the frame's edge is still a choice.

### Fixed

- The never-sell lock and Mastercraft's advice icons in Baganator's bags didn't show on items with a cooldown running
  (a Hearthstone, a potion): the cooldown sweep covered them. They're drawn above it now.

### Changed

- **Journey goal visible on OpenMap's minimap** stands aside with OpenMap_MiniMap 1.4.0 and newer, which keeps
  Shortest Path's minimap goal visible itself. It still does the job with older versions.
- **Quest and recipe waypoints** (Shortest Path journey or the game's waypoint) takes effect at once, through
  Shortest Path's own setting. Before, it took a reload.

## [2.16.0] - 2026-11-27

### Added

- **Selling what Mastercraft says to DISENCHANT, when you can't** (sell mode "Goods and gear"): a soulbound piece
  whose advice is DISENCHANT is sold at the vendor when this character has no Enchanting. It can't go to an
  enchanter alt or the auction house. Upgrades, set and loadout pieces and the never-sell list still keep it, and
  `/mo vendor` lists these too.
- **The never-sell list says when it followed you.** Put an item on (or take it off) in GearMatic's, Mastercraft's or
  DeleteCheapestItem's own list, and Master Options says in chat that the other loaded addons have it too, for
  example: "[item] put on the never-sell list in GearMatic - also in Mastercraft and DeleteCheapestItem."

### Fixed

- **Minimap border corners:** they showed a notch, because the border's edges crossed there and their lines don't
  meet. All four are now the border's own rounded corners, and the zone bar's background follows the curve. The
  coordinates plate is rounded on its outer side too.
- **The coordinates plate no longer sits on a minimap button.** OpenMap_MiniMap places other addons' buttons round
  the map's edge. Where one is in the plate's way, the plate moves along its edge to the nearest free place, within
  the border's corners. With no free place it stays where you chose.
- A bag slot with the junk coin no longer also shows Mastercraft's advice icon, whatever the advice: the coin already
  says it goes at the next vendor. Before, only VENDOR's icon stepped aside, so the DISENCHANT pieces sold under
  the rule above showed two icons.

## [2.15.2] - 2026-11-27

### Changed

- **Farming tours use ShortestPathForever's calmer tour line** (new in its 1.49): a solid line with softly rounded
  corners that shows the leg you're on and the next four, instead of every leg to every node. With an older
  ShortestPathForever the tour starts as before.

## [2.15.1] - 2026-11-27

### Fixed

- **ShortestPathForever 1.49.1:** the journey's goal at the minimap's rim, which points the way, stays visible again
  next to the trip's OpenMap pin. Shortest Path no longer says when its goal is at the rim, so Master Options tells
  by how it draws it there: faded. Older versions still work as before.

## [2.15.0] - 2026-11-27

### Added

- **Problems: a module that didn't start.** If every addon a module needs is installed, enabled and loaded, but
  the module still didn't start, `/mo > Problems` says so. That means the addon loaded after Master Options:
  Master Options' own mistake, to report. This is how the Spoken story module sat unnoticed until 2.14.1.

### Changed

- **One way to place and clear OpenMap pins.** Dungeon Journal's Show on Map pins and Shortest Path's trip pins are
  now placed, found and removed by the same code, with the same note format.
- **Fixed with it:** a Show on Map pin cleared by Dungeon Journal now also drops OpenMap's sketches on it and the
  trip module's record of it. The trip module no longer edits the Show on Map module's saved data.

## [2.14.1] - 2026-11-27

### Fixed

- **Spoken's dungeon and boss stories on Dungeon Journal's map never showed**, since that module came in 2.7. It
  needs Spoken_Bosses, which loaded after Master Options (it wasn't one of Master Options' optional dependencies),
  so the module never started. That is also why `/mo story` said "no command". A test now makes sure every addon a
  module needs loads before Master Options.

## [2.14.0] - 2026-11-27

### Added

- **`/mo help`** lists every `/mo` command there is now. Each module brings its own (`never`, `vendor`, `story`,
  `whispers`, `farm`), so a module turned off takes its command with it. A word that isn't a command now says
  so, instead of opening the window.

### Changed

- **Code organisation** (nothing changes in game):
  - All of Master Options' Pawn code is in one file, `Pawn.lua`. The shared code modules use no longer knows Pawn;
    the modules that need it ask Master Options' Pawn file.
  - The recommended setup, the same choices on every character and which rows are available moved from the
    window's file to `Settings.lua`.
  - The addon problem checks are one named check each. One that fails no longer stops the others: it shows as a
    problem row instead.

## [2.13.0] - 2026-11-27

### Changed

- **Modules reorganised**, each doing one job (/mo > Modules lists them):
  - **Mastercraft's advice remembered** (new, split from Sell what Mastercraft says to vendor): what Mastercraft
    advises for each item, for the junk coins and the advice icons. The icons now also work with VENDOR selling's
    module turned off.
  - **Mastercraft's junk coin and advice icons in bags** (new, split from the same): Baganator's "Mastercraft" junk
    coin, the advice icons, and GearMatic's badges kept off while they show.
  - **Dungeon Journal's Show on Map as an OpenMap pin** (new, split from Dungeon Journal on OpenMap's map, now
    "Dungeon Journal's map inside dungeons").
  - The module list's titles, tips and versions are now kept in one place.
- **One reader for Mastercraft's tooltip.** Mastercraft's advice was read separately by the selling, keep and
  bank modules, each its own way. Now one reader serves all three, once per tooltip.

### Fixed

- With Mastercraft's tooltip lines turned off (its Settings > Modules), every hover made Master Options forget what
  Mastercraft had said about that item.
- An item you track in Mastercraft now counts as KEEP for selling and the bag icons (the bank module already knew).

### Performance

- **DeleteCheapestItem protection** asks Pawn and GearMatic only about gear it hasn't seen yet. Before, it asked
  about every piece on every bag update while looting.
- **Baganator redraws ask much less of each bag slot:**
  - the junk coin checks Mastercraft's advice first and reuses the slot data Baganator already has
  - the Pawn / GearMatic keep check is cached until your bags, gear, level or talents change
  - CheapUpgrades' badges are cached until CheapUpgrades re-evaluates
  - Mastercraft's tracker list is read once per change, not per slot
- **Bags redraw once** when several modules change things at once, and once at the end of the background advice
  reads (not after every batch).
- **Shortest Path:** its journey pin check no longer walks OpenMap's pin list every frame, and the world map's
  pins are no longer listed twice a second. The minimap goal waits for a journey instead of checking once a second.
- **Smaller savings:**
  - the `/mo` window refreshes only the rows on screen, and nothing while it's closed
  - the minimap button's tooltip counts problems once per 10 s
  - Dungeon Journal's loot marks ignore item-info events while its window is closed
  - addon whisper bursts are recorded once
  - the dungeon chooser listens for clicks only while it's open
  - another addon's error spam no longer makes Master Options read a call stack for every error

## [2.12.6] - 2026-11-27

### Fixed

- A dungeon opened from its entrance still showed the zone's story (2.12.5 only caught a quick click). On OpenMap's
  map every click picks the zone under it in Spoken Places, the entrance click too, and so does a click anywhere on
  Dungeon Journal's map, which covers that zone. While that map is up, the story we showed (the dungeon's, or the
  boss's you clicked) now goes back after any such pick.

### Added

- `/mo story`: what happened the last time Dungeon Journal's map went up on the world map. It shows the dungeon,
  Spoken's instance for it, the map, and whether a story was shown.

## [2.12.5] - 2026-11-27

### Fixed

- Clicking a dungeon entrance on OpenMap's map showed the story of the zone you clicked in, not the dungeon's. The
  same click also picks that zone's story in Spoken Places, after the dungeon's went up. The dungeon's story is now
  put back.
- The dungeon map opened by an entrance click stayed on top when you navigated the world map with its navigation
  bar (or opened another zone). It now closes when the world map moves to another map.

## [2.12.4] - 2026-11-27

### Fixed

- Opening a dungeon's map from Dungeon Journal didn't always bring up that dungeon's story in Spoken's map panel.
  The zone's story (or none) showed instead. Spoken Places drops a story put up from outside when the world map
  changes, which happens while Dungeon Journal opens a dungeon, and Master Options still counted that story as
  showing. After a map change it's now put back while Dungeon Journal's map is up.

## [2.12.3] - 2026-11-27

### Fixed

- GearMatic's badges still came back next to Mastercraft's advice icons. 2.12.1 and 2.12.2 turned them off only when
  the advice row was switched on, but Baganator had already switched the icons on by itself, so that never ran. Now,
  at every login while the advice icons show, GearMatic's vendor $, auction price tag and disenchant marker are
  turned off.

## [2.12.2] - 2026-11-27

### Fixed

- Double icons in the bags came back a while after a reload. Besides its vendor $, GearMatic has an auction-house
  price tag and a disenchant marker, which appear once it has worked out prices. **Mastercraft advice in bags** now
  turns all three off, also with this update.

## [2.12.1] - 2026-11-27

### Changed

- One verdict per bag slot: **Mastercraft advice in bags** turns GearMatic's vendor badge off. That happens with this
  update too, and turning the badge back on takes the advice icons away. The VENDOR bag isn't shown where the junk
  coin already says the item goes at the next vendor.

## [2.12.0] - 2026-11-27

### Added

- **Mastercraft advice in bags** (Bags, Baganator): Mastercraft's advice as an icon in the top-right corner of each
  bag slot. A green tick means KEEP (also "keep some for a guide"), the vendor's bag means VENDOR, the auctioneer
  means AUCTION, and the disenchant icon means DISENCHANT. The advice is learned from item tooltips, and new items
  are read in the background, now even with VENDOR selling off.
- **Never-sell lock in bags** (Bags, Baganator): a lock on every item on the never-sell list. It's first in the
  top-right corner, so it wins over GearMatic's skull and the advice icon.
- Both icons can also be moved or turned off in Baganator's own icon settings.

## [2.11.1] - 2026-11-27

### Fixed

- Questie's "A frame is lacking the GetIconScale function for resizing!" error when the world map changes zone.
  Questie resizes every icon in its map-pin library, and our recipe vendor and trainer markers live there too. It
  now leaves ours alone (the same kind of fix as 2.9.1's "iconData is nil").

## [2.11.0] - 2026-11-27

### Added

- **Grey out junk in bags** (Bags, Baganator), recommended and switched on with this update: every item with the
  junk coin shows in grey, so what the next vendor visit sells (also what Mastercraft says to VENDOR) stands out.
  Baganator's own "Grey out junk" setting. Takes effect after a `/reload`.

## [2.10.4] - 2026-11-27

### Fixed

- **Spare gear Mastercraft says to VENDOR is sold again** (sell mode "Goods and gear"). The off-spec check kept
  anything GearMatic ranked "2nd best" for a spec. But GearMatic ranks only what you own, so a spare pair of
  gloves far worse than the ones you wear counted as "2nd best" just for being the only other pair. Now only
  "best for one of your specs" keeps a piece (a bag piece that beats what you wear is an upgrade, still kept).
  The same check also protects gear from DeleteCheapestItem and GearMatic's own sell pass.
- A GearMatic upgrade only for an alt no longer keeps a **soulbound** piece: it can't be sent to them.
  Account-bound pieces still stay.

## [2.10.3] - 2026-11-27

### Changed

- **`/mo vendor`** says which rule keeps a piece of gear: a GearMatic loadout, Pawn, GearMatic's best / 2nd best for
  one of your specs, a GearMatic upgrade for you or an alt, best in slot, or an equipment set.

## [2.10.2] - 2026-11-27

### Added

- **`/mo vendor`**: lists every item in your bags that Mastercraft says to VENDOR, and for each one whether it
  will be sold at the next vendor or the rule that stops it (gear while the sell mode is Goods, the never-sell
  list, kept for a guide, no vendor price, no junk seller...). It also says who sells your junk and which junk
  coin Baganator uses. It only reports and never sells anything.

## [2.10.1] - 2026-11-27

### Added

- **Move Shortest Path's arrow** (Routes and waypoints), and `/mo arrow`: unlocks ShortestPathForever's direction
  arrow to drag anywhere (Shift-drag or the arrow keys nudge it, right-click puts it back), and locks it again,
  click-through, where you left it. The same switch as ShortestPathForever's own "Move the arrow".

## [2.10.0] - 2026-11-27

### Changed

- **One trip, one pin** (ShortestPathForever with OpenMap). However a trip starts - Shift-click on the map, a pin
  you follow in OpenMap, Dungeon Journal's Show on Map, a quest or recipe waypoint - it now looks and ends the
  same way:
  - **Placing:** an OpenMap pin marks the destination - OpenMap's own pin when there is one, else a gold one named
    after the journey - on the world map, the minimap and in OpenMap's pin list. ShortestPathForever's own goal
    marker is hidden meanwhile, so one pin marks the spot (at the minimap's rim its marker stays, pointing the
    way; a route's numbered stops stay too).
  - **Clearing:** any end - arriving, clearing it in ShortestPathForever, stopping it in OpenMap, a new journey
    replacing it - takes the pin away and OpenMap stops following it. A pin you wrote a note on stays.
  - Before, quest waypoints and Shift-click trips had no OpenMap pin, and a pin stayed (still followed) after you
    arrived or started another trip.

## [2.9.3] - 2026-11-27

### Changed

- **Minimap coordinates on the other edge say why.** When your minimap is right at the top of the screen, a tab
  "Top" would stick off it, so it goes under the minimap instead - as before, but the setting gave no sign of it.
  Its row in /mo now says "On the bottom edge now: no room above your minimap", and the tooltip explains it. Move
  the minimap a little away from the screen's edge to have it where you picked.

## [2.9.2] - 2026-11-27

### Fixed

- **The section list ran out of the /mo window.** With 2.9.0's sections it was taller than the window, and the
  last ones (Modules, Thanks) lay over the buttons below. The rows now fit the window, and if they ever don't, the
  list scrolls with the mouse wheel, keeping the section you picked in sight.
- **"No player named ... is currently playing" lines you didn't cause.** Addons talk to each other's copies with
  hidden whispers (OpenMap's map sharing, Questie's sync, Mastercraft's crafter search, Details); one to someone who
  just logged off makes the server print that line in your chat. New module **Chat / AddonWhispers** hides it -
  never for a whisper you typed yourself. `/mo whispers` lists which addon whispered whom.

## [2.9.1] - 2026-11-27

### Fixed

- **Questie's "iconData is nil! ... Aborting!" errors in chat** when you hovered a Questie icon on the map or
  minimap. Master Options' pattern vendor, trainer and drop markers (Mastercraft + Questie) share Questie's map
  pin library, and Questie checks every pin in it as if it were its own. Questie now passes ours by; they still
  show on the world map, OpenMap's map and the minimap.

## [2.9.0] - 2026-11-27

### Added

- **Spoken_Bosses' stories on Dungeon Journal's map.** When Dungeon Journal's map of a dungeon is on the world
  map (Map inside dungeons, Dungeon entrance click), Spoken_Bosses tells that dungeon's story beside it, and a
  boss's story when you click the boss. It used to know only OpenMap's and Leatrix Maps' dungeon views.

- **Pick who does it, for maps and routes** (where two addons both did it, each showed twice):
  - **Flight masters:** OpenMap or Questie.
  - **World map coordinates:** OpenMap, Questie or off.
  - **Town NPC icons:** a third choice, OpenMap on the world map with the game's tracking on the minimap.
  - **Minimap pins from:** OpenMap_MiniMap's gathered spots counted as a third source (one herb had three pins).
  - **Routes and waypoints** (ShortestPathForever): Navigation arrow (its arrow or the game's marker only),
    Arrow text (distance, time or both), Quest and recipe waypoints (a Shortest Path journey or the game's
    waypoint, for Questie, Mastercraft and WhatsTraining).
  - **Minimap buttons** (OpenMap_MiniMap): on mouse-over, round the edge, or in a tray.

- **Gathering pin size:** one size (Small / Medium / Large) for herb and ore pins on the world map and the
  minimap, whether Mastercraft or OpenMap_Tweaks draws them (Mastercraft's were bigger).

### Changed

- **One look:** the recipe map's markers are drawn in Questie's style and at Questie's town icon size (a
  trainer with its profession's icon, a vendor with a pattern on it, a drop with Questie's loot icon), with a
  soft gold glow for "for you". The dungeon chooser on OpenMap's map is a small /mo-style window.
- **Modules are plain options.** Each has a name that says what it does, its explanation and the addons it
  needs right under it (a missing one in red), and is greyed out while one of them isn't loaded. They're in
  four sections: maps, gear, selling and more. Seven newer modules had no on / off switch at all: they have
  one now (Farming tours, Recipe map markers, Upgrade marks in Dungeon Journal's loot, Keep your best gear for
  every spec, CheapUpgrades uses GearMatic's stat weights, Spoken's stories, Clearing a journey clears its pin).
- The minimap's zone bar and coordinates tab have the same header as the /mo window (and Details' title bar)
  while the action bar border is on.

### Fixed

- "Where an item drops (tooltip)" offers Dungeon Journal and All again (only addon names were listed).
- **Recipe map markers show.** They never did: Questie keeps its own copy of the map-pin library, which Master
  Options didn't look for.
- A farming tour no longer takes your route back at the next zone line after you followed a pin or a quest target
  (it starts in a new zone only in place of its own tour, or when no journey is under way).
- Minimap coordinates come back (the game's own line) when OpenMap_MiniMap's look is off or gives way to another
  minimap addon; they were hidden with no tab.
- The minimap's coordinates tab goes under the map when it would leave the top of the screen.
- ShortestPathForever's goal on the minimap hides with its route while you drag OpenMap_MiniMap's map.
- Dungeon Journal's and ShortestPathForever's clearing finds the OpenMap pin you followed even after the journey
  moved the game's waypoint along the way.
- Less work in fights with the world map open: OpenMap's stitched map isn't refreshed whole for gathering pins.
- The Minimap row also turns BetterBlizzFrames' "Hide minimap in arena" off for OpenMap_MiniMap.
- Clearing ShortestPathForever's journey to an OpenMap pin you followed clears the pin too: OpenMap no longer
  keeps following it, and the pin goes from the map (one you wrote a note on stays, no longer followed).
- The minimap's action bar border fits the map on both sides: no gap left of the map, and the zone bar's
  calendar no longer runs under the border on the right.

## [2.8.1] - 2026-11-27

### Added

- **/mo > Thanks:** the authors of every addon Master Options works with, the libraries it uses and the data
  behind GearMatic, CheapUpgrades and Mastercraft. The game's Options page (Options > AddOns > Master Options)
  has a Thanks button that opens it.
- Master Options' version and author in the /mo window's title, at the top of the Options page and in the
  minimap button's tooltip.

### Changed

- The addon list shows Master Options' author (DMNerd) and its new one-line description.
- Released under the MIT license.

## [2.8.0] - 2026-11-27

### Added

- **Farming tours from Mastercraft.** Start farming in Mastercraft and ShortestPathForever walks you through this
  zone's herbs and veins worth gathering for you (Mastercraft's own nodes and its "Which nodes" rule), nearest
  first, and stops when you do. ShortestPathForever's own farming tour needs GatherMate2; this one doesn't.
  `/mo farm` starts one without Mastercraft's session (`/mo farm herbs`, `ores`, `stop`).
- **Recipe map.** Markers on the world map and minimap:
  - vendors selling a pattern, recipe, plans, formula, schematic, manual, design or camp blueprint for a recipe
    you haven't learned;
  - creatures and chests that drop one, with GearMatic's WoW Forever drop chance (specific drops only - world
    drops aren't marked);
  - your profession's trainers once you're near your skill cap and can train the next rank.
  From Mastercraft's list of your recipes and QuestieDB. A pattern's own required skill isn't known: check its
  tooltip at the vendor.
- **Problems page:** BetterBetterBlizzPlates made for a different BetterBlizzPlates version (its window stays
  closed); QuestieDB turned off, missing, or without the data Questie needs (with an Enable button).
- **"Where an item drops (tooltip)"** now includes Mastercraft's material sources line: GearMatic, Dungeon
  Journal, Mastercraft, All or Off.

### Changed

- Smoother in busy places: the recipe map only redraws when something it shows changed (not on every weapon
  skill point) and waits out fights; Dungeon Journal's loot marks do nothing while the journal is closed;
  OpenMap's gathering pins no longer scan your tracking every frame.

## [2.7.0] - 2026-11-27

### Added

- **Upgrade marks in Dungeon Journal's loot.** Every item row shows an upgrade arrow and its size ("+23%"), and
  GearMatic's skull on what's best in slot for you - by Pawn with Pawn Forever, otherwise GearMatic with
  CheapUpgrades' size. A cog marks loot your Mastercraft guides need.
- **"Where an item drops (tooltip)":** GearMatic's drop chance line, Dungeon Journal's boss or quest line, or both.
- **"Chat lines only you see":** turns off (and back on) every addon's notices in your own chat - GearMatic's
  equip lines and reminders, CheapUpgrades' upgrade alert, Mastercraft's junk and repair summaries, Questie's
  own lines, Auctionator's auction log, Dungeon Journal's notices.

## [2.6.0] - 2026-11-27

### Added

- **Works without Pawn.** Everything that used Pawn falls back to GearMatic; Pawn stays a choice when it's
  installed. One rule picks who judges upgrades everywhere: Pawn with Pawn Forever, otherwise GearMatic.
- **Off-spec gear kept without Pawn:** gear that is your best or second-best for any of your specs in GearMatic
  isn't sold (by Master Options or GearMatic) or offered by DeleteCheapestItem.
- **CheapUpgrades uses GearMatic's stat weights** (a "GearMatic" weights profile per spec, kept up to date).
- **Bag icon size:** one size (Large / Medium / Small) for every icon on Baganator's bag slots, whichever addon
  adds it. Also: GearMatic's best-in-slot skull in bags on or off, and its vendor badge ($, coin or off).
- **Annoying mode:** turns off everything that posts in chat as you for others to see - GearMatic's upgrade
  posts and emotes, Questie's group announcements, Mastercraft's !who whispers - and back on as it was.
  Recommended off.
- **Problems page:** GearMatic's coin vendor badge next to Baganator's junk coin.

## [2.5.2] - 2026-11-26

Not released on its own: part of 2.6.0.

### Changed

- Lighter bag scan for DeleteCheapestItem protection and a lighter never-sell sync.
- OpenMap's gathering pin check and the minimap coordinates do less work while you stand still.

### Added

- **Problems page:** the old "local patch" addons (OpenMapTweaks_Mastercraft, CheapUpgrades_Baganator,
  Mastercraft_Baganator) are named as replaced by Master Options' modules.

## [2.5.1] - 2026-11-26

### Fixed

- Following GearMatic's spec no longer drops the protection of your off-spec gear from selling and deleting.

## [2.5.0] - 2026-11-26

### Added

- **"Spec for Pawn and CheapUpgrades": Follow GearMatic.** Pawn shows only your current spec's scale, and
  CheapUpgrades follows the same spec - at login, on a talent change and on GearMatic's Cat / Bear switch.

## [2.4.0] - 2026-11-26

### Added

- **Dungeon entrance click:** what clicking an OpenMap dungeon entrance opens - Dungeon Journal's map, its
  journal page, or OpenMap's map.
- **Town NPC icons:** OpenMap's world-map townsfolk as a third choice next to Questie and the game's tracking.
- **GearMatic sell guard:** GearMatic's own selling keeps the never-sell list, materials your Mastercraft guides
  need, and gear Pawn calls an upgrade or your best.

## [2.3.2] - 2026-11-25

### Fixed

- Map inside dungeons keeps everything OpenMap's own dungeon handling does (Zephras Isle's map, the dungeon
  card, quest log docking and more).
- Baganator's "Greys only" junk coins and "Off" upgrade arrows stay that way after a reload.
- GearMatic's "Upgrade % per spec" line is its item tooltip line.
- Vendor selling and DeleteCheapestItem also keep gear Pawn says is already your best or second-best.
- DeleteCheapestItem 1.9's list migration isn't read as items you removed.

## [2.3.1] - 2026-11-25

### Fixed

- Dragging an item onto the Never sell box adds it.

## [2.3.0] - 2026-11-25

### Added

- **/mo > Never sell:** the shared never-sell list, with each item's icon and tooltip; add by shift-click, drag or
  item ID, remove per item.

## [2.2.0] - 2026-11-25

### Added

- **One never-sell list** for GearMatic, Mastercraft and DeleteCheapestItem, kept the same in all three both ways.
  `/mo never <item>`, `/mo never remove <item>`, `/mo never`.

## [2.1.1] - 2026-11-25

### Fixed

- OpenMap_Tweaks' gathering pins on the normal world map (an error with OpenMap's stitched map off).

## [2.1.0] - 2026-11-25

### Added

- Rows for the fishing bobber mark (Sparkles_Forever or Mastercraft), the quest reward marker (Pawn or GearMatic)
  and the minimap (OpenMap_MiniMap or BetterBlizzFrames' classic one).
- Module ShortestPathForever / OpenMapMiniMap: the journey goal stays visible on OpenMap's painted minimap.
- **Problems page:** Pawn without Pawn Forever; Sparkles settings that clash with Mastercraft.

### Changed

- Works with Mastercraft 2.1.2, OpenMap_Tweaks 1.5.4 and CheapUpgrades 0.18.11 (the node filter reaches OpenMap's
  stitched map, Mastercraft's Settings > Modules are followed, and more).

## [2.0.0] - 2026-11-25

### Added

- **Master Options:** one window (`/mo`) for the settings that overlap between your addons, and modules that make
  them work together (until now separate `MasterOptions_<Addon>_<Addon>` addons). Each module runs only when the
  addons it works with are loaded.

[Unreleased]: https://github.com/DMNerd/MasterOptions/compare/v2.38.0...HEAD
[2.38.0]: https://github.com/DMNerd/MasterOptions/compare/v2.37.0...v2.38.0
[2.37.0]: https://github.com/DMNerd/MasterOptions/compare/v2.36.0...v2.37.0
[2.36.0]: https://github.com/DMNerd/MasterOptions/compare/v2.35.0...v2.36.0
[2.35.0]: https://github.com/DMNerd/MasterOptions/compare/v2.34.0...v2.35.0
[2.34.0]: https://github.com/DMNerd/MasterOptions/compare/v2.33.0...v2.34.0
[2.33.0]: https://github.com/DMNerd/MasterOptions/compare/v2.32.1...v2.33.0
[2.32.1]: https://github.com/DMNerd/MasterOptions/compare/v2.32.0...v2.32.1
[2.32.0]: https://github.com/DMNerd/MasterOptions/compare/v2.31.0...v2.32.0
[2.31.0]: https://github.com/DMNerd/MasterOptions/compare/v2.30.0...v2.31.0
[2.30.0]: https://github.com/DMNerd/MasterOptions/compare/v2.29.0...v2.30.0
[2.29.0]: https://github.com/DMNerd/MasterOptions/compare/v2.28.0...v2.29.0
[2.28.0]: https://github.com/DMNerd/MasterOptions/compare/v2.27.0...v2.28.0
[2.27.0]: https://github.com/DMNerd/MasterOptions/compare/v2.26.0...v2.27.0
[2.26.0]: https://github.com/DMNerd/MasterOptions/compare/v2.25.0...v2.26.0
[2.25.0]: https://github.com/DMNerd/MasterOptions/compare/v2.24.0...v2.25.0
[2.24.0]: https://github.com/DMNerd/MasterOptions/compare/v2.23.0...v2.24.0
[2.23.0]: https://github.com/DMNerd/MasterOptions/compare/v2.22.0...v2.23.0
[2.22.0]: https://github.com/DMNerd/MasterOptions/compare/v2.21.0...v2.22.0
[2.21.0]: https://github.com/DMNerd/MasterOptions/compare/v2.20.0...v2.21.0
[2.20.0]: https://github.com/DMNerd/MasterOptions/compare/v2.19.0...v2.20.0
[2.19.0]: https://github.com/DMNerd/MasterOptions/compare/v2.18.0...v2.19.0
[2.18.0]: https://github.com/DMNerd/MasterOptions/compare/v2.17.0...v2.18.0
[2.17.0]: https://github.com/DMNerd/MasterOptions/compare/v2.16.0...v2.17.0
[2.16.0]: https://github.com/DMNerd/MasterOptions/compare/v2.15.2...v2.16.0
[2.15.2]: https://github.com/DMNerd/MasterOptions/compare/v2.15.1...v2.15.2
[2.15.1]: https://github.com/DMNerd/MasterOptions/compare/v2.15.0...v2.15.1
[2.15.0]: https://github.com/DMNerd/MasterOptions/compare/v2.14.1...v2.15.0
[2.14.1]: https://github.com/DMNerd/MasterOptions/compare/v2.14.0...v2.14.1
[2.14.0]: https://github.com/DMNerd/MasterOptions/compare/v2.13.0...v2.14.0
[2.13.0]: https://github.com/DMNerd/MasterOptions/compare/v2.12.6...v2.13.0
[2.12.6]: https://github.com/DMNerd/MasterOptions/compare/v2.12.5...v2.12.6
[2.12.5]: https://github.com/DMNerd/MasterOptions/compare/v2.12.4...v2.12.5
[2.12.4]: https://github.com/DMNerd/MasterOptions/compare/v2.12.3...v2.12.4
[2.12.3]: https://github.com/DMNerd/MasterOptions/compare/v2.12.2...v2.12.3
[2.12.2]: https://github.com/DMNerd/MasterOptions/compare/v2.12.1...v2.12.2
[2.12.1]: https://github.com/DMNerd/MasterOptions/compare/v2.12.0...v2.12.1
[2.12.0]: https://github.com/DMNerd/MasterOptions/compare/v2.11.1...v2.12.0
[2.11.1]: https://github.com/DMNerd/MasterOptions/compare/v2.11.0...v2.11.1
[2.11.0]: https://github.com/DMNerd/MasterOptions/compare/v2.10.4...v2.11.0
[2.10.4]: https://github.com/DMNerd/MasterOptions/compare/v2.10.3...v2.10.4
[2.10.3]: https://github.com/DMNerd/MasterOptions/compare/v2.10.2...v2.10.3
[2.10.2]: https://github.com/DMNerd/MasterOptions/compare/v2.10.1...v2.10.2
[2.10.1]: https://github.com/DMNerd/MasterOptions/compare/v2.10.0...v2.10.1
[2.10.0]: https://github.com/DMNerd/MasterOptions/compare/v2.9.3...v2.10.0
[2.9.3]: https://github.com/DMNerd/MasterOptions/compare/v2.9.2...v2.9.3
[2.9.2]: https://github.com/DMNerd/MasterOptions/compare/v2.9.1...v2.9.2
[2.9.1]: https://github.com/DMNerd/MasterOptions/compare/v2.9.0...v2.9.1
[2.9.0]: https://github.com/DMNerd/MasterOptions/compare/v2.8.1...v2.9.0
[2.8.1]: https://github.com/DMNerd/MasterOptions/compare/v2.8.0...v2.8.1
[2.8.0]: https://github.com/DMNerd/MasterOptions/compare/v2.7.0...v2.8.0
[2.7.0]: https://github.com/DMNerd/MasterOptions/compare/v2.6.0...v2.7.0
[2.6.0]: https://github.com/DMNerd/MasterOptions/compare/v2.5.1...v2.6.0
[2.5.2]: https://github.com/DMNerd/MasterOptions/compare/v2.5.1...v2.6.0
[2.5.1]: https://github.com/DMNerd/MasterOptions/compare/v2.5.0...v2.5.1
[2.5.0]: https://github.com/DMNerd/MasterOptions/compare/v2.4.0...v2.5.0
[2.4.0]: https://github.com/DMNerd/MasterOptions/compare/v2.3.2...v2.4.0
[2.3.2]: https://github.com/DMNerd/MasterOptions/compare/v2.3.1...v2.3.2
[2.3.1]: https://github.com/DMNerd/MasterOptions/compare/v2.3.0...v2.3.1
[2.3.0]: https://github.com/DMNerd/MasterOptions/compare/v2.2.0...v2.3.0
[2.2.0]: https://github.com/DMNerd/MasterOptions/compare/v2.1.1...v2.2.0
[2.1.1]: https://github.com/DMNerd/MasterOptions/compare/v2.1.0...v2.1.1
[2.1.0]: https://github.com/DMNerd/MasterOptions/compare/v2.0.0...v2.1.0
[2.0.0]: https://github.com/DMNerd/MasterOptions/releases/tag/v2.0.0
