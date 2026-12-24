# CharForever

A character sheet addon for World of Warcraft 3.3.5a (WotLK,
Interface 30300), styled after the WoW Forever character window:
dark window, gold accents, paperdoll equipment columns around a
3D model on the left, and a scrollable stats panel on the right.
UI text is in English.

Version: 1.0.9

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

- Character name title, race/class/level in gold, portrait ring.
- Equipment columns left and right of the model, weapons below,
  quality borders, stack counts, durability %, cooldown spiral.
- 3D model: drag to rotate, mouse wheel or magnifier buttons to zoom,
  arrow buttons to rotate and circular arrow to reset. The five gold
  FontAwesome buttons sit in a centered row under the class/level
  line (icons in `media/`).
- Right-click an equipped item to unequip it to your backpack,
  drag items on/off slots, Shift-click to link, Ctrl-click for
  the dressing room. Equipment changes are blocked in combat
  with a chat message.
- Stats panel with collapsible sections: General (health, power,
  movement speed, level, experience, rested, average item level,
  armor), Primary Attributes, Melee, Ranged, Spell, Defense and
  Resistances. Updates live as gear and stats change.
- Tabs at the top right: Character, Reputation (expandable
  faction list with standing and progress) and Currency (honor,
  arena points, lifetime kills and token currencies).
- The C key, Reputation and Currency toggles open CharForever
  instead of the default windows. The original character window
  stays available with `/charforever default`.
- Draggable window, position and scale saved per account,
  Esc closes it.

## Commands

- `/charforever` — open/close
- `/charforever reputation` — open the Reputation tab
- `/charforever currency` — open the Currency tab
- `/charforever default` — open the original character window
- `/charforever scale 0.5-1.5` — set window scale
- `/charforever reset` — reset position and scale
- `/charforever version` — show version

`/cforever` works as a short alias.

## Notes

- Talents, glyphs, skills and PvP tabs of the default window are
  not replaced; they still open normally.
- Average item level is the mean of equipped items (shirt
  excluded), not a gear score.

Hold Alt while hovering an equipped slot for a swap hint;
Alt+click in BagForever swaps the item.
