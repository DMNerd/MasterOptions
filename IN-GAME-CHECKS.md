# In-game checks

What the sandbox tests can't confirm: how it looks, and how it behaves with the real addons and the real server.
Go through **Waiting** before a release (deploy with `pwsh scripts/deploy.ps1`, then `/reload`), tick what works,
and move it to **Confirmed** with the version. Something that doesn't work goes back to the code, not into a release.

The standing checks after any update are in [UPDATING.md](UPDATING.md), step 4.

## Waiting

Unreleased: nothing yet.

Released, not confirmed yet:

2.38.0:

- WoW Forever minimap: /mo > Style > Minimap look: WoW Forever, reload: the bronze ring, zone bar above, the game's
  coordinates line. Then Action bar, reload: square with our frame again. WoW classic: as before.
  UI style: Blizzard bronze (picked again from another style) gives the bronze minimap after the reload.
- OpenMap MiniMap 2: with a named profile picked on its Profiles page, /mo > Style > Minimap look shows and changes that
  profile's look (after the reload).

2.37.0 (new files: restart the game, not just /reload):

- Best macros: /macro, this character's tab, shows MO Potion, MO Food (MO Drink and MO Mana with a mana bar, MO Bandage
  with bandages) with your best one's icon. Buy a better potion: MO Potion's icon changes. Use the last one: the macro stays,
  count 0. Rogue: MO Lockbox opens a locked box in your bags (Pick Lock, then click the box). Delete one: not back
  until `/mo macros`, which lists what each uses.
- Legacy route: in a zone with Legacy objectives, `/mo legacy`: a numbered journey; do one, it comes off; the next join.
- Farming spots: start a FarmLog session, farm a few minutes, stop it; `/mo farm` lists the zone with [Go], which
  takes you back there.
- Cheap Upgrades on the rogue: the Field Researcher's Loop is no longer an upgrade over the Pyrewood Signet Ring (as
  GearMatic says); its weights in Cheap Upgrades show Agility at 1.
- Minimap button menu: right-click Master Options' button: the routes (Explore, Legacy, dungeon quests, library books)
  as boxes, Back to where you farmed with your zones, Way to the Fishing trainer, Open, Hide. Tick Explore: the journey
  starts; right-click again: it's ticked; untick: it stops. With the OpenMap_MiniMap tray the button there does the same.
- Trainer stars: at your class trainer, your spec's spells gold, armour/cures and the like silver, off-spec blue. A spell
  a talent of yours improves (rogue: Improved Eviscerate, Dirty Deeds) gold, its tooltip "your talent ... uses it".
- Price age: at the auction house, Cheap Consumables' and Pattern Market's "Prices: ..." line is green after a scan and
  yellow "old: scan again" once older than Crafter's Journal's /cj options > Auction house setting.

2.36.0:

- [ ] **Librarian beside Questie's ?**: carry a library book, then look at its librarian on the world map and on the minimap.
      The book icon sits up and to the right of the librarian, and Questie's ? on them shows whole. Hover and click the book
      icon: its tooltip and the way there as before.
- [ ] **UI style leaves the unit frames**: /mo > Style > Unit frames and Cast bars on Blizzard, `/reload`: the player and target
      frames are the game's own again, whole (bars with their dark background, no world showing through). Pick UI style >
      WoW classic, then Blizzard bronze, `/reload` after each: Unit frames and Cast bars still say Blizzard, and the frames
      look the same.
- [ ] **OpenMap or Legacy Forever**: after the login, /mo > Maps > Dungeon entrance icons says OpenMap. Open the map on a zone
      with a dungeon (Westfall): one icon on the entrance, not two. Pick LegacyForever: Legacy's pin there instead, OpenMap's
      gone. Places left to explore: pick OpenMap, then LegacyForever, then Off, reopening the map each time: only that addon's
      marks of unexplored places show (OpenMap's outlines and pins, or Legacy's shading). No Lua error.
- [ ] **FarmLog's bar in classic grey**: with Style > Addon windows on Classic grey, fold FarmLog's panel (/farm): the bar's
      border is grey, not gold. Their own: gold again at once. Also check FarmLog's panel and Zones window have a grey frame
      (Style > Game windows).
- [ ] **Pick up all** (needs a game restart, a new file): track two dungeons in Dungeon Journal. Pick up all shows beside the Track
      button. Click it: chat names how many quests and givers, and a Shortest Path journey starts. Each giver is where the quest is
      offered. Accept a giver's quests: within a second or two the journey goes on to the next. `/mo djquests stop` ends it.
- [ ] **Matching minimap buttons** (needs a game restart, new file): point at the minimap: every button has the same gold ring, the icon
      in its middle with no square corners and no gap (look at DeleteCheapestItem, Spoken, Crafter's Journal, Sparkles and CheapUpgrades).
      The gear, GearMatic's armour and Questie's ! aren't cut off. Click, right-click and drag one. /mo > Style > Minimap button style on
      Each addon's own: as before at once, and back again with Matching.
- [ ] **UI style: Blizzard bronze**: /mo > Style > UI style says WoW classic (not Mixed). Pick Blizzard bronze: the /mo window turns
      bronze at once, with its title readable, the close button clickable and nothing under the border. After a `/reload` the
      action bars, cast bars, DeleteCheapestItem and Spoken are bronze, and Details' bars have the game's font.
- [ ] **...and back**: pick WoW classic: the /mo window is grey at once, the rest after a `/reload`. `/mo errors` has the same frame.
- [ ] **Style > Game windows** (needs a game restart, new file): Classic grey: the character window, spellbook, merchant, OpenMap and the
      bags lose the bronze at once, also windows opened for the first time after it. Tooltips and gold dialog borders are as they
      were. Bronze: back at once. Open the same windows in combat: no "action blocked" message.
- [ ] **Style > Addon windows: Classic grey**: open Dungeon Journal, Crafter's Journal (and a page in it), a flight master's map,
      the Forever Fishing journal and Sparkles' options: grey borders, no gold or bronze edges; the selected row and the one
      under the mouse still stand out; text and icons keep their colours. Their own: back at once, also in a window opened after.
      After a `/reload`: Forever Fishing's fishing bar has a grey border and grey surfaces (the status stripe keeps its colour),
      and GearMatic's options, Drop Map and Gear Map have a grey frame, not bronze.
- [ ] **Forever Fishing icons** (needs a game restart, new file): open the fishing bar: the tool row shows a fishing pole, a
      Shiny Bauble (or your lure's icon), a bag, Cooking, a book and a gear, the bar the Fishing icon; icons cut like action
      buttons (no doubled border). Sell your rod / lures: the purchase icons are game icons too. Module off + reload: its own.
      The bar: dark dialog background, no navy or teal stripe, the fish in a slot, the key in a red button (pressed while
      held), gold key text, red when no key is set; clicking it still asks for a key.
- [ ] **Gear slots** (needs a game restart, new file): open the character window: each slot's item level at the bottom, in the
      item's colour; GearMatic's skull still in the top right. Wear something down (or look at a damaged item): a bar on the slot's
      left edge, shorter and yellow / red as it wears. Inspect someone: their item levels, after a moment for gear not seen before.
      /mo > Upgrade markers > Gear slots show: Item level / Durability / Nothing change it at once.
      The header: "Level NN Race Class  iLvl NN", the number changing as you swap gear; GearMatic's arrows to an alt: the alt's
      own line, no iLvl.
- [ ] **The WoW classic preset**: after a `/reload` the unit frames and cast bars are the classic ones and sit where they should (target of
      target, target's cast bar). Set Unit frames back to Blizzard: UI style still says WoW classic, also after a `/reload`.
- [ ] **One row alone**: Style > Spoken window, Chattynator windows and Vendor window on something else: it shows in that addon.

2.35.0:

- [ ] **For you in Cheap Consumables**: the first button of the second row; everything in that row still fits beside "Prices: ...". On the
      rogue: "For you: Combat Rogue" over the list, buff food and an elixir with Agility or attack power, an Instant and a Deadly
      Poison of the highest rank you can use, Thistle Tea, arrows, no sharpening stone. The last column is how many you have.
- [ ] **Restock everything you keep**: with fewer bandages or Thistle Tea than you keep (and once half of it carried), `/mo restock`: within
      a few seconds chat says what's on Auctionator's list "Consumables", what's in the bank, what to buy from a vendor and to make.
      The numbers fit your bags and bank, and Auctionator's Shopping tab finds each item. The running low line ends with
      [Restock list], and a click does the same.
- [ ] **Dead keys**: /mo > Problems names the key still bound to LFG - How It Should Be (and Pawn's two). Click Rebind: the key
      opens its window, also after a /reload. Free it: the row goes.
- [ ] **One quest icon on the target**: after the restart and one /reload, target a mob a quest needs: one icon on its frame.
- [ ] **Choices that aren't recommended**: /mo > Style > Minimap look on Action bar, /reload twice: still the action bar frame. Bags > GearMatic
      vendor badge on Gold $, /reload twice: still on. Vendor and bank > Repair waits for upgrades off: the tick stays off.
- [ ] **GearMatic's travel steps stay quiet**: Annoying mode off, in GearMatic's Drop Map click the map icon of something a flight away,
      then take the flight: the arrow follows the steps, no "GearMatic: Fly to ..." in party chat or as an emote.
- [ ] **Reagent Economy detected**: on a character with the perk, /mo > Vendor and bank > Legacy perk Reagent Economy on Detect:
      poisons in Cheap Consumables > Class say "free", and at a vendor Extended Vendor's Restock list has 2 Flash Powder. On one
      without it: no "free", 20 Flash Powder. (If not: pick "I have it", and tell Claude.)
- [ ] **The next Fishing rank** (needs a game restart, new files): `/mo fishing` says your skill as on Forever Fishing's button and
      what the next rank needs. When it can be learned: a chat line a few seconds after login, not again after a /reload, and
      [Take me there] starts a journey to a trainer who teaches it.
- [ ] **Shift-click on a Questie icon** (needs the restart too): on a yellow ! on the world map and on the minimap a journey starts and
      Questie doesn't ask to hide the quest; Alt-Shift-click asks, and starts no journey.
- [ ] **Stars at the class trainer** (needs the restart too): the star sits on the corner of the spell's icon, stays right while you
      scroll and after you train something; the tooltip names your spec. On the rogue, Combat: Sinister Strike, Eviscerate and Slice
      and Dice have one, Expose Armor and Pick Pocket don't. With an off-spec, blue ones too.
- [ ] **Poisons really free**: with the perk, make a poison with none of its reagents in your bags.

2.34.0:

- [ ] **Running low** (needs a game restart, a new file): carry at least half your keep number of something (10 Thistle Tea), close a
      vendor, use or bank it down to under a quarter, leave the city and come back: a chat line names it, with what's in the bank.
- [ ] **Keep how many, and sorting**: set GearMatic's Keep how many on an item you carry several stacks of and that it would sell:
      sorting the bags in Baganator ends, and none of its stacks has the junk coin.
- [ ] **Elixirs in Cheap Consumables**: elixirs, flasks and scrolls in one list, the ones with your spec's main stats first, water
      breathing and the like last with "no stats". The kind is under each name.
- [ ] **First aid and Class in Cheap Consumables**: eleven buttons in one row inside the window, no name cut off. First aid:
      bandages, then cures. Class: Thistle Tea on a rogue. An item you know the recipe for says "you make it" or
      "making it: ...", and its tooltip lists the reagents. Ctrl-click: they're on Crafter's Journal's shopping list.
- [ ] **Bandages and Thistle Tea kept**: their tooltips say they're your best bandages or Rogue consumables. DeleteCheapestItem
      doesn't offer them.
- [ ] **Never-sell list after the optimisation**: put an item on the never-sell list in GearMatic: a few seconds later, out of
      combat, chat says it's on the other addons' lists too.
- [ ] **Junk coin as GearMatic sells**: Baganator's junk on GearMatic: a grey item a quest needs, or one you set a keep amount for in
      GearMatic, has no coin on any of its stacks. Ordinary greys still have it, and at a vendor exactly the ones with a coin are sold.
- [ ] **Shift-click the eye outside your level**: on a dungeon above your level in Dungeon Journal: LFG Forever shows that dungeon
      picked and lists only its groups. After a /reload LFG Forever has your own earlier pick again.
- [ ] **A Questie link in Chattynator**: type a few words, Shift-click a Questie quest link in chat: one link is added, your words
      stay, and the message can be sent.
- [ ] **Fishing without GearMatic alerts** (needs a game restart, a new file): open Forever Fishing so it puts your pole on, then close
      it: no GearMatic banner, chat line or sound, either way. Then put on another weapon: the banner is there as before.
- [ ] **Cheap Disenchants after closing the auction house mid-scan**: Quick scan, close the auction house, open it again: Quick scan
      can be pressed at once.
- [ ] **Sold out**: after an Auctionator quick scan, Cheap Consumables lists only what the auction house still has.
- [ ] **Quest reward with several upgrades**: the one selected has GearMatic's green arrow.
- [ ] **An open route's materials after a skill point**: with a Crafter's Journal route open but not started, gain a skill point
      without opening Crafter's Journal, then /mo vendor at a vendor: the route's materials are still kept. No stutter.
- [ ] **The journey's NPC marked** (needs a game restart, a new file): friendly NPC nameplates off, start a Nearby services journey:
      within 60 yards the nameplates come on, and the NPC has two bouncing arrows. On arrival (about 15 yards) or when
      you clear the journey both are gone. The same for a Questie waypoint to a quest giver. Afterwards BetterBlizzPlates'
      Show Friendly NPC Nameplates is still off, also after a /reload halfway.
- [ ] **The journey's flight on OpenMap Flightmap** (needs a game restart, a new file): start a Shortest Path journey that flies,
      go to the flight master: the map opens with both ends in view, the destination lit and named, the route drawn. Point
      at another flight point and away again: the journey's is back. The same after pointing at a dungeon icon. Without a
      journey: the map as before.
- [ ] **Gear a new level unlocks** (needs a game restart, a new file): level up with an upgrade for that level in your bags: a chat
      line links it with its size a few seconds later, after the fight if you're in one.
- [ ] **Rumi of Gnomeregan in Loch Modan**: an icon on Thelsamar's inn, and the book is upstairs on the table. Once you have it,
      Westfall's icon is gone too.
- [ ] **Library books in a zone**: walk into a zone with a book you're missing: one chat line, not again on the next visit.
      Click [Take me there]: Shortest Path's journey goes through that zone's books. Flying over: nothing until you land.
- [ ] **Portals from a mage**: in a group with a mage of level 40 or higher, Shortest Path's "Ask a mage in my group for portals"
      is on; it's off again when they leave, and with a lower-level mage.
- [ ] **Mark what you can't use in red / track Reals**: both on after logging in; after a /reload Baganator shows unusable
      items in red, and Dungeon Journal's dungeon cards count today's Reals.
- [ ] **Library books: how to get them**: hover a book on the map and on the minimap: "How to get it" fits on the screen and
      wraps. At a book you visit: it's where the text says.
- [ ] **Exploring a zone** (needs a game restart, a new file): in a zone you haven't fully explored, /mo explore: chat says how
      many places are left (the same number as OpenMap's Show places to explore) and Shortest Path shows numbered stops.
      Walk into the first: when the game says it's discovered, the journey goes on to the next. In a city: the zone
      around it. In a zone that's done: it says so. OpenMap's menu > Show > Explore this zone starts and stops it.
- [ ] **The route at far zoom**: on a journey of 1000 yards or more, scroll OpenMap's minimap out past the game's widest zoom:
      the line reaches the map's edge (or the goal) and follows the roads at every step, also with Rotate Minimap on. Scroll
      back in, and drag the map and let go: the line is right again.
- [ ] **Skipping a library book**: /mo books route, then /mo books skip: chat says which book moved, after which one, and what's
      next; Shortest Path leads to that one. Shift-click another book's icon on the map: the same for it. After a /reload
      with the route still there, /mo books skip still works.

2.33.0:

- [ ] **A new character keeps your choices**: turn a setting without "(per char)" off in `/mo`, then log in on a new character
      (or one not played lately): it's still off, and chat doesn't say it changed a long list of settings.
- [ ] **Extended Vendor's Reset**: with items on the never-sell list, reset Extended Vendor's settings: after a few seconds
      `/mo never` still lists them all.
- [ ] **A shared pin stays**: journey to a map pin someone shared with you: it's still on the map when you arrive.
- [ ] **Library books: next reward**: hover a book on the map or in your bags: the reward named fits how many you've handed in,
      and the marks (upgrade, off-spec, level) agree with the item's own tooltip. `/mo books` twice if they're missing at first.
- [ ] **Ammo for the weapon in your bags**: wear a bow and carry a gun GearMatic marks as an upgrade (or the reverse). At a
      vendor with both kinds, Extended Vendor's Restock list has an entry for each.
- [ ] **Ammo after a weapon swap**: swap a bow for a gun and open a vendor that sells arrows only: the arrows are off
      Extended Vendor's Restock list.

2.32.1:

- [ ] **Quest items aren't sold**: with something a quest needs in your bags that a vendor buys, `/mo cjvendor` says "not
      sold: needed for a quest", and it's still there after visiting a vendor.
- [ ] **Vendors still sell the rest**: what `/mo cjvendor` says is sold at the vendor goes, as before.
- [ ] **A roll on gear above your level** says "For level N: can't be judged yet".

2.32.0:

- [ ] **Restock**: at the auction house, Cheap Consumables > Restock: chat lists what's put on Auctionator's list
      "Consumables", and its Shopping tab has it. The buttons in that row still fit their names.
- [ ] **Other characters in the Shopping list**: with a listed material on another character, its row says "N on your
      <class>", in the tab and in the auction house's panel. Hover it: each character is named.
- [ ] **The optimisation pass changed nothing you see**: with the bags open, loot and sell a few items: corner icons and
      junk coins are right on every slot, and categories still sort new items. Add an item to the never-sell list: its
      lock shows and its junk coin goes.
- [ ] **Quest reward for your off-spec**: at a quest with no upgrade for the spec you play but one for your off-spec, that
      one is selected and chat says so. Click another: yours stays.

2.31.0:

- [ ] **Off-spec upgrades in Dungeon Journal**: with an off-spec, open a dungeon: loot that's an upgrade for it only says
      "+N% Resto" in blue, clear of the item's name. Its card has a blue number and the spec's name, the boss list the
      number alone. None of it is gear you can't wear.
- [ ] **The counts fill in**: open Dungeon Journal's dungeon list after logging in: the numbers appear over a few seconds,
      the game doesn't stutter, and they don't change when you open it again.
- [ ] **LFG Forever and Pattern Market, off-spec**: a group says "N upgrades, N for Resto"; Pattern Market > Upgrades has
      "upgrade for your X spec +N%" after your own upgrades.
- [ ] **Keep your best potions**: carry health potions: their tooltip says they're your best health potions, and they
      aren't sold or offered for deletion. Vendor and bank > Keep your best potions: Off frees them.
- [ ] **Crafter's Journal counts your bank**: put some of a started route's material in the bank, then open the route or
      its assistant: "Take Nx ... from the bank" before what's left to buy. Click it away from the bank: the way to a
      banker. Click it at the bank: they come out, and the step goes a moment later.
- [ ] **To Auctionator and the bank**: with a material in the bank, click To Auctionator: Auctionator's list asks for the
      rest only, and chat says how many materials are in your bank.
- [ ] **The bank in Crafter's Journal's Shopping list**: with part of a list's material in the bank, its row asks for the
      rest and says "N in your bank", in the tab and in the panel at the auction house. Take them out: the note goes.
- [ ] **Pattern Market, Ctrl-click**: Ctrl-click a recipe: Crafter's Journal says its materials were added, and its Shopping
      list has them. Again: twice as many. A plain click still opens it in Buy.
- [ ] **Library books on the minimap** (OpenMap MiniMap on): ride to a book you're missing: its icon comes in at the edge
      of the minimap and sits where the book lies, at every zoom. Hover and click it. Zoom right out and drag the map: it
      doesn't end up in the wrong place. Pick the book up: gone within a second or two.
- [ ] **New gear protected at once**: loot a green that's no upgrade: a few seconds later DeleteCheapestItem can offer it
      again (it's protected until GearMatic has judged it).

2.30.0:

- [ ] **Buff food for your spec**: on the rogue, Cheap Consumables > Buff food: the last column is "Worth to your
      spec". Agility and attack power foods come first, Spirit-only food at the bottom ("nothing"). Hover one: its
      worth and which weights it used.
- [ ] **Pattern Market: Upgrades**: click Upgrades. Recipes whose item GearMatic marks as an upgrade come first, each
      saying "upgrade +N%" in green (yellow for an alt's). The order matches CheapUpgrades' percents.

- [ ] **Search box**: on Pattern Market, type a profession or an alt's name in the box at the bottom left: only theirs
      are left, and the count says how many. Clear it: all again. Cheap Consumables: type "agility" under Buff food.
- [ ] **Per stack**: Cheap Consumables > Per stack: prices are for a stack ("stack of 20" under the name), and the
      header says "Price per stack". Click it again: per item.

- [ ] **Everything left to train** (needs a game restart, a new file): open the spellbook's What can I train? page.
      Left of "Available total: X" it says "Everything left: Y", in the same font, with no overlap with the title.
      Hover it: now / next level / later levels add up to Y, and "now" matches Available total. Train a spell: Y drops.

- [ ] **Loot rolls say what the item is** (needs a game restart, a new file): in a group, on a Need / Greed roll,
      one small line under the item's name, above the timer bar, clear of the name and of ForeverLootRollMover's
      vote counts: "Upgrade +N%" (green) / "Upgrade for an alt" (yellow) / "Not an upgrade - sells for X" (grey).
      It matches the item's tooltip (GearMatic's arrow). Two rolls at once: each has its own line. A long two-line
      item name: does the line still fit?
- [ ] **Greed on gear none of your characters wants** (Upgrade markers, off by default): turn it on; a roll for
      gear nobody wants that doesn't bind on pickup is rolled Greed at once and chat says so. Upgrades still wait.

- [ ] **LFG Forever: upgrades per group** (needs a game restart, a new file): /lfg, search dungeons. After a group's
      dungeon (and its zone / playstyle), a small green "N upgrades" for dungeons with upgrades for you - the same
      number as that dungeon's card in Dungeon Journal. It doesn't run into the row's buttons on the right.
- [ ] **Tell me when there's something to train**: at login, a chat line "N spells to train (X), you have enough."
      when What's Training has spells for you now; not again at the next login at the same level; again at a level
      up. Click [Take me to my trainer]: ShortestPathForever starts a journey to your class trainer.
- [ ] **An ignore list per spec** (needs a game restart, a new file): in What's Training, ignore a spell or two.
      Respec (or put points into another tree until GearMatic's spec changes): chat says "What's Training now
      ignores your X spells (N)" the second time you enter a spec, and the lists differ per spec. Ignored recipes
      stay ignored whatever the spec.
- [ ] **Keep what your Cooking still levels from** (needs a game restart, a new file): carry a raw fish a known
      orange or yellow Cooking recipe uses. Its tooltip: "Kept - your Cooking still levels from it (recipe)"; GearMatic
      and Extended Vendor don't sell it; DeleteCheapestItem doesn't offer it. Once the recipe is green, it's not kept.
- [ ] **Shift-click Dungeon Journal's eye** (needs a game restart, a new file): on a dungeon page, the eye's tooltip
      says "Shift-click: find a group in LFG Forever". Shift-click: LFG Forever opens with Dungeons and that dungeon
      ticked, and its list fills (no ADDON_ACTION_BLOCKED). A plain click still opens Blizzard's group finder. Then
      /reload: LFG Forever's own saved pick comes back.
- [ ] **Loot rolls: other spec**: a roll for gear that's an upgrade for another spec of yours (not the one you play)
      says "Upgrade for your X spec +N%" in blue - the same as GearMatic's tooltip for that spec. Auto-Greed skips it.
- [ ] **Your off-spec** (/mo > Upgrades): with dual spec, switch to your other talent set and back. CheapUpgrades'
      settings then have exactly those two specs ticked, and its spec is the one you play. Pick a spec in the row:
      that one is ticked instead. CheapUpgrades' Display page has the spec you play for this talent set's bag slots.
- [ ] **Earn money batch kept**: in Crafter's Journal > Earn money, Start batch. A material it uses says in its tooltip
      that your Earn money batch needs N, and isn't sold at a vendor. Stop the batch: it's free again.

- [ ] **Library books on the map** (needs a game restart, a new file): open the world map: book icons where the books
      you miss lie, and your two librarians. Hover one: zone and levels, what it looks like, who takes it, how many
      you've handed in. Click one: Shortest Path's journey there. Pick a book up: its icon goes, and the librarian's
      tooltip lists it. OpenMap's menu > Show > Library books turns them off and on.
- [ ] **Secrets of the Dreamers' spot**: its icon is at the cave outside Wailing Caverns (its place there was converted
      from the cave's own map to The Barrens').
- [ ] **The library book route**: /mo books route: chat says it's working it out, then (about 15 seconds at most) how
      many books and how long; Shortest Path shows numbered stops, the librarian last. The game doesn't hitch
      meanwhile. Reaching a book moves on to the next. /mo books stop ends it.
- [ ] **Library books in your bags**: carry a book you haven't handed in (after /reload, twice if /mo asks for one): a
      yellow question mark in its slot's bottom-right corner. Hover it: "Library book", who takes it and where, how many
      you've handed in, each once. /mo > Bags > Library book mark in bags turns the mark off (reload).
- [ ] **Potions in Cheap Consumables**: at the auction house, the tab's top row has Health, Mana and Other potions, all
      eight buttons inside the window and their names not cut off. Health potions: the strongest you can use first, the
      number in the middle of its tooltip's range. Other potions: what each does. Mana potions: empty on a warrior or rogue.
- [ ] **The optimisation pass changed nothing you see**: with the bags open, loot or sell an item: Crafter's Journal's
      icons follow. The minimap's coordinates plate still moves clear of a button on its edge, and doesn't twitch.

2.29.0:

- [ ] **Shift-click on a flight master**: on the world map, Shift-click a flight master icon: Shortest Path starts a
      journey there (its pin is named after the flight master), no gold ring left on it. Its tooltip has a
      "Shift-click: journey there" line. A plain click still picks it, and a second one shows the flight route.
- [ ] **CheapUpgrades and GearMatic agree**: log in the rogue: a chat line says GearMatic is back on its own stat
      weights (once). /cu > Stat weights shows the "GearMatic" profile for Combat. Hover an item both rate: CheapUpgrades'
      "+N%" and GearMatic's percentage are close (procs, set bonuses and caps can still move GearMatic's a little).
      The warrior too, at its next login.
- [ ] **Ammo on the Restock list**: on a character with a bow or gun, open a vendor that sells ammo, then Extended
      Vendor's Restock: an entry for the best ammo it sells for you, quantity 1000 (less better ammo you carry). Click
      Restock: it buys up to that. At a vendor with no ammo the entry stays; Restock your best ammo off: it goes.
- [ ] **Class reagents on the Restock list**: on a rogue with Vanish (and Blind), open any vendor, then Extended
      Vendor's Restock: Flash Powder x20 (Blinding Powder x10). At a vendor that sells it (a poison or reagent vendor),
      click Restock: it buys up to that. Change a number there: it's kept. Restock your class reagents off: they go.
- [ ] **Deleting a journey's pin ends the journey**: Shift-click somewhere on the map (a journey and its gold pin),
      then Alt-click the pin: the journey ends (Shortest Path's arrow gone), and no pin comes back.
- [ ] **Cheap Consumables** (needs a game restart, a new file): at the auction house, a Cheap Consumables tab. Food
      lists food you can eat at your level, the most health first, priced from Crafter's Journal's last scan (its
      age at the top right). Best value puts the most health per gold first. Drink is empty on a warrior or rogue.
      Ammo shows only what your bow or gun fires. Cooking lists the recipes you know or can learn, each with where to
      learn it, and hovering a row shows its reagents' prices against buying. Click a row: Buy searches for it.
      Press Quick scan (Auctionator): the prices say "Auctionator's quick scan, just now".
- [ ] **Pattern Market** (needs a game restart, a new file): at the auction house, a Pattern Market tab lists the
      recipes on the auction house you or an alt are missing. Yours that you can learn now come first, in green. Each
      one's tooltip matches Crafter's Journal's own tooltip line for it. Untick Alts too: only yours are left. A quick
      scan updates both this tab and Cheap Consumables.
- [ ] **Cheap Disenchants still reads the scans**: after Auctionator's quick scan (or Crafter's Journal's Scan), the
      Cheap Disenchants tab lists what it found, as before.

2.28.0:

- [ ] **Show on Map with Dungeon Journal 3.0.2**: on a quest or boss in Dungeon Journal, click Show on Map: an OpenMap
      pin "Dungeon Journal: ..." appears there and OpenMap follows it. Clear the mark in Dungeon Journal: the pin goes.
- [ ] **Upgrades counted on dungeons and bosses**: open /dj. Dungeon cards whose loot has upgrades for you show the
      arrow and a green number top left of their picture (the skull too when one is best in slot); open one: its
      bosses with upgrades show the same on their portrait, and the number matches the arrows on that boss's loot.
      Equip one of those upgrades: the counts drop. No Lua errors; the home page doesn't hitch.
- [ ] **Fishing gear and lures kept**: with your fishing pole in your bags (Forever Fishing's gear), hover it: Crafter's
      Journal's lines say "Kept - your fishing gear (Forever Fishing)"; at a vendor it isn't sold, and
      DeleteCheapestItem doesn't offer it.
- [ ] **Best ammo kept**: on a character with a bow or gun and arrows/bullets in the bags, hover the ammo: "Kept - your
      best ammo"-style line in Crafter's Journal's tooltip; at a vendor it isn't sold.

2.27.0:

- [ ] **One sale total**: sell something with one of Extended Vendor's sell buttons, then close the vendor. No
      "sold N stacks / N items" line from Extended Vendor in chat; GearMatic's "sold items for a grand total of X"
      comes a second after closing and includes it. Sell a little and buy something dearer at the same visit:
      GearMatic says nothing, and Extended Vendor's line shows as you close. Turn /mo > Vendor and bank > One sale
      total off: its line is back.
- [ ] **Never auto-sell crafting materials**: carry linen or copper ore Crafter's Journal says to vendor. In the bags
      it isn't greyed with the junk coin; at a vendor it stays. `/mo cjvendor` says "a crafting material". Turn the
      row off: greyed again and sold at the next vendor.
- [ ] **Auctionator's price beats Crafter's Journal's vendor**: find a bag item Crafter's Journal says to vendor
      whose Auctionator price (its tooltip line) is well above the vendor's. Its bag icon is the auction one, its
      tooltip says "Sell on the auction house ... / Auctionator's price - a vendor pays only ...", it isn't greyed and
      isn't sold at the vendor; `/mo cjvendor` says "Auctionator pays more". Row off: back to vendor.
- [ ] **GearMatic: missing enchants and gems**: /mo > Upgrade markers. Off: the small marks on the character pane's
      slots go at once; on: they're back.
- [ ] **CheapUpgrades follows GearMatic's spec**: log in on a new character - no "Welcome to Cheap Upgrades / Which
      spec do you play?" box. Once you have talent points (or pick a Main spec in GearMatic), CheapUpgrades' settings
      show that spec ticked. Change GearMatic's Main spec: CheapUpgrades follows within a second. Pick another spec in
      CheapUpgrades yourself: it stays after a /reload. Row off and `/cu welcome`: the box as before.

2.26.0:

- [ ] **Missing-recipe scroll in bags**: after `/reload`, /mo > Bags > Missing-recipe scroll in bags is on. A recipe
      you don't know has a scroll in the bottom-right corner of its slot; one only an alt is missing has it greyed.
      Learn one: its scroll goes.
- [ ] **Keep recipes your characters don't know**: carry two copies of a recipe an alt doesn't know. Hover one:
      "Keep 1 - a recipe <alt> doesn't know yet; the other 1 can go". At a vendor one copy stays; with a copy in the bank, both
      can go. DeleteCheapestItem doesn't offer it.
- [ ] **Classic round minimap by default**: after `/reload` (the recommended setup asks for one), the minimap is round
      with the classic ring, the zone's name plate and the clock; /mo > Style > Minimap look says WoW classic. Switch to
      Action bar and reload: the square map with the action-bar frame and the coordinates tab, as before.
- [ ] **Extended Vendor Forever**: at a vendor your bags stay open. Its Bags tab preview of Sell Uncommon counts a
      Pawn or GearMatic upgrade as skipped; selling skips it with "kept by Master Options: ...". Shift-click an item
      to blacklist it: after a few seconds it's on /mo never (and GearMatic's list); take it off with /mo never remove:
      gone from its blacklist too. /mo > Vendor and bank > Sell junk automatically says GearMatic.

2.25.0:

- [ ] **Keep your best food**: /mo > Vendor and bank > Keep your best food shows 20. With a few of a good food and a
      big stack of a worse one in your bags:
  - Hover each: the tooltip's Crafter's Journal part says "Keep N - your best food" (or "Kept"), with the tick in
    the bags.
  - At a vendor neither is sold, and `/mo cjvendor` says "your best food (keep 20)".
  - DeleteCheapestItem doesn't offer them.
  - A food above your level, or a drink, isn't kept as food. Off: they're sellable again.
- [ ] **Keep your best drink**: on a mana user, your best drink's tooltip says "Keep N - your best drink" (or "Kept")
      and it isn't sold. On a warrior or rogue no drink is kept.
- [ ] **Missing recipes in Dungeon Journal**: open a boss whose loot has a recipe of your profession you don't know: a
      scroll at the bottom right of its icon; hovering says "A <profession> recipe you don't know yet". One you know
      but an alt (whose profession window was opened once) doesn't: the scroll greyed, "Not known by <alt>". Learn
      one: its scroll goes.
- [ ] **Crafter's Journal's vendor items greyed out**: in Baganator's bags, an item with the vendor icon is grey with the
      junk coin, away from a vendor. A route material, your best food, or a never-sell item is not grey. Set Also sell
      ... to Off and `/reload`: they're no longer grey.
- [ ] **Vendor selling on by default**: without touching the row, /mo > Vendor and bank > Also sell what Crafter's Journal
      says to vendor shows Goods. At a vendor, an item with Crafter's Journal's vendor icon is sold with your junk;
      `/mo cjvendor` says why any isn't. Set it to Off: nothing of Crafter's Journal's is sold at the next visit.

2.24.0:

- [ ] **Equipment set pieces, DeleteCheapestItem's own**: after `/reload`, /mo > Vendor and bank > DeleteCheapestItem hides
      equipment set items is On, and DeleteCheapestItem's own options show Hide equipment set items ticked. A set
      piece isn't offered for deletion, and isn't on its ignore list. A second, unsaved copy of it can be offered.
- [ ] **UI style: the classic look**: /mo > UI style says Mixed; pick WoW, then `/reload`.
  - The action bars and cast bars are grey, not bronze (BetterBlizzFrames).
  - DeleteCheapestItem's window has the plain Blizzard frame.
  - Spoken's windows have no bronze tint (at once, before the reload), and its small window is parchment.
  - The row says WoW. Switch to Dark: Spoken's small window turns dark at once.
- [ ] **Modules in folders**: after `/reload`, /mo > Modules shows every module running as before, and no Lua errors.

2.23.0:

- [ ] **Repair waits for upgrades**: with damaged gear and an upgrade for that slot in your bags (an arrow on it), visit
      a vendor that repairs.
  - No repair happens, and chat says "repair held back: [item] ... equip it".
  - Equip it: GearMatic repairs within a second, and chat says what it paid.
  - Turn the row off and visit again: GearMatic repairs at once.

- [ ] **A route you haven't started**: with Leatherworking's route open in Crafter's Journal (no Start pressed), hover
      Heavy Leather. The tooltip says "Your Leatherworking route (not started) needs N (you carry M, B in the bank)",
      and it has the tick in the bags and in Baganator's bank view.
- [ ] **Sell what Crafter's Journal says to vendor**: set Vendor and bank > Also sell ... to Goods, then visit a
      vendor.
  - GearMatic sells, with your junk, what Crafter's Journal's Inventory sends to a vendor whole.
  - Route materials, auction house items and never-sell items stay.
  - `/mo cjvendor` lists each item and why it is or isn't sold.
  - After the visit, GearMatic's "always sell" list has none of them left.
- [ ] **Problems > Copy**: the errors window is solid, above /mo, and its text is readable.

- [ ] **Buttons on Auctionator's page** (with something on Crafter's Journal's shopping list): open the auction house
      and its Auctionator tab.
  - Top left, at the height of Full Scan: Crafter's Journal's Scan, Shopping list, then To Auctionator. Nothing
    overlaps Open Addon Options or Full Scan, and nothing sits over the window any more.
  - On other tabs the three are gone.
  - Click To Auctionator: chat says how many items went over, and the Shopping tab has the list "Crafter's Journal"
    with the right amounts, without vendor materials.
  - Shopping list still opens Crafter's Journal's panel. Scan still scans.
  - `/mo cjlist` does the same as To Auctionator.
- [ ] **Cheap Disenchants from Crafter's Journal's scan**: on another auction house tab, press Crafter's Journal's
      Scan. When it's done, chat gives the Cheap Disenchants heads-up (if something was found), and the tab's footer
      says "Crafter's Journal's scan". With Auctionator's scan just before it, there's no second heads-up.

- [ ] **DeleteCheapestItem's auction prices**: /mo > Vendor and bank shows "Auctionator", and after a `/reload`
      DeleteCheapestItem's own options say Auction price source: Auctionator. Its button's tooltip shows "Use
      auction prices from Auctionator". Switch to Automatic and `/reload`: its dropdown shows Automatic.

- [ ] **Take mats at the bank** (with a route open in Crafter's Journal): open the bank. In Baganator's bank window,
      Take mats sits in the bottom bar right of Deposit Reagents, the same height, nothing overlapping.
  - Click it: the route's materials you don't carry come out, and chat says how many.
  - On another character's bank view, or the account bank tab, the button isn't in the way.
  - Close the bank: the button goes.
- [ ] **Crafter's Journal icons in bags**: turn on /mo > Bags > Crafter's Journal advice in bags, then `/reload`.
  - A route material shows a green tick.
  - Items that Crafter's Journal's Inventory tab sells on the auction house show the auctioneer, vendor items the
    vendor's bag, and disenchant items the disenchant icon.
  - Never-sell items show only the lock.
  - After a Crafter's Journal scan the icons follow the new prices.
  - GearMatic's $ / price tag / disenchant badges are gone.
- [ ] **Crafter's Journal in tooltips**: hover a route material in your bags. Under "Crafter's Journal" the tooltip
      says "Your Tailoring route needs N (you carry M, B in the bank)". The bank count is right away from the bank
      too (after you opened it once, any session).
  - A piece of green gear says what it disenchants into.
  - An item to sell says where to sell it, how many, and for how much.
  - In a fight the tooltip has no Crafter's Journal part.
  - The tooltips don't hitch while you mouse over a full bag.

2.22.0:

- [ ] **Mastercraft retired**: /mo has no Mastercraft rows or modules; Vendor and bank shows Sell junk and Repair
      as GearMatic / Off; Gathering pin size changes OpenMap_Tweaks' pins. With old Mastercraft leftovers in
      GearMatic's never-sell or "always sell" list, Problems offers Remove. No Lua errors at login or at a vendor.
- [ ] **Cheap Disenchants on Crafter's Journal**: after a Crafter's Journal scan (or with Auctionator prices), the
      tab's Quick scan lists finds with values near what Crafter's Journal's Inventory says for the same item; a
      blue you can't disenchant yet is marked "needs an enchanter". A full scan values without the game hitching.
- [ ] **Crafter's Journal plans kept**: start a route in Crafter's Journal; a material it needs isn't sold by
      GearMatic at a vendor nor offered by DeleteCheapestItem, and shows the cog in Dungeon Journal's loot.
- [ ] **Never-sell with Crafter's Journal**: right-click an item to "never sell" in its Inventory - chat says it's on
      in the others too; /mo never remove it - it's back to sellable in Crafter's Journal.

2.21.0:

- [ ] **Auction house tabs, More**: open the auction house - the tab row ends at the window's right edge with a
      "More »" tab; its click lists the rest (Selling, Cancelling, Auctionator ...). Pick one: its page opens, the
      More tab shows chosen with its name. Buy (or any tab in the row): More back to "More »", not chosen.
      "Arrange tabs..." at the list's end: click a tab's line to go round Auto / Always in row / Always in More -
      the row changes at once, no gap where a tab left; still so after a /reload.
- [ ] **OpenMap's Pins list window** (the list of your map pins): Shift-click on a row starts a Shortest Path journey
      there; with a chat box open it still puts the pin in chat; a plain click still goes there; the row's tooltip
      says "Shift-click: journey there (Shortest Path)".

Earlier:

- [ ] **2.20.0 - Navigation arrow "Destination pin only"**: on a journey, Shortest Path's arrow is gone and its pin
      over the destination shows. Back on "Shortest Path's arrow": the arrow again, the pin gone (unless you had it on).
- [ ] **2.19.0 - One townsfolk menu**: OpenMap's Townsfolk menu lists vendors and profession trainers, not repair,
      innkeepers, bankers and the rest; those are ticked in Questie's menu and show once on the world map.
- [ ] **2.18.0 - Shift-click on an OpenMap pin** on the map (Dungeon Journal's too) starts a journey; with a chat box
      open it shares the pin; the tooltip's Shift-click line says so.

## Confirmed

- 2.18.0 - Edge snap: the minimap sits in from the screen's edge, its whole border showing.
- 2.17.0 - Minimap coordinates inside the map, top right.
