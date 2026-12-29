# CharForever

A character sheet addon for World of Warcraft 3.3.5a (WotLK,
Interface 30300), styled after the WoW Forever character window:
dark window, gold accents, paperdoll equipment columns around a
3D model on the left, and a scrollable stats panel on the right.
UI text is in English.

Version: 1.4.63

## Install

1. Extract the zip into `Interface/AddOns/` in your WoW 3.3.5
   folder, keeping the `media/` folder, so you end up with
   `Interface/AddOns/CharForever/CharForever.toc` and
   `Interface/AddOns/CharForever/media/*.tga`.
2. Restart WoW (new texture files are only detected on restart)
   and make
   sure CharForever is enabled on the character select AddOns list.
3. Press **C** (or type `/charforever`) to open it.

## Features

- Character name title, race/class/level in gold with your
  GearScore beside it (quality-bracket colored, from the
  GearScore addon when loaded), clean portrait (no ring
  over the photo). The Character tab button shows your own
  character's face portrait instead of a generic head icon,
  refreshed when the sheet opens, on portrait updates and
  after shapeshifting.
- Equipment columns left and right of the model, weapons and
  the original ammo slot (with stack count) below,
  quality borders, stack counts, durability %, cooldown spiral.
- 3D model: drag to rotate, mouse wheel or magnifier buttons to zoom,
  arrow buttons to rotate and circular arrow to reset. Hold a
  magnifier or arrow button down to keep zooming/rotating
  continuously; reset is a single click. The model stays
  centered between the equipment columns at every zoom
  level, with the side panel open or collapsed. The five gold
  FontAwesome buttons sit in a row centered over the paperdoll
  under the class/level line (title and class line centered the
  same way), staying centered with the side panel expanded or
  collapsed (icons in `media/`). The model refreshes
  automatically when you shapeshift (for example leaving
  Tree Form) while the sheet is open.
- Small gold swap arrows beside every equipment slot (right side
  of the left column, left side of the right column, above the
  weapons) open the original EquipmentFlyout box for
  that slot: UI-GearManager-Flyout background, icon-only
  cells 5 per row (paging past 20), Place in Bags as
  the first cell, item tooltip on hover; plain
  or **Alt+left-click** an item to equip it. Works on empty
  slots too. **Holding Alt alone** over any equipment slot
  (weapons, trinkets, tabard, ammo and armor alike) opens
  the same list with no click, like the original character
  panel; moving the mouse to another slot with Alt still
  held switches the list to that slot, and releasing Alt
  while the mouse is over the slot or inside the list keeps
  it open to click. It closes a moment after the mouse
  leaves slot+list, on Esc, on clicking outside the sheet,
  or after picking an item / **Place in Bags** (the
  first cell, which removes the equipped item into
  your bags). **Alt+left-click** a slot still toggles the list.
  In combat only weapon swaps are allowed: weapon lists are
  preset out of combat automatically, so a list first opened
  during combat (any form, e.g. bear) -- by holding Alt over
  the weapon slot, the swap arrow or Alt+left-click --
  plain-clicks its weapon in through a preset secure
  button; the Alt press / slot hover re-arms every row
  securely, with no extra modifier tap. In combat a weapon
  flyout shows only the 10 preset items and does not page,
  and armor/trinket/tabard/ammo rows and Place In Bags
  refuse with a chat message (weapons only). Every weapon
  that was in your bags or equipped before combat stays
  armed in the list even if bags move or the list re-sorts
  after a swap.
- Shortcuts match the original WoW 3.3.5 paperdoll defaults,
  exact modifiers only: plain **left-click** picks up / drops an
  item (drag works too), plain **right-click** uses a trinket or
  the tabard (secure button, works in combat, cooldown spiral on
  the slot; tabard teleports still obey their own combat/cooldown
  rules) and does nothing on other slots, **Shift+left-click**
  links the item in chat, **Ctrl+left-click** opens the dressing
  room, **Shift+right-click** opens gem socketing (an item with
  no sockets opens nothing; socketing is blocked in combat with a
  chat message), and holding **Shift** while hovering a slot
  shows the comparison tooltip (the item on your cursor, or the
  best alternative for that slot from your bags) with the stat
  change versus the equipped item (green arrow, like the default
  sheet), and **holding Alt** over a slot to swap the item or
  remove it with **Place In Bags**, like the original character
  panel (CharForever only; BagForever has no Alt function).
  Combined modifiers (for example Alt+Shift) do nothing instead
  of falling through to pickup. The swap-list rows follow the
  bag-item matrix: plain or Alt left-click equips, Shift+left
  links, Ctrl+left dresses up. Unequip with Place In Bags or by
  dragging the item to your bags. Dragging,
  unequipping and equipment sets are blocked in combat (the
  pickup calls behind them can lock the weapon), as are armor
  and tabard changes, each with a chat message.
- Weapon swap in combat: plain or **Alt+left-click a weapon
  slot**
  (main hand, off hand or ranged) swaps in the best bag
  alternative through a secure `/equipslot` button
  preset out of combat; plain-click again toggles back. The
  button stays armed (faded) while the sheet is closed, so
  opening the sheet during combat — in any form, e.g. bear —
  and left-clicking or Alt+left-clicking the weapon slot works,
  as does holding Alt over the slot and clicking a weapon in
  the flyout list. Out of combat holding Alt over a weapon
  slot opens the swap/remove list; removing a weapon in
  combat is blocked with a chat message (swap it instead).
  Out of combat plain click/drag on the weapon slot is stock
  pickup, and Shift/Ctrl clicks link / dress up / socket as
  above, in combat too. If you hovered the slot's spot while
  the sheet was closed, press Alt once to re-arm it, then
  left-click; moving/scaling the sheet in combat leaves the
  buttons at the old spot until combat ends. Right-clicking
  the weapon in your bags or an action-bar macro still work
  the stock way. Weapon swaps trigger the global cooldown and
  cannot run during it or while the item is locked — click
  again a moment later.
- The secure use buttons are separate overlays positioned over
  the trinket and tabard slots (not children of the window and
  not anchored to it; their position is synced out of combat),
  so the sheet itself opens, closes, moves and resizes during
  combat like the default character window, with no
  blocked-action error. Tradeoffs: if you open it in combat
  after closing it out of combat, right-click item use waits
  until combat ends (the slot tooltip still works); closing it
  in combat leaves the three invisible use overlays clickable
  until combat ends, while the faded weapon-swap overlays hide
  themselves on hover and refuse clicks behind the closed
  sheet/list; and moving, scaling or resetting the window in
  combat leaves the overlays at the old spot until combat ends,
  when they re-sync. Blizzard equipment sets cannot be created,
  saved, renamed, deleted or equipped in combat either, and
  titles cannot be changed in combat.
- Stats panel with collapsible sections: General (health, power,
  movement speed, level, experience, rested, average item level,
  GearScore, armor, guild and rank, hearthstone bind location,
  gold), Base Stats (Strength, Agility, Stamina, Intellect, Spirit and Armor; effective value only, green when boosted by buffs/talents/form (Blizzard posBuff/negBuff coloring, like the default sheet), red when reduced, white otherwise), Melee (Damage, Speed, Attack Power, Hit Rating with %, Crit Chance, Expertise, Haste Rating with % and Armor Penetration with %, like the default sheet; Melee Damage (colored from the physical bonus plus the Attack Power and Strength/Agility buffs behind it, so it goes green with the buff), Attack Power and Crit Chance green when boosted by buffs, red when reduced, white otherwise), Ranged (Damage, Speed, Attack Power, Hit Rating with % and Crit Chance; Damage, Attack Power and Crit Chance green when boosted by buffs, red when reduced, white otherwise; long stat labels such as Armor Penetration shrink to fit instead of truncating), Spell, Defense (Armor green when boosted, Defense, Dodge, Parry, Block, Block Value and Resilience) and Resistances (Arcane, Fire, Nature, Frost and Shadow in stock order, right after Base Stats, each with its school icon and value green when boosted by buffs, red when reduced, white otherwise, like the default sheet). Hover any stat row for an exact Blizzard-style tooltip with live values, like the default character sheet: Armor shows physical damage reduction %, Mana Regen shows not-casting and while-casting per 5 seconds, Bonus Damage/Healing show the exact amount, and dodge/parry/block/resilience, spell hit/crit/haste and base stats show what they give you. Updates live as gear and stats change.
- Tabs at the top right: Character, Equipment Sets, Titles,
  Skills, Pet (Hunter, Warlock, Mage and Death Knight only,
  like the stock 3.3.5 sheet), Pets & Mounts, Reputation
  and Currency. Other classes have no Pet tab.
- Pet tab for your active Hunter pet, Warlock demon, Mage
  Water Elemental or Death Knight ghoul, like the stock pet
  paperdoll: full-width view covering the paperdoll with a
  3D model (drag to rotate, plus the stock gold
  rotate-left/right buttons over it, hold to keep
  turning), portrait, name, level and family,
  happiness (Hunter pets, stock green/yellow/red
  face icon with its tooltip, plus the text with its damage
  percentage), health/power and experience bars, and the
  stat table -- Strength, Agility, Stamina, Intellect,
  Spirit, Power, Damage, Spell Bonus and Armor -- plus
  Arcane/Fire/Nature/Frost/Shadow resistances with school
  icons, and diet, loyalty and remaining time where the
  client reports them. Values use the stock buff coloring:
  white normally, green only when buffed (Spell Bonus
  green when positive), red when reduced. With no pet out it shows
  an empty state instead of stale numbers. Below the bars
  is the stock pet action bar (slots 1-10 in stock order:
  Attack/Follow/Stay, the pet's abilities and its stance,
  with stock tooltips, cooldowns, active-stance highlight
  and autocast state), and Hunters also get the stock
  **Feed Pet** spell beside it: click Feed Pet, then click
  the food in your bags yourself -- no food is chosen or
  fed automatically. Left-click casts the pet action like
  the default pet bar, right-click toggles autocast (out
  of combat; in combat it refuses with a chat message),
  and dragging picks the pet action up like stock. One
  click, one stock action, through secure overlays preset
  out of combat; refreshes coalesce like the rest of the
  sheet (the model reloads only when the pet changes).
- Reputation tab in the reference layout, spanning the full
  window width under the tabs: grouped faction list on the
  left (group headers expand/collapse with the **+**/**-** on
  the right, each faction row shows its standing pill with
  progress inside the current standing, selected faction
  highlighted) and the selected faction's detail on the
  right: name, standing, progress bar with the exact
  numbers, description, and **At War** (only where the
  faction allows it), **Inactive** and **Show as Experience
  Bar** checkboxes, wired to the same client APIs as the
  default reputation window. The selected faction is
  remembered in SavedVariables. While this view covers the
  paperdoll, the secure trinket/tabard use overlays fade
  out (and lose mouse/hit rect out of combat) instead of
  floating clickable over the faction list.
- Skills tab in the reference layout, spanning the full
  window width under the tabs: grouped skill list on the
  left (professions, secondary skills, weapon skills, class
  skills and languages from the default Skills tab; group
  headers expand/collapse with the **+**/**-** on the right,
  each skill row shows its blue rank pill with progress
  toward the max rank, selected skill highlighted) and the
  selected skill's detail on the right: name, profession
  rank title (Apprentice to Grand Master) or group, progress
  bar with the exact rank/max rank, description, bonus
  breakdown and the skills/maxed summary. Selecting a
  primary profession shows an **Unlearn Profession**
  button in the detail panel (only for professions the
  client allows abandoning, like the default Skills tab;
  hidden for secondary, weapon/class skills and
  languages); clicking it asks for confirmation first,
  since unlearning loses all skill points and recipes
  and cannot be undone, and it is blocked in combat.
  Maxed skills are
  highlighted green and bonuses keep their green/red
  coloring. The selected skill is remembered in
  SavedVariables. While this view covers the paperdoll, the
  secure trinket/tabard use overlays fade out (and lose
  mouse/hit rect out of combat) instead of floating
  clickable over the skill list, and the panel is fully
  opaque like the Reputation view.
- Currency tab in the reference layout, spanning the full
  window width under the tabs: grouped currency list on the
  left (Player vs. Player, Dungeon & Raid, Miscellaneous and
  Unused headers expand/collapse with the **+**/**-** on the
  right; each row shows the currency's emblem icon, name and
  count with its icon, selected currency highlighted) and
  the selected currency's detail on the right: name, icon
  and count, description, **Maximum** where the currency
  has one (honor/arena points), and **Unused** and **Show
  on backpack** checkboxes wired to the same client APIs
  as the default currency window (`SetCurrencyUnused`,
  `SetCurrencyBackpack`). Honor points also show lifetime
  honorable kills. The selected currency is remembered in
  SavedVariables. While this view covers the paperdoll, the
  secure trinket/tabard use overlays fade out (and lose
  mouse/hit rect out of combat) instead of floating
  clickable over the currency list, and the panel is fully
  opaque like the Reputation view.
- Pets & Mounts tab in the retail / WoW Forever
  **Collections** style: a full-width view covering the
  paperdoll, with **Pets** and **Mounts** tabs (icons and
  collected counts; the last tab used is remembered), a
  **Search** box filtering by name, and an icon grid of the
  companions/mounts you have learned on the left. On the
  right is a large 3D preview of the selected one (drag the
  visual to rotate it; big icon as fallback; a summoned
  companion previews from its live unit, so the Winter
  helpers show in color once summoned instead of white),
  its name and
  Active status and companion/mount counts (your active
  hunter/warlock pet's health, armor and damage live on
  the **Pet** tab, not here), plus **Summon**/**Dismiss** and
  **Random Pet** / **Random Mount** for the current tab.
  Hovering a grid icon only shows its tooltip -- it never
  changes the selection or the preview. A plain click
  selects and previews it without summoning, so you can
  look at the mount/pet first; **double-clicking** the
  icon, **Summon**/**Dismiss** or **Random** summons or
  dismisses (search, tab switches and hover never summon). The summoned one is
  highlighted green, the selected one gold; companions can
  be summoned and dismissed in combat, including with
  **Random Pet**; mounts keep the combat, flying and
  indoors restrictions. Dragging an icon puts it on an
  action bar.
- Equipment Sets tab with an "Equipment Sets" title bar and set
  icons on top, like Forever. **+ New Set** opens a popup like
  the Blizzard Gear Manager: set name (16 characters max), a
  scrollable icon grid (All icons / Equipment / Abilities /
  Other icons) with the current selection previewed at the top
  right, and **Ok** / **Cancel**. Ok saves your currently
  equipped gear under that name and icon (starting from your
  chest/head/weapon icon), **Equip** equips the selected set,
  **Save** overwrites
  the selected set with what you are wearing now, plus **Rename**
  and **Delete**.
- **Use Equipment Manager** checkbox in the Sets tab (saved in
  SavedVariables): checked, the panel shows and manages your
  Blizzard Equipment Manager sets (`UseEquipmentSet` to equip,
  `SaveEquipmentSet` to save/create on 3.3.5, and
  `CreateEquipmentSet` first when a client provides it);
  unchecked, it uses CharForever's own per-character
  SavedVariables sets (the picked icon is stored with the set;
  for Blizzard sets its icon index is passed to
  `SaveEquipmentSet`), equipping from your bags and reporting
  anything missing. Own sets unequip slots the set leaves empty
  and swap only weapons in combat; Blizzard sets cannot be
  equipped in combat. All Blizzard APIs are guarded, so clients
  without the manager keep using CharForever sets.
- Titles tab listing every title you know (alphabetical, with
  your character name filled in), **None** at the top to clear
  your title, and the current title highlighted. Click a title
  to wear it.
- The C key and the Reputation, Currency, Skills, Pet and
  Pets toggles open CharForever instead of the default
  windows (the stock PetPaperDollFrame toggle opens the
  Pet tab). The
  original character window stays available with
  `/charforever default`.
- Expand/collapse arrow (**>** / **<**) at the top right,
  under the close button, like Forever: **>** expands the
  side panel (tabs plus stats/sets/titles/skills/pets/reputation/currency)
  and widens the window, **<** collapses it to just the
  paperdoll and model. The open/closed state is remembered
  in SavedVariables (open by default); opening a tab with a
  slash command expands it again. Resizing works in combat
  too, like opening/closing.
- Draggable window, position and scale saved per account,
  Esc closes it.

## Commands

- `/charforever` — open/close
- `/charforever reputation` — open the Reputation tab
- `/charforever currency` — open the Currency tab
- `/charforever sets` — open the Equipment Sets tab
- `/charforever titles` — open the Titles tab
- `/charforever skills` — open the Skills tab
- `/charforever pet` — open the active Pet tab (Hunter,
  Warlock, Mage and Death Knight only)
- `/charforever pets` — open the Pets & Mounts tab on Pets
- `/charforever mounts` — open the Pets & Mounts tab on Mounts
- `/charforever default` — open the original character window
- `/charforever scale 0.5-1.5` — set window scale
- `/charforever reset` — reset position and scale
- `/charforever version` — show version
- `/charforever debug` — trinket/tabard overlay mouse/strata/level/attributes

`/cforever` works as a short alias.

## Notes

- **Stock behavior only, no automation.** Every game
  action starts from your own click, drag, key press or
  slash command, exactly like the original character
  sheet: equipping/swapping (slot click, Alt+click,
  flyout cell, set **Equip** button), using a trinket or
  tabard (right-click), Place in Bags, gem socketing,
  linking/dress-up, changing title, saving/renaming/
  deleting a set, summoning or dismissing a pet/mount
  (icon, **Summon** or **Random** button),
  reputation/currency toggles and unlearning a profession
  (popup **Accept**). Nothing equips, uses, summons or
  casts on a timer, on hover, on a game event or while
  you are AFK. The addon's internal timers only refresh
  what is displayed, open/close the Alt flyout (the
  original hover behavior) and prepare the secure
  buttons out of combat so a weapon swap or trinket use
  can run in combat -- preparing a button does not press
  it: the swap/use itself runs only on your click,
  through the same secure-button mechanism the original
  action bars use. CharForever sends no addon-channel or
  chat messages, clicks nothing by itself, runs no macro
  outside a click, and does no movement, targeting or
  combat automation of any kind.

- Talents, glyphs and PvP tabs of the default window are
  not replaced; they still open normally.
- Average item level is the mean of equipped items (shirt
  excluded). GearScore prefers the GearScore addon's own
  number through its global API (`GearScore_GetScore`,
  per-item `GearScore_GetItemScore`, fork variants and
  `GS_Data`, all guarded; GearScore/GearScoreLite/
  GearScore2 are OptionalDeps so they load first), and
  falls back to the classic GearScoreLite formula when
  the addon is absent or does not answer. It shows in
  the General stats and beside race/class/level, colored
  by the 1000-point quality brackets, and refreshes when
  equipment changes.
- 1.4.1 fixes a Lua error ("main function has more than 200
  local variables") by keeping all addon functions in one
  table instead of as individual locals; no behavior change.
- 1.4.2: only Shift compares items. Alt-hover keeps the swap
  flyout and "Place In Bags" bag icon, and Alt+click still
  equips the best bag alternative, but Alt no longer shows
  the comparison tooltip.
- 1.4.3: the character panel opens during combat. The secure
  trinket buttons moved out of the window into separate
  always-shown overlays anchored over the trinket slots and
  faded with the sheet, so showing/hiding/moving/resizing
  the plain window is no longer blocked in combat (the sheet
  is built eagerly on login so the overlays exist before
  combat starts).
- 1.4.4: fixes "Interface action failed because of an AddOn"
  in combat. The secure trinket overlays are no longer
  anchored to the slots inside the window (that made
  showing/moving/scaling the window in combat move a secure
  frame); they are parented to UIParent and their position
  is synced out of combat only, fading with the sheet in
  combat and re-syncing when combat ends. Blizzard set
  create/save/rename/delete, title changes and pet dragging
  are also blocked in combat with a chat message instead of
  calling protected APIs.
- 1.4.5: companions can be summoned (and dismissed) in
  combat, by clicking their icon or with **Random Pet**;
  mounts keep the combat restriction, plus the flying and
  indoors checks. Dragging a pet icon to an action bar is
  still blocked in combat.
- 1.4.6: broad bug sweep. The tabard is no longer treated
  as a weapon in combat (only main hand, off hand and
  ranged may change), and weapons can now also be clicked
  or dragged in combat, like the swap arrows already
  allowed. The Alt "Place In Bags" bag icon sits between
  the slot and the flyout on the right column and weapon
  slots too (it always appeared on the right before), the
  Alt flyout lists the best item first (item level, then
  quality, same as Alt+click), and holding Alt+Shift no
  longer shows the Shift comparison over the flyout.
  Pressing Esc with the swap list open closes only the
  list (it also left an invisible full-screen click
  catcher behind). Equipping an own equipment set bags
  the item swapped out of a slot instead of returning it
  to the cursor origin, which could swap it straight
  back. Stat coloring follows Blizzard: any negative buff
  amount shows red even with a larger positive buff up,
  instead of netting the two. Buff/debuff changes and
  trinket cooldowns now refresh the open sheet, clicking
  a mount indoors says why nothing happened, and
  **Random Pet** / **Random Mount** no longer claim none
  are learned when the only one is already summoned.


- 1.4.7: fractional stat changes in the Shift comparison
  (weapon DPS) now show one decimal place, e.g.
  -67.1 Damage Per Second instead of -67.053558349609.
- 1.4.9: right-click trinket use fixed. The sheet is no
  longer SetToplevel (clicking/dragging it could raise its
  plain equipment slots over the separate secure trinket
  overlays in the same MEDIUM strata, swallowing the
  right-click), the overlays sit at MEDIUM level 1000, and
  every out-of-combat sync re-asserts their strata, level,
  item attributes, click registration, mouse, hit rect and
  position (syncs also run on tab switch and equipment
  change). If a right-click still lands on the plain slot
  (sheet opened or moved in combat, where the overlay
  cannot re-sync), it now says so in chat instead of doing
  nothing, and out of combat it re-seats the overlay for
  the next click. `/charforever debug` prints the overlay
  mouse/alpha/strata/level/type2/slot/hit-rect state.
- 1.4.8: GearScore now shows in the character interface:
  beside race/class/level in the header and as a General
  stat row, using the GearScore addon's own API/global
  when loaded, with the classic formula as fallback.
- 1.4.10: right-clicking the tabard (slot 19) uses it too,
  through the same secure overlay as the trinkets
  (type2="item" + slot, synced out of combat, cooldown
  spiral on the slot, tooltip hint, debug line). Left-click,
  drag, Alt swap and Shift compare on the tabard are
  unchanged, and tabard changes are still blocked in combat.
- 1.4.11: Shift+right-click an equipped item opens the
  gem socketing window (SocketInventoryItem), like the
  default sheet, with a tooltip hint on equipped items.
  On trinkets/tabard the secure overlay gets shift-type2
  ATTRIBUTE_NOOP attributes (every Shift combination,
  re-asserted on each out-of-combat sync) so Shift+right
  sockets instead of using the item. Socketing in combat
  is refused with a chat message; plain right-click,
  Alt swap/flyout/bag icon and Shift hover compare are
  unchanged.
- 1.4.12: Pets and Mounts are separate sections in their tab
  (Pets / Mounts toggle with icons and counts, remembered in
  SavedVariables), each with a visual preview of the selected
  companion/mount above the icon grid: 3D model when the
  client supports SetCreature (guarded, drag to rotate),
  big icon otherwise, name, Active status, Summon/Dismiss
  and Random for the current section. Hovering an icon
  previews it; click summon/dismiss, drag to an action bar,
  combat/flying/indoors rules and the active hunter/warlock
  pet header are unchanged. `/charforever mounts` opens the
  Mounts section directly (switching section when the tab is
  already open instead of closing it).

- 1.4.13: Reputation tab redesigned like the reference
  window: full-width view with the grouped faction list on
  the left (expandable group headers, standing pill with
  progress per faction, selected row highlighted) and the
  selected faction's detail on the right (name, standing,
  progress bar with exact numbers, description, and At War /
  Inactive / Show as Experience Bar checkboxes using the
  default window's faction APIs, all guarded). Selection is
  remembered by faction name across list shifts and in
  SavedVariables; headers that carry reputation themselves
  are selectable too. The secure trinket/tabard overlays
  fade/disable while the reputation view covers the
  paperdoll, and swap/Alt popups close when entering it.
  The paperdoll, model and model buttons are hidden while
  this view is open and its background is fully opaque, so
  nothing bleeds through the faction list.

- 1.4.14: Reputation view no longer shows the paperdoll
  through the faction list. The doll (3D model, equipment
  slots, swap arrows) and the model button row are hidden
  while the full-width reputation view is open (restored
  on other tabs and when the side panel collapses), and
  the reputation panel, list, detail and faction rows are
  fully opaque instead of translucent.

- 1.4.15: Skills tab redesigned like the reference
  window: full-width view with the grouped skill list on
  the left (expandable group headers, blue rank pill with
  progress per skill, selected row highlighted) and the
  selected skill's detail on the right (name, rank title,
  progress bar with exact rank/max rank, description,
  bonus breakdown, skills/maxed summary). Selection is
  remembered by skill name and group in SavedVariables.
  The paperdoll, model and model buttons are hidden while
  this view is open, its background is fully opaque, and
  the secure trinket/tabard overlays fade/disable while it
  covers the paperdoll, like the Reputation view.

- 1.4.16: stats side panel redesigned like the reference
  pane: brown plaque section headers (Modifiers, Defense,
  Resistances and the rest) with the title centered in
  white and the collapse **+**/**-** on the right end cap,
  gold labels with a colon, values on the right in the
  larger highlight font, subtle alternating row shading
  with separators, and resistance school icons. Melee,
  Ranged and Spell merged into one Modifiers section
  (labels prefixed where ambiguous, no stat lost; a fully
  collapsed Melee+Ranged+Spell state carries over), Defense
  lists Armor after Block Value, and Resistances run
  Arcane, Fire, Frost, Nature, Shadow, Holy like the
  reference. Tooltips and buff coloring are unchanged.

- 1.4.17: the Character tab button now shows the
  player's own face portrait instead of the generic head
  icon. It refreshes when the sheet opens, on
  PLAYER_PORTRAIT_UPDATE and after shapeshift settles, so
  it matches the current form/helm, like the header
  portrait. Other tab icons are unchanged.

- 1.4.18: stats side panel reverted to the previous
  layout (the 1.4.16 plaque/Modifiers redesign removed):
  General, Base Stats, Melee, Ranged, Spell, Defense and
  Resistances sections as before, with the same tooltips
  and buff coloring. The Character tab face portrait from
  1.4.17 is kept.

- 1.4.19: Skills detail panel gains an **Unlearn
  Profession** button for primary professions (shown
  only when the client flags the skill abandonable,
  like the default Skills tab). Clicking it opens a
  confirmation popup warning that all skill points and
  recipes are lost and it cannot be undone; confirming
  re-resolves the profession by name against a fresh
  skill list before calling AbandonSkill, so a list
  shift can never remove the wrong profession. Blocked
  in combat with a chat message.

- 1.4.20: **Helm** and **Cloak** show/hide checkboxes
  under the model buttons on the paperdoll, using the
  native 3.3.5 ShowingHelm/ShowHelm and
  ShowingCloak/ShowCloak APIs (guarded; checked means
  shown, like the Interface options). Toggling refreshes
  the 3D model and face portrait immediately, the boxes
  re-sync on open and on gear/stat refreshes, and they
  hide with the paperdoll on the full-width
  Reputation/Skills views.

- 1.4.21: removed the **Helm** and **Cloak** show/hide
  checkboxes added in 1.4.20. The paperdoll, 3D model
  buttons and Character tab face portrait are otherwise
  unchanged.

- 1.4.22: the Equipment Sets tab button (and the Sets
  panel title) now uses Blizzard's own Equipment Manager
  button art from the 3.3.5 client
  (`Interface\PaperDollInfoFrame\UI-GearManager-Button`,
  the GearManagerToggleButton NormalTexture in
  PaperDollFrame.xml, shown whole with no icon crop)
  instead of a generic chain chest icon.

- 1.4.23: Currency tab redesigned like the reference
  window: grouped list on the left with emblem icons and
  counts, detail panel on the right with name, icon and
  count, description, maximum for honor/arena points, and
  **Unused** / **Show on backpack** checkboxes. Full-width
  opaque view covering the paperdoll, like Reputation and
  Skills; selected currency remembered in SavedVariables.

- 1.4.24: weapon swaps in combat fixed. Alt+click (equip
  best), the Alt flyout and the swap-arrow list now equip
  main hand / off hand / ranged (slots 16/17/18) during
  combat via the pickup swap (the stock drag path, same as
  equipment sets), instead of the protected
  `EquipItemByName` call that equipped nothing in combat
  and ended at "Could not equip that weapon in combat."
  Armor and tabard changes in combat stay blocked.

- 1.4.25: weapon swap in combat actually fixed. The
  1.4.24 pickup swap called the partially protected
  `PickupInventoryItem` from addon code, which does not
  equip in combat and can lock the bag item, so it still
  ended at "Could not equip that weapon in combat." Now
  Alt+click on a weapon slot runs a preset secure
  `/equipslot` macro (best bag alternative, refreshed out
  of combat, shown by a `[mod:alt]` state driver), and
  flyout/swap-list icons opened before combat carry the
  same secure macro. Plain clicks that cannot equip in
  combat, dragging, unequipping and set equips in combat
  are blocked with guidance instead of the locking pickup
  path; locked/global-cooldown refusals are reported so
  you can click again. `/charforever debug` shows the
  weapon overlays, their macro and lock state.

- 1.4.26: weapon swaps are Alt+left-click only on every
  surface — weapon slot, Alt flyout icons and swap-arrow
  list rows (secure flyout/list overlays now arm only
  `alt-type1` for weapons; plain/right clicks and
  Alt+Shift/Ctrl never swap a weapon and explain in chat).
  Armor flyout/list clicks are unchanged.

- 1.4.27: shortcuts restored to the original WoW 3.3.5
  paperdoll defaults. Alt no longer does anything on the
  paperdoll (like stock): the Alt-hover swap flyout, the
  "Place In Bags" bag icon, Alt+click equip-best and the
  Alt+left-click weapon swap from 1.4.26 are removed.
  Plain left-click picks up/drops, plain right-click uses
  trinket/tabard, Shift+left links, Ctrl+left dresses up,
  Shift+right sockets, Shift hover compares, and combined
  modifiers do nothing. Swap arrows still open the bag-item
  list and plain left-click equips (Shift+left links,
  Ctrl+left dresses up on list rows). In combat, plain
  left-click on a weapon slot swaps the best bag
  alternative through the preset secure button (sheet must
  be open when combat starts); a swap list opened before
  combat plain-clicks its weapon in the same way.

- 1.4.28: weapon swap in combat works when the sheet is
  opened during combat (Alan, bear form): weapon-slot
  secure buttons stay armed faded while the sheet is
  closed, with secure hover/state/click snippets that
  hide/refuse clicks behind the closed sheet and re-arm
  on combat, modifier or form changes, so plain
  left-click swaps with no modifier. Weapon swap-arrow
  lists are preset out of combat automatically (10
  visible rows per weapon slot), so a list first opened
  in combat plain-clicks its weapon in; scrolled or
  bag-changed rows refuse instead of equipping a
  different weapon than the label shows. Stock
  shortcuts unchanged; `/charforever debug` also shows
  preset swap-list rows.

- 1.4.29: fixed the freeze when pressing C to open the
  sheet after 1.4.28. The weapon swap-list preset (three
  bag scans, three menu open/close cycles, ~70 secure
  overlay writes) ran on every open, tab switch and
  equipment-slot hover, and opening refreshed the whole
  sheet twice. The preset is now cached by a bag/
  equipment/geometry signature and runs once per change,
  the best weapon per slot is found in one bag scan, and
  opening selects/refreshes once. Weapon swap in combat
  and stock shortcuts unchanged.

- 1.4.30: Alt swap/remove restored on the paperdoll, like
  the original character panel (Alan): Alt+left-click any
  equipment slot opens its swap list, with a "Place In
  Bags" button under the list to remove the equipped item
  into the bags (disabled on empty slots; bags-full and
  locked items are reported and the item stays equipped).
  Alt+left-click a swap-list row equips that item. In
  combat Alt+left-click on a weapon slot swaps the best
  bag alternative through the preset secure button, same
  as plain left-click; removing gear in combat stays
  blocked with a chat message. CharForever only --
  BagForever keeps its stock bag shortcuts with no Alt
  function. All other shortcuts unchanged.

- 1.4.31: "Unknown macro option: stance:3" (Alan photo,
  Alt swap list open): the 3.3.5 shapeshift macro
  conditional is [form:n], never [stance:n], and every
  macro conditional in the addon was audited to use form
  only -- the secure
  form state driver that re-arms the weapon-swap buttons
  on shapeshift uses [form:1]..[form:6] only. Alt+left
  click swap/remove and the in-combat weapon swap macro
  (/equipslot [combat], plain and Alt+left click) are
  unchanged; `/charforever debug` now also shows each
  weapon slot's alt-type1, alt macro and cfform state.

- 1.4.32: pressing Alt in combat to swap weapons froze
  the client. The 30 dedicated swap-list row overlays no
  longer carry secure state drivers (33 overlays x 3
  drivers re-evaluated on every modifier press); only the
  3 weapon-slot overlays keep the combat/modifier/form
  drivers, and every secure Show/Hide snippet is now
  guarded by IsShown so a rearm cannot ping-pong with
  OnEnter. MODIFIER_STATE_CHANGED no longer calls the
  secure template's OnEnter script from insecure code and
  only rebuilds the hover tooltip on Shift changes --
  a plain Alt press just dims the swap arrows. Alt+left
  click swap/remove and the in-combat weapon swap are
  unchanged; a swap list opened under a stationary mouse
  arms its row when the mouse moves onto it.

- 1.4.33: the "Place In Bags" button icon is now
  exactly like the BagForever Bags title icon (the
  original backpack): INV_Misc_Bag_08 cropped
  0.08-0.92, inset inside a 34x34 frame with the gold
  minimap tracking ring over it. The button and swap
  menu grew 8px to fit it; behavior unchanged.

- 1.4.34: weapon swap list is armed on every open. A row
  button hides itself when the mouse crosses its spot while
  the list is closed and rows have no state drivers (the
  1.4.32 Alt freeze), so a list opened in combat could eat
  the click on the plain row ("That weapon is not armed in
  this list: scroll to the top, tap Shift..."). Now the
  swap arrow click and the weapon slot click re-Show the
  preset row buttons through secure snippets, in combat a
  weapon list shows only the 10 preset rows and does not
  scroll, and the messages no longer mention Shift or
  scrolling. Audit against the original character panel
  also added what was missing: the ammo slot beside the
  ranged weapon (stack count, swap arrow, Alt list), guild
  and rank, hearthstone bind location and gold in General
  stats, and active pet health/armor/damage in Pets &
  Mounts. Everything else from the original panel was
  already here: equipment, model, stats, resistances,
  titles, equipment manager, reputation, skills, currency
  (honor/arena/honorable kills), companions and mounts.

- 1.4.35: Alt+left-click reliably opens the swap/remove
  list. It now acts on mouse down instead of only on the
  mouse-up click (which the drag registration, an early
  Alt release or a secure overlay could eat), with guards
  so the matching mouse-up and the outside-click catcher
  do not close the list again. Pressing Alt also lights
  up the swap arrows. Weapon swap in combat is unchanged.

- 1.4.36: holding Alt alone over an equipment slot opens
  the swap/remove flyout, like the original panel (Alan:
  CharForever needed Alt+left-click, and the weapon could
  not be changed in combat through the box). No click is
  needed to open; moving to another slot with Alt held
  switches the flyout, releasing Alt over the slot or
  inside the flyout keeps it open to click, and it closes
  a moment after the mouse leaves slot+flyout (Esc, click
  outside, row click and Place In Bags still close it;
  Alt+left-click remains a toggle, arrows unchanged). The
  flyout anchors on the swap arrow, the exact geometry
  the weapon rows were preset at, and the Alt press / slot
  hover re-Shows the preset secure weapon rows through
  the weapon slot overlays' existing modifier/enter
  snippets -- no new state drivers (1.4.32 freeze) -- so
  clicking a weapon row swaps in combat, bear form and
  sheet-opened-in-combat included. Armor/trinket/tabard/
  ammo flyouts open in combat too, but their rows now run
  a [nocombat] macro and refuse with the weapons-only
  message, as does Place In Bags. The outside-click
  catcher moved below the sheet so it no longer blocks
  slot hover or trinket right-click while the flyout is
  open. Shift compare/link/socket, Ctrl dress-up,
  right-click trinket/tabard use and plain pickup/drag
  are unchanged; Alt+Shift/Ctrl still do nothing.

- 1.4.37: weapon list stays armed regardless of bag
  changes (Alan photo: "That weapon is not armed in this
  list (bags changed since combat started...)"). The
  preset only ran while the sheet was shown out of
  combat, so bag/equipment changes with the sheet closed
  left stale rows, and one swap in combat re-sorted the
  list away from its preset rows. Now the preset runs
  out of combat whether the sheet is open or closed
  (debounced while closed; the sheet is shown at alpha 0
  in the same execution when hidden, so nothing flickers
  and looting does not re-preset on every bag update),
  every weapon in the bags (top 20 per slot) or equipped
  at preset time is pooled as a preset name macro that a
  row click selects when its exact preset row no longer
  matches, and a weapon list opened in combat aligns the
  plain menu onto the preset row buttons if the sheet
  moved or the menu clamp changed. The swapped-out
  weapon can be clicked back in from the list. Only a
  weapon first looted during combat cannot be armed
  until combat ends -- no secure button may be created
  for it in combat -- and the chat message now says to
  right-click it in the bags instead of looping back to
  the list. `/charforever debug` also shows the pooled
  weapon count per slot.

- 1.4.38: the custom swap box is removed and the
  original flyout box put in its place (Alan: "remove
  essa caixa e ponha do original"). No more wide name
  list, title, scroll bar or Place In Bags bar: the
  flyout is now the stock EquipmentFlyout -- 
  UI-GearManager-Flyout background slices, 37x37
  icon-only cells, 5 per row, 4 rows per page with
  prev/next paging, Place in Bags
  (UI-GearManager-ItemIntoBag) as the first cell, item
  tooltip on hover, weapons/ammo flyout below the slot
  like stock. Alt alone, Alt+left-click, swap arrows,
  weapon swap in combat through the preset secure
  cells and every other shortcut are unchanged.

- 1.4.39: weapon swap in combat through the original
  flyout grid fixed, and the looted/bags-changed chat
  message removed entirely (Alan). The menu's
  Raise()/toplevel lifted the plain grid cells above the
  preset secure cell buttons, so clicks landed on plain
  cells that cannot equip in combat; the other weapon
  slots' overlapping cell buttons also ate clicks. The
  menu now sits at a fixed level below the secure cells
  and is never raised, opening the flyout securely shows
  only the open slot's cells, and an overlapping cell
  button equips the labelled weapon through the open
  slot's preset macro. The closed-sheet preset debounce
  is shorter so a just-looted weapon is pooled sooner.

- 1.4.40: stock-behavior audit (Alan: "deixe tudo
  original do jogo para o jogo nao identificar como
  bot"). The whole addon was audited for anything
  automated or bot-like -- timers/OnUpdate actions,
  auto-equip or auto-swap without a click, addon-channel
  messages, protected calls or macro execution not
  coming from a click, refresh loops that act, anything
  acting while AFK. Nothing of the kind was found and
  no behavior changed: every equip, swap, item use,
  summon and other game action already came 1:1 from a
  physical click (or drag/key/slash command), the timers
  only refresh the display or prepare secure buttons out
  of combat, and the Alt flyout on hover is the original
  panel's display-only behavior. See the "Stock behavior
  only, no automation" note above.

- 1.4.41: Pets & Mounts redesigned as a retail / WoW
  Forever Collections view (Alan: "tem como por nesse
  estilo"): full-width panel covering the paperdoll,
  Pets/Mounts tabs with collected counts, name search,
  6-wide icon grid of learned companions/mounts, large
  3D preview with name/status/summary and
  Summon/Dismiss + Random buttons. Summoning stays
  click-only; hover, search and tab switches only
  preview/filter.

- 1.4.42: Pets & Mounts grid hover no longer selects or
  changes the 3D preview (Alan could not click to select
  and just look at a mount/pet because hovering already
  selected it). Hover only shows the tooltip; a plain
  click selects/previews without summoning, and
  double-click, Summon/Dismiss or Random summons/dismisses.

- 1.4.44: Metamorphosis no longer freezes the panel
  (Alan asked to verify the form, then keep the fix:
  "sem remover a metamorfose"). Metamorphosis is not a
  shapeshift stance in 3.3.5, it is an aura (spell
  47241) that swaps the player model, and casting or
  expiring it fired a burst of events, each rebuilding
  the whole sheet at once. Form, aura, stat and
  cooldown refreshes are now coalesced per kind (one
  refresh of each ~0.15-0.2s after the burst), the 3D
  model only reloads when the form signature
  (shapeshift index + Metamorphosis aura) actually
  changes, GearScore is cached for 2s (invalidated on
  equipment change), and a closed sheet does no model
  work -- it reloads when opened. Display refresh
  only; nothing is automated.

- 1.4.45: full freeze audit -- every event, OnUpdate
  timer, refresh loop, secure state driver, tooltip,
  3D model, Pets & Mounts and the Alt flyout.
  Coalesce/cache/guard-hidden only, no behavior change
  (stock click matrix, Alt flyout, in-combat weapon
  swap and the 1.4.44 Metamorphosis fix untouched,
  nothing automated). Hidden or covered panels no
  longer refresh: stats rebuild only on the Character
  tab, equipment only while the paperdoll shows, side
  panels (Reputation/Currency/Sets/Titles/Skills/Pets)
  only when their own events fire or the tab opens,
  and the model/portraits only while visible. Bag
  scans are cached by a bag-version counter (weapon
  preset signature, flyout item lists, item info),
  and bag-change bursts with the sheet closed debounce
  into one weapon sync. The Pets preview only reloads
  its 3D creature when the selection changes, pet
  search keystrokes coalesce into one grid rebuild,
  and hovering the Pets/Mounts toggles no longer
  rebuilds the grid. Model drag / hold-button OnUpdate
  scripts exist only while dragging/holding, the
  Alt-flyout watcher hides with the sheet, the refresh
  scheduler reuses one timer and merges overlapping
  refreshes, stat rows keep a single script set with
  cached font fitting, the set-icon picker filter is
  cached, and secure enter/state snippets loop only
  their own slot's rows.

- 1.4.63: spell item targeting on equipped items
  works like stock (Alan's photo: use an Eternal
  Belt Buckle, click the equipped belt -- it popped
  "CharForever has been blocked from an action only
  available to the Blizzard UI"). Every equipment
  slot now carries a secure overlay with the
  target-slot preset, so the secure handler applies
  the buckle/enchant/armor kit/spellthread/stone to
  the equipped item; right-click cancels targeting
  like stock, and flyout rows target the labelled
  bag item instead of equipping it first. Replace
  CharForever.lua AND CharForever.toc (keep media/)
  and /reload, use a buckle (or any item-target
  spell) and left-click the equipped belt to apply
  it, repeat and right-click a slot to cancel, and
  check plain click pickup, Alt flyout, Shift link,
  Ctrl dressing room, Shift+right socketing and
  trinket/tabard right-click use still work.
- 1.4.62: closing the character panel while
  hovering an item no longer leaves the item tooltip
  floating over the world (Alan's photo). The same
  stale-tooltip cleanup covers the swap flyout
  (Esc / click outside while hovering a row), tab
  switches that cover the paperdoll, collapsing the
  side panel, the set-icon picker, and refreshes
  that hide the hovered row; tooltips owned by bags,
  action bars or other addons are never touched.
  Replace CharForever.lua AND CharForever.toc (keep
  media/) and /reload, hover an equipped item, close
  the panel with C, Esc and the close button, and
  check the tooltip goes with it every time.
- 1.4.61: combat-condition audit (Alan: the game
  already enforces this). Equip macros no longer carry
  [combat]/[nocombat] conditionals -- the game itself
  allows only weapon swaps in combat and refuses
  armor/trinket/tabard/ammo equips there, with its own
  error. What stays is client secure-frame mechanics,
  not the game rule: secure overlays are still preset
  out of combat, the weapon-slot macro is still armed
  only in combat by its secure PreClick wrap (so plain
  click pickup and the Alt flyout stay stock out of
  combat), and pickup/socket/Place In Bags keep their
  guards because addon-code pickup in combat can lock
  the item. Replace CharForever.lua AND CharForever.toc
  (keep media/) and /reload.
- 1.4.60: exact off-hand weapon swap in combat. The
  pooled flyout macro is keyed by the full item string
  from the bag link instead of the item name, so a
  duplicate/heirloom one-hander equips into the off
  hand instead of resolving to the main-hand instance.
- 1.4.59: colored companion preview workaround. Father
  Winter's Helper and Winter's Little Helper preview
  white through SetCreature with the HD patch (the plain
  PlayerModel does not composite their baked NPC
  texture). When the selected companion is summoned and
  the live "pet" unit really is that companion (name
  checked, so a Hunter/Warlock combat pet is never shown
  instead), the preview now uses SetUnit("pet") and
  renders the live unit in color; every other case keeps
  the plain SetCreature preview. The two helpers show
  "Summon for color" while not summoned, and
  /charforever debug prints petPreviewSource=
  (unit/creature/icon). Nothing is summoned
  automatically: click previews, double-click or Summon
  summons, then the preview turns colored. Replace
  CharForever.lua AND CharForever.toc (keep the media
  folder) and /reload, summon a helper, and check the
  preview plus the debug line.
- 1.4.58: revert of 1.4.57. The Pets & Mounts preview
  is back to a plain PlayerModel with SetCreature,
  exactly as before the DressUpModel change. Click to
  preview, double-click to summon, drag to rotate and
  the icon fallback are unchanged. Replace
  CharForever.lua AND CharForever.toc (keep the media
  folder) and /reload.
- 1.4.57: Pets & Mounts preview white-model fix (reverted in 1.4.58).
  Father Winter's Helper showed completely white /
  untextured in the preview with the HD patch
  installed, even though its baked NPC texture exists
  in that patch: a plain PlayerModel does not compose
  the baked CreatureDisplayInfoExtra texture for
  companions whose display is a character model. The
  preview now uses a DressUpModel with the same
  SetCreature call (falling back to PlayerModel if
  unavailable). Click to preview, double-click to
  summon, drag to rotate and the icon fallback are
  unchanged. Replace CharForever.lua AND
  CharForever.toc (keep the media folder) and /reload,
  then check Father Winter's Helper in Pets & Mounts:
  it should show its colored clothes instead of white.
  If it is still white, summon it in the world (white
  there too means the installed HD MPQ, not the
  preview) and send the /charforever debug line, which
  now prints the preview model type.
- 1.4.56: combat refresh audit, checked against
  nameplates on for friendly units and enemy
  units/pets/guardians/totems. CharForever does not
  scan nameplates or register mouseover/nameplate
  events, so the plates themselves cost it nothing;
  what many units in combat do is fire a steady
  stream of health/power/aura events. Current
  health/power events for the player no longer
  rebuild the sheet at all (it shows max health/
  power; max changes still refresh), pet health/
  power/aura/stat events refresh only the Pet panel,
  side-panel-only events (reputation, currency,
  titles, skills, companions, sets, durability, XP,
  other players' pets) refresh only while their own
  tab is up, spell cooldown events (every GCD) no
  longer schedule an equipment refresh, and full-
  sheet/equipment refreshes in combat run at most
  once per 0.5s instead of ~6x a second under an
  aura/proc stream. Stock click matrix, Alt flyout,
  in-combat weapon swap, Pet tab classes, resistance
  colors and the Metamorphosis fix are untouched.
  Replace CharForever.lua AND CharForever.toc (keep
  the media folder) and /reload.
- 1.4.55: full audit fixes, no stock-behavior change
  (click matrix, Alt flyout, in-combat weapon swap, Pet
  tab classes, resistance colors and the Metamorphosis
  fix untouched). Unit events for other units (target,
  raid, ...) no longer refresh the sheet, pet events
  only refresh on the Pet tab, and pet-bar cooldown
  refreshes coalesce instead of rebuilding on every
  cooldown event. Clicking an armor/trinket/tabard/ammo
  flyout row in combat now prints the weapons-only
  message and keeps the list open instead of silently
  closing it. Titles/picker hover-leave recolors only,
  known titles are cached, set-icon hover no longer
  rescans every set, equipping an own set refuses while
  the cursor holds an item, a UI-scale change re-presets
  the weapon overlays, and a weapon-preset error can no
  longer leave the sheet invisible/stuck.
- 1.4.54: the Pet tab now carries the stock pet
  action bar (slots 1-10: Attack/Follow/Stay, the
  pet's abilities and its stance, stock tooltips,
  cooldowns, active highlight and autocast state)
  and, for Hunters, the stock Feed Pet spell (6991)
  beside it -- click Feed Pet, then click the food
  in your bags yourself; no food is chosen or fed
  automatically. Left-click casts through secure
  overlays preset out of combat, right-click toggles
  autocast like the default pet bar (refused with a
  chat message in combat), drag picks the pet action
  up like stock. The pet model area is slightly
  shorter to fit the bar under the health/power/XP
  bars.
- 1.4.53: audited the Pet tab against the stock
  3.3.5 pet paperdoll (Alan's photo of its top-left
  icons). The missing pieces are in: the two gold
  rotate buttons over the pet model (hold to keep
  turning, drag still works) and the stock
  happiness face icon under them (green happy,
  yellow content, red unhappy, stock tooltip),
  shown only for a Hunter pet reporting happiness.
- 1.4.52: the Pet tab diet is now its own full-size
  row under Resistances (gold "Diet:" label, white
  value, like the stock pet sheet) instead of small
  faded text squeezed against the bottom border.
  Every food type is read (a bear eats six; only
  five showed before), with the stable API as
  fallback for the current pet.
- 1.4.51: resistance colors now match the stock
  3.3.5 FrameXML exactly. On the Pet tab they color
  by the value itself (green above 0, white at 0,
  red below 0), so a pet's own 70 resistance shows
  green with no buff up; on the character sheet
  green/red/white follows positive vs |negative|.
  Pet Damage colors from the stock total bonus
  (physical bonus and percent modifier). Pet
  Stamina/Power/Armor in green is stock: inherited
  scaling reports as a positive buff amount.
- 1.4.50: resistance values color exactly like the
  stock 3.3.5 sheet on both tabs -- white normally,
  green when a buff raises them, red when a debuff
  lowers them. The Pet tab now also falls back to
  effective vs base when the client does not report
  the pet's buff amounts, so a buffed pet resistance
  no longer stays white. The character Resistances
  section moved up right after Base Stats (it was
  buried at the bottom of the scroll) and lists the
  five stock schools in stock order (Arcane, Fire,
  Nature, Frost, Shadow); the always-0 Holy row is
  gone, as there is no Holy resistance stat in 3.3.5.
- 1.4.49: the Pets & Mounts Collections summary no
  longer shows your active pet (name, level, happiness,
  health, armor and damage) under the companion/mount
  preview in either section -- that looked wrong under
  a mount. It lives on the Pet tab now; Collections
  keeps only the companion/mount counts and the
  click/double-click hint.
- 1.4.48: Pet tab stat values now color exactly like
  the stock 3.3.5 pet paperdoll -- white normally,
  green only when the API reports a positive buff
  amount, red when it reports a negative one. Armor
  was always green (UnitArmor's armor return was read
  as the buff amount; the real buff amounts are the
  fourth/fifth returns), Damage now colors from
  UnitDamage's physical bonus amounts, Spell Bonus is
  green when positive (like the +201 in Alan's photo)
  and white at zero, and Power adds the negative buff
  amount instead of subtracting it.
- 1.4.47: the Pet tab now exists only for Hunter,
  Warlock, Mage and Death Knight, like the stock
  3.3.5 pet paperdoll. Other classes get no Pet tab
  button or panel (the remaining tabs close the gap),
  and a saved Pet tab or `/charforever pet` falls back
  to Character.
- 1.4.46: new Pet tab for the active pet (Alan's
  Devilsaur photo: "faltou essa tabela para quem usa
  hunter warlock mage"), like the stock pet paperdoll:
  3D model (drag to rotate), name, level/family,
  happiness, health/power/experience bars,
  Strength/Agility/Stamina/Intellect/Spirit, Power,
  Damage, Spell Bonus, Armor and the five pet
  resistances, plus diet/loyalty/remaining time where
  reported. Works for Hunter pets, Warlock demons,
  Mage Water Elementals and Death Knight ghouls;
  empty state with no pet out. `/charforever pet`
  opens it (Pets & Mounts Collections unchanged on
  `/charforever pets`). Display only, coalesced
  refreshes, model reloads only when the pet changes.
