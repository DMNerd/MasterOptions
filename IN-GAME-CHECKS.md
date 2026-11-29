# In-game checks

What the sandbox tests can't confirm: how it looks, and how it behaves with the real addons and the real server.
Go through **Waiting** before a release (deploy with `pwsh scripts/deploy.ps1`, then `/reload`), tick what works,
and move it to **Confirmed** with the version. Something that doesn't work goes back to the code, not into a release.

The standing checks after any update are in [UPDATING.md](UPDATING.md), step 4.

## Waiting

Unreleased (after 2.22.0): nothing yet.

Released, not confirmed yet:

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
