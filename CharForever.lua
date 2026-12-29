-- CharForever 1.4.63
-- Character sheet in WoW Forever style for WoW 3.3.5a.
-- Dark window, paperdoll + 3D model on the left, stats on
-- the right, plus Sets, Titles, Skills, Pets, Reputation
-- and Currency tabs.

local VERSION = "1.4.63"
-- 1.4.63 (Alan photo: use an Eternal Belt Buckle,
-- click the equipped belt, "CharForever has been
-- blocked from an action only available to the
-- Blizzard UI"): using the buckle (like an enchant,
-- armor kit, spellthread or sharpening stone)
-- leaves a spell waiting for an item target, and
-- the plain belt slot answered that click with
-- PickupInventoryItem from addon code -- protected
-- while a spell targets an item, hence the block.
-- Every non-weapon equipment slot now carries the
-- same UIParent secure overlay trinkets/tabard
-- already had (right-click use stays trinket/
-- tabard only; other slots get a noop type2), with
-- target-slot1 preset to the equipment slot and no
-- target-bag, so the secure handler itself targets
-- the pending spell at the equipped item
-- (UseInventoryItem(slot) in secure code), exactly
-- like BagForever's target-bag1/target-slot1 for
-- bag items. Weapon slots preset the same
-- target-slot1 on their existing overlay (macro
-- still armed only in combat by its wrap, so an
-- out-of-combat enchant/poison click targets the
-- equipped weapon instead of picking it up).
-- While a spell is targeting, insecure click/drag/
-- Alt-flyout/Place In Bags paths all stand aside
-- (never Pickup/SpellStopTargeting from addon
-- code): left click is completed by the secure
-- handler, right click cancels through a one-click
-- secure type2="stop" restored in PostClick, and
-- flyout rows disarm their equip macro for that
-- click out of combat so the spell targets the
-- labelled bag item instead of equipping it first.
-- Tradeoffs, same family as the other overlays:
-- closing/moving the sheet in combat leaves the
-- faded slot overlays mouse-armed at the old spot
-- until combat ends, opening it in combat after
-- closing it out of combat leaves them mouse-
-- disabled (plain slot underneath: targeting
-- clicks there do nothing, Esc cancels, no block
-- popup), and a targeting click on a weapon slot
-- or weapon flyout row in combat still runs the
-- preset swap macro first, because no attribute
-- may be rewritten under combat lockdown.
-- 1.4.62 (Alan photo: hover an item, close the
-- character panel, the item tooltip stays floating
-- over the world): GameTooltip is a separate
-- UIParent frame, so hiding the sheet does not hide
-- it and the slot OnLeave never fires when its
-- parent window disappears under the mouse. A
-- central stale-tooltip check now runs when the
-- sheet, the swap flyout or the set-icon picker
-- hides, after a tab switch / side-panel toggle,
-- and at the end of a sheet refresh: if the tooltip
-- owner is a CharForever frame (secure overlays
-- resolve through their plain button, since the
-- overlays themselves stay shown at alpha 0 on
-- UIParent) and that owner is no longer visible,
-- GameTooltip and the Shift-compare ShoppingTooltip
-- hide with it. A tooltip owned by anything else
-- (bags, action bars, other addons) or by a still
-- visible CharForever button (tab, expand arrow,
-- equipment slot during a weapon preset) is left
-- alone. Closing the sheet also clears the hovered
-- slot/arrow state, so a later Shift/Alt press
-- cannot rebuild a tooltip for a closed sheet.
-- 1.4.61 (Alan: no need for combat conditions the
-- game already enforces -- audit them): the equip
-- macros no longer carry [combat] / [nocombat]
-- conditionals. The game itself only allows weapon
-- swaps in combat and refuses armor/trinket/tabard/
-- ammo equips there, so /equipslot needs no addon
-- conditional to repeat that rule; the pooled
-- item-string macros, the weapon-slot macro and the
-- shared swap-row macros are now plain /equipslot.
-- What stays is not the game rule but the client
-- secure-frame rule: attributes/position/mouse of a
-- secure overlay can only be preset out of combat
-- (InCombatLockdown sync/preset guards), the
-- cfcombat state driver + wrapped PreClick that arm
-- the weapon-slot macro only in combat so plain
-- click pickup and Alt flyout stay stock out of
-- combat, and the pickup/socket/Place In Bags
-- guards, because PickupInventoryItem from addon
-- code in combat can lock the item -- the game
-- refusing the swap does not prevent that lock.
-- 1.4.60 (Alan: heirloom / any weapon in the off
-- hand will not swap in combat from the panel): the
-- pooled flyout macro that arms a weapon row in
-- combat was keyed by item ID and ran
-- /equipslot <slot> <item NAME>. For the
-- off hand that name lookup is ambiguous -- a
-- one-hander (heirlooms included, quality 7 / item
-- level 1) whose name matches the equipped main
-- hand, or another copy in the bags, resolves to
-- the wrong instance and the swap silently does
-- nothing, while the main hand happened to work.
-- Pooled macros are now keyed by the full item
-- string from the bag link (item:id:enchant:...,
-- colons sanitized for the secure attribute name)
-- and run /equipslot <slot> item:...,
-- so the exact labelled off-hand weapon equips.
-- The exact preset row still runs its bag
-- coordinate macro, and plain slot click, Alt
-- flyout, Place In Bags and the click matrix are
-- unchanged. A failed weapon preset also no
-- longer consumes the preset signature, so the
-- next open/hover out of combat retries instead
-- of leaving stale rows armed for the next combat.
-- 1.4.59: colored companion preview workaround for
-- character-model companions (Father Winter's Helper
-- and Winter's Little Helper render white through
-- SetCreature with the HD patch, because the plain
-- PlayerModel does not composite their baked NPC
-- texture). When the selected companion is summoned
-- and the live "pet" unit really is that companion
-- (name checked, so a Hunter/Warlock combat pet is
-- never shown instead), the preview now uses
-- PlayerModel:SetUnit("pet"), which renders the
-- live unit with its baked texture in color. Every
-- other case keeps the plain SetCreature preview
-- from 1.4.58; the two helpers show a "Summon for
-- color" hint while not summoned, and
-- /charforever debug prints petPreviewSource=
-- (unit/creature/icon) so Alan's test says which
-- path ran. Click to preview, double-click to
-- summon, drag to rotate and the icon fallback are
-- unchanged; nothing is summoned automatically.
-- 1.4.58: revert of 1.4.57 at Alan's request. The
-- Pets & Mounts preview is back to a plain PlayerModel
-- with SetCreature, exactly as before 1.4.57; the
-- DressUpModel preview and its debug fields are removed.
-- Click to preview, double-click to summon, drag to
-- rotate and the icon fallback are unchanged.
-- 1.4.56 (Alan photo: nameplates on for friendly
-- units and enemy units/pets/guardians/totems --
-- how do the addons behave in combat with that on):
-- neither addon scans nameplates or registers
-- mouseover/nameplate events, so the plates
-- themselves cost nothing here; what combat with
-- many units does is fire a steady stream of
-- UNIT_HEALTH / UNIT_POWER / UNIT_AURA and friends.
-- The sheet shows max health/power only, so current
-- health/power events for the player no longer
-- schedule a rebuild at all (max changes still do,
-- via UNIT_MAXHEALTH / UNIT_MAXMANA); pet health/
-- power/aura/stat events refresh only the Pet panel
-- (new coalesced "petpanel" kind), not header +
-- equipment + stats; side-panel-only events
-- (faction, currency, titles, skills, companions,
-- sets, durability, XP, other players' pets) mark
-- the panel dirty and refresh only while their own
-- tab is up instead of falling through to a full
-- sheet rebuild; SPELL_UPDATE_COOLDOWN (every GCD)
-- no longer schedules an equipment refresh -- item
-- cooldowns arrive via BAG_UPDATE_COOLDOWN; and
-- full-sheet / equipment refreshes in combat are
-- throttled to at most one per 0.5s in the
-- scheduler, so an aura/proc stream cannot rebuild
-- the sheet ~6x a second while it is open. Stock
-- click matrix, Alt flyout, in-combat weapon swap,
-- Pet tab and the Metamorphosis fix are untouched.
-- 1.4.55: full audit fixes, no behavior change to the
-- stock click matrix, Alt flyout, in-combat weapon swap,
-- Pet tab classes, resistance colors or the 1.4.44
-- Metamorphosis fix. UNIT_* / portrait events for other
-- units (target, raid, ...) no longer schedule a sheet
-- refresh, and pet health/power events only refresh
-- while the Pet tab is up; pet-bar cooldown refreshes
-- coalesce through the scheduler instead of rebuilding
-- the bar (and re-syncing its secure overlays) on every
-- SPELL_UPDATE_COOLDOWN / BAG_UPDATE_COOLDOWN; clicking
-- an armor/trinket/tabard/ammo flyout row in combat now
-- prints the weapons-only message and keeps the list
-- open, like the plain row and Place In Bags, instead
-- of silently closing it through the secure overlay;
-- Titles and set-icon picker hover-leave recolor only
-- (no full title scan / grid rebuild per hover), known
-- titles are cached until KNOWN_TITLES_UPDATE, and set
-- icon hover reuses the entry RefreshSets computed
-- instead of rescanning every set; equipping an own
-- equipment set refuses while the cursor holds an item,
-- so the pickup sequence cannot swap/bag the held item;
-- the weapon preset signature uses effective scale, so
-- a UI-scale change re-presets the overlays, and a
-- preset error can no longer leave the sheet shown at
-- alpha 0 with presettingSwap stuck on.
-- 1.4.54 (Alan: standard game pieces are still
-- missing, e.g. the Hunter ability that uses food
-- as a reagent to feed the pet): the Pet tab now
-- carries the stock pet action bar (slots 1-10:
-- Attack/Follow/Stay, the pet's abilities and its
-- stance, exactly as placed on the default pet bar)
-- and, for Hunters, the stock Feed Pet spell (6991)
-- beside it. One physical click does one stock
-- action through secure overlays preset out of
-- combat: left-click casts the pet action, right-
-- click toggles autocast like the default pet bar
-- (out of combat; in combat it refuses with a chat
-- message instead of a taint error), drag picks the
-- pet action up like stock. Feed Pet is the plain
-- spell: click it, then click the food in your bags
-- yourself -- no food is chosen or fed automatically.
-- Tooltips, cooldowns, active stance and autocast
-- state mirror the stock pet bar.
-- 1.4.53 (Alan photo of the stock pet panel top-left
-- icons, "e o que falta verifique"): audited the Pet
-- tab against the stock 3.3.5 PetPaperDollFrame. The
-- missing pieces were its two rotate buttons and the
-- happiness face icon under them. Both are in now:
-- gold rotate-left/right buttons over the pet model
-- (hold to keep turning, drag still works) and the
-- stock UI-PetHappiness face (green happy, yellow
-- content, red unhappy) with the stock tooltip,
-- shown only for a Hunter pet that reports happiness.
-- Everything else stock was already there: portrait,
-- name, level/family, health/power/XP bars, stat
-- table, resistances, diet, loyalty, remaining time.
-- 1.4.52 (Alan: "faltou o diet: meat"): the Pet tab
-- diet was a small faded line squeezed against the
-- bottom border under the resistances, easy to miss
-- (and only the first five food types were read, so
-- a bear's sixth type never showed). Diet is now its
-- own full-size row under Resistances -- gold label,
-- white value, like the stock pet sheet -- reading
-- every type GetPetFoodTypes returns, with
-- GetStablePetFoodTypes(0) as the stock fallback.
-- Stat/resistance rows tightened slightly so Diet,
-- loyalty and remaining time all fit inside the
-- panel with clear space.
-- 1.4.51 (Alan photo: pet resistances 70 all white,
-- "resistences" should be green): checked against
-- the stock 3.3.5 FrameXML. Pet resistances do NOT
-- color from buff amounts -- PetPaperDollFrame_
-- SetResistances colors by the value itself: green
-- above 0, white at 0, red below 0 (the 70s are the
-- pet's own resistance, no buff needed). Character
-- resistances use PaperDollFrame_SetResistances:
-- green when positive exceeds |negative|, red when
-- |negative| exceeds positive, white when equal.
-- Pet Damage now also uses the stock totalBonus
-- (physical bonus and percent modifier), and pet
-- Stamina/Power/Armor staying green is stock: the
-- inherited scaling reports as posBuff, which the
-- stock pet sheet colors green.
-- 1.4.50 (Alan: "faltou o status de resistences",
-- stock game colors): resistance values now color
-- exactly like the stock 3.3.5 sheet on both tabs --
-- white normally, green when a buff raises them, red
-- when a debuff lowers them. The Pet tab only read
-- UnitResistance's posBuff/negBuff amounts, which the
-- client does not always report for the pet, so a
-- buffed pet resistance stayed white; it now also
-- falls back to effective vs base, like the character
-- sheet. The character Resistances section also moved
-- up right after Base Stats (it was buried at the very
-- bottom of the scroll, easy to miss) and now lists
-- the five stock schools in stock order -- Arcane,
-- Fire, Nature, Frost, Shadow; Holy has no resistance
-- stat in 3.3.5 and its always-0 row is gone.
-- 1.4.49 (Alan photo: Mounts tab showing the active
-- pet's Health/Armor/Damage under the mount preview,
-- "parece errado"): the Pets & Mounts Collections
-- summary no longer shows the active pet at all --
-- no name/level/happiness and no Health/Armor/Damage
-- line in either the Pets or the Mounts section. That
-- information lives on the Pet tab (1.4.46) now; the
-- Collections detail keeps only the companion/mount
-- counts and the click/double-click hint.
-- 1.4.48 (Alan photo: pet stat values green): Pet tab
-- values now color exactly like the stock 3.3.5 pet
-- paperdoll -- white normally, green only when the
-- API reports a positive buff amount, red when it
-- reports a negative one (negBuff is negative). Armor
-- was always green because UnitArmor's third return
-- (the armor value itself) was read as posBuff; the
-- real posBuff/negBuff are the fourth/fifth returns.
-- Damage now colors from UnitDamage's physical bonus
-- amounts and Spell Bonus is green when positive
-- (it is a bonus, like the +201 in Alan's photo),
-- red when negative, white at zero. Power also adds
-- negBuff instead of subtracting it.
-- 1.4.47 (Alan: "essa tabela tem que ser para essas
-- classes como do padrao de wow 3.3.5"): the Pet tab
-- now exists only for Hunter, Warlock, Mage and Death
-- Knight, like the stock 3.3.5 pet paperdoll classes.
-- Other classes get no Pet tab button or panel (the
-- remaining tabs close the gap), and a saved tab or
-- /charforever pet falls back to Character.
-- 1.4.46 (Alan photo: Devilsaur pet sheet, "faltou
-- essa tabela para quem usa hunter warlock mage"):
-- new Pet tab for the active Hunter pet, Warlock
-- demon, Mage Water Elemental and Death Knight
-- ghoul, like the stock pet paperdoll / reference
-- photo: 3D model (drag to rotate), name, level and
-- family, happiness, health/power and experience
-- bars, Strength/Agility/Stamina/Intellect/Spirit,
-- Power, Damage, Spell Bonus and Armor, the five
-- pet resistances with school icons, plus diet,
-- loyalty and remaining time where the client
-- reports them. Display only; refreshes coalesce
-- through the existing scheduler and the model
-- reloads only when the pet changes. The Pets &
-- Mounts Collections tab is unchanged.
-- 1.4.45: full freeze audit (all events, OnUpdate timers,
-- refresh loops, secure state drivers, tooltips, 3D
-- models, Pets & Mounts, Alt flyout). Coalesce/cache/
-- guard-hidden only, no behavior change: stock click
-- matrix, Alt flyout, in-combat weapon swap and the
-- 1.4.44 Metamorphosis fix are untouched, and nothing
-- is automated. Highlights: hidden/covered panels do
-- no refresh work (stats only on the Character tab,
-- equipment only while the paperdoll shows, side
-- panels only when their own events fire or the tab
-- opens, model/portraits only while visible); bag
-- scans are cached by a bag-version counter bumped on
-- BAG_UPDATE / PLAYER_EQUIPMENT_CHANGED (weapon preset
-- signature, flyout item lists, GetItemInfo results),
-- and hidden-sheet BAG_UPDATE bursts debounce into one
-- weapon sync; the Pets preview only SetCreature when
-- the selected creature changes, pet search refreshes
-- coalesce, and toggle hover no longer rebuilds the
-- grid; model/button OnUpdate scripts exist only while
-- dragging/holding, the Alt-flyout watcher hides with
-- the sheet, the refresh scheduler reuses one OnUpdate
-- closure and merges equipment+all into one pass; stat
-- rows keep one script set, font fitting and stat tips
-- are cached, picker category filtering is cached, and
-- secure enter/state snippets loop only their own
-- slot's rows.
-- 1.4.44 (Alan: keep the Metamorphosis fix, "sem
-- remover a metamorfose"): the 1.4.43 form-refresh
-- fix ships as 1.4.44. Metamorphosis is not a
-- shapeshift stance in 3.3.5, it is an aura (spell
-- 47241) that swaps the player model, and casting or
-- expiring it fired a burst of events (UNIT_AURA,
-- UNIT_MODEL_CHANGED, UNIT_DISPLAYPOWER and many
-- UNIT_* stat events), each rebuilding the whole
-- sheet at once -- that was the panel freeze. Form,
-- aura, stat and cooldown refreshes are now
-- coalesced per kind, the model only reloads when
-- the form signature (shapeshift index +
-- Metamorphosis aura) actually changes, GearScore
-- is cached for 2s, and a closed sheet does no
-- model work (it reloads on open).
-- 1.4.42 (Alan: hovering a mount/pet already selected
-- it, so he could not click to select and just look at
-- it): Pets & Mounts grid hover now only shows the
-- tooltip -- it never changes the selection or the 3D
-- preview. A plain click selects and previews only
-- (no summon); double-click, the Summon/Dismiss button
-- or Random summons/dismisses.
-- 1.4.41 (Alan: Pets/Mounts "tem como por nesse
-- estilo" -- retail / WoW Forever Collections): the
-- Pets & Mounts tab is now a full-width Collections
-- view covering the paperdoll like Skills/Reputation/
-- Currency: Pets and Mounts tabs with collected counts,
-- a name search box and a 6-wide icon grid of learned
-- companions/mounts on the left, large 3D preview with
-- name/status/summary and Summon/Dismiss + Random on
-- the right. Summoning stays click-only (grid icon,
-- Summon or Random); hover, search and tab switches
-- only change the preview/filter, nothing automated.
-- 1.4.40 (Alan: "deixe tudo original do jogo para o jogo
-- nao identificar como bot" -- keep everything stock so
-- the game does not flag it as a bot): full automation
-- audit, no behavior change. Every game action in this
-- addon starts from a physical click, drag, key press or
-- slash command by the player, exactly like the stock
-- character sheet: equip/swap (plain or Alt left click,
-- flyout cell click, set Equip button), trinket/tabard
-- use (plain right click), Place In Bags, socketing,
-- link/dress-up, title change, set save/rename/delete,
-- companion summon/dismiss (icon, Summon or Random
-- button), reputation/currency toggles and profession
-- unlearn (popup Accept). Nothing equips, uses, summons
-- or casts on a timer, on hover, on an event or while
-- AFK: the OnUpdate timers only refresh the display,
-- re-arm secure button attributes out of combat (arming
-- is not executing -- the preset /equipslot macro and
-- the type2="item" use run only on the player's click,
-- through the stock SecureActionButton mechanism every
-- action-bar addon uses), open/close the Alt flyout
-- (stock hover behavior, display only) or rotate/zoom
-- the 3D model while the mouse is held down. There are
-- no addon-channel or chat messages, no programmatic
-- clicks, no macro execution outside a click, and no
-- movement/targeting/combat automation of any kind.
local ADDON = "CharForever"

-- All addon functions live in this one table instead of as
-- individual locals: Lua allows at most 200 local variables
-- in the main chunk, and 105+ local functions plus the state
-- locals below exceeded that ("main function has more than
-- 200 local variables"). F.Name lookups happen at call time,
-- so forward references work without declarations.
local F = {}

local frame
local model
local titleText, classText, versionText
local equipButtons = {}
local secureUseButtons = {}
local secureWeaponButtons = {}
local secureSwapButtons = {}
local secureWeaponSwapButtons = {}
local hoveredEquipButton
local statRows = {}
local repRows = {}
local currencyRows = {}
local tabButtons = {}
local panels = {}
local currentTab = "character"
local rotation = 0
local zoom = 0.45
-- PlayerModel meshes sit slightly left of their frame center;
-- this constant horizontal offset (positive Y moves the mesh
-- right) cancels that at every zoom level, so zooming grows
-- toward the center of the paperdoll instead of drifting left.
-- The model frame itself is already anchored symmetrically
-- (46 / -46) between the equipment columns, and the doll does
-- not move when the side panel opens or closes.
local MODEL_CENTER_Y = 0.10
local draggingModel = false
local lastCursorX = 0
local originalToggleCharacter
local pendingShowTab
local dollFrame, swapMenu, swapCatcher
local swapPlaceButton, swapBgTextures
local swapRows, swapNavFrame, swapPrevButton, swapNextButton
local swapSlot
local swapArrows = {}
local hoveredSwapArrow
local shiftArrowsHighlighted = false
local selectedSetIndex
local selectedBlizzardSetIndex
local setIconButtons = {}
local setsChild, setsEmptyText, selectedSetText
local equipmentManagerCheck
local titlesChild, titlesEmptyText, currentTitleText
local titleRows = {}
local expandButton, expandText
local modelButtonRow

-- 1.4.62: hide GameTooltip (and the Shift-compare
-- ShoppingTooltip) when its owner is a CharForever
-- frame that just became invisible -- sheet closed
-- while hovering an item (Alan photo), flyout Esc /
-- click-outside while hovering a row, tab switch
-- covering the paperdoll, side panel collapsed,
-- picker closed, or a refresh hiding the hovered
-- row. Hiding a parent window does not fire the
-- child's OnLeave, and GameTooltip itself lives on
-- UIParent, so without this the tooltip floats over
-- the world until the mouse crosses another frame
-- that owns one. Secure overlays are UIParent
-- children that stay shown at alpha 0, so they
-- resolve through plainButton: the plain slot/row/
-- pet button inside the sheet is what went
-- invisible. Tooltips owned by other frames, or by
-- a CharForever button that is still visible (the
-- tab just clicked, the expand arrow, an equipment
-- slot while a weapon preset closes the flyout
-- internally), are never touched.
function F.HideStaleTooltip()
    if not GameTooltip or not GameTooltip.GetOwner then
        return
    end
    local owner = GameTooltip:GetOwner()
    if not owner then return end
    local effective = owner.plainButton or owner
    local ours = false
    local picker = _G["CharForeverSetIconPicker"]
    local current = effective
    while current do
        if current == frame or
            (picker and current == picker) then
            ours = true
            break
        end
        current = current.GetParent and
            current:GetParent() or nil
    end
    local secureOwner = false
    if not ours then
        -- Belt and braces: a secure overlay whose
        -- plainButton link is missing still counts as
        -- ours, and it is stale once the sheet is gone.
        local lists = {
            secureUseButtons, secureWeaponButtons,
            secureSwapButtons, F.securePetButtons,
        }
        for _, list in ipairs(lists) do
            for _, overlay in pairs(list or {}) do
                if overlay == owner then
                    ours = true
                    secureOwner = true
                end
            end
        end
        for _, rows in pairs(secureWeaponSwapButtons) do
            for _, overlay in pairs(rows or {}) do
                if overlay == owner then
                    ours = true
                    secureOwner = true
                end
            end
        end
        if ours and frame and frame:IsShown() and
            effective.IsVisible and
            effective:IsVisible() then
            return
        end
    end
    if ours and effective.IsVisible and
        not effective:IsVisible() then
        GameTooltip:Hide()
        if ShoppingTooltip1 then
            ShoppingTooltip1:Hide()
        end
        if ShoppingTooltip2 then
            ShoppingTooltip2:Hide()
        end
    elseif ours and (owner ~= effective or secureOwner) and
        (not frame or not frame:IsShown()) then
        -- Secure overlay owner, sheet closed: the
        -- overlay itself stays shown at alpha 0, so
        -- its own visibility cannot decide this.
        GameTooltip:Hide()
        if ShoppingTooltip1 then
            ShoppingTooltip1:Hide()
        end
        if ShoppingTooltip2 then
            ShoppingTooltip2:Hide()
        end
    end
end

function F.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd140CharForever:|r " .. msg)
end

function F.GetDB()
    if not CharForeverDB then
        CharForeverDB = {}
    end
    local db = CharForeverDB
    if db.scale == nil then db.scale = 1 end
    if db.tab == nil then db.tab = "character" end
    if db.collapsed == nil then db.collapsed = {} end
    if db.useEquipmentManager == nil then
        db.useEquipmentManager = false
    end
    if db.sidePanelOpen == nil then db.sidePanelOpen = true end
    if db.petsSection ~= "MOUNT" then db.petsSection = "CRITTER" end
    return db
end

-- Stock 3.3.5 pet paperdoll classes only (Alan
-- 1.4.47): Hunter pet, Warlock demon, Mage Water
-- Elemental and Death Knight ghoul. Every other class
-- has no Pet tab at all, like the default sheet.
function F.HasPetTab()
    local _, class = UnitClass("player")
    return class == "HUNTER" or class == "WARLOCK" or
        class == "MAGE" or class == "DEATHKNIGHT"
end

function F.Round(value, digits)
    local mult = 10 ^ (digits or 0)
    return math.floor(value * mult + 0.5) / mult
end

function F.Num(value)
    if value == nil then return "-" end
    return tostring(math.floor(value + 0.5))
end

-- Thousands separator for large counts (honor, kills, rep).
function F.FormatNum(value)
    if value == nil then return "-" end
    local text = tostring(math.floor(value + 0.5))
    local sign = ""
    if string.sub(text, 1, 1) == "-" then
        sign = "-"
        text = string.sub(text, 2)
    end
    local grouped = ""
    while #text > 3 do
        grouped = "," .. string.sub(text, -3) .. grouped
        text = string.sub(text, 1, -4)
    end
    return sign .. text .. grouped
end

function F.Pct(value)
    if value == nil then return "-" end
    return string.format("%.2f%%", value)
end

-- Call a stat API only if it exists on this client; a missing
-- API returns nil (shown as "-") instead of breaking the sheet.
function F.Call(fn, ...)
    if fn then return fn(...) end
    return nil
end

-- 1.4.45: cached GetItemInfo fields (name, quality,
-- itemLevel, equipLoc, texture) keyed by link. Bag scans
-- (flyout lists, best-weapon preset, Shift compare,
-- GearScore fallback) re-asked the client for every bag
-- item on every open/hover/refresh; item data for a link
-- does not change during a session. Bounded: the cache
-- resets past 600 links instead of growing forever.
function F.ItemInfo(link)
    if not link then return nil end
    local cache = F.itemInfoCache
    if not cache then
        cache = {}
        F.itemInfoCache = cache
        F.itemInfoCacheCount = 0
    end
    local entry = cache[link]
    if entry then
        return entry[1], entry[2], entry[3], entry[4],
            entry[5]
    end
    local name, _, quality, itemLevel, _, _, _, _,
        equipLoc, texture = GetItemInfo(link)
    if not name then
        return nil, quality, itemLevel, equipLoc, texture
    end
    if F.itemInfoCacheCount >= 600 then
        cache = {}
        F.itemInfoCache = cache
        F.itemInfoCacheCount = 0
    end
    cache[link] = { name, quality, itemLevel, equipLoc,
        texture }
    F.itemInfoCacheCount = F.itemInfoCacheCount + 1
    return name, quality, itemLevel, equipLoc, texture
end

-- Identity of one bag/equipped item instance for the
-- pooled combat weapon macros: the full item string
-- from its link (item:id:enchant:...) plus a
-- colon-free key safe as a secure attribute suffix.
-- Item name / bare item ID are not enough for the
-- off hand: duplicate one-handers and heirlooms
-- share both with the equipped main hand.
function F.ItemPoolKey(link)
    local itemString = link and
        string.match(link, "(item:[^|]+)")
    if not itemString then return nil, nil end
    return (string.gsub(itemString, ":", "_")),
        itemString
end

function F.ApplyWindowSkin(window)
    window:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    window:SetBackdropColor(0.05, 0.035, 0.025, 0.97)
    window:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
end

function F.ApplyPanelSkin(panel)
    panel:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    panel:SetBackdropColor(0.03, 0.025, 0.02, 0.92)
    panel:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
end

function F.CreateCloseButton(window, onClick)
    local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    close:SetWidth(24)
    close:SetHeight(24)
    close:SetPoint("TOPRIGHT", -6, -6)
    close:SetNormalTexture(nil)
    close:SetPushedTexture(nil)
    close:SetDisabledTexture(nil)
    close:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    close:SetBackdropColor(0.35, 0.06, 0.05, 1)
    close:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    local text = close:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    text:SetPoint("CENTER", 0, 0)
    text:SetTextColor(1, 0.82, 0.25)
    text:SetText("x")
    close:SetScript("OnClick", onClick)
    return close
end

function F.SavePosition()
    if not frame then return end
    local db = F.GetDB()
    local point, _, relPoint, x, y = frame:GetPoint()
    db.point, db.relPoint, db.x, db.y = point, relPoint, x, y
end

function F.RestorePosition()
    local db = F.GetDB()
    frame:ClearAllPoints()
    if db.point then
        frame:SetPoint(db.point, UIParent, db.relPoint or db.point,
            db.x or 0, db.y or 0)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", -80, 0)
    end
    frame:SetScale(db.scale or 1)
end

-- The secure use buttons (trinkets 13/14 and tabard 19)
-- are NOT children of the main
-- window and are NOT anchored to anything inside it: they
-- are separate always-shown overlays parented to UIParent
-- whose position/size over those slots is synced
-- only out of combat (see CreateEquipButton). Anchoring a
-- secure frame to the plain slot (1.4.3) made showing,
-- hiding, moving or scaling the window in combat move a
-- secure frame from insecure code, which the client blocks
-- with "Interface action failed because of an AddOn".
-- Decoupled, the plain window opens, closes, moves and
-- resizes in combat like the default sheet; in combat the
-- overlays only fade with it (SetAlpha is allowed), and
-- mouse/hit-rect/position/size syncs (protected on secure
-- frames) wait for PLAYER_REGEN_ENABLED. Tradeoffs, same
-- family as BagForever: opening the sheet in combat after
-- closing it out of combat leaves the use overlays
-- mouse-disabled until combat ends (the plain slot
-- underneath still shows its tooltip; right-click use
-- waits), closing it in combat leaves the three
-- invisible 38x38 overlays mouse-enabled until combat
-- ends, and moving/scaling/resetting the window in combat
-- leaves the overlays at the old spot until combat ends
-- (they re-sync on PLAYER_REGEN_ENABLED).
function F.SyncSecureUseButtons()
    -- The full-width Reputation, Skills, Currency and Pets views
    -- cover the paperdoll, so the trinket/tabard overlays
    -- fade out (and, out of combat, lose mouse/hit rect)
    -- while any is open instead of floating clickable over
    -- the list.
    local dollCovered = (currentTab == "reputation" or
        currentTab == "skills" or
        currentTab == "currency" or
        currentTab == "pets" or
        currentTab == "pet") and F.GetDB().sidePanelOpen
    local open = frame and frame:IsShown() and not dollCovered
    local lockdown = InCombatLockdown()
    for _, button in pairs(secureUseButtons) do
        button:SetAlpha(open and 1 or 0)
        if not lockdown then
            -- Re-assert everything the secure handler needs,
            -- not just position/mouse: strata/level above the
            -- plain slot (same MEDIUM strata as the sheet, far
            -- above its children, below DIALOG popups), the item
            -- attributes and the click registration. All of
            -- these are protected on a secure frame in combat,
            -- hence only here, out of combat. The sheet itself
            -- is not SetToplevel, so clicking/dragging it can
            -- no longer raise its plain slots over the overlay
            -- and swallow the right-click (the plain slot's
            -- right-click does nothing, which read as "item
            -- cannot be clicked").
            button:Show()
            button:SetFrameStrata("MEDIUM")
            button:SetFrameLevel(1000)
            button:SetAttribute("type1", nil)
            button:SetAttribute("alt-type1", ATTRIBUTE_NOOP or "")
            -- 1.4.63: every non-weapon slot has this
            -- overlay now, but right-click USE stays
            -- trinket/tabard only; armor/ammo slots get
            -- a noop type2. target-slot1 (no target-bag)
            -- presets spell item targeting at the
            -- equipped item for the secure handler.
            button:SetAttribute("type2",
                button.cfUseSlot and "item" or
                (ATTRIBUTE_NOOP or ""))
            button:SetAttribute("target-bag1", nil)
            button:SetAttribute("target-slot1", button.slot)
            -- Plain right-click only uses the item, like
            -- stock: Shift+right-click opens gem socketing
            -- and Alt+left-click opens the swap/remove list
            -- in PreClick (see EquipButtonClick); Ctrl has
            -- no right-click function.
            -- Without these noops the secure handler would
            -- fall back to type2 and use the trinket/tabard
            -- on any modified right-click instead.
            local noop = ATTRIBUTE_NOOP or ""
            button:SetAttribute("shift-type2", noop)
            button:SetAttribute("alt-type2", noop)
            button:SetAttribute("ctrl-type2", noop)
            button:SetAttribute("alt-shift-type2", noop)
            button:SetAttribute("ctrl-shift-type2", noop)
            button:SetAttribute("alt-ctrl-type2", noop)
            button:SetAttribute("alt-ctrl-shift-type2", noop)
            button:SetAttribute("slot", button.slot)
            button:RegisterForClicks("LeftButtonUp",
                "RightButtonUp")
            local plain = button.plainButton
            if plain and plain.GetLeft and plain:GetLeft() and
                plain:GetTop() then
                local ratio = plain:GetEffectiveScale() /
                    UIParent:GetEffectiveScale()
                button:SetWidth(plain:GetWidth() * ratio)
                button:SetHeight(plain:GetHeight() * ratio)
                button:ClearAllPoints()
                button:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT",
                    plain:GetLeft() * ratio,
                    plain:GetTop() * ratio)
            end
            button:EnableMouse(open and true or false)
            if open then
                button:SetHitRectInsets(0, 0, 0, 0)
            else
                button:SetHitRectInsets(1000, 1000, 1000, 1000)
            end
        end
    end
    -- Weapon-swap overlays fade with the sheet too (alpha
    -- is the one thing insecure code may change on a
    -- secure frame in combat); their mouse/hit rect stay
    -- armed until combat ends, like the use overlays.
    for _, overlay in pairs(secureWeaponButtons) do
        overlay:SetAlpha(open and 1 or 0)
    end
    F.SyncSecureWeaponButtons()
    if F.SyncSecurePetButtons then
        F.SyncSecurePetButtons()
    end
    if not (swapMenu and swapMenu:IsShown()) then
        F.HideSecureEquipOverlays(secureSwapButtons)
        F.FadeWeaponSwapOverlays()
    end
end

-- Only main hand / off hand / ranged (16-18) may change in
-- combat. Slot 19 is the tabard, not a weapon: the old
-- "slot < 16" guards let it through as if it were one.
function F.IsWeaponSlot(slot)
    return slot and slot >= 16 and slot <= 18
end

-- Paperdoll modifier matrix (1.4.36): plain left click
-- picks up / drops, plain right click uses a trinket/
-- tabard, Shift+left links in chat, Ctrl+left opens the
-- dressing room, Shift+right sockets gems, holding Shift
-- compares, and holding Alt ALONE over a slot (like the
-- original character panel, Alan) opens the swap/remove
-- flyout for that slot -- no click needed; moving the
-- mouse to another slot with Alt still held switches the
-- flyout, and its "Place In Bags" button removes the
-- item. Alt+left click stays as a toggle/alternate open
-- (on a weapon slot in combat it swaps the best bag
-- alternative through the preset secure overlay instead,
-- alt-type1 macro), and plain or Alt left click on a
-- flyout row equips that row -- weapon rows in combat
-- through their preset secure overlays. Combined
-- modifiers (Alt+Shift, Alt+Ctrl...) still do nothing.
function F.IsPlainLeftClick(mouseButton)
    return mouseButton == "LeftButton" and
        not IsAltKeyDown() and not IsShiftKeyDown() and
        not IsControlKeyDown()
end

-- Alan (1.4.36): like the original character panel,
-- holding Alt alone over an equipped item shows the
-- little swap/remove box; Alt+left-click remains as a
-- toggle. CharForever only -- BagForever keeps the stock
-- bag matrix with no Alt function. Exact Alt only:
-- Alt+Shift and Alt+Ctrl still do nothing.
function F.IsAltOnly()
    return IsAltKeyDown() and not IsShiftKeyDown() and
        not IsControlKeyDown()
end

function F.IsAltLeftClick(mouseButton)
    return mouseButton == "LeftButton" and
        IsAltKeyDown() and not IsShiftKeyDown() and
        not IsControlKeyDown()
end

-- Spell item targeting (1.4.63, Eternal Belt Buckle):
-- using a buckle/enchant/kit/stone leaves a spell
-- waiting for an item click. Completing or cancelling
-- that from addon code (PickupInventoryItem,
-- UseInventoryItem, SpellStopTargeting) is protected
-- and pops the blocked-action dialog, so every
-- insecure path stands aside while targeting and the
-- preset secure handler does the work: left click via
-- target-slot1/target-bag1+target-slot1, right click
-- via a one-click type2="stop" armed here in PreClick
-- (out of combat only; attributes are protected in
-- combat) and restored in PostClick.
function F.SpellTargeting()
    return SpellIsTargeting and SpellIsTargeting()
end

function F.ArmTargetingStop(overlay)
    if not overlay or InCombatLockdown() then return end
    overlay.cfTargetingStop = true
    overlay:SetAttribute("type2", "stop")
    for _, prefix in ipairs({ "shift-", "ctrl-", "alt-",
        "alt-shift-", "ctrl-shift-", "alt-ctrl-",
        "alt-ctrl-shift-" }) do
        overlay:SetAttribute(prefix .. "type2", "stop")
    end
end

function F.RestoreTargetingStop(overlay)
    if not overlay or not overlay.cfTargetingStop then
        return
    end
    overlay.cfTargetingStop = nil
    if InCombatLockdown() then return end
    local noop = ATTRIBUTE_NOOP or ""
    overlay:SetAttribute("type2",
        overlay.cfUseSlot and "item" or noop)
    for _, prefix in ipairs({ "shift-", "ctrl-", "alt-",
        "alt-shift-", "ctrl-shift-", "alt-ctrl-",
        "alt-ctrl-shift-" }) do
        overlay:SetAttribute(prefix .. "type2", noop)
    end
end

-- Flyout row targeting: disarm the equip macro for
-- this one click (out of combat) so the secure
-- handler targets the pending spell at the labelled
-- bag item instead of equipping it first and then
-- targeting whatever swapped into that bag slot.
-- PostClick restores via F.SyncSecureSwapButtons.
function F.DisarmRowForTargeting(overlay, bag, bagSlot)
    if not overlay or InCombatLockdown() then return end
    local noop = ATTRIBUTE_NOOP or ""
    overlay.cfTargetingClick = true
    overlay:SetAttribute("type1", noop)
    overlay:SetAttribute("alt-type1", noop)
    overlay:SetAttribute("target-bag1", bag)
    overlay:SetAttribute("target-slot1", bagSlot)
end

-- Secure weapon-swap overlays --------------------------------
-- PickupInventoryItem is only partially protected: calling
-- it from addon (tainted) code to equip a weapon in combat
-- does not swap, and can leave the bag item locked/frozen
-- until relog. EquipItemByName in combat only picks the
-- item up (3.3.0 change). The working in-combat path is a
-- macro, /equipslot <slot> <bag> <bagSlot>, run
-- by a SecureActionButton whose attributes were preset OUT
-- of combat (attributes, position, mouse and hit rect of a
-- secure frame are all protected in combat).
--
-- 1.4.28: the weapon-slot overlays stay shown and mouse
-- armed at all times (alpha faded out while the sheet is
-- closed), instead of being shown by a [combat] driver
-- only when combat started with the sheet open -- that
-- left plain left-click dead when the sheet was opened
-- during combat (Alan, bear form, 1.4.26/1.4.27). A
-- secure _onenter snippet hides an overlay the moment the
-- mouse enters its spot while the sheet/paperdoll is not
-- shown, so the faded overlay does not eat clicks meant
-- for whatever is behind the closed sheet; [combat],
-- modifier and [form] state drivers re-show it securely
-- when the sheet is up (shapeshifting into bear form in
-- combat re-arms it too). A wrapped secure PreClick
-- snippet arms the macro only for a plain left click in
-- combat with the sheet/paperdoll shown; out of combat
-- the same overlay forwards stock pickup/drag/link/dress
-- up/socket in its insecure PreClick, and the wrapped
-- snippet no-ops the macro there anyway. Residual
-- tradeoffs: hovering the slot spot while the sheet is
-- closed hides the overlay until a modifier tap, a form
-- change or combat end re-arms it, and moving/scaling the
-- sheet in combat leaves overlays at the old spot until
-- combat ends (position sync is protected in combat).
--
-- Swap-list rows for weapon slots get dedicated overlays
-- (10 visible rows per slot) preset out of combat --
-- automatically, whenever the sheet is shown out of
-- combat -- at the exact menu geometry, so a list first
-- opened during combat plain-clicks its weapon in too.
-- Their secure snippets only arm the macro while that
-- slot's list is open, unscrolled, and the row still
-- holds the preset item, so a bag change in combat can
-- never equip a different weapon than the label shows.
-- 1.4.34 (Alan photo: "That weapon is not armed in this
-- list: scroll to the top, tap Shift..."): a row overlay
-- hides itself when the mouse crosses its spot while the
-- list is closed, and rows carry no state drivers (the
-- 1.4.32 Alt freeze), so nothing re-showed it when the
-- list was then opened in combat and the plain row ate
-- the click. Now opening the list re-arms every row
-- securely: the weapon slot overlay (a secure handler)
-- wraps its swap arrow's OnClick with a snippet that
-- Shows the 10 row overlays, and its own PreClick wrap
-- does the same, so the list is armed on every open, in
-- or out of combat, with no modifier tap. In combat a
-- weapon list shows only the 10 preset rows and does
-- not scroll, so a row can never be scrolled away from
-- its preset overlay.
-- After a secure swap the bag slot holds the old weapon,
-- so plain clicking again in the same combat toggles
-- back; presets refresh out of combat.
--
-- 1.4.36 (Alan: Alt alone must open the little box, and
-- the weapon must change in combat through it): the
-- flyout now opens on Alt hover, anchored on the swap
-- arrow -- the exact geometry the weapon rows were
-- preset at -- and the rows are re-Shown securely on
-- that same Alt press / slot hover, with no new state
-- drivers (1.4.32 freeze): the weapon slot overlays'
-- existing cfmod driver snippet Shows its 10 preset
-- rows when Alt goes down with the sheet up, and its
-- _onenter snippet does the same (hiding the other
-- weapon slots' rows) when the mouse moves onto the
-- slot with Alt already held. Every Show/Hide stays
-- IsShown-guarded. Insecure code opening the plain
-- flyout in combat never touches the secure rows
-- (protected); it only fades them (alpha is allowed).
--
-- 1.4.37 (Alan photo: "That weapon is not armed in this
-- list (bags changed since combat started...)"): the
-- preset only ran while the sheet was shown out of
-- combat, so bag/equipment changes with the sheet closed
-- left stale rows, and one swap in combat re-sorted the
-- list away from its preset rows. Now the preset runs
-- out of combat regardless of the sheet (debounced while
-- closed, the sheet shown at alpha 0 in the same
-- execution when hidden), every weapon that was in the
-- bags or equipped at preset time is pooled as a preset
-- item-string macro on the weapon-slot overlay (cfn<key>
-- attributes) that a row's secure PreClick snippet
-- selects when its exact preset row no longer matches,
-- and a weapon list opened in combat aligns the plain
-- menu onto the preset row overlays (moving the plain
-- menu is allowed in combat; moving secure rows is
-- not). Only a weapon first looted during combat cannot
-- be armed until combat ends -- no secure attribute may
-- be created for it in combat -- and right-clicking it
-- in the bags equips it the stock way.
-- 1.4.38 (Alan: remove this box, put the original):
-- the custom wide name list (title, scroll bar, name
-- rows, Place In Bags bar) is gone. The flyout is now
-- the stock EquipmentFlyout box: UI-GearManager-Flyout
-- background slices, 37x37 icon-only cells, 5 per row,
-- Place In Bags (UI-GearManager-ItemIntoBag) as the
-- first cell, tooltip on hover, paging past 20 cells.
-- Internal row objects and their preset secure overlays
-- are unchanged -- they simply sit at grid geometry.
-- 1.4.39 (Alan: original box, but weapon swap in combat
-- fails; remove the looted/bags-changed message): the
-- menu Raise()/toplevel lifted plain grid cells above
-- the preset secure overlays, and the other weapon
-- slots' overlapping cell overlays ate clicks as noops.
-- Menu is now fixed level 900, not toplevel, never
-- Raised; opening the flyout securely Shows only the
-- menu slot's cells; an overlapping cell overlay equips
-- the labelled item via the menu slot's pooled macro;
-- the not-armed / looted chat messages are removed.
function F.SecureEquipMacro(slot, bag, bagSlot)
    -- No [combat]/[nocombat] conditional (1.4.61): the
    -- game itself allows only weapon swaps in combat
    -- and refuses armor/trinket/tabard/ammo equips
    -- there, so the macro does not repeat that rule.
    -- Which clicks reach this macro at all is decided
    -- by the secure PreClick wraps / overlay sync,
    -- which are client secure-frame mechanics, not
    -- a second copy of the game's equip rule.
    return "/equipslot " .. slot .. " " .. bag .. " " .. bagSlot
end

function F.WeaponSwapLocked(slot, bag, bagSlot)
    if slot and type(IsInventoryItemLocked) == "function" and
        IsInventoryItemLocked(slot) then
        return true
    end
    if bag and bagSlot then
        local _, _, locked = GetContainerItemInfo(bag, bagSlot)
        if locked then return true end
    end
    return false
end

-- After a secure macro click, verify shortly after (the
-- inventory link does not refresh in the same frame) and
-- explain a refusal: weapon swaps trigger the global
-- cooldown and cannot run during it, and a locked item or
-- no room for a displaced off hand also refuses.
function F.ScheduleWeaponSwapCheck(slot, beforeLink, expectedLink)
    if not slot or not expectedLink or
        beforeLink == expectedLink then
        return
    end
    if not F.weaponSwapChecks then F.weaponSwapChecks = {} end
    table.insert(F.weaponSwapChecks, {
        at = GetTime() + 0.45, slot = slot,
        beforeLink = beforeLink, expectedLink = expectedLink,
    })
    if not F.weaponSwapTimer then
        local timer = CreateFrame("Frame", nil, UIParent)
        timer:SetWidth(1)
        timer:SetHeight(1)
        timer:SetAlpha(0)
        timer:EnableMouse(false)
        timer:SetScript("OnUpdate", function(self)
            local checks = F.weaponSwapChecks or {}
            local remaining = {}
            for _, check in ipairs(checks) do
                if GetTime() < check.at then
                    remaining[#remaining + 1] = check
                else
                    local nowLink = GetInventoryItemLink(
                        "player", check.slot)
                    if nowLink == check.beforeLink then
                        F.Print("Weapon did not swap: wait " ..
                            "for the global cooldown / item " ..
                            "lock, then left-click again.")
                    end
                    F.RefreshEquipment()
                    if F.RefreshModel then F.RefreshModel() end
                end
            end
            F.weaponSwapChecks = remaining
            if #remaining == 0 then self:Hide() end
        end)
        F.weaponSwapTimer = timer
    end
    F.weaponSwapTimer:Show()
end

function F.SecureEquipPreClick(overlay)
    overlay.preClickLink = overlay.targetSlot and
        GetInventoryItemLink("player", overlay.targetSlot)
    if F.WeaponSwapLocked(overlay.targetSlot, overlay.bag,
        overlay.bagSlot) then
        F.Print("Item swap is locked (global cooldown); " ..
            "click again in a moment.")
    end
end

function F.SecureEquipPostClick(overlay)
    F.ScheduleWeaponSwapCheck(overlay.targetSlot,
        overlay.preClickLink, overlay.expectedLink)
    F.RefreshEquipment()
    if F.RefreshModel then F.RefreshModel() end
end

function F.CreateSecureEquipOverlay(name, plain, weaponSlotOverlay,
    rowSlot)
    -- weaponSlotOverlay: the slot overlay itself (armed
    -- only in combat by its PreClick wrap). rowSlot: dedicated
    -- swap-list row overlay for that weapon slot. Both stay
    -- shown/mouse-armed (see the block comment above) and
    -- carry secure enter/state snippets; shared swap-list
    -- rows keep the old show/hide sync.
    local armed = weaponSlotOverlay or rowSlot
    local template = armed and
        "SecureActionButtonTemplate, " ..
        "SecureHandlerStateTemplate, " ..
        "SecureHandlerEnterLeaveTemplate" or
        "SecureActionButtonTemplate"
    local overlay = CreateFrame("Button", name, UIParent, template)
    local noop = ATTRIBUTE_NOOP or ""
    overlay:SetAttribute("type1", noop)
    overlay:SetAttribute("type2", noop)
    overlay:SetAttribute("shift-type1", noop)
    overlay:SetAttribute("ctrl-type1", noop)
    overlay:SetAttribute("alt-type1", noop)
    overlay:SetAttribute("alt-shift-type1", noop)
    overlay:SetAttribute("alt-ctrl-type1", noop)
    overlay:SetAttribute("alt-ctrl-shift-type1", noop)
    overlay:SetAttribute("shift-type2", noop)
    overlay:SetAttribute("alt-type2", noop)
    overlay:SetAttribute("ctrl-type2", noop)
    overlay:SetAttribute("alt-shift-type2", noop)
    overlay:SetAttribute("ctrl-shift-type2", noop)
    overlay:SetAttribute("alt-ctrl-type2", noop)
    overlay:SetAttribute("alt-ctrl-shift-type2", noop)
    overlay:SetAttribute("cfnoop", noop)
    overlay:SetAttribute("cfslot", rowSlot or
        (plain and plain.slot) or 0)
    overlay:SetAttribute("cfhasitem", 0)
    overlay:SetAttribute("cfexpectedlink", "")
    overlay.plainButton = plain
    overlay.slot = plain and plain.slot
    overlay.rowSlot = rowSlot
    overlay.weaponSlotOverlay = weaponSlotOverlay and
        true or nil
    if weaponSlotOverlay and plain and plain.slot then
        -- 1.4.63: spell item targeting (enchant,
        -- poison, sharpening stone) on the equipped
        -- weapon, completed by the secure handler.
        overlay:SetAttribute("target-bag1", nil)
        overlay:SetAttribute("target-slot1", plain.slot)
    end
    overlay:SetWidth(38)
    overlay:SetHeight(38)
    overlay:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
    overlay:SetAlpha(0)
    if armed then
        overlay:EnableMouse(true)
        overlay:SetHitRectInsets(0, 0, 0, 0)
        overlay:Show()
    else
        overlay:EnableMouse(false)
        overlay:SetHitRectInsets(1000, 1000, 1000, 1000)
        overlay:Hide()
    end
    overlay:SetFrameStrata("TOOLTIP")
    overlay:SetFrameLevel(1010)
    overlay:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local highlight = overlay:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(overlay)
    highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    highlight:SetBlendMode("ADD")
    if armed then
        if frame then overlay:SetFrameRef("sheet", frame) end
        if dollFrame then
            overlay:SetFrameRef("doll", dollFrame)
        end
        if swapMenu then overlay:SetFrameRef("menu", swapMenu) end
        if rowSlot and plain then
            overlay:SetFrameRef("row", plain)
        end
        if weaponSlotOverlay then
            -- Hide the moment the mouse enters this spot
            -- while the sheet/paperdoll is not shown, so
            -- the faded armed overlay never eats a click
            -- behind the closed sheet. With the sheet up
            -- (opened before or during combat, any form)
            -- it stays shown for the plain left click.
            -- 1.4.32: guard every Show/Hide with IsShown.
            -- An unguarded Show on a frame under the mouse
            -- re-fires OnEnter, whose snippet Shows again:
            -- pressing Alt in combat (cfmod driver) froze
            -- the client in that enter/show ping-pong.
            -- 1.4.36: entering the slot also re-Shows this
            -- slot's 10 preset flyout rows (and hides the
            -- other weapon slots' rows, whose faded
            -- overlays overlap this flyout's geometry and
            -- could eat its clicks), so a flyout opened by
            -- moving onto the slot with Alt already held
            -- is armed in combat. The cfmod snippet Shows
            -- its rows on the Alt press itself (all three
            -- weapon overlays fire, so it must not hide
            -- the others -- the hovered slot's rows would
            -- be hidden again by a later snippet; crossing
            -- a wrong slot's row hides it via its own
            -- _onenter). No new drivers: rows keep none.
            local weaponSlot = plain and plain.slot or 0
            -- 1.4.45: loop only this slot's 10 rows (and
            -- the other two slots' for hiding), not all
            -- 30 with a slot test each: these snippets run
            -- on every modifier press (cfmod driver, three
            -- weapon overlays) and slot hover.
            local showOwnRows = [[
                for i = 1, 10 do
                    local row = self:GetFrameRef(
                        "w]] .. weaponSlot .. [[r" .. i)
                    if row and not row:IsShown() then
                        row:Show()
                    end
                end
            ]]
            local hideOtherRows = ""
            for s = 16, 18 do
                if s ~= weaponSlot then
                    hideOtherRows = hideOtherRows .. [[
                for i = 1, 10 do
                    local row = self:GetFrameRef(
                        "w]] .. s .. [[r" .. i)
                    if row and row:IsShown() then
                        row:Hide()
                    end
                end
            ]]
                end
            end
            overlay:SetAttribute("_onenter", [[
                local sheet = self:GetFrameRef("sheet")
                local doll = self:GetFrameRef("doll")
                if sheet and sheet:IsShown() and doll and
                    doll:IsShown() then
                    if not self:IsShown() then self:Show() end
            ]] .. showOwnRows .. hideOtherRows .. [[
                elseif self:IsShown() then
                    self:Hide()
                end
            ]])
            local rearm = [[
                local sheet = self:GetFrameRef("sheet")
                local doll = self:GetFrameRef("doll")
                if sheet and sheet:IsShown() and doll and
                    doll:IsShown() and not self:IsShown() then
                    self:Show()
                end
            ]]
            overlay:SetAttribute("_onstate-cfcombat", rearm)
            overlay:SetAttribute("_onstate-cfmod", [[
                local sheet = self:GetFrameRef("sheet")
                local doll = self:GetFrameRef("doll")
                if sheet and sheet:IsShown() and doll and
                    doll:IsShown() then
                    if not self:IsShown() then self:Show() end
                    local menu = self:GetFrameRef("menu")
                    if (newstate == "alt" or
                        self:GetAttribute("state-cfmod") ==
                        "alt") and
                        (not menu or not menu:IsShown() or
                        menu:GetAttribute("cfslot") ==
                        ]] .. weaponSlot .. [[) then
            ]] .. showOwnRows .. [[
                    end
                end
            ]])
            overlay:SetAttribute("_onstate-cfform", rearm)
        else
            -- Dedicated rows get NO state drivers (1.4.32):
            -- 30 row overlays x 3 drivers meant every Alt
            -- press re-evaluated 99 secure drivers and ran
            -- 33 rearm snippets, freezing the client in
            -- combat. The _onenter snippet hides a row the
            -- mouse crosses while its list is closed (no
            -- invisible blocker), and opening the list
            -- re-Shows every row securely (1.4.34: swap
            -- arrow OnClick wrap + weapon slot PreClick
            -- wrap, see F.WrapSecureEquipPreClick), so a
            -- list opened in combat is always armed even
            -- under a stationary mouse.
            overlay:SetAttribute("_onenter", [[
                local menu = self:GetFrameRef("menu")
                local slot = menu and
                    menu:GetAttribute("cfslot")
                if menu and menu:IsShown() and slot and
                    slot >= 16 and slot <= 18 then
                    -- 1.4.39: stay shown for any weapon
                    -- flyout; PreClick equips the labelled
                    -- item for the menu slot even when this
                    -- overlay belongs to another weapon
                    -- slot whose grid overlaps.
                    if not self:IsShown() then self:Show() end
                elseif self:IsShown() then
                    self:Hide()
                end
            ]])
        end
        if weaponSlotOverlay and type(RegisterStateDriver) == "function" then
            RegisterStateDriver(overlay, "cfcombat",
                "[combat] show; hide")
            RegisterStateDriver(overlay, "cfmod",
                "[mod:alt] alt; [mod:shift] shift; " ..
                "[mod:ctrl] ctrl; nomod")
            -- 1.4.31 (Alan photo: "Unknown macro option:
            -- stance:3"): the 3.3.5 shapeshift conditional
            -- is form:n, never stance:n. Every macro
            -- conditional in this file was audited -- the
            -- cfform driver below uses form only, never
            -- stance; equip macros carry no conditionals
            -- at all since 1.4.61.
            RegisterStateDriver(overlay, "cfform",
                "[form:1] 1; [form:2] 2; [form:3] 3; [form:4] 4; [form:5] 5; [form:6] 6; 0")
        end
    end
    return overlay
end

-- Wrap an armed overlay's PreClick with a secure snippet
-- that arms the macro only for the plain / Alt left
-- clicks it exists for, and no-ops every other click
-- (sheet closed, list closed/scrolled/changed, out of
-- combat on a weapon slot), so an armed faded overlay can
-- never swap a weapon from behind a closed sheet/list.
-- Call after the insecure PreClick script is set.
function F.WrapSecureEquipPreClick(overlay, rowSlot)
    if not overlay or type(overlay.WrapScript) ~= "function" then
        return
    end
    if rowSlot then
        -- 1.4.37: exact preset row runs its coordinate
        -- macro; a row whose item moved/re-sorted in
        -- combat runs the pooled preset name macro for
        -- that item (cfn<key> on the weapon-slot
        -- overlay, preset out of combat), so bag changes
        -- and a first swap no longer un-arm the list.
        overlay:WrapScript(overlay, "PreClick", [[
            local menu = self:GetFrameRef("menu")
            local row = self:GetFrameRef("row")
            local macro
            local menuSlot = menu and
                menu:GetAttribute("cfslot")
            if button == "LeftButton" and menu and
                menu:IsShown() and menuSlot and
                menuSlot >= 16 and menuSlot <= 18 and
                menu:GetAttribute("cfscroll") == "0" and
                row then
                if menuSlot ==
                    self:GetAttribute("cfslot") and
                    self:GetAttribute("cfhasitem") == 1 and
                    row:GetAttribute("cflink") ==
                    self:GetAttribute("cfexpectedlink") then
                    macro = self:GetAttribute("cfcoordmacro")
                else
                    -- 1.4.39: an overlapping row overlay
                    -- from another weapon slot (all three
                    -- grids overlap) still equips the
                    -- labelled item, via the menu slot's
                    -- pooled preset macro.
                    local wslot = self:GetFrameRef(
                        "wslot" .. menuSlot) or
                        self:GetFrameRef("wslot")
                    local id = row:GetAttribute("cfitemid")
                    if wslot and id and id ~= "" then
                        macro = wslot:GetAttribute(
                            "cfn" .. id)
                    end
                end
            end
            if macro and macro ~= "" then
                self:SetAttribute("macrotext1", macro)
                self:SetAttribute("alt-macrotext1", macro)
                self:SetAttribute("type1", "macro")
                self:SetAttribute("alt-type1", "macro")
            else
                self:SetAttribute("type1",
                    self:GetAttribute("cfnoop"))
                self:SetAttribute("alt-type1",
                    self:GetAttribute("cfnoop"))
            end
        ]])
    else
        local weaponSlot = overlay.slot or 0
        local rowShowHide = [[
            for i = 1, 10 do
                local row = self:GetFrameRef(
                    "w]] .. weaponSlot .. [[r" .. i)
                if row and not row:IsShown() then
                    row:Show()
                end
            end
        ]]
        for s = 16, 18 do
            if s ~= weaponSlot then
                rowShowHide = rowShowHide .. [[
            for i = 1, 10 do
                local row = self:GetFrameRef(
                    "w]] .. s .. [[r" .. i)
                if row and row:IsShown() then
                    row:Hide()
                end
            end
        ]]
            end
        end
        overlay:WrapScript(overlay, "PreClick", rowShowHide .. [[
            local sheet = self:GetFrameRef("sheet")
            local doll = self:GetFrameRef("doll")
            if button == "LeftButton" and sheet and
                sheet:IsShown() and doll and doll:IsShown() and
                self:GetAttribute("state-cfcombat") ==
                "show" then
                self:SetAttribute("type1", "macro")
                self:SetAttribute("alt-type1", "macro")
            else
                self:SetAttribute("type1",
                    self:GetAttribute("cfnoop"))
                self:SetAttribute("alt-type1",
                    self:GetAttribute("cfnoop"))
            end
        ]])
    end
end

-- Sync one secure equip overlay over its plain button.
-- Out of combat only for position/size/mouse/hit rect/
-- attributes; in combat only alpha may change. Armed
-- overlays (weapon slots, dedicated weapon swap rows)
-- stay shown and mouse-armed with alpha faded to match
-- visibility, so opening the sheet/list during combat
-- needs no protected show/mouse change; their secure
-- enter/click snippets keep a faded overlay from eating
-- or acting on clicks behind a closed sheet/list.
function F.SyncSecureEquipOverlay(overlay, plain, slot, bag,
    bagSlot, link, visible, strata, level, armed)
    if not overlay then return false end
    if InCombatLockdown() then
        local matches = overlay.targetSlot == slot and
            overlay.bag == bag and overlay.bagSlot == bagSlot and
            overlay.expectedLink == link and
            overlay:IsMouseEnabled()
        overlay:SetAlpha((visible and matches) and 1 or 0)
        return matches and visible and true or false
    end
    local noop = ATTRIBUTE_NOOP or ""
    overlay.targetSlot = slot
    overlay.bag, overlay.bagSlot = bag, bagSlot
    overlay.expectedLink = link
    overlay:SetAttribute("cfslot", overlay.rowSlot or slot or 0)
    overlay:SetAttribute("cfhasitem",
        (bag and bagSlot and link) and 1 or 0)
    overlay:SetAttribute("cfexpectedlink", link or "")
    if plain and plain.GetLeft and plain:GetLeft() and
        plain:GetTop() then
        local ratio = plain:GetEffectiveScale() /
            UIParent:GetEffectiveScale()
        overlay:SetWidth(plain:GetWidth() * ratio)
        overlay:SetHeight(plain:GetHeight() * ratio)
        overlay:ClearAllPoints()
        overlay:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT",
            plain:GetLeft() * ratio, plain:GetTop() * ratio)
    end
    overlay:SetFrameStrata(strata or "TOOLTIP")
    overlay:SetFrameLevel(level or 1010)
    -- 1.4.63: re-assert the targeting preset and the
    -- noop right click (a one-click type2="stop" cancel
    -- must never stick). Weapon slot: target the
    -- equipped weapon; flyout row: the labelled bag
    -- item (its macro is disarmed for that click in
    -- PreClick, see F.DisarmRowForTargeting).
    overlay:SetAttribute("type2", noop)
    for _, prefix in ipairs({ "shift-", "ctrl-", "alt-",
        "alt-shift-", "ctrl-shift-", "alt-ctrl-",
        "alt-ctrl-shift-" }) do
        overlay:SetAttribute(prefix .. "type2", noop)
    end
    if overlay.weaponSlotOverlay then
        overlay:SetAttribute("target-bag1", nil)
        overlay:SetAttribute("target-slot1", slot)
    elseif bag and bagSlot then
        overlay:SetAttribute("target-bag1", bag)
        overlay:SetAttribute("target-slot1", bagSlot)
    else
        overlay:SetAttribute("target-bag1", nil)
        overlay:SetAttribute("target-slot1", nil)
    end
    if bag and bagSlot and slot then
        local macro = F.SecureEquipMacro(slot, bag, bagSlot)
        -- Plain and Alt left click equip/swap, on weapon
        -- slots and swap-list rows alike; Shift/Ctrl left
        -- clicks stay noop (Shift links, Ctrl dress up),
        -- forwarded in PreClick. The macro itself carries
        -- no combat conditional (1.4.61, the game enforces
        -- weapon-only swaps in combat); on a weapon slot
        -- the wrapped secure PreClick snippet arms
        -- type1/alt-type1 only in combat, so Alt+left out
        -- of combat opens the swap/remove list and plain
        -- click picks the weapon up, stock-style.
        overlay:SetAttribute("type1", "macro")
        overlay:SetAttribute("macrotext1", macro)
        overlay:SetAttribute("alt-type1", "macro")
        overlay:SetAttribute("alt-macrotext1", macro)
        overlay:SetAttribute("cfcoordmacro", macro)
    else
        overlay:SetAttribute("type1", noop)
        overlay:SetAttribute("alt-type1", noop)
        overlay:SetAttribute("macrotext1", "")
        overlay:SetAttribute("alt-macrotext1", "")
        overlay:SetAttribute("cfcoordmacro", "")
    end
    if armed then
        overlay:EnableMouse(true)
        overlay:SetHitRectInsets(0, 0, 0, 0)
        overlay:SetAlpha(visible and 1 or 0)
        overlay:Show()
    else
        overlay:EnableMouse(visible and true or false)
        if visible then
            overlay:SetHitRectInsets(0, 0, 0, 0)
            overlay:SetAlpha(1)
            overlay:Show()
        else
            overlay:SetHitRectInsets(1000, 1000, 1000, 1000)
            overlay:SetAlpha(0)
            overlay:Hide()
        end
    end
    return true
end

function F.HideSecureEquipOverlays(list)
    for _, overlay in pairs(list or {}) do
        if InCombatLockdown() then
            -- Mouse/hit rect cannot change in combat; fade
            -- out and let PLAYER_REGEN_ENABLED re-sync.
            overlay:SetAlpha(0)
        else
            overlay:EnableMouse(false)
            overlay:SetHitRectInsets(1000, 1000, 1000, 1000)
            overlay:SetAlpha(0)
            overlay:Hide()
        end
    end
end

-- Dedicated weapon swap-row overlays only fade (alpha is
-- allowed in combat); they stay shown/mouse-armed so a
-- list first opened in combat can use them, with secure
-- snippets refusing clicks while their list is closed.
function F.FadeWeaponSwapOverlays()
    for _, rows in pairs(secureWeaponSwapButtons) do
        for _, overlay in pairs(rows) do
            overlay:SetAlpha(0)
        end
    end
end

-- 1.4.29 performance: opening the sheet (C) froze the
-- client after 1.4.28. SyncSecureUseButtons runs several
-- times per open (OnShow, SelectTab, Toggle) and on every
-- equipment-slot hover, and each call re-preset the weapon
-- swap lists: three full bag scans with GetItemInfo, three
-- menu open/close cycles and ~70 secure-overlay attribute
-- writes. Now the whole weapon preset is keyed by a cheap
-- signature (bag links + equipped weapons + sheet geometry)
-- and skipped when nothing relevant changed, and the best
-- weapon per slot is found in ONE bag scan, not three.
function F.WeaponPresetSignature()
    -- 1.4.45: the bag/equipment part is cached by bag
    -- version (bumped on BAG_UPDATE /
    -- PLAYER_EQUIPMENT_CHANGED in the event handler).
    -- This runs on every equipment-slot hover and every
    -- SyncSecureUseButtons; rescanning ~100 bag links and
    -- concatenating them each time was pure waste when
    -- the bags had not changed. Geometry stays fresh.
    local version = F.bagVersion or 0
    local bagPart = F.weaponSigBagPart
    if F.weaponSigBagVersion ~= version or not bagPart then
        local parts = {}
        for slot = 16, 18 do
            parts[#parts + 1] =
                GetInventoryItemLink("player", slot) or "-"
        end
        for bag = 0, 4 do
            for bagSlot = 1,
                (GetContainerNumSlots(bag) or 0) do
                parts[#parts + 1] =
                    GetContainerItemLink(bag, bagSlot) or "-"
            end
        end
        bagPart = table.concat(parts, "\031")
        F.weaponSigBagPart = bagPart
        F.weaponSigBagVersion = version
    end
    if frame then
        return bagPart .. "\031" ..
            tostring(math.floor((frame:GetLeft() or 0) * 10)) ..
            "\031" ..
            tostring(math.floor((frame:GetTop() or 0) * 10)) ..
            "\031" ..
            tostring(frame:GetEffectiveScale() or 1) ..
            "\031" .. tostring(frame:GetWidth() or 0)
    end
    return bagPart
end

-- 1.4.45: BAG_UPDATE bursts while the sheet is closed
-- (looting, selling, crafting) debounce into one weapon
-- sync after a short quiet period instead of a signature
-- scan + preset scheduling per event. The preset still
-- lands well before combat in practice, and
-- PLAYER_REGEN_ENABLED / opening the sheet sync at once.
function F.ScheduleWeaponSync()
    if InCombatLockdown() then return end
    if not F.weaponSyncTimer then
        local timer = CreateFrame("Frame", nil, UIParent)
        timer:SetWidth(1)
        timer:SetHeight(1)
        timer:SetAlpha(0)
        timer:EnableMouse(false)
        timer:SetScript("OnUpdate", function(self)
            if not F.weaponSyncAt then
                self:Hide()
                return
            end
            if GetTime() < F.weaponSyncAt then return end
            F.weaponSyncAt = nil
            self:Hide()
            F.SyncSecureWeaponButtons()
        end)
        timer:Hide()
        F.weaponSyncTimer = timer
    end
    F.weaponSyncAt = GetTime() + 0.15
    F.weaponSyncTimer:Show()
end

function F.SyncSecureWeaponButtons()
    F.weaponSyncAt = nil
    if InCombatLockdown() then return end
    local dollCovered = (currentTab == "reputation" or
        currentTab == "skills" or
        currentTab == "currency" or
        currentTab == "pets" or
        currentTab == "pet") and F.GetDB().sidePanelOpen
    local open = frame and frame:IsShown() and not dollCovered
    local signature = F.WeaponPresetSignature()
    if signature == F.weaponPresetSignature and
        open == F.weaponPresetOpen then
        return
    end
    F.weaponPresetSignature = signature
    F.weaponPresetOpen = open
    -- Best bag weapon for slots 16/17/18 in a single scan.
    local best = {}
    if F.BestBagWeapons then best = F.BestBagWeapons() end
    for slot = 16, 18 do
        local overlay = secureWeaponButtons[slot]
        local plain = equipButtons[slot]
        if overlay and plain then
            local item = best[slot]
            F.SyncSecureEquipOverlay(overlay, plain, slot,
                item and item.bag, item and item.bagSlot,
                item and item.link, open and true or false,
                "MEDIUM", 1001, true)
        end
    end
    -- Keep the dedicated weapon swap-row presets fresh
    -- out of combat whether the sheet is up or closed
    -- (1.4.37: bag changes with the sheet closed used to
    -- leave stale rows for the next combat). The
    -- signature guard above means this expensive preset
    -- runs once per bag/equipment/geometry change, not
    -- on every open, tab switch or slot hover; while the
    -- sheet is closed it is debounced so looting does
    -- not re-preset on every BAG_UPDATE.
    if F.PresetWeaponSwapOverlays then
        if open then
            if not F.PresetWeaponSwapOverlays() then
                -- Do not consume the signature on a
                -- failed preset: the next open/hover
                -- out of combat must retry, or stale
                -- rows stay armed for the next combat.
                F.weaponPresetSignature = nil
                F.weaponPresetOpen = nil
            end
        elseif F.ScheduleWeaponPreset then
            F.ScheduleWeaponPreset()
        end
    end
end

-- Debounced closed-sheet preset (1.4.37): coalesce a
-- burst of bag changes into one preset a moment later.
-- If combat starts first, the pooled macros from the
-- last preset still arm every weapon that was already
-- in the bags, and the signature is cleared so combat
-- end re-presets.
function F.ScheduleWeaponPreset()
    if InCombatLockdown() then return end
    if not F.weaponPresetTimer then
        local timer = CreateFrame("Frame", nil, UIParent)
        timer:SetWidth(1)
        timer:SetHeight(1)
        timer:SetAlpha(0)
        timer:EnableMouse(false)
        timer:SetScript("OnUpdate", function(self)
            if not F.weaponPresetAt or
                GetTime() < F.weaponPresetAt then
                return
            end
            F.weaponPresetAt = nil
            self:Hide()
            if InCombatLockdown() then
                F.weaponPresetSignature = nil
            elseif F.PresetWeaponSwapOverlays and
                F.weaponPresetDoneSignature ~=
                F.WeaponPresetSignature() then
                F.PresetWeaponSwapOverlays()
            end
        end)
        timer:Hide()
        F.weaponPresetTimer = timer
    end
    F.weaponPresetAt = GetTime() + 0.1 -- 1.4.39: shorter, so a just-looted weapon is pooled before combat
    F.weaponPresetTimer:Show()
end


-- While a popup that is itself in UISpecialFrames (swap
-- menu, set icon picker) is open, the main window is taken
-- out of UISpecialFrames so Esc closes only the popup, and
-- put back a moment after the popup hides so the same Esc
-- press cannot then close the window behind it.
function F.RemoveMainFromSpecialFrames()
    if not UISpecialFrames then return end
    for index = #UISpecialFrames, 1, -1 do
        if UISpecialFrames[index] == "CharForeverFrame" then
            table.remove(UISpecialFrames, index)
        end
    end
end

function F.ScheduleSpecialFrameRestore()
    if not F.specialRestoreTimer then
        local timer = CreateFrame("Frame", nil, UIParent)
        timer:SetWidth(1)
        timer:SetHeight(1)
        timer:SetAlpha(0)
        timer:EnableMouse(false)
        timer:SetScript("OnUpdate", function(self)
            if not F.specialRestoreAt or
                GetTime() < F.specialRestoreAt then
                return
            end
            F.specialRestoreAt = nil
            self:Hide()
            local picker = _G["CharForeverSetIconPicker"]
            local swapMenuFrame = _G["CharForeverSwapMenu"]
            if UISpecialFrames and
                not (picker and picker:IsShown()) and
                not (swapMenuFrame and swapMenuFrame:IsShown()) then
                local found = false
                for _, name in ipairs(UISpecialFrames) do
                    if name == "CharForeverFrame" then
                        found = true
                        break
                    end
                end
                if not found then
                    table.insert(UISpecialFrames,
                        "CharForeverFrame")
                end
            end
        end)
        timer:Hide()
        F.specialRestoreTimer = timer
    end
    F.specialRestoreAt = GetTime() + 0.2
    F.specialRestoreTimer:Show()
end

-- Equipment ------------------------------------------------

local LEFT_SLOTS = { 1, 2, 3, 15, 5, 4, 19, 9 }
local RIGHT_SLOTS = { 10, 6, 7, 8, 11, 12, 13, 14 }
-- 1.4.34: slot 0 is the original paperdoll ammo slot,
-- beside the ranged weapon, with its stack count.
local BOTTOM_SLOTS = { 16, 17, 18, 0 }

local SLOT_TEXTURES = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulder", [4] = "Shirt",
    [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet",
    [9] = "Wrist", [10] = "Hands", [11] = "Finger", [12] = "Finger",
    [13] = "Trinket", [14] = "Trinket", [15] = "Chest",
    [16] = "MainHand", [17] = "SecondaryHand", [18] = "Ranged",
    [19] = "Tabard", [0] = "Ammo",
}

local SLOT_NAMES = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulder", [4] = "Shirt",
    [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet",
    [9] = "Wrist", [10] = "Hands", [11] = "Finger", [12] = "Finger",
    [13] = "Trinket", [14] = "Trinket", [15] = "Back",
    [16] = "Main Hand", [17] = "Off Hand", [18] = "Ranged",
    [19] = "Tabard", [0] = "Ammo",
}

function F.RefreshEquipButton(button)
    local slot = button.slot
    local texture = GetInventoryItemTexture("player", slot)
    if texture then
        button.icon:SetTexture(texture)
        button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        button.icon:SetVertexColor(1, 1, 1)
        button.empty:Hide()
    else
        button.icon:SetTexture(nil)
        button.empty:Show()
    end
    local quality = GetInventoryItemQuality("player", slot)
    if quality and ITEM_QUALITY_COLORS[quality] then
        local c = ITEM_QUALITY_COLORS[quality]
        button:SetBackdropBorderColor(c.r, c.g, c.b, 1)
    else
        button:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
    end
    local count = GetInventoryItemCount("player", slot)
    if count and count > 1 then
        button.count:SetText(count)
    else
        button.count:SetText("")
    end
    local cur, max = GetInventoryItemDurability(slot)
    if cur and max and max > 0 and cur < max then
        local pct = math.floor(cur / max * 100)
        button.durability:SetText(pct .. "%")
        if pct <= 25 then
            button.durability:SetTextColor(1, 0.2, 0.2)
        else
            button.durability:SetTextColor(1, 0.82, 0.25)
        end
    else
        button.durability:SetText("")
    end
    local start, duration, enable = GetInventoryItemCooldown("player", slot)
    if start and duration and duration > 0 and enable == 1 then
        CooldownFrame_SetTimer(button.cooldown, start, duration, 1)
    else
        CooldownFrame_SetTimer(button.cooldown, 0, 0, 0)
    end
end

function F.RefreshEquipment()
    -- 1.4.45: no work while the sheet is closed or the
    -- paperdoll is covered by a full-width tab; opening /
    -- switching back refreshes through RefreshAll.
    if not frame or not frame:IsShown() then return end
    if dollFrame and not dollFrame:IsShown() then return end
    for _, button in pairs(equipButtons) do
        F.RefreshEquipButton(button)
    end
end

function F.EquipClick(button, mouseButton)
    -- 1.4.63: a spell waiting for an item target
    -- (Eternal Belt Buckle, enchant, kit, stone)
    -- wins over every slot click. Insecure code must
    -- not pickup/socket/link/flyout here -- pickup
    -- while targeting is the blocked-action popup.
    -- The secure overlay handler completes (left) or
    -- cancels (right, type2="stop") the targeting;
    -- on a plain slot with no live overlay the click
    -- simply does nothing and Esc cancels, like stock.
    if F.SpellTargeting() then return end
    local slot = button.slot
    -- Paperdoll matrix, exact modifiers: Shift+right-
    -- click sockets gems, Shift+left-click links in chat,
    -- Ctrl+left-click opens the dressing room, holding
    -- Alt alone opens the swap/remove flyout and Alt+left
    -- click toggles it (like the original character
    -- panel), plain left click picks up / drops
    -- the item, plain right click uses a trinket/tabard
    -- (secure overlay) and does nothing on other slots.
    -- Combined modifiers do nothing instead of falling
    -- through to pickup.
    if mouseButton == "RightButton" and IsShiftKeyDown() and
        not IsAltKeyDown() and not IsControlKeyDown() then
        -- SocketInventoryItem is the 3.3.5 API; an item
        -- with no sockets simply opens nothing. This runs
        -- for plain slots and, via PreClick, for the secure
        -- trinket/tabard overlays, whose shift-type2 noops
        -- keep the secure handler from using the item.
        if GetInventoryItemLink("player", slot) then
            if InCombatLockdown() then
                F.Print("You cannot socket gems in combat.")
            elseif SocketInventoryItem then
                SocketInventoryItem(slot)
            end
        end
        return
    end
    if mouseButton ~= "LeftButton" then
        -- Plain right-click use is the secure overlay's
        -- job (UseInventoryItem is protected); every other
        -- right-click does nothing, so gear never drops
        -- into your bags by accident. Unequip by dragging
        -- the item to your bags.
        return
    end
    if IsShiftKeyDown() and not IsAltKeyDown() and
        not IsControlKeyDown() then
        local link = GetInventoryItemLink("player", slot)
        if link then
            ChatEdit_InsertLink(link)
        end
        return
    end
    if IsControlKeyDown() and not IsAltKeyDown() and
        not IsShiftKeyDown() then
        local link = GetInventoryItemLink("player", slot)
        if link then
            DressUpItemLink(link)
        end
        return
    end
    if F.IsAltLeftClick(mouseButton) then
        -- 1.4.35: Alt+left opens on mouse DOWN (see
        -- EquipMouseDown); the matching mouse-up OnClick
        -- must not toggle the list straight back closed.
        if F.altSwapGuardSlot == slot and F.altSwapGuardAt and
            GetTime() - F.altSwapGuardAt < 0.75 then
            return
        end
        -- Swap or remove, like the original panel: open
        -- this slot's list (bag alternatives to equip,
        -- plus "Place In Bags" to remove the item), as a
        -- toggle -- holding Alt over the slot already
        -- opened it (1.4.36). A weapon slot in combat
        -- never reaches here when its secure overlay is
        -- armed -- Alt+left there swaps the best
        -- alternative directly -- so this is also the
        -- fallback list when that overlay was hidden over
        -- the slot. Armor lists open in combat too; their
        -- rows / Place In Bags refuse with a message
        -- (weapons only). Anchor on the swap arrow, the
        -- exact geometry the weapon rows were preset at,
        -- even when the click came through an overlay.
        local arrow = swapArrows[slot]
        local anchor = arrow or button.plainButton or button
        local side = (arrow and arrow.side) or
            button.swapSide or anchor.swapSide or "bottom"
        if F.OpenSwapMenu then
            F.OpenSwapMenu(slot, anchor, side)
        end
        return
    end
    if not F.IsPlainLeftClick(mouseButton) then
        return
    end
    if InCombatLockdown() then
        if F.IsWeaponSlot(slot) then
            -- Reaching the plain slot means the armed
            -- secure overlay was hidden over it (its spot
            -- was hovered while the sheet was closed, the
            -- sheet was moved during combat, or no bag
            -- alternative was preset). A modifier tap or
            -- form change re-arms it securely.
            -- 1.4.39: no chat message here (Alan). The
            -- preset secure overlay / flyout cells are
            -- the swap path; a plain slot click that
            -- reaches here simply does nothing.
        else
            F.Print("You cannot change armor in combat. " ..
                "Weapons only.")
        end
        return
    end
    PickupInventoryItem(slot)
end


-- Equipment swap arrows / dropdown -----------------------

local EQUIP_LOC_SLOTS = {
    INVTYPE_HEAD = {1}, INVTYPE_NECK = {2}, INVTYPE_SHOULDER = {3},
    INVTYPE_BODY = {4}, INVTYPE_CHEST = {5}, INVTYPE_ROBE = {5},
    INVTYPE_WAIST = {6}, INVTYPE_LEGS = {7}, INVTYPE_FEET = {8},
    INVTYPE_WRIST = {9}, INVTYPE_HAND = {10},
    INVTYPE_FINGER = {11, 12}, INVTYPE_TRINKET = {13, 14},
    INVTYPE_CLOAK = {15}, INVTYPE_WEAPON = {16, 17},
    INVTYPE_SHIELD = {17}, INVTYPE_2HWEAPON = {16},
    INVTYPE_WEAPONMAINHAND = {16}, INVTYPE_WEAPONOFFHAND = {17},
    INVTYPE_HOLDABLE = {17}, INVTYPE_RANGED = {18},
    INVTYPE_RANGEDRIGHT = {18}, INVTYPE_THROWN = {18},
    INVTYPE_RELIC = {18}, INVTYPE_TABARD = {19},
    INVTYPE_AMMO = {0},
}

function F.CloseSwapMenu()
    if swapMenu then swapMenu:Hide() end
    if swapCatcher then swapCatcher:Hide() end
    F.HideSecureEquipOverlays(secureSwapButtons)
    F.FadeWeaponSwapOverlays()
    swapSlot = nil
    F.swapAltHover = false
    F.swapLeaveAt = nil
    -- 1.4.62: a row tooltip must not outlive the
    -- flyout; an equipment-slot tooltip (weapon
    -- preset closing the menu internally) stays.
    F.HideStaleTooltip()
end

-- Put whatever is on the cursor (usually the item that was
-- just swapped out of a slot) into the bags explicitly.
-- ClearCursor instead returns it to where it came from,
-- which can swap it straight back into the slot.
function F.PutCursorItemInBags()
    if not CursorHasItem() then return true end
    PutItemInBackpack()
    if CursorHasItem() then
        for bagIndex = 1, 4 do
            PutItemInBag(bagIndex + 19)
            if not CursorHasItem() then break end
        end
    end
    return not CursorHasItem()
end

-- Pickup swap: pick the bag item up and drop it on the
-- equipment slot, exactly like dragging it there by hand,
-- then bag whatever the cursor holds afterwards (the item
-- swapped out) explicitly. ClearCursor instead returns it
-- to where it came from, which can swap it straight back.
-- Only runs while that bag slot still holds the item we
-- meant to equip.
function F.PickupEquipBagItem(bag, bagSlot, slot, link)
    if F.SpellTargeting() then return false end
    if not bag or not bagSlot then return false end
    if link and GetContainerItemLink(bag, bagSlot) ~= link then
        return false
    end
    if CursorHasItem() then ClearCursor() end
    if CursorHasItem() then return false end
    PickupContainerItem(bag, bagSlot)
    if not CursorHasItem() then return false end
    PickupInventoryItem(slot)
    -- If the cursor still holds the item we meant to equip,
    -- the swap was refused (global cooldown, locked item,
    -- no room for the off hand a two-hander displaces...):
    -- put it back in the bags and report failure. Otherwise
    -- the cursor holds the swapped-out item, or nothing when
    -- the slot was empty, and the equip went through even if
    -- the equipped link has not refreshed yet.
    local kind, _, cursorLink = GetCursorInfo()
    local refused = kind == "item" and link and
        cursorLink == link and
        GetInventoryItemLink("player", slot) ~= link
    if CursorHasItem() then
        if not F.PutCursorItemInBags() then
            ClearCursor()
        end
    end
    if refused then return false end
    if link then
        return GetInventoryItemLink("player", slot) == link or
            GetContainerItemLink(bag, bagSlot) ~= link
    end
    return GetInventoryItemTexture("player", slot) and true or false
end

function F.EquipBagItem(bag, bagSlot, slot, link)
    if not slot then return false end
    -- Callers pass plain or Alt left clicks only (Shift
    -- links, Ctrl dresses up); see swap rows.
    if InCombatLockdown() and not F.IsWeaponSlot(slot) then
        F.Print("You cannot change armor in combat. Weapons only.")
        return false
    end
    if InCombatLockdown() then
        -- Weapon slots 16/17/18 only (guard above), and
        -- this plain-click path cannot equip them: the
        -- pickup swap used in 1.4.24 calls the partially
        -- protected PickupInventoryItem from addon code,
        -- which does not swap in combat and can lock the
        -- bag item. The armed secure overlays (plain
        -- click the weapon slot, or a preset swap-list
        -- row) run /equipslot instead; reaching here
        -- means that row overlay was not preset for this
        -- item: since 1.4.37 every weapon in the bags or
        -- equipped before combat is pooled, so this is a
        -- weapon first looted during combat, which no
        -- secure attribute may be created for until
        -- combat ends. Point at the paths that still
        -- work instead of looping back to this list.
        -- 1.4.39: no chat message here (Alan: remove
        -- that message entirely). Preset flyout cells
        -- swap through their secure overlays and never
        -- reach this plain path.
        return false
    end
    -- Out of combat, equip directly by link into the exact
    -- slot first: EquipItemByName with a slot lands
    -- rings/trinkets/weapons in the slot that was clicked.
    if link then
        EquipItemByName(link, slot)
        if GetInventoryItemLink("player", slot) == link then
            F.CloseSwapMenu()
            return true
        end
    end
    local equipped = F.PickupEquipBagItem(bag, bagSlot, slot, link)
    F.CloseSwapMenu()
    return equipped
end

function F.GetSwapRow(index)
    if swapRows[index] then return swapRows[index] end
    -- Stock EquipmentFlyout cell (1.4.38): 37x37
    -- icon-only button, no name label, quality border
    -- and stack count like the original item button.
    local row = CreateFrame("Button", nil, swapMenu)
    row:SetWidth(37)
    row:SetHeight(37)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetPoint("TOPLEFT", 2, -2)
    row.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.border = row:CreateTexture(nil, "OVERLAY")
    row.border:SetAllPoints(row)
    row.border:SetTexture(
        "Interface\\Common\\WhiteIconFrame")
    row.border:Hide()
    row.count = row:CreateFontString(nil, "OVERLAY",
        "NumberFontNormal")
    row.count:SetPoint("BOTTOMRIGHT", -2, 2)
    local highlight = row:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(row)
    highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    highlight:SetBlendMode("ADD")
    row:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetBagItem(self.bag, self.bagSlot)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:RegisterForClicks("AnyUp")
    row:SetScript("OnClick", function(self, mouseButton)
        -- 1.4.63: spell item targeting stands aside
        -- (secure overlay completes/cancels it).
        if F.SpellTargeting() then return end
        -- Bag-item matrix, exact modifiers: plain or Alt
        -- left click equips into the swap slot, Shift+left
        -- links, Ctrl+left dresses up, right/other clicks
        -- do nothing.
        if mouseButton ~= "LeftButton" then return end
        if IsShiftKeyDown() and not IsAltKeyDown() and
            not IsControlKeyDown() then
            if self.link then ChatEdit_InsertLink(self.link) end
            return
        end
        if IsControlKeyDown() and not IsAltKeyDown() and
            not IsShiftKeyDown() then
            if self.link then DressUpItemLink(self.link) end
            return
        end
        if not (F.IsPlainLeftClick(mouseButton) or
            F.IsAltLeftClick(mouseButton)) then return end
        F.EquipBagItem(self.bag, self.bagSlot, swapSlot, self.link)
    end)
    -- Secure overlay preset when the list is opened out
    -- of combat, so the same plain click swaps a weapon in
    -- combat via /equipslot (see SyncSecureEquipOverlay).
    local overlay = F.CreateSecureEquipOverlay(
        "CharForeverSwapEquip" .. index, row, false)
    overlay:SetScript("OnEnter", function()
        local onEnter = row:GetScript("OnEnter")
        if onEnter then onEnter(row) end
    end)
    overlay:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    overlay:SetScript("PreClick", function(self, mouseButton)
        if F.SpellTargeting() then
            -- 1.4.63: left targets the labelled bag
            -- item (macro disarmed for this click),
            -- right cancels like stock.
            if mouseButton == "LeftButton" then
                F.DisarmRowForTargeting(self, row.bag,
                    row.bagSlot)
            elseif mouseButton == "RightButton" then
                F.ArmTargetingStop(self)
            end
            return
        end
        if F.IsPlainLeftClick(mouseButton) or
            F.IsAltLeftClick(mouseButton) then
            -- 1.4.61: no addon combat condition/message
            -- here -- in combat the game itself refuses
            -- an armor/trinket/tabard/ammo equip and
            -- shows its own error; PostClick below only
            -- keeps the list open on that refusal.
            F.SecureEquipPreClick(self)
        elseif mouseButton == "LeftButton" and row.link then
            -- Modified clicks are secure noops; forward the
            -- stock bag actions (Shift link, Ctrl dress up).
            if IsShiftKeyDown() and not IsAltKeyDown() and
                not IsControlKeyDown() then
                ChatEdit_InsertLink(row.link)
            elseif IsControlKeyDown() and
                not IsAltKeyDown() and
                not IsShiftKeyDown() then
                DressUpItemLink(row.link)
            end
        end
    end)
    overlay:SetScript("PostClick", function(self, mouseButton)
        if self.cfTargetingClick or
            self.cfTargetingStop then
            -- 1.4.63: targeting click done; restore
            -- the equip macro / noop right click and
            -- keep the flyout open.
            self.cfTargetingClick = nil
            F.RestoreTargetingStop(self)
            if not InCombatLockdown() then
                F.SyncSecureSwapButtons()
            end
            return
        end
        if F.IsPlainLeftClick(mouseButton) or
            F.IsAltLeftClick(mouseButton) then
            if InCombatLockdown() and
                not F.IsWeaponSlot(swapSlot) then
                return
            end
            F.SecureEquipPostClick(self)
            F.CloseSwapMenu()
        end
    end)
    row.secureOverlay = overlay
    secureSwapButtons[index] = overlay
    swapRows[index] = row
    return row
end

function F.CreateSwapMenu()
    swapCatcher = CreateFrame("Button", nil, frame)
    swapCatcher:SetAllPoints(UIParent)
    -- LOW strata (1.4.36): the catcher only takes clicks
    -- outside the sheet. At DIALOG it covered the paperdoll
    -- slots, so with the flyout open the mouse could not
    -- hover another slot to switch the flyout with Alt
    -- held, and trinket right-click use was blocked.
    -- Clicks inside the sheet but outside slot+flyout are
    -- handled by the Alt-flyout leave grace instead.
    swapCatcher:SetFrameStrata("LOW")
    swapCatcher:RegisterForClicks("AnyUp")
    swapCatcher:SetScript("OnClick", function()
        -- The mouse-up that follows an Alt+left mouse-down
        -- open lands on this catcher; ignore that one click
        -- so the list stays open (1.4.35).
        if F.altSwapGuardAt and
            GetTime() - F.altSwapGuardAt < 0.75 then
            return
        end
        F.CloseSwapMenu()
    end)
    swapCatcher:Hide()

    swapMenu = CreateFrame("Frame", "CharForeverSwapMenu", frame)
    -- Stock EquipmentFlyout box (1.4.38): no window
    -- skin, no title -- only the UI-GearManager-Flyout
    -- background slices behind a 5-per-row icon grid.
    swapMenu:SetWidth(49)
    swapMenu:SetHeight(54)
    swapMenu:SetFrameStrata("FULLSCREEN_DIALOG")
    -- 1.4.39: NOT toplevel and a fixed level below the
    -- secure cell overlays (1010/1011). Raise()/toplevel
    -- lifted the plain grid cells above the preset
    -- secure overlays, so clicks landed on the plain
    -- cell, which cannot equip in combat.
    swapMenu:SetToplevel(false)
    swapMenu:SetFrameLevel(900)
    swapMenu:Hide()
    tinsert(UISpecialFrames, "CharForeverSwapMenu")
    -- Esc closes only this menu, not the sheet behind it,
    -- and the full-screen click catcher must go with it:
    -- it is not in UISpecialFrames, so an Esc that hid only
    -- the menu left an invisible catcher over the screen.
    swapMenu:SetScript("OnShow", function()
        if not F.presettingSwap then
            F.RemoveMainFromSpecialFrames()
        end
    end)
    swapMenu:SetScript("OnHide", function()
        if swapCatcher then swapCatcher:Hide() end
        F.HideSecureEquipOverlays(secureSwapButtons)
        F.FadeWeaponSwapOverlays()
        -- Esc / Alt+left toggle-close with Alt still held
        -- over the slot must not reopen at once through
        -- the watcher: suppress that slot until Alt is
        -- released or the mouse leaves and re-enters it.
        if swapSlot ~= nil and not F.presettingSwap and
            F.IsAltOnly and F.IsAltOnly() and
            F.SlotUnderMouse and
            F.SlotUnderMouse() == swapSlot then
            F.altFlyoutSuppressedSlot = swapSlot
        end
        swapSlot = nil
        F.swapAltHover = false
        F.swapLeaveAt = nil
        -- 1.4.62: Esc / Alt toggle-close while hovering
        -- a flyout row leaves no floating row tooltip.
        F.HideStaleTooltip()
        if not F.presettingSwap then
            F.ScheduleSpecialFrameRestore()
        end
    end)

    swapBgTextures = {}
    for index = 1, 8 do
        local bg = swapMenu:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture(
            "Interface\PaperDollInfoFrame\UI-GearManager-Flyout")
        bg:Hide()
        swapBgTextures[index] = bg
    end

    -- "Place In Bags": first cell of the stock flyout,
    -- icon only (UI-GearManager-ItemIntoBag), tooltip
    -- on hover. Clicking unequips into the bags.
    swapPlaceButton = CreateFrame("Button", nil, swapMenu)
    swapPlaceButton:SetWidth(37)
    swapPlaceButton:SetHeight(37)
    swapPlaceButton.icon = swapPlaceButton:CreateTexture(
        nil, "ARTWORK")
    swapPlaceButton.icon:SetPoint("TOPLEFT", 2, -2)
    swapPlaceButton.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    swapPlaceButton.icon:SetTexture(
        "Interface\\PaperDollInfoFrame\\UI-GearManager-ItemIntoBag")
    local placeHighlight = swapPlaceButton:CreateTexture(nil,
        "HIGHLIGHT")
    placeHighlight:SetAllPoints(swapPlaceButton)
    placeHighlight:SetTexture(
        "Interface\\Buttons\\ButtonHilight-Square")
    placeHighlight:SetBlendMode("ADD")
    swapPlaceButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(
            EQUIPMENT_MANAGER_PLACE_IN_BAGS or
            "Place in Bags", 1, 1, 1)
        GameTooltip:Show()
    end)
    swapPlaceButton:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    swapPlaceButton:SetScript("OnClick", function()
        -- 1.4.63: never pickup while a spell targets
        -- an item (blocked-action popup).
        if F.SpellTargeting() then return end
        local slot = swapSlot
        if not slot then return end
        if not GetInventoryItemLink("player", slot) then
            F.Print("Nothing equipped in that slot.")
            return
        end
        if InCombatLockdown() then
            -- PickupInventoryItem from addon code in
            -- combat does not unequip and can lock the
            -- item; weapons swap through the Alt flyout
            -- rows / weapon slot click instead.
            if F.IsWeaponSlot(slot) then
                F.Print("You cannot remove a weapon in " ..
                    "combat. Click a weapon in this list " ..
                    "to swap it.")
            else
                F.Print("You cannot remove armor in combat. " ..
                    "Weapons only.")
            end
            return
        end
        if CursorHasItem() then
            F.Print("Put down what you are holding first.")
            return
        end
        PickupInventoryItem(slot)
        if not CursorHasItem() then
            F.Print("That item is locked; try again in " ..
                "a moment.")
            return
        end
        if not F.PutCursorItemInBags() then
            -- Bags full: ClearCursor returns the item to
            -- the slot it came from.
            ClearCursor()
            F.Print("Your bags are full.")
            return
        end
        F.CloseSwapMenu()
        F.RefreshEquipment()
        if F.RefreshModel then F.RefreshModel() end
    end)

    -- Paging past 20 cells (4 rows x 5), like stock:
    -- prev/next arrows under the grid, shown only when
    -- there is more than one page.
    swapNavFrame = CreateFrame("Frame", nil, swapMenu)
    swapNavFrame:SetHeight(24)
    swapNavFrame:Hide()
    local function NavButton(texture, point, delta)
        local button = CreateFrame("Button", nil,
            swapNavFrame)
        button:SetWidth(24)
        button:SetHeight(24)
        button:SetPoint(point, swapNavFrame, point, 0, 0)
        button:SetNormalTexture(
            "Interface\\Buttons\\UI-SpellbookIcon-" ..
            texture .. "-Up")
        button:SetPushedTexture(
            "Interface\\Buttons\\UI-SpellbookIcon-" ..
            texture .. "-Down")
        button:SetDisabledTexture(
            "Interface\\Buttons\\UI-SpellbookIcon-" ..
            texture .. "-Disabled")
        button:SetHighlightTexture(
            "Interface\\Buttons\\UI-Common-MouseHilight",
            "ADD")
        button:SetScript("OnClick", function()
            if F.ChangeSwapPage then
                F.ChangeSwapPage(delta)
            end
        end)
        return button
    end
    swapPrevButton = NavButton("PrevPage", "BOTTOMLEFT", -1)
    swapNextButton = NavButton("NextPage", "BOTTOMRIGHT", 1)
    swapRows = {}
    -- Prebuild rows and their secure overlays now, out of
    -- combat: creating/setting up a secure frame during
    -- combat lockdown cannot arm it for that combat.
    for index = 1, 40 do
        local row = F.GetSwapRow(index)
        row:Hide()
    end
    -- Alt-flyout watcher (1.4.36): a plain mouse-disabled
    -- timer that opens/switches the flyout while Alt alone
    -- is held over a slot (backstop for hovers the secure
    -- overlays or the catcher kept from firing OnEnter,
    -- and for opening the sheet with Alt already held) and
    -- closes an Alt-opened flyout a short grace after the
    -- mouse leaves slot+flyout. Releasing Alt while the
    -- mouse is over the slot or the flyout keeps it open
    -- to click, like stock. See F.AltFlyoutTick.
    if not F.altFlyoutWatcher then
        local watcher = CreateFrame("Frame", nil, UIParent)
        watcher:SetWidth(1)
        watcher:SetHeight(1)
        watcher:SetAlpha(0)
        watcher:EnableMouse(false)
        watcher:SetScript("OnUpdate", function(_, elapsed)
            if F.AltFlyoutTick then
                F.AltFlyoutTick(elapsed)
            end
        end)
        -- 1.4.45: hidden while the sheet is closed (frame
        -- OnShow/OnHide toggle it); an always-shown
        -- OnUpdate frame ran every frame forever.
        watcher:Hide()
        F.altFlyoutWatcher = watcher
    end
    -- Dedicated armed overlays for the 10 visible rows of
    -- each weapon slot list, preset out of combat at the
    -- menu geometry (F.PresetWeaponSwapOverlays), so a
    -- weapon list first opened during combat plain-clicks
    -- its weapon in. They stay shown/mouse-armed faded;
    -- secure enter/click snippets refuse clicks while
    -- their list is closed, scrolled or changed.
    for slot = 16, 18 do
        secureWeaponSwapButtons[slot] = {}
        for index = 1, 10 do
            local row = swapRows[index]
            local overlay = F.CreateSecureEquipOverlay(
                "CharForeverWeaponSwap" .. slot .. "_" .. index,
                row, false, slot)
            overlay:SetFrameStrata("FULLSCREEN_DIALOG")
            overlay:SetFrameLevel(1011)
            -- Armed = exact preset row, or pooled preset
            -- item-string macro for this item (1.4.37: bags
            -- changed / list re-sorted in combat).
            local function RowMatches()
                -- 1.4.39: match against the MENU slot, not
                -- this overlay's slot: the three weapon
                -- grids overlap, and whichever armed
                -- overlay is on top must equip the
                -- labelled item for the open flyout.
                if not (swapMenu and swapMenu:IsShown() and
                    F.IsWeaponSlot(swapSlot) and row.link and
                    swapMenu:GetAttribute("cfscroll") ==
                    "0") then
                    return false
                end
                if swapSlot == slot and
                    overlay.expectedLink == row.link then
                    return true
                end
                local key = F.ItemPoolKey(row.link)
                return key and F.weaponPool and
                    F.weaponPool[swapSlot] and
                    F.weaponPool[swapSlot][key] and
                    true or false
            end
            if secureWeaponButtons[slot] then
                overlay:SetFrameRef("wslot",
                    secureWeaponButtons[slot])
            end
            for weaponSlot = 16, 18 do
                if secureWeaponButtons[weaponSlot] then
                    overlay:SetFrameRef(
                        "wslot" .. weaponSlot,
                        secureWeaponButtons[weaponSlot])
                end
            end
            -- HookScript, not SetScript: the enter/leave
            -- template's own OnEnter/OnLeave scripts run
            -- the secure _onenter/_onleave snippets.
            overlay:HookScript("OnEnter", function()
                if swapMenu and swapMenu:IsShown() and
                    F.IsWeaponSlot(swapSlot) and row.link then
                    local onEnter = row:GetScript("OnEnter")
                    if onEnter then onEnter(row) end
                else
                    GameTooltip:Hide()
                end
            end)
            overlay:HookScript("OnLeave", function()
                GameTooltip:Hide()
            end)
            overlay:SetScript("PreClick",
                function(self, mouseButton)
                    if F.SpellTargeting() then
                        -- 1.4.63: out of combat, disarm
                        -- the row macro for this click
                        -- so the spell targets the
                        -- labelled bag weapon; right
                        -- click cancels. In combat no
                        -- attribute may change, so the
                        -- preset swap still runs first
                        -- (documented tradeoff).
                        if mouseButton == "LeftButton" then
                            F.DisarmRowForTargeting(self,
                                row.bag, row.bagSlot)
                        elseif mouseButton ==
                            "RightButton" then
                            F.ArmTargetingStop(self)
                        end
                        return
                    end
                    if not (swapMenu and swapMenu:IsShown() and
                        F.IsWeaponSlot(swapSlot)) then
                        return
                    end
                    if F.IsPlainLeftClick(mouseButton) or
                        F.IsAltLeftClick(mouseButton) then
                        if RowMatches() then
                            -- Plain fields only (not secure
                            -- attributes): the swap check
                            -- must expect the clicked item,
                            -- not the preset row's item.
                            self.targetSlot = swapSlot
                            self.bag, self.bagSlot =
                                row.bag, row.bagSlot
                            self.expectedLink = row.link
                            F.SecureEquipPreClick(self)
                        elseif row.link then
                            F.EquipBagItem(row.bag, row.bagSlot,
                                swapSlot, row.link)
                        end
                    elseif mouseButton == "LeftButton" and
                        row.link then
                        if IsShiftKeyDown() and
                            not IsAltKeyDown() and
                            not IsControlKeyDown() then
                            ChatEdit_InsertLink(row.link)
                        elseif IsControlKeyDown() and
                            not IsAltKeyDown() and
                            not IsShiftKeyDown() then
                            DressUpItemLink(row.link)
                        end
                    end
                end)
            overlay:SetScript("PostClick",
                function(self, mouseButton)
                    if self.cfTargetingClick or
                        self.cfTargetingStop then
                        self.cfTargetingClick = nil
                        F.RestoreTargetingStop(self)
                        if not InCombatLockdown() then
                            F.SyncSecureSwapButtons()
                        end
                        return
                    end
                    if (F.IsPlainLeftClick(mouseButton) or
                        F.IsAltLeftClick(mouseButton)) and
                        RowMatches() then
                        F.SecureEquipPostClick(self)
                        F.CloseSwapMenu()
                    end
                end)
            F.WrapSecureEquipPreClick(overlay, slot)
            secureWeaponSwapButtons[slot][index] = overlay
        end
    end
    -- Weapon-slot overlays were created before the menu;
    -- give them its frame reference too.
    for _, overlay in pairs(secureWeaponButtons) do
        overlay:SetFrameRef("menu", swapMenu)
    end
    -- 1.4.34: opening a weapon list re-arms its rows
    -- securely. The weapon slot overlay is a secure
    -- handler on UIParent; it wraps its (plain) swap
    -- arrow's OnClick with a snippet that Shows the 10
    -- dedicated row overlays before the plain handler
    -- opens the menu, so rows a hover hid while the list
    -- was closed are armed again on every open, combat
    -- included. The arrow itself stays a plain frame
    -- inside the sheet (a secure template there would
    -- make it protected and block the sheet opening/
    -- moving in combat). Row refs also feed the weapon
    -- slot's own PreClick wrap (Alt+left fallback list).
    for slot = 16, 18 do
        local overlay = secureWeaponButtons[slot]
        local arrow = swapArrows[slot]
        local rows = secureWeaponSwapButtons[slot]
        if overlay and rows then
            for index, rowOverlay in ipairs(rows) do
                overlay:SetFrameRef("r" .. index, rowOverlay)
            end
            -- Refs to every weapon slot's rows (w<slot>r<i>)
            -- for the secure snippets that Show this slot's
            -- rows and Hide the other slots' (1.4.36: Alt
            -- press cfmod, slot _onenter, PreClick and
            -- arrow wraps).
            for rowSlot = 16, 18 do
                local slotRows =
                    secureWeaponSwapButtons[rowSlot]
                if slotRows then
                    for index, rowOverlay in
                        ipairs(slotRows) do
                        overlay:SetFrameRef(
                            "w" .. rowSlot .. "r" .. index,
                            rowOverlay)
                    end
                end
            end
            if arrow and not arrow.cfRearmWrapped and
                type(overlay.WrapScript) == "function" then
                local ok = pcall(function()
                    overlay:WrapScript(arrow, "OnClick", [[
                        for s = 16, 18 do
                            for i = 1, 10 do
                                local row = self:GetFrameRef(
                                    "w" .. s .. "r" .. i)
                                if row and s == ]] .. slot ..
                                    [[ and
                                    not row:IsShown() then
                                    row:Show()
                                elseif row and s ~= ]] .. slot ..
                                    [[ and row:IsShown() then
                                    row:Hide()
                                end
                            end
                        end
                    ]])
                end)
                arrow.cfRearmWrapped = ok and true or nil
            end
        end
    end
    -- 1.4.39: opening the flyout securely Shows only the
    -- menu slot's preset cells and Hides the other weapon
    -- slots' cells (their grids overlap this one and ate
    -- clicks as noops). A weapon-slot overlay is the
    -- secure handler; it already holds w<slot>r<i> refs
    -- to every cell. Insecure code cannot Show/Hide these
    -- secure frames in combat, hence the wrap.
    local menuHandler = secureWeaponButtons[16] or
        secureWeaponButtons[17] or secureWeaponButtons[18]
    if menuHandler and not swapMenu.cfRowsWrapped and
        type(menuHandler.WrapScript) == "function" then
        local ok = pcall(function()
            menuHandler:WrapScript(swapMenu, "OnShow", [[
                local menu = self:GetFrameRef("menu")
                local slot = menu and
                    menu:GetAttribute("cfslot")
                for s = 16, 18 do
                    for i = 1, 10 do
                        local row = self:GetFrameRef(
                            "w" .. s .. "r" .. i)
                        if row and s == slot and
                            not row:IsShown() then
                            row:Show()
                        elseif row and s ~= slot and
                            row:IsShown() then
                            row:Hide()
                        end
                    end
                end
            ]])
        end)
        swapMenu.cfRowsWrapped = ok and true or nil
    end
end

-- Preset the dedicated weapon swap-row overlays out of
-- combat by opening each weapon list in turn and closing
-- it again in the same execution (no frame renders in
-- between, so nothing flickers), syncing each slot's
-- overlays at the exact menu geometry with that list's
-- items and pooling each candidate as a preset
-- item-string macro. Called on every bag/equipment/geometry change
-- out of combat, sheet open or closed (debounced while
-- closed), so the rows are armed before combat starts
-- regardless of whether the sheet was opened.
function F.PresetWeaponSwapOverlays()
    if InCombatLockdown() or F.presettingSwap or
        not frame or not swapMenu then
        return false
    end
    -- Preserve a list the user has open out of combat:
    -- close it, preset every weapon slot, reopen it.
    local reopenSlot, reopenAnchor, reopenSide, reopenAlt
    if swapMenu:IsShown() then
        reopenSlot = swapSlot
        reopenAnchor = F.swapAnchor
        reopenSide = F.swapSide
        reopenAlt = F.swapAltHover
        F.CloseSwapMenu()
    end
    -- 1.4.37: preset even with the sheet closed (bag
    -- changes while closed used to leave stale rows).
    -- Show the plain sheet at alpha 0 for this one
    -- execution so menu/row geometry computes exactly
    -- as when open; nothing renders in between, and
    -- OnShow/OnHide stay quiet while presetting.
    local wasShown = frame:IsShown()
    local oldAlpha = frame:GetAlpha()
    F.presettingSwap = true
    if not wasShown then
        frame:SetAlpha(0)
        frame:Show()
    end
    if not F.weaponPool then F.weaponPool = {} end
    -- 1.4.55: an error mid-preset must not leave the
    -- sheet shown at alpha 0, the swap menu open or
    -- presettingSwap stuck on (which silently disabled
    -- every later preset and the Alt flyout).
    local presetOk, presetErr = pcall(function()
        for slot = 16, 18 do
            local arrow = swapArrows[slot]
            if arrow then
                F.OpenSwapMenu(slot, arrow, arrow.side)
                -- Pool every candidate (top 20) plus the
                -- equipped weapon as preset item-string macros on
                -- the weapon-slot overlay, so a row click in
                -- combat equips the labelled weapon even
                -- after bags move or the list re-sorts, and
                -- the swapped-out weapon can be clicked back
                -- in from the list.
                local pool = {}
                local function PoolItem(link)
                    if not link then return end
                    local key, itemString =
                        F.ItemPoolKey(link)
                    if key and itemString and
                        not pool[key] then
                        pool[key] = itemString
                    end
                end
                for index = 1,
                    math.min(20, #(F.swapItems or {})) do
                    PoolItem(F.swapItems[index].link)
                end
                PoolItem(GetInventoryItemLink("player", slot))
                local slotOverlay = secureWeaponButtons[slot]
                if slotOverlay and slotOverlay.targetSlot then
                    -- Re-seat the slot overlay too while the
                    -- sheet geometry is computable (it may
                    -- have been synced while hidden).
                    F.SyncSecureEquipOverlay(slotOverlay,
                        equipButtons[slot], slot,
                        slotOverlay.bag, slotOverlay.bagSlot,
                        slotOverlay.expectedLink, wasShown,
                        "MEDIUM", 1001, true)
                end
                if slotOverlay then
                    for key in pairs(
                        F.weaponPool[slot] or {}) do
                        if not pool[key] then
                            slotOverlay:SetAttribute(
                                "cfn" .. key, nil)
                        end
                    end
                    for key, itemString in pairs(pool) do
                        -- Exact item string, never the
                        -- name: /equipslot 17 <name>
                        -- resolves a duplicate/heirloom
                        -- one-hander to the main-hand
                        -- instance and swaps nothing.
                        slotOverlay:SetAttribute(
                            "cfn" .. key,
                            "/equipslot " .. slot ..
                            " " .. itemString)
                    end
                end
                F.weaponPool[slot] = pool
                F.CloseSwapMenu()
            end
        end
    end)
    if not presetOk then
        F.CloseSwapMenu()
        F.Print("Weapon preset failed: " ..
            tostring(presetErr))
    end
    if not wasShown then
        frame:Hide()
        frame:SetAlpha(oldAlpha)
    end
    F.presettingSwap = false
    F.FadeWeaponSwapOverlays()
    if presetOk then
        F.weaponPresetDoneSignature =
            F.WeaponPresetSignature()
    end
    if presetOk and reopenSlot and wasShown and
        reopenAnchor then
        F.OpenSwapMenu(reopenSlot, reopenAnchor,
            reopenSide, reopenAlt)
    end
    return presetOk and true or false
end

-- Position/preset the swap-list secure overlays over the
-- visible rows. Out of combat this arms them; in combat
-- only already-matching overlays stay visible.
function F.ScheduleSecureSwapSync()
    if not F.secureSwapSyncTimer then
        local timer = CreateFrame("Frame", nil, UIParent)
        timer:SetWidth(1)
        timer:SetHeight(1)
        timer:SetAlpha(0)
        timer:EnableMouse(false)
        timer:SetScript("OnUpdate", function(self)
            if F.secureSwapSyncAt and
                GetTime() >= F.secureSwapSyncAt then
                F.secureSwapSyncAt = nil
                self:Hide()
                F.SyncSecureSwapButtons()
            end
        end)
        timer:Hide()
        F.secureSwapSyncTimer = timer
    end
    F.secureSwapSyncAt = GetTime() + 0.05
    F.secureSwapSyncTimer:Show()
end

function F.SyncSecureSwapButtons()
    if not swapMenu or not swapMenu:IsShown() then
        F.HideSecureEquipOverlays(secureSwapButtons)
        F.FadeWeaponSwapOverlays()
        return
    end
    local menuLeft, menuRight = swapMenu:GetLeft(),
        swapMenu:GetRight()
    local menuTop, menuBottom = swapMenu:GetTop(),
        swapMenu:GetBottom()
    local weaponList = F.IsWeaponSlot(swapSlot)
    for index, row in ipairs(swapRows) do
        local visible = row:IsShown() and row.bag and
            row:GetTop() and menuTop and
            row:GetTop() <= menuTop and
            row:GetBottom() and menuBottom and
            row:GetBottom() >= menuBottom
        local overlay = secureSwapButtons[index]
        if overlay then
            if weaponList then
                -- Dedicated armed overlays own weapon rows;
                -- shared ones stay out of the way.
                if InCombatLockdown() then
                    overlay:SetAlpha(0)
                else
                    F.SyncSecureEquipOverlay(overlay, row,
                        swapSlot, row.bag, row.bagSlot,
                        row.link, false,
                        "FULLSCREEN_DIALOG", 1010)
                end
            else
                -- Armor/trinket/tabard/ammo rows: plain
                -- /equipslot macro; in combat the game
                -- itself refuses the equip (1.4.61).
                F.SyncSecureEquipOverlay(overlay, row, swapSlot,
                    row.bag, row.bagSlot, row.link,
                    visible and true or false,
                    "FULLSCREEN_DIALOG", 1010)
            end
        end
    end
    -- Dedicated weapon rows: sync/preset out of combat,
    -- fade in/out in combat (their position/attributes
    -- were preset before combat; see
    -- F.PresetWeaponSwapOverlays).
    for slot = 16, 18 do
        local rows = secureWeaponSwapButtons[slot]
        if rows then
            for index, overlay in ipairs(rows) do
                local row = swapRows[index]
                if weaponList and slot == swapSlot and row then
                    local visible = row:IsShown() and row.bag and
                        row:GetTop() and menuTop and
                        row:GetTop() <= menuTop and
                        row:GetBottom() and menuBottom and
                        row:GetBottom() >= menuBottom
                    if InCombatLockdown() then
                        local key = row.link and
                            F.ItemPoolKey(row.link)
                        local matches =
                            overlay.expectedLink == row.link or
                            (key and F.weaponPool and
                            F.weaponPool[slot] and
                            F.weaponPool[slot][key])
                        overlay:SetAlpha(
                            (visible and matches) and 1 or 0)
                    else
                        F.SyncSecureEquipOverlay(overlay, row,
                            slot, row.bag, row.bagSlot,
                            row.link,
                            visible and true or false,
                            "FULLSCREEN_DIALOG", 1011,
                            true)
                    end
                else
                    overlay:SetAlpha(0)
                end
            end
        end
    end
end

-- Align the plain swap menu onto the preset secure row
-- overlays in combat (1.4.37). The secure rows were
-- positioned out of combat and cannot move in combat;
-- the plain menu can, so shift it by the row-1 delta.
-- Guarded to a sane delta and to rows that were actually
-- preset, so a never-preset list stays by the sheet.
function F.AlignSwapMenuToWeaponRows(slot)
    local rows = secureWeaponSwapButtons[slot]
    local overlay = rows and rows[1]
    local row = swapRows and swapRows[1]
    if not overlay or not row or not swapMenu or
        not overlay:GetLeft() or not overlay:GetTop() or
        not row:GetLeft() or not row:GetTop() or
        not swapMenu:GetLeft() or not swapMenu:GetTop() then
        return
    end
    local pool = F.weaponPool and F.weaponPool[slot]
    if not overlay.expectedLink and
        not (pool and next(pool)) then
        return
    end
    local uiScale = UIParent:GetEffectiveScale()
    local rowRatio = row:GetEffectiveScale() / uiScale
    local menuRatio = swapMenu:GetEffectiveScale() / uiScale
    local dx = overlay:GetLeft() - row:GetLeft() * rowRatio
    local dy = overlay:GetTop() - row:GetTop() * rowRatio
    if math.abs(dx) > 600 or math.abs(dy) > 600 then
        return
    end
    if math.abs(dx) < 0.5 and math.abs(dy) < 0.5 then
        return
    end
    swapMenu:ClearAllPoints()
    swapMenu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT",
        swapMenu:GetLeft() * menuRatio + dx,
        swapMenu:GetTop() * menuRatio + dy)
end

-- altHover (1.4.36): opened by holding Alt over the slot.
-- It never toggles closed (hovering the same slot keeps
-- it, hovering another slot switches to that slot) and
-- the watcher closes it after the mouse leaves
-- slot+flyout. Arrow / Alt+left opens keep the old
-- toggle and stay open until Esc / click outside / a row
-- click, like before.

-- Stock EquipmentFlyout geometry (1.4.38): 37x37 cells,
-- 5 per row, 4 rows per page, UI-GearManager-Flyout
-- background slices (one-slot / one-row / multi-row
-- texcoords and sizes from the original flyout).
function F.LayoutSwapFlyout(cellCount, pageCount)
    local cols = math.min(math.max(cellCount, 1), 5)
    local rows = math.max(1, math.ceil(cellCount / 5))
    local used = 0
    local function Bg(coords, width, height, point, rel,
        relPoint, x, y)
        used = used + 1
        local bg = swapBgTextures[used]
        if not bg then return nil end
        bg:ClearAllPoints()
        bg:SetTexCoord(coords[1], coords[2], coords[3],
            coords[4])
        bg:SetWidth(width)
        bg:SetHeight(height)
        bg:SetPoint(point, rel, relPoint, x, y)
        bg:Show()
        return bg
    end
    local width, height
    if cellCount <= 1 then
        width, height = 49, 54
        local left = Bg({0, 0.09765625, 0.5546875,
            0.77734375}, 25, 54, "TOPLEFT", swapMenu,
            "TOPLEFT", -5, 4)
        Bg({0.41796875, 0.51171875, 0.5546875,
            0.77734375}, 24, 54, "TOPLEFT", left,
            "TOPRIGHT", 0, 0)
    elseif rows == 1 then
        width = 43 + math.max(cols - 2, 0) * 41 + 47
        height = 54
        local last = Bg({0, 0.16796875, 0.5546875,
            0.77734375}, 43, 54, "TOPLEFT", swapMenu,
            "TOPLEFT", -5, 4)
        for _ = 2, cols - 1 do
            last = Bg({0.16796875, 0.328125, 0.5546875,
                0.77734375}, 41, 54, "TOPLEFT", last,
                "TOPRIGHT", 0, 0)
        end
        Bg({0.328125, 0.51171875, 0.5546875,
            0.77734375}, 47, 54, "TOPLEFT", last,
            "TOPRIGHT", 0, 0)
    else
        width = 214
        height = 49 + math.max(rows - 2, 0) * 42 + 49
        local last = Bg({0, 0.8359375, 0, 0.19140625},
            214, 49, "TOPLEFT", swapMenu, "TOPLEFT",
            -5, 4)
        for _ = 2, rows - 1 do
            last = Bg({0, 0.8359375, 0.19140625,
                0.35546875}, 214, 42, "TOPLEFT", last,
                "BOTTOMLEFT", 0, 0)
        end
        Bg({0, 0.8359375, 0.35546875, 0.546875},
            214, 49, "TOPLEFT", last, "BOTTOMLEFT",
            0, 0)
    end
    for index = used + 1, #swapBgTextures do
        swapBgTextures[index]:Hide()
    end
    if pageCount and pageCount > 1 then
        height = height + 24
        swapNavFrame:ClearAllPoints()
        swapNavFrame:SetPoint("BOTTOMLEFT", swapMenu,
            "BOTTOMLEFT", 0, 0)
        swapNavFrame:SetPoint("BOTTOMRIGHT", swapMenu,
            "BOTTOMRIGHT", 0, 0)
        swapNavFrame:Show()
    else
        swapNavFrame:Hide()
    end
    swapMenu:SetWidth(width)
    swapMenu:SetHeight(height)
end

function F.RenderSwapFlyout()
    local cells = F.swapCells or {}
    local pageCount = math.max(1, math.ceil(#cells / 20))
    local page = math.min(math.max(F.swapPage or 1, 1),
        pageCount)
    F.swapPage = page
    swapMenu:SetAttribute("cfscroll",
        tostring(page - 1))
    local first = (page - 1) * 20 + 1
    local last = math.min(#cells, first + 19)
    F.LayoutSwapFlyout(math.max(last - first + 1, 0),
        pageCount)
    if swapPrevButton then
        if page > 1 then
            swapPrevButton:Enable()
        else
            swapPrevButton:Disable()
        end
    end
    if swapNextButton then
        if page < pageCount then
            swapNextButton:Enable()
        else
            swapNextButton:Disable()
        end
    end
    for index, row in ipairs(swapRows) do
        row:Hide()
        row.bag, row.bagSlot, row.link = nil, nil, nil
        row:SetAttribute("cflink", "")
        row:SetAttribute("cfitemid", "")
    end
    if swapPlaceButton then swapPlaceButton:Hide() end
    for cellIndex = first, last do
        local cell = cells[cellIndex]
        local pos = cellIndex - first
        local x = 3 + (pos % 5) * 41
        local y = -3 - math.floor(pos / 5) * 42
        if cell.place then
            swapPlaceButton:ClearAllPoints()
            swapPlaceButton:SetPoint("TOPLEFT", swapMenu,
                "TOPLEFT", x, y)
            swapPlaceButton:Show()
        else
            local item = cell.item
            local row = F.GetSwapRow(cell.itemIndex)
            row.bag, row.bagSlot, row.link =
                item.bag, item.bagSlot, item.link
            row:SetAttribute("cflink", item.link or "")
            row:SetAttribute("cfitemid",
                F.ItemPoolKey(item.link) or "")
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", swapMenu, "TOPLEFT",
                x, y)
            row.icon:SetTexture(item.texture)
            local color = ITEM_QUALITY_COLORS[item.quality]
            if color and item.quality and
                item.quality > 1 then
                row.border:SetVertexColor(color.r, color.g,
                    color.b)
                row.border:Show()
            else
                row.border:Hide()
            end
            if item.count and item.count > 1 then
                row.count:SetText(item.count)
                row.count:Show()
            else
                row.count:Hide()
            end
            row:Show()
        end
    end
end

function F.ChangeSwapPage(delta)
    if not swapMenu or not swapMenu:IsShown() then
        return
    end
    F.swapPage = (F.swapPage or 1) + delta
    F.RenderSwapFlyout()
    F.SyncSecureSwapButtons()
end

function F.OpenSwapMenu(slot, anchor, side, altHover)
    if swapSlot == slot and swapMenu and swapMenu:IsShown() then
        if altHover then
            F.swapAltHover = true
            F.swapLeaveAt = nil
        else
            F.CloseSwapMenu()
        end
        return
    end
    swapSlot = slot
    F.swapAnchor = anchor
    F.swapSide = side
    F.swapAltHover = altHover and true or false
    F.swapLeaveAt = nil
    -- Plain-frame attributes the dedicated weapon row
    -- overlays' secure snippets check before arming a
    -- macro click (list slot, unscrolled, row item).
    swapMenu:SetAttribute("cfslot", slot)
    swapMenu:SetAttribute("cfscroll", "0")
    -- 1.4.45: per-slot item lists cached by bag version.
    -- Alt-hover switching slots, the preset's three list
    -- opens and reopening the same flyout each rescanned
    -- every bag with GetItemInfo + a sort; bags only
    -- change on BAG_UPDATE / equipment change, which bump
    -- the version and drop the cache.
    local version = F.bagVersion or 0
    if F.swapCacheVersion ~= version then
        F.swapCache = {}
        F.swapCacheVersion = version
    end
    local items = F.swapCache[slot]
    if not items then
        items = {}
        for bag = 0, 4 do
            for bagSlot = 1, (GetContainerNumSlots(bag) or 0) do
                local link = GetContainerItemLink(bag, bagSlot)
                if link then
                    local name, quality, itemLevel, equipLoc,
                        texture = F.ItemInfo(link)
                    local slots = equipLoc and
                        EQUIP_LOC_SLOTS[equipLoc]
                    if name and slots then
                        for _, candidate in ipairs(slots) do
                            if candidate == slot then
                                local _, count =
                                    GetContainerItemInfo(bag,
                                        bagSlot)
                                table.insert(items, {
                                    bag = bag,
                                    bagSlot = bagSlot,
                                    link = link,
                                    count = count or 1,
                                    name = name,
                                    quality = quality or 1,
                                    itemLevel = itemLevel or 0,
                                    texture = texture,
                                })
                                break
                            end
                        end
                    end
                end
            end
        end
        table.sort(items, function(a, b)
            if a.quality ~= b.quality then
                return a.quality > b.quality
            end
            if a.itemLevel ~= b.itemLevel then
                return a.itemLevel > b.itemLevel
            end
            return a.name < b.name
        end)
        F.swapCache[slot] = items
    end

    -- 1.4.34: in combat a weapon flyout shows only the
    -- 10 preset items and does not page, so every
    -- visible cell is the cell its secure overlay was
    -- preset for. Trim a copy: the cached list is shared.
    local combatWeaponList = InCombatLockdown() and
        F.IsWeaponSlot(slot)
    if combatWeaponList and #items > 10 then
        local trimmed = {}
        for index = 1, 10 do
            trimmed[index] = items[index]
        end
        items = trimmed
    end
    F.swapItems = items
    -- Stock flyout cells: Place In Bags first (only
    -- when something is equipped), then the bag items.
    local cells = {}
    if GetInventoryItemLink("player", slot) then
        cells[#cells + 1] = { place = true }
    end
    for index, item in ipairs(items) do
        cells[#cells + 1] = { item = item,
            itemIndex = index }
    end
    F.swapCells = cells
    F.swapPage = 1
    if #cells == 0 then
        -- Stock shows no flyout at all here. Suppress
        -- the Alt watcher for this slot so it does not
        -- rescan the bags every tick.
        F.CloseSwapMenu()
        if altHover then
            F.altFlyoutSuppressedSlot = slot
        end
        swapSlot = nil
        F.swapAltHover = false
        return
    end
    F.RenderSwapFlyout()

    swapMenu:ClearAllPoints()
    if side == "left" then
        swapMenu:SetPoint("TOPLEFT", anchor, "TOPRIGHT",
            -2, 14)
    elseif side == "right" then
        swapMenu:SetPoint("TOPRIGHT", anchor, "TOPLEFT",
            2, 14)
    else
        -- Weapons/ammo: stock vertical flyout below
        -- the slot.
        local button = equipButtons[slot] or anchor
        swapMenu:SetPoint("TOPLEFT", button, "BOTTOMLEFT",
            -3, -2)
    end
    swapCatcher:Show()
    swapMenu:Show()
    -- No Raise() (1.4.39): it lifted plain cells above
    -- the preset secure overlays. Fixed level 900 set
    -- at creation keeps cells below overlays 1010/1011.
    -- Keep the flyout on screen vertically; like
    -- stock it may extend below the sheet (weapons).
    local menuTop = swapMenu:GetTop()
    local frameTop = frame:GetTop()
    if menuTop and frameTop and menuTop > frameTop - 4 and
        side ~= "bottom" then
        local point, relative, relPoint, x, y =
            swapMenu:GetPoint()
        swapMenu:SetPoint(point, relative, relPoint, x,
            y - (menuTop - (frameTop - 4)))
    end
    local menuBottom = swapMenu:GetBottom()
    if menuBottom and menuBottom < 4 then
        local point, relative, relPoint, x, y =
            swapMenu:GetPoint()
        swapMenu:SetPoint(point, relative, relPoint, x,
            y + (4 - menuBottom))
    end
    -- 1.4.37: in combat the secure rows cannot move, so
    -- move the plain menu onto them instead (sheet moved
    -- or menu height/clamp changed since the preset).
    if InCombatLockdown() and F.IsWeaponSlot(slot) and
        F.AlignSwapMenuToWeaponRows then
        F.AlignSwapMenuToWeaponRows(slot)
    end
    F.SyncSecureSwapButtons()
end

-- Alt-alone flyout (1.4.36) --------------------------------
-- Holding exact Alt over an equipped slot (weapons,
-- trinkets, tabard, ammo and armor alike; empty slots
-- too, to equip from the bags) opens that slot's
-- swap/remove flyout with no click, like the original
-- panel. Anchored on the swap arrow -- the exact
-- geometry the dedicated weapon row overlays were preset
-- at out of combat -- so a weapon flyout first opened in
-- combat has its secure rows under the visible rows.
-- Those rows are re-Shown securely by the weapon slot
-- overlay's cfmod/_onenter snippets on the Alt press /
-- slot hover; this insecure code only opens the plain
-- flyout and fades overlays (alpha), never Shows or
-- re-arms a secure frame in combat. In combat armor /
-- trinket / tabard / ammo flyouts open too; the game
-- itself refuses their row equips in combat, and
-- Place In Bags keeps its pickup-lock guard.
function F.FlyoutDollVisible()
    if not (frame and frame:IsShown() and dollFrame and
        dollFrame:IsShown()) then
        return false
    end
    local covered = (currentTab == "reputation" or
        currentTab == "skills" or
        currentTab == "currency" or
        currentTab == "pets" or
        currentTab == "pet") and F.GetDB().sidePanelOpen
    return not covered
end

function F.OpenAltSwapMenu(slot)
    if not slot or F.presettingSwap or not swapMenu then
        return false
    end
    if not F.FlyoutDollVisible() or CursorHasItem() or
        F.SpellTargeting() then
        -- 1.4.63: no Alt flyout while a spell waits
        -- for an item click (buckle/enchant/stone).
        return false
    end
    if F.altFlyoutSuppressedSlot == slot then
        return false
    end
    local arrow = swapArrows[slot]
    local button = equipButtons[slot]
    if not arrow and not button then return false end
    F.OpenSwapMenu(slot, arrow or button,
        (arrow and arrow.side) or
        (button and button.swapSide) or "bottom", true)
    return swapMenu:IsShown() and swapSlot == slot
end

-- Which equipment slot (or its swap arrow) is under the
-- mouse, by geometry only: MouseIsOver ignores whatever
-- frame is on top, so secure overlays and the catcher
-- cannot hide a hover from the watcher.
function F.SlotUnderMouse()
    if type(MouseIsOver) ~= "function" then return nil end
    for slot, button in pairs(equipButtons) do
        if MouseIsOver(button) then return slot end
    end
    for slot, arrow in pairs(swapArrows) do
        if MouseIsOver(arrow) then return slot end
    end
    return nil
end

-- Watcher tick (throttled): open/switch the flyout while
-- exact Alt is held over a slot, and close an Alt-opened
-- flyout 0.35s after the mouse leaves slot+flyout.
-- Releasing Alt over the slot or inside the flyout keeps
-- it open to click; Esc, clicking outside the sheet, a
-- row click and Place In Bags close it as before.
-- Alt+Shift / Alt+Ctrl open nothing and switch nothing.
function F.AltFlyoutTick(elapsed)
    F.altFlyoutElapsed = (F.altFlyoutElapsed or 0) + elapsed
    if F.altFlyoutElapsed < 0.05 then return end
    F.altFlyoutElapsed = 0
    if not (frame and frame:IsShown() and swapMenu) then
        return
    end
    local altOnly = F.IsAltOnly()
    if not altOnly then
        F.altFlyoutSuppressedSlot = nil
    end
    local menuOpen = swapMenu:IsShown()
    if not altOnly and not (menuOpen and F.swapAltHover) then
        return
    end
    local overMenu = menuOpen and
        type(MouseIsOver) == "function" and
        MouseIsOver(swapMenu)
    local hoverSlot
    if F.FlyoutDollVisible() then
        hoverSlot = F.SlotUnderMouse()
    end
    if F.altFlyoutSuppressedSlot ~= nil and
        hoverSlot ~= F.altFlyoutSuppressedSlot then
        F.altFlyoutSuppressedSlot = nil
    end
    if altOnly and not overMenu and hoverSlot and
        not CursorHasItem() and
        (not menuOpen or swapSlot ~= hoverSlot) then
        if F.OpenAltSwapMenu(hoverSlot) then
            GameTooltip:Hide()
            if ShoppingTooltip1 then
                ShoppingTooltip1:Hide()
            end
        end
        menuOpen = swapMenu:IsShown()
        overMenu = false
    end
    if menuOpen and F.swapAltHover then
        if overMenu or hoverSlot == swapSlot or
            (altOnly and hoverSlot) then
            F.swapLeaveAt = nil
        elseif not F.swapLeaveAt then
            F.swapLeaveAt = GetTime()
        elseif GetTime() - F.swapLeaveAt > 0.35 then
            F.CloseSwapMenu()
        end
    end
end

function F.StyleSwapArrow(arrow, highlighted)
    if highlighted then
        arrow:SetBackdropBorderColor(1, 0.82, 0.25, 1)
        arrow:SetBackdropColor(0.35, 0.25, 0.07, 1)
        if arrow.text then arrow.text:SetTextColor(1, 1, 1) end
    else
        arrow:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
        arrow:SetBackdropColor(0.09, 0.06, 0.04, 1)
        if arrow.text then
            arrow.text:SetTextColor(1, 0.82, 0.25)
        end
    end
end

-- Holding Shift (compare) over an equipped item lights
-- up every swap arrow, so the swap affordance is obvious.
function F.SetSwapArrowsHighlighted(highlighted)
    highlighted = highlighted and true or false
    -- 1.4.45: modifier events and slot hovers re-styled
    -- all 20 arrows even when nothing changed.
    if highlighted == shiftArrowsHighlighted then return end
    shiftArrowsHighlighted = highlighted
    for _, arrow in pairs(swapArrows) do
        F.StyleSwapArrow(arrow,
            shiftArrowsHighlighted or arrow == hoveredSwapArrow)
    end
end

function F.CreateSwapArrow(parent, slot, x, y, side)
    local arrow = CreateFrame("Button", nil, parent)
    if side == "bottom" then
        arrow:SetWidth(18)
        arrow:SetHeight(14)
    else
        arrow:SetWidth(14)
        arrow:SetHeight(18)
    end
    arrow:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    arrow:SetFrameLevel(parent:GetFrameLevel() + 5)
    arrow:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    arrow:SetBackdropColor(0.09, 0.06, 0.04, 1)
    arrow:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    arrow.slot = slot
    arrow.side = side
    swapArrows[slot] = arrow
    if equipButtons[slot] then
        equipButtons[slot].swapSide = side
        if equipButtons[slot].secureOverlay then
            equipButtons[slot].secureOverlay.swapSide = side
        end
        if equipButtons[slot].weaponOverlay then
            equipButtons[slot].weaponOverlay.swapSide = side
        end
    end
    local text = arrow:CreateFontString(nil, "OVERLAY",
        "GameFontNormalSmall")
    arrow.text = text
    text:SetPoint("CENTER", 0, 0)
    text:SetTextColor(1, 0.82, 0.25)
    if side == "left" then text:SetText(">")
    elseif side == "right" then text:SetText("<")
    else text:SetText("^") end
    arrow:SetScript("OnClick", function(self)
        F.OpenSwapMenu(slot, self, side)
    end)
    arrow:SetScript("OnEnter", function(self)
        hoveredSwapArrow = self
        F.StyleSwapArrow(self, true)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Swap " .. (SLOT_NAMES[slot] or "item"))
        GameTooltip:AddLine(
            "Click to pick a bag item for this slot.",
            0.5, 0.5, 0.5)
        GameTooltip:Show()
    end)
    arrow:SetScript("OnLeave", function(self)
        if hoveredSwapArrow == self then hoveredSwapArrow = nil end
        F.StyleSwapArrow(self, shiftArrowsHighlighted)
        GameTooltip:Hide()
    end)
    return arrow
end


-- Stat difference between a candidate item and the equipped one,
-- shown under the Shift comparison tooltip.
local STAT_NAMES = {
    ITEM_MOD_STRENGTH_SHORT = "Strength",
    ITEM_MOD_AGILITY_SHORT = "Agility",
    ITEM_MOD_STAMINA_SHORT = "Stamina",
    ITEM_MOD_INTELLECT_SHORT = "Intellect",
    ITEM_MOD_SPIRIT_SHORT = "Spirit",
    ITEM_MOD_ARMOR = "Armor",
    ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = "Defense Rating",
    ITEM_MOD_DODGE_RATING_SHORT = "Dodge Rating",
    ITEM_MOD_PARRY_RATING_SHORT = "Parry Rating",
    ITEM_MOD_BLOCK_RATING_SHORT = "Block Rating",
    ITEM_MOD_BLOCK_VALUE_SHORT = "Block Value",
    ITEM_MOD_HIT_RATING_SHORT = "Hit Rating",
    ITEM_MOD_CRIT_RATING_SHORT = "Crit Rating",
    ITEM_MOD_HASTE_RATING_SHORT = "Haste Rating",
    ITEM_MOD_EXPERTISE_RATING_SHORT = "Expertise Rating",
    ITEM_MOD_ATTACK_POWER_SHORT = "Attack Power",
    ITEM_MOD_SPELL_POWER_SHORT = "Spell Power",
    ITEM_MOD_MANA_REGENERATION_SHORT = "Mana Regen",
    ITEM_MOD_HEALTH_REGENERATION_SHORT = "Health Regen",
    ITEM_MOD_RESILIENCE_RATING_SHORT = "Resilience",
    ITEM_MOD_ARMOR_PENETRATION_RATING_SHORT = "Armor Penetration",
    ITEM_MOD_SPELL_PENETRATION_SHORT = "Spell Penetration",
}
function F.AddStatDiffLines(tip, newLink, equippedLink)
    if type(GetItemStats) ~= "function" then return end
    local okNew, newStats = pcall(GetItemStats, newLink)
    local okOld, oldStats = pcall(GetItemStats, equippedLink)
    if not okNew or type(newStats) ~= "table" then return end
    if not okOld or type(oldStats) ~= "table" then oldStats = {} end
    local keys, seen = {}, {}
    for key in pairs(newStats) do seen[key] = true; keys[#keys + 1] = key end
    for key in pairs(oldStats) do
        if not seen[key] then keys[#keys + 1] = key end
    end
    table.sort(keys)
    local lines = {}
    for _, key in ipairs(keys) do
        local diff = (newStats[key] or 0) - (oldStats[key] or 0)
        if diff ~= 0 then
            local name = STAT_NAMES[key] or _G[key] or key
            lines[#lines + 1] = { diff = diff, name = name }
        end
    end
    if #lines == 0 then return end
    tip:AddLine(" ")
    tip:AddLine("Stat change if equipped:", 1, 0.82, 0.25)
    for _, line in ipairs(lines) do
        local sign = line.diff > 0 and "+" or ""
        -- DPS (and any fractional stat) comes back as a long float
        -- like -67.053558349609; show one decimal, integers as-is.
        local value = line.diff
        if value % 1 ~= 0 then
            value = string.format("%.1f", value)
        end
        if line.diff > 0 then
            tip:AddLine(sign .. value .. " " .. line.name, 0.2, 1, 0.2)
        else
            tip:AddLine(sign .. value .. " " .. line.name, 1, 0.25, 0.25)
        end
    end
end

local COMPARE_EQUIP_SLOTS = {
    INVTYPE_HEAD = {1}, INVTYPE_NECK = {2}, INVTYPE_SHOULDER = {3},
    INVTYPE_BODY = {4}, INVTYPE_CHEST = {5}, INVTYPE_ROBE = {5},
    INVTYPE_WAIST = {6}, INVTYPE_LEGS = {7}, INVTYPE_FEET = {8},
    INVTYPE_WRIST = {9}, INVTYPE_HAND = {10},
    INVTYPE_FINGER = {11, 12}, INVTYPE_TRINKET = {13, 14},
    INVTYPE_CLOAK = {15}, INVTYPE_WEAPON = {16, 17},
    INVTYPE_SHIELD = {17}, INVTYPE_2HWEAPON = {16},
    INVTYPE_WEAPONMAINHAND = {16}, INVTYPE_WEAPONOFFHAND = {17},
    INVTYPE_HOLDABLE = {17}, INVTYPE_RANGED = {18},
    INVTYPE_RANGEDRIGHT = {18}, INVTYPE_THROWN = {18},
    INVTYPE_RELIC = {18}, INVTYPE_TABARD = {19},
    INVTYPE_AMMO = {0},
}
-- Best alternative for an equipment slot sitting in the bags
-- (highest item level, then quality), for Shift comparison
-- and the in-combat plain-click weapon swap preset.
function F.BestBagItemForSlot(slot)
    local bestLink, bestLevel, bestQuality, bestBag, bestBagSlot
    local equippedLink = GetInventoryItemLink("player", slot)
    for bag = 0, 4 do
        for bagSlot = 1, (GetContainerNumSlots(bag) or 0) do
            local link = GetContainerItemLink(bag, bagSlot)
            if link and link ~= equippedLink then
                local _, quality, itemLevel, equipLoc =
                    F.ItemInfo(link)
                local slots = equipLoc and COMPARE_EQUIP_SLOTS[equipLoc]
                if slots then
                    for _, invSlot in ipairs(slots) do
                        if invSlot == slot then
                            itemLevel = itemLevel or 0
                            quality = quality or 0
                            if not bestLink or itemLevel > bestLevel or
                                (itemLevel == bestLevel and
                                 quality > bestQuality) then
                                bestLink = link
                                bestLevel = itemLevel
                                bestQuality = quality
                                bestBag = bag
                                bestBagSlot = bagSlot
                            end
                        end
                    end
                end
            end
        end
    end
    return bestLink, bestBag, bestBagSlot
end

-- Best bag alternative for all three weapon slots in one
-- bag scan (SyncSecureWeaponButtons used to scan the bags
-- three times per sync, on every open and slot hover).
function F.BestBagWeapons()
    local best = {}
    local equipped = {}
    for slot = 16, 18 do
        equipped[slot] = GetInventoryItemLink("player", slot)
    end
    for bag = 0, 4 do
        for bagSlot = 1, (GetContainerNumSlots(bag) or 0) do
            local link = GetContainerItemLink(bag, bagSlot)
            if link then
                local _, quality, itemLevel, equipLoc =
                    F.ItemInfo(link)
                local slots = equipLoc and
                    COMPARE_EQUIP_SLOTS[equipLoc]
                if slots then
                    for _, slot in ipairs(slots) do
                        if slot >= 16 and slot <= 18 and
                            link ~= equipped[slot] then
                            itemLevel = itemLevel or 0
                            quality = quality or 0
                            local cur = best[slot]
                            if not cur or
                                itemLevel > cur.itemLevel or
                                (itemLevel == cur.itemLevel and
                                 quality > cur.quality) then
                                best[slot] = {
                                    link = link, bag = bag,
                                    bagSlot = bagSlot,
                                    itemLevel = itemLevel,
                                    quality = quality,
                                }
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end


function F.CreateEquipButton(parent, slot, x, y)
    -- Every slot is a plain button. Every non-weapon
    -- slot also gets a secure action button overlay
    -- (created below, parent UIParent, positioned over
    -- this slot out of combat): on trinket (13/14) and
    -- tabard (19) slots right-click uses the equipped
    -- item through the secure handler (type2="item" +
    -- slot attribute, no bag, so the secure code calls
    -- UseInventoryItem(slot)), and on every slot the
    -- preset target-slot1 lets the secure handler
    -- complete spell item targeting (Eternal Belt
    -- Buckle, enchant, kit, stone; 1.4.63) on the
    -- equipped item, which works in combat and never
    -- triggers a blocked-action error. Weapon slots
    -- carry the same target preset on their existing
    -- swap overlay below.
    -- Keeping the secure buttons out of the main window is
    -- what lets the sheet open/close during combat: a
    -- window containing secure children cannot be shown or
    -- hidden by addon code in combat, a plain one can.
    local isUseSlot = (slot == 13 or slot == 14 or slot == 19)
    local button = CreateFrame("Button", nil, parent)
    button.slot = slot
    button:SetWidth(38)
    button:SetHeight(38)
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    button:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    button:SetBackdropColor(0.08, 0.06, 0.04, 1)
    button:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")

    button.empty = button:CreateTexture(nil, "BACKGROUND")
    button.empty:SetAllPoints(button)
    button.empty:SetTexture(
        "Interface\\PaperDoll\\UI-PaperDoll-Slot-" ..
        (SLOT_TEXTURES[slot] or "Ranged"))
    button.empty:SetVertexColor(0.55, 0.45, 0.35)

    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("TOPLEFT", 2, -2)
    button.icon:SetPoint("BOTTOMRIGHT", -2, 2)

    button.cooldown = CreateFrame("Cooldown", nil, button,
        "CooldownFrameTemplate")
    button.cooldown:SetAllPoints(button)

    button.count = button:CreateFontString(nil, "OVERLAY",
        "NumberFontNormal")
    button.count:SetPoint("BOTTOMRIGHT", -2, 2)

    button.durability = button:CreateFontString(nil, "OVERLAY",
        "GameFontNormalSmall")
    button.durability:SetPoint("TOPLEFT", 2, -2)

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(button)
    highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    highlight:SetBlendMode("ADD")

    local function EquipButtonClick(self, mouseButton)
        if F.SpellTargeting() then
            -- 1.4.63: left click is completed by the
            -- secure handler's target-slot1 preset;
            -- right click cancels like stock through a
            -- one-click type2="stop" (restored in the
            -- overlay PostClick). Plain-slot fallback
            -- (overlay stale/mouse-disabled in combat)
            -- does nothing: no pickup, no block popup,
            -- Esc cancels.
            if mouseButton == "RightButton" and
                self ~= button then
                F.ArmTargetingStop(self)
            end
            return
        end
        if mouseButton == "RightButton" and IsShiftKeyDown() and
            not IsAltKeyDown() and not IsControlKeyDown() then
            -- Gem socketing (see F.EquipClick): works from
            -- the plain slot and the secure overlay alike,
            -- and must not fall into the stale-overlay
            -- right-click-use warning below.
            F.EquipClick(self, mouseButton)
            return
        end
        if mouseButton == "RightButton" and isUseSlot and
            self == button and not IsAltKeyDown() and
            not IsShiftKeyDown() and not IsControlKeyDown() then
            -- Plain right-click reached the plain slot, so
            -- the secure use overlay missed it: it is stale
            -- (sheet opened or moved in combat, where its
            -- mouse/position cannot be re-synced) or was
            -- covered. Out of combat, re-seat it so the
            -- next right-click uses the item; in combat say
            -- why instead of silently doing nothing.
            if InCombatLockdown() then
                F.Print("Right-click item use waits until " ..
                    "combat ends (the sheet was opened or " ..
                    "moved in combat).")
            else
                F.SyncSecureUseButtons()
                F.Print("Use button re-synced; " ..
                    "right-click again to use it.")
            end
            return
        end
        F.EquipClick(self, mouseButton)
    end
    button:SetScript("OnClick", EquipButtonClick)
    -- 1.4.35 (Alan: Alt does not open the little box):
    -- Alt+left used to act only on mouse-up OnClick, where
    -- the drag registration / releasing Alt a hair early /
    -- a secure overlay ate it. Open the swap/remove list
    -- on mouse DOWN instead, like the stock panel feels,
    -- and guard the matching mouse-up (EquipClick and the
    -- click catcher) so it does not close again. Weapon
    -- slots in combat keep the secure macro swap on the
    -- click; armor in combat still just warns.
    local function EquipMouseDown(self, mouseButton)
        if F.SpellTargeting() then return end
        if not F.IsAltLeftClick(mouseButton) then return end
        if F.IsWeaponSlot(slot) and InCombatLockdown() and
            self ~= button then
            return
        end
        F.EquipClick(self, mouseButton)
        F.altSwapGuardSlot = slot
        F.altSwapGuardAt = GetTime()
    end
    button:SetScript("OnMouseDown", EquipMouseDown)
    local function EquipDragStart(self)
        if F.SpellTargeting() then return end
        -- Drag pickup is plain left only, like stock;
        -- Shift/Ctrl/Alt are click actions, not drags.
        if IsAltKeyDown() or IsShiftKeyDown() or
            IsControlKeyDown() then
            return
        end
        if InCombatLockdown() then
            if F.IsWeaponSlot(self.slot) then
                F.Print("In combat, hold Alt over the " ..
                    "weapon slot and click a weapon in " ..
                    "the list, or left-click the slot.")
            else
                F.Print("You cannot change armor in combat. " ..
                    "Weapons only.")
            end
            return
        end
        PickupInventoryItem(self.slot)
    end
    local function EquipReceiveDrag(self)
        if F.SpellTargeting() then return end
        if InCombatLockdown() then
            if F.IsWeaponSlot(self.slot) then
                F.Print("In combat, hold Alt over the " ..
                    "weapon slot and click a weapon in " ..
                    "the list, or left-click the slot.")
            else
                F.Print("You cannot change armor in combat. " ..
                    "Weapons only.")
            end
        else
            PickupInventoryItem(self.slot)
        end
    end
    local function EquipEnter(self)
        if not (frame and frame:IsShown() and dollFrame and
            dollFrame:IsShown()) then return end
        hoveredEquipButton = self
        if not InCombatLockdown() then
            F.SyncSecureWeaponButtons()
        end
        F.SetSwapArrowsHighlighted(
            (IsShiftKeyDown() or IsAltKeyDown()) and
            not IsControlKeyDown() and
            not (IsShiftKeyDown() and IsAltKeyDown()))
        -- 1.4.36: Alt already held and the mouse moves
        -- onto a slot -- open/switch the swap/remove
        -- flyout for this slot at once, no click (the
        -- watcher is only a backstop). The flyout
        -- replaces the tooltip, like stock.
        if F.altFlyoutSuppressedSlot == self.slot then
            -- Fresh entry onto the slot ends an Esc /
            -- toggle-close suppression for it.
            F.altFlyoutSuppressedSlot = nil
        end
        if F.IsAltOnly() and not F.SpellTargeting() and
            F.OpenAltSwapMenu and
            F.OpenAltSwapMenu(self.slot) then
            GameTooltip:Hide()
            if ShoppingTooltip1 then
                ShoppingTooltip1:Hide()
            end
            return
        end
        local equipped = GetInventoryItemTexture("player", self.slot)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if equipped then
            GameTooltip:SetInventoryItem("player", self.slot)
            if self.slot == 13 or self.slot == 14 or
                self.slot == 19 then
                GameTooltip:AddLine(
                    "Right-click to use this " ..
                    (self.slot == 19 and "tabard" or "trinket"),
                    0.5, 0.5, 0.5)
            end
            GameTooltip:AddLine(
                "Shift+left-click to link, " ..
                "Ctrl+left-click for dressing room",
                0.5, 0.5, 0.5)
            GameTooltip:AddLine(
                "Shift+right-click to socket gems",
                0.5, 0.5, 0.5)
            GameTooltip:AddLine(
                "Hold Alt to swap or place in bags",
                0.5, 0.5, 0.5)
            GameTooltip:AddLine(
                "Drag to your bags to unequip; click the " ..
                "swap arrow to swap", 0.5, 0.5, 0.5)
        else
            GameTooltip:SetText(SLOT_NAMES[self.slot] or "Empty")
            GameTooltip:AddLine(
                "Hold Alt or click the swap arrow to equip " ..
                "from your bags", 0.5, 0.5, 0.5)
        end
        GameTooltip:Show()
        -- Shift-only hover comparison, like the default
        -- sheet: the item on the cursor if there is one,
        -- otherwise the best alternative for this slot
        -- from the bags, with the stat change versus the
        -- equipped item. No other modifier compares.
        if IsShiftKeyDown() and not IsAltKeyDown() and
            not IsControlKeyDown() and ShoppingTooltip1 then
            local kind, _, cursorLink = GetCursorInfo()
            local compareLink, compareLabel
            if kind == "item" and cursorLink then
                compareLink, compareLabel = cursorLink, "On Cursor"
            else
                compareLink = F.BestBagItemForSlot(self.slot)
                compareLabel = "In Your Bags"
            end
            local equippedLink =
                GetInventoryItemLink("player", self.slot)
            if compareLink and compareLink ~= equippedLink then
                ShoppingTooltip1:SetOwner(GameTooltip, "ANCHOR_NONE")
                ShoppingTooltip1:ClearAllPoints()
                if self.swapSide == "right" then
                    ShoppingTooltip1:SetPoint("TOPRIGHT", GameTooltip,
                        "TOPLEFT", -4, 0)
                else
                    ShoppingTooltip1:SetPoint("TOPLEFT", GameTooltip,
                        "TOPRIGHT", 4, 0)
                end
                ShoppingTooltip1:SetHyperlink(compareLink)
                ShoppingTooltip1:AddLine(compareLabel, 0.5, 0.5, 0.5)
                if equippedLink then
                    F.AddStatDiffLines(ShoppingTooltip1, compareLink,
                        equippedLink)
                end
                ShoppingTooltip1:Show()
            else
                ShoppingTooltip1:Hide()
            end
        elseif ShoppingTooltip1 then
            ShoppingTooltip1:Hide()
        end
    end
    local function EquipLeave(self)
        if hoveredEquipButton == self then hoveredEquipButton = nil end
        F.SetSwapArrowsHighlighted(false)
        if ShoppingTooltip1 then ShoppingTooltip1:Hide() end
        GameTooltip:Hide()
    end
    button:SetScript("OnDragStart", EquipDragStart)
    button:SetScript("OnReceiveDrag", EquipReceiveDrag)
    button:SetScript("OnEnter", EquipEnter)
    button:SetScript("OnLeave", EquipLeave)
    -- Stored for MODIFIER_STATE_CHANGED: GetScript("OnEnter")
    -- on a secure overlay returns the enter/leave template
    -- script, and calling that from insecure code in combat
    -- re-runs the secure snippet tainted (1.4.32 freeze).
    button.cfEnter = EquipEnter
    equipButtons[slot] = button
    if not F.IsWeaponSlot(slot) then
        -- Secure overlay, parented to UIParent (not the
        -- window) and deliberately NOT anchored to the
        -- plain slot: an anchor into the window would make
        -- showing/moving/scaling the window in combat move
        -- a secure frame, which is blocked ("Interface
        -- action failed because of an AddOn"). Its position
        -- over the slot is synced out of combat only, by
        -- F.SyncSecureUseButtons. It is created once, out of
        -- combat (the frame is built eagerly on login),
        -- always shown, and only faded in/out with the
        -- sheet.
        local overlay = CreateFrame("Button",
            "CharForeverUseSlot" .. slot, UIParent,
            "SecureActionButtonTemplate")
        local noop = ATTRIBUTE_NOOP or ""
        overlay.cfUseSlot = isUseSlot and true or nil
        overlay:SetAttribute("type1", nil)
        overlay:SetAttribute("alt-type1", noop)
        -- Right-click use is trinket/tabard only;
        -- other slots noop. target-slot1 presets spell
        -- item targeting at the equipped item (1.4.63).
        overlay:SetAttribute("type2",
            isUseSlot and "item" or noop)
        overlay:SetAttribute("target-bag1", nil)
        overlay:SetAttribute("target-slot1", slot)
        -- Plain right-click only uses the item:
        -- Shift+right-click sockets gems and Alt+left-
        -- click opens the swap/remove list in PreClick;
        -- Alt/Ctrl right-clicks do nothing. The modifier
        -- type2 noops stop the secure handler falling
        -- back to type2 and using the trinket/tabard.
        overlay:SetAttribute("shift-type2", noop)
        overlay:SetAttribute("alt-type2", noop)
        overlay:SetAttribute("ctrl-type2", noop)
        overlay:SetAttribute("alt-shift-type2", noop)
        overlay:SetAttribute("ctrl-shift-type2", noop)
        overlay:SetAttribute("alt-ctrl-type2", noop)
        overlay:SetAttribute("alt-ctrl-shift-type2", noop)
        overlay:SetAttribute("slot", slot)
        overlay.slot = slot
        overlay.plainButton = button
        overlay:SetWidth(38)
        overlay:SetHeight(38)
        overlay:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
        overlay:SetAlpha(0)
        overlay:EnableMouse(false)
        overlay:SetHitRectInsets(1000, 1000, 1000, 1000)
        overlay:SetFrameStrata("MEDIUM")
        overlay:SetFrameLevel(1000)
        overlay:RegisterForClicks("LeftButtonUp",
            "RightButtonUp")
        overlay:RegisterForDrag("LeftButton")
        local overlayHighlight = overlay:CreateTexture(nil,
            "HIGHLIGHT")
        overlayHighlight:SetAllPoints(overlay)
        overlayHighlight:SetTexture(
            "Interface\\Buttons\\ButtonHilight-Square")
        overlayHighlight:SetBlendMode("ADD")
        -- Do not override OnClick: it belongs to the secure
        -- template (right-click item use). Left-click
        -- handling runs in PreClick, hover/drag share the
        -- plain slot handlers.
        overlay:SetScript("PreClick", EquipButtonClick)
        overlay:SetScript("PostClick", function(self)
            -- 1.4.63: restore type2 after a one-click
            -- targeting cancel (type2="stop").
            F.RestoreTargetingStop(self)
        end)
        overlay:SetScript("OnMouseDown", EquipMouseDown)
        overlay:SetScript("OnDragStart", EquipDragStart)
        overlay:SetScript("OnReceiveDrag", EquipReceiveDrag)
        overlay:SetScript("OnEnter", EquipEnter)
        overlay:SetScript("OnLeave", EquipLeave)
        overlay.cfEnter = EquipEnter
        button.secureOverlay = overlay
        secureUseButtons[slot] = overlay
    end
    if F.IsWeaponSlot(slot) then
        -- Armed secure weapon swap overlay: preset
        -- /equipslot macro for the best bag
        -- alternative, on plain and Alt left click. It
        -- stays shown/mouse-armed faded while the sheet
        -- is closed, so opening the sheet during combat
        -- (any form, e.g. bear) needs no protected show/
        -- mouse change; secure enter/state/click snippets
        -- keep it from eating or acting on clicks behind
        -- the closed sheet. Out of combat plain click/
        -- drag pickup, Shift link, Ctrl dressing room,
        -- Shift+right socket and Alt+left swap/remove
        -- list forward here in PreClick (wrapped snippet
        -- arms the macro only in combat); in combat plain
        -- or Alt left
        -- swaps the best alternative.
        local overlay = F.CreateSecureEquipOverlay(
            "CharForeverWeaponSlot" .. slot, button, true)
        overlay.slot = slot
        overlay:RegisterForDrag("LeftButton")
        overlay:SetScript("PreClick", function(self, mouseButton)
            if F.SpellTargeting() then
                -- 1.4.63: out of combat the wrap noops
                -- the macro and target-slot1 completes
                -- the targeting on the equipped weapon;
                -- right click cancels. In combat the
                -- preset swap macro still runs first
                -- (no attribute may change there).
                if mouseButton == "RightButton" then
                    F.ArmTargetingStop(self)
                end
                return
            end
            if not (frame and frame:IsShown()) then
                return
            end
            if (F.IsPlainLeftClick(mouseButton) or
                F.IsAltLeftClick(mouseButton)) and
                InCombatLockdown() then
                if not self.expectedLink then
                    F.Print("No items in your bags for this slot.")
                else
                    F.SecureEquipPreClick(self)
                end
            else
                EquipButtonClick(self, mouseButton)
            end
        end)
        overlay:SetScript("PostClick", function(self, mouseButton)
            if self.cfTargetingStop then
                F.RestoreTargetingStop(self)
                return
            end
            if (F.IsPlainLeftClick(mouseButton) or
                F.IsAltLeftClick(mouseButton)) and
                InCombatLockdown() and self.expectedLink and
                frame and frame:IsShown() then
                F.SecureEquipPostClick(self)
            end
        end)
        F.WrapSecureEquipPreClick(overlay)
        overlay:SetScript("OnMouseDown", EquipMouseDown)
        overlay:SetScript("OnDragStart", EquipDragStart)
        overlay:SetScript("OnReceiveDrag", EquipReceiveDrag)
        -- HookScript keeps the enter/leave template's
        -- secure _onenter snippet (see dedicated rows).
        overlay:HookScript("OnEnter", EquipEnter)
        overlay:HookScript("OnLeave", EquipLeave)
        overlay.cfEnter = EquipEnter
        button.weaponOverlay = overlay
        secureWeaponButtons[slot] = overlay
    end
    return button
end

-- Stats ----------------------------------------------------

function F.AverageItemLevel()
    local total, count = 0, 0
    for slot = 1, 18 do
        if slot ~= 4 then
            local link = GetInventoryItemLink("player", slot)
            if link then
                local _, _, itemLevel = F.ItemInfo(link)
                if itemLevel then
                    total = total + itemLevel
                    count = count + 1
                end
            end
        end
    end
    if count == 0 then return "-" end
    return F.Num(total / count)
end


-- GearScore --------------------------------------------------
-- Alan runs the GearScore addon itself, so prefer its own
-- number (same value its tooltips/character frame show)
-- through whichever global API that build exposes:
-- GearScore/GearScoreLite expose GearScore_GetScore(name,
-- unit) and GearScore_GetItemScore(link, ...), some forks
-- use GS_* names or a table with GetScore, and the full
-- GearScore keeps GS_Data[realm][name].GearScore. Every
-- call is pcall-guarded with several argument shapes, since
-- forks differ. If none answers (addon disabled/absent),
-- fall back to the classic GearScoreLite formula so the
-- score still shows: ((itemLevel - A) / B) * slotMod *
-- 1.8618, A/B by quality and item level bracket, floored
-- per item (a 200 epic two-hander scores 621, like the
-- addon). Shirt (4) and tabard (19) never count.
function F.ComputeGearScore()
    local function ScoreNumber(value)
        value = tonumber(value)
        if value and value > 0 then
            return math.floor(value)
        end
        return nil
    end
    local function TryCall(fn, ...)
        if type(fn) ~= "function" then return nil end
        local ok, score = pcall(fn, ...)
        if ok then return ScoreNumber(score) end
        return nil
    end
    local playerName = UnitName("player") or ""
    local score
    local apiNames = {
        "GearScore_GetScore", "GearScore_GetGearScore",
        "GearScore_GetPlayerScore", "GearScoreLite_GetScore",
        "GS_GetScore", "GS_GetGearScore", "GetGearScore",
    }
    for _, apiName in ipairs(apiNames) do
        local fn = _G[apiName]
        score = TryCall(fn, playerName, "player") or
            TryCall(fn, "player") or TryCall(fn, playerName)
        if score then break end
    end
    if not score then
        local tables = { "GearScore", "GearScoreLite",
            "GearScore2", "TT_GS" }
        for _, tableName in ipairs(tables) do
            local addonTable = _G[tableName]
            if type(addonTable) == "table" then
                local method = addonTable.GetScore or
                    addonTable.GetGearScore or addonTable.Score
                score = TryCall(method, addonTable, "player") or
                    TryCall(method, addonTable, playerName, "player") or
                    TryCall(method, "player")
                if score then break end
            end
        end
    end
    if not score and type(_G.GS_Data) == "table" then
        local realm = GetRealmName and GetRealmName()
        local record = realm and _G.GS_Data[realm] and
            _G.GS_Data[realm][playerName] or _G.GS_Data[playerName]
        if type(record) == "table" then
            score = ScoreNumber(record.GearScore) or
                ScoreNumber(record.Score) or
                ScoreNumber(record.gearScore)
        end
    end
    if score then return score, true end

    -- Per-item API of the GearScore addon, summed.
    local itemApiNames = {
        "GearScore_GetItemScore", "GearScoreLite_GetItemScore",
        "GS_GetItemScore",
    }
    for _, apiName in ipairs(itemApiNames) do
        local fn = _G[apiName]
        if type(fn) == "function" then
            local total, counted = 0, 0
            for slot = 1, 18 do
                if slot ~= 4 then
                    local link = GetInventoryItemLink("player", slot)
                    if link then
                        local _, quality, itemLevel, equipLoc =
                            F.ItemInfo(link)
                        local itemScore = TryCall(fn, link) or
                            TryCall(fn, link, itemLevel, quality,
                                equipLoc)
                        if itemScore then
                            total = total + itemScore
                            counted = counted + 1
                        end
                    end
                end
            end
            if counted > 0 and total > 0 then
                return total, true
            end
        end
    end

    -- Classic GearScoreLite formula fallback.
    local slotMods = {
        [1] = 1, [2] = 0.5625, [3] = 0.75, [5] = 1,
        [6] = 0.75, [7] = 1, [8] = 0.75, [9] = 0.5625,
        [10] = 0.75, [11] = 0.5625, [12] = 0.5625,
        [13] = 0.5625, [14] = 0.5625, [15] = 0.5625,
        [16] = 1, [17] = 1, [18] = 0.3164,
    }
    local total, counted = 0, 0
    for slot = 1, 18 do
        local slotMod = slotMods[slot]
        local link = slotMod and
            GetInventoryItemLink("player", slot)
        if link then
            local _, quality, itemLevel, equipLoc =
                F.ItemInfo(link)
            if quality and itemLevel then
                if equipLoc == "INVTYPE_2HWEAPON" then
                    slotMod = 2
                end
                local a, b, scale
                if itemLevel >= 120 then
                    if quality >= 4 then
                        a, b = 91.45, 0.65
                    elseif quality == 3 then
                        a, b = 81.375, 0.8125
                    else
                        a, b = 73, 1
                    end
                else
                    if quality >= 4 then
                        a, b = 26, 1.2
                    elseif quality == 3 then
                        a, b = 0.75, 1.8
                    else
                        a, b = 8, 2
                    end
                end
                if quality == 5 then scale = 1.3 end
                local itemScore = ((itemLevel - a) / b) *
                    slotMod * 1.8618 * (scale or 1)
                if itemScore > 0 then
                    total = total + math.floor(itemScore)
                    counted = counted + 1
                end
            end
        end
    end
    if counted == 0 then return nil, false end
    return total, false
end

-- 1.4.44: RefreshAll asks for the score twice (header
-- and General stats) and a form-change burst asked many
-- times a second, each scan walking external addon APIs
-- or every equipment slot. Cache for 2s; invalidated on
-- PLAYER_EQUIPMENT_CHANGED so a gear swap shows at once.
function F.GearScore()
    local cache = F.gearScoreCache
    local now = GetTime()
    if cache and now - cache.time < 2 then
        return cache.score, cache.fromAddon
    end
    local score, fromAddon = F.ComputeGearScore()
    F.gearScoreCache = { score = score,
        fromAddon = fromAddon, time = now }
    return score, fromAddon
end

-- GearScore color: the addon's own GearScore_GetQuality
-- when present, else the classic 1000-point quality
-- brackets (gray/white/green/blue/purple/orange).
function F.GearScoreColor(score)
    if not score then return { 1, 1, 1 } end
    local qualityFn = _G.GearScore_GetQuality or _G.GS_GetQuality
    if type(qualityFn) == "function" then
        local ok, r, g, b = pcall(qualityFn, score)
        if ok and type(r) == "number" and type(g) == "number" and
            type(b) == "number" and r >= 0 and r <= 1 and
            g >= 0 and g <= 1 and b >= 0 and b <= 1 then
            return { r, g, b }
        end
    end
    local bracket = math.floor(score / 1000)
    if bracket > 5 then bracket = 5 end
    local colors = _G.ITEM_QUALITY_COLORS
    if colors and colors[bracket] then
        local c = colors[bracket]
        return { c.r, c.g, c.b }
    end
    return { 1, 1, 1 }
end

-- Exact Blizzard-style stat tooltip helpers. Prefer the client's
-- own GlobalStrings (localized, exact wording) when present;
-- fall back to the English 3.3.5 wording with the same values.
function F.GlobalTip(name, fallback, ...)
    local text = _G[name]
    if type(text) == "string" then
        local ok, formatted = pcall(string.format, text, ...)
        if ok and formatted and not string.find(formatted, "%%[0-9.]*[dfgs]") then
            return formatted
        end
    end
    if fallback then
        local ok, formatted = pcall(string.format, fallback, ...)
        if ok then return formatted end
        return fallback
    end
    return nil
end

function F.ArmorReduction(armor, level)
    armor = armor or 0
    level = level or 80
    local levelModifier = level
    if levelModifier > 59 then
        levelModifier = levelModifier + (4.5 * (levelModifier - 59))
    end
    local temp = armor / ((85 * levelModifier) + 400)
    local reduction = 100 * (temp / (temp + 1))
    if reduction > 75 then reduction = 75 end
    if reduction < 0 then reduction = 0 end
    return reduction
end

function F.BuildStats()
    local sections = {}
    local function Section(title)
        local section = { title = title, rows = {} }
        table.insert(sections, section)
        return section
    end
    -- 1.4.45: static tips table built once, not per
    -- stats refresh.
    local STAT_TIPS = F.statTips
    if not STAT_TIPS then
        STAT_TIPS = {
        ["General|Health"] = "Your maximum health. When it reaches zero, you die.",
        ["General|Mana"] = "Your maximum mana, spent to cast spells. It regenerates over time.",
        ["General|Rage"] = "Your maximum rage, generated by dealing and taking damage and spent on abilities.",
        ["General|Energy"] = "Your maximum energy, spent on abilities. It regenerates quickly over time.",
        ["General|Focus"] = "Your maximum focus, spent on abilities. It regenerates over time.",
        ["General|Runic Power"] = "Your maximum runic power, generated by rune abilities and spent on powerful attacks.",
        ["General|Happiness"] = "Your pet's happiness. Happier pets deal more damage.",
        ["General|Movement Speed"] = "How fast you move compared to normal run speed (100%).",
        ["General|Level"] = "Your character level.",
        ["General|Experience"] = "Experience earned toward the next level.",
        ["General|Rested"] = "Rested experience: kills grant bonus experience until this runs out.",
        ["General|Average Item Level"] = "The average item level of your equipped gear (shirt excluded). Higher usually means stronger gear.",
        ["General|GearScore"] = "Your GearScore from the GearScore addon when it is loaded, otherwise the classic GearScore formula.",
        ["General|Armor"] = "Reduces physical damage taken. More armor means less physical damage.",
        ["Base Stats|Strength"] = "Increases melee attack power for most classes and how much you can block with a shield.",
        ["Base Stats|Agility"] = "Increases attack power for agility classes, critical strike chance, armor and dodge.",
        ["Base Stats|Stamina"] = "Increases your maximum health.",
        ["Base Stats|Intellect"] = "Increases maximum mana and spell critical strike chance.",
        ["Base Stats|Spirit"] = "Increases health and mana regeneration.",
        ["Melee|Damage"] = "The damage range of your main-hand melee weapon swings.",
        ["Melee|Off Hand Damage"] = "The damage range of your off-hand melee weapon swings.",
        ["Melee|Speed"] = "Seconds between melee swings (main hand / off hand).",
        ["Melee|Attack Power"] = "Increases the damage of your melee attacks.",
        ["Melee|Hit Rating"] = "Increases your chance to hit with melee attacks, reducing misses.",
        ["Melee|Crit Chance"] = "Your chance for melee attacks to critically strike for extra damage.",
        ["Melee|Expertise"] = "Reduces the chance your melee attacks are dodged or parried.",
        ["Melee|Haste Rating"] = "Increases your melee attack speed.",
        ["Melee|Armor Penetration"] = "Your melee attacks ignore a portion of the target's armor.",
        ["Ranged|Damage"] = "The damage range of your ranged weapon shots.",
        ["Ranged|Speed"] = "Seconds between ranged weapon shots.",
        ["Ranged|Attack Power"] = "Increases the damage of your ranged attacks.",
        ["Ranged|Hit Rating"] = "Increases your chance to hit with ranged attacks, reducing misses.",
        ["Ranged|Crit Chance"] = "Your chance for ranged attacks to critically strike for extra damage.",
        ["Spell|Bonus Damage"] = "Increases the damage of your spells (best school shown).",
        ["Spell|Bonus Healing"] = "Increases the healing of your healing spells.",
        ["Spell|Hit Rating"] = "Increases your chance to hit with spells, reducing resists.",
        ["Spell|Crit Chance"] = "Your chance for spells to critically strike for extra damage or healing (best school shown).",
        ["Spell|Haste Rating"] = "Increases your spell casting speed.",
        ["Spell|Mana Regen"] = "Mana regenerated every 5 seconds while not casting.",
        ["Defense|Armor"] = "Reduces physical damage taken. More armor means less physical damage.",
        ["Defense|Defense"] = "Reduces your chance to be critically hit and increases dodge, parry and block.",
        ["Defense|Dodge"] = "Your chance to completely avoid a melee attack.",
        ["Defense|Parry"] = "Your chance to parry a melee attack, taking no damage from it.",
        ["Defense|Block"] = "Your chance to block a melee attack with your shield, reducing its damage.",
        ["Defense|Block Value"] = "How much damage your shield blocks when you block an attack.",
        ["Defense|Resilience"] = "Reduces damage and critical strikes taken from other players.",
        ["Resistances|Fire"] = "Reduces Fire damage taken.",
        ["Resistances|Nature"] = "Reduces Nature damage taken.",
        ["Resistances|Frost"] = "Reduces Frost damage taken.",
        ["Resistances|Shadow"] = "Reduces Shadow damage taken.",
        ["Resistances|Arcane"] = "Reduces Arcane damage taken.",
        }
        F.statTips = STAT_TIPS
    end
    local function Row(section, label, value, tip, color, icon)
        table.insert(section.rows, {
            label = label, value = tostring(value), color = color,
            icon = icon,
            tip = tip or STAT_TIPS[section.title .. "|" .. label],
        })
    end
    -- Blizzard colors Base Stats from the buff/debuff amounts
    -- UnitStat/UnitArmor return (posBuff/negBuff), not from
    -- effective vs base: on 3.3.5 the base return already
    -- includes gear (and can equal effective) while posBuff
    -- still reports the boost, which is why Stamina/Intellect
    -- showed green on the default sheet but white here.
    -- Fall back to effective vs base when there is no buff
    -- amount (e.g. Tree Form armor), so Armor stays green.
    local function BonusColor(base, effective, posBuff, negBuff)
        -- Blizzard coloring: any negative buff amount shows
        -- red even when a larger positive buff is also up
        -- (netting them showed green, or white when they
        -- cancelled out); otherwise a positive amount is
        -- green.
        if (negBuff or 0) < 0 then return { 1, 0.2, 0.2 } end
        if (posBuff or 0) > 0 then return { 0.2, 1, 0.2 } end
        if base and effective then
            if effective > base then return { 0.2, 1, 0.2 } end
            if effective < base then return { 1, 0.2, 0.2 } end
        end
        return { 1, 1, 1 }
    end

    local general = Section("General")
    Row(general, "Health", F.Num(F.Call(UnitHealthMax, "player")))
    local powerType, powerToken = F.Call(UnitPowerType, "player")
    local powerNames = {
        MANA = "Mana", RAGE = "Rage", FOCUS = "Focus",
        ENERGY = "Energy", RUNIC_POWER = "Runic Power",
        HAPPINESS = "Happiness",
    }
    Row(general, powerNames[powerToken] or "Mana",
        F.Num(F.Call(UnitPowerMax, "player", powerType)))
    local speed = F.Call(GetUnitSpeed, "player") or 7
    Row(general, "Movement Speed", F.Pct(speed / 7 * 100))
    Row(general, "Level", F.Call(UnitLevel, "player") or "-")
    local xp, xpMax = F.Call(UnitXP, "player"), F.Call(UnitXPMax, "player")
    if xp and xpMax and xpMax > 0 then
        Row(general, "Experience",
            xp .. " / " .. xpMax .. " (" .. F.Pct(xp / xpMax * 100) .. ")")
    end
    local rested = F.Call(GetXPExhaustion)
    if rested and rested > 0 then
        Row(general, "Rested", F.Num(rested))
    end
    Row(general, "Average Item Level", F.AverageItemLevel())
    local gearScore, gearScoreFromAddon = F.GearScore()
    Row(general, "GearScore", gearScore or "-",
        gearScoreFromAddon and
            "Your GearScore, from the GearScore addon." or
            "Your GearScore, by the classic GearScore formula " ..
            "(the GearScore addon did not answer).",
        F.GearScoreColor(gearScore))
    local armorBase, armor, _, armorPos, armorNeg = F.Call(UnitArmor, "player")
    local playerLevel = F.Call(UnitLevel, "player") or 80
    local armorTip = F.GlobalTip("STAT_ARMOR_TOOLTIP",
        "Reduces Physical Damage taken by %.2f%%",
        F.ArmorReduction(armor, playerLevel))
    Row(general, "Armor", F.Num(armor), armorTip,
        BonusColor(armorBase, armor, armorPos, armorNeg))
    -- 1.4.34 audit vs the original panel: guild (name +
    -- rank), hearthstone bind location and money (the
    -- original currency window shows your gold) were
    -- missing; they live in General now.
    local guildName, guildRank = F.Call(GetGuildInfo, "player")
    Row(general, "Guild", guildName or "None",
        guildName and (guildName ..
            (guildRank and ("\nRank: " .. guildRank) or "")) or
            "You are not in a guild.")
    local bindLocation = F.Call(GetBindLocation)
    if bindLocation then
        Row(general, "Hearthstone", bindLocation,
            "Your hearthstone returns you to " ..
            bindLocation .. ".")
    end
    local money = F.Call(GetMoney) or 0
    Row(general, "Gold", string.format("%dg %ds %dc",
        math.floor(money / 10000),
        math.floor(money % 10000 / 100), money % 100),
        "Your money, like the original currency window.")

    local primary = Section("Base Stats")
    local names = { "Strength", "Agility", "Stamina", "Intellect", "Spirit" }
    local primaryValues = {}
    local primaryColors = {}
    local primaryPos = {}
    local primaryNeg = {}
    for i = 1, 5 do
        local base, effective, posBuff, negBuff =
            F.Call(UnitStat, "player", i)
        primaryValues[i] = effective
        primaryColors[i] = BonusColor(base, effective, posBuff, negBuff)
        primaryPos[i] = posBuff
        primaryNeg[i] = negBuff
    end
    local function PrimaryTip(i)
        local effective = primaryValues[i]
        if not effective then return nil end
        if i == 1 then
            local attackPower = F.Call(GetAttackPowerForStat, 1, effective) or 0
            local blockValue = math.floor(effective / 20)
            return F.GlobalTip("STAT_STRENGTH_TOOLTIP",
                "Increases Attack Power by %d\n" ..
                "Increases the amount of damage that can be blocked with a shield by %d",
                attackPower, blockValue)
        elseif i == 2 then
            local attackPower = F.Call(GetAttackPowerForStat, 2, effective) or 0
            local critChance = F.Call(GetCritChanceFromAgility, "player") or 0
            return F.GlobalTip("STAT_AGILITY_TOOLTIP",
                "Increases Attack Power by %d\n" ..
                "Increases the chance to score a critical hit by %.2f%%\n" ..
                "Increases Armor by %d",
                attackPower, critChance, effective * 2)
        elseif i == 3 then
            local health = effective
            if effective > 20 then
                health = (effective - 20) * 10 + 20
            end
            return F.GlobalTip("STAT_STAMINA_TOOLTIP",
                "Increases Health by %d", health)
        elseif i == 4 then
            local mana = effective
            if effective > 20 then
                mana = (effective - 20) * 15 + 20
            end
            local critChance = F.Call(GetSpellCritChanceFromIntellect, "player") or 0
            return F.GlobalTip("STAT_INTELLECT_TOOLTIP",
                "Increases Mana by %d\n" ..
                "Increases chance to score a critical hit with spells by %.2f%%",
                mana, critChance)
        else
            local healthRegen = F.Call(GetUnitHealthRegenRateFromSpirit, "player")
            local manaRegenRate = F.Call(GetUnitManaRegenRateFromSpirit, "player")
            if healthRegen and manaRegenRate then
                return F.GlobalTip("STAT_SPIRIT_TOOLTIP",
                    "Increases Health Regeneration by %d per 5 seconds while not in combat\n" ..
                    "Increases Mana Regeneration by %d per 5 seconds while not casting",
                    healthRegen * 5, manaRegenRate * 5)
            end
            local baseRegen, castingRegen = F.Call(GetManaRegen)
            if baseRegen then
                return string.format(
                    "%d mana regenerated every 5 seconds while not casting\n" ..
                    "%d mana regenerated every 5 seconds while casting",
                    baseRegen * 5, (castingRegen or 0) * 5)
            end
        end
        return nil
    end
    for i = 1, 5 do
        Row(primary, names[i], F.Num(primaryValues[i]), PrimaryTip(i),
            primaryColors[i])
    end
    Row(primary, "Armor", F.Num(armor), armorTip,
        BonusColor(armorBase, armor, armorPos, armorNeg))

    -- 1.4.50: Resistances right after Base Stats, like
    -- the stock sheet keeps them by the paperdoll; at
    -- the very bottom of the scroll Alan missed them
    -- ("faltou o status de resistences"). The rows are
    -- filled in at the end of BuildStats below.
    local resist = Section("Resistances")

    local melee = Section("Melee")
    -- Melee values color green when buffed, red when
    -- reduced, white otherwise, like Resistances/Base
    -- Stats: UnitDamage returns the physical bonus from
    -- buffs (physicalBonusPos/Neg) and UnitAttackPower
    -- returns posBuff/negBuff, the same amounts Blizzard
    -- colors from on the default sheet. Crit Chance has
    -- no buff breakdown of its own, so it follows the
    -- Agility buff amount. Speed and the rating rows
    -- (Hit/Haste/Expertise/Armor Penetration) expose no
    -- buff amount in 3.3.5, so they stay white.
    local lowDmg, hiDmg, offLow, offHi, dmgPos, dmgNeg =
        F.Call(UnitDamage, "player")
    local apBase, apPos, apNeg = F.Call(UnitAttackPower, "player")
    -- UnitDamage's physical bonus can stay 0 while buffs
    -- raise Attack Power (Agility/Strength), leaving Melee
    -- Damage white next to a green Attack Power (Alan's
    -- screenshot: Damage 176 - 201 white, Attack Power
    -- 1664 green). Color Melee Damage from every amount
    -- that feeds it -- the physical bonus, the Attack
    -- Power buff, and the Strength/Agility buffs behind
    -- that Attack Power -- so it goes green with the buff.
    local dmgNet = (dmgPos or 0) + (dmgNeg or 0) +
        (apPos or 0) + (apNeg or 0) +
        (primaryPos[1] or 0) + (primaryNeg[1] or 0) +
        (primaryPos[2] or 0) + (primaryNeg[2] or 0)
    local dmgColor = BonusColor(nil, nil,
        math.max(dmgNet, 0), math.min(dmgNet, 0))
    Row(melee, "Damage", F.Num(lowDmg) .. " - " .. F.Num(hiDmg),
        nil, dmgColor)
    if offLow and offLow > 0 then
        Row(melee, "Off Hand Damage", F.Num(offLow) .. " - " .. F.Num(offHi),
            nil, dmgColor)
    end
    local mainSpeed, offSpeed = F.Call(UnitAttackSpeed, "player")
    Row(melee, "Speed", string.format("%.2f", mainSpeed or 0) ..
        (offSpeed and (" / " .. string.format("%.2f", offSpeed)) or ""))
    local meleeAP = (apBase or 0) + (apPos or 0) + (apNeg or 0)
    Row(melee, "Attack Power", F.Num(meleeAP),
        string.format("Increases melee damage by %.1f damage per second",
            meleeAP / 14),
        BonusColor(nil, nil, apPos, apNeg))
    Row(melee, "Hit Rating", F.Num(F.Call(GetCombatRating, 6)) ..
        " (" .. F.Pct(F.Call(GetCombatRatingBonus, 6)) .. ")",
        string.format("Increases your chance to hit with melee attacks by %.2f%% (%d hit rating)",
            F.Call(GetCombatRatingBonus, 6) or 0,
            F.Call(GetCombatRating, 6) or 0))
    Row(melee, "Crit Chance", F.Pct(F.Call(GetCritChance)),
        string.format("Your melee attacks have a %.2f%% chance to critically strike for extra damage",
            F.Call(GetCritChance) or 0),
        BonusColor(nil, nil, primaryPos[2], primaryNeg[2]))
    local expertiseMain, expertiseOff = F.Call(GetExpertisePercent)
    Row(melee, "Expertise", F.Num(F.Call(GetExpertise)),
        string.format("Reduces the chance your melee attacks are dodged or parried by %.2f%%",
            expertiseMain or 0) ..
            (expertiseOff and expertiseOff ~= expertiseMain and
                string.format(" (off hand %.2f%%)", expertiseOff) or ""))
    Row(melee, "Haste Rating", F.Num(F.Call(GetCombatRating, 18)) ..
        " (" .. F.Pct(F.Call(GetCombatRatingBonus, 18)) .. ")",
        string.format("Increases your melee attack speed by %.2f%% (%d haste rating)",
            F.Call(GetCombatRatingBonus, 18) or 0,
            F.Call(GetCombatRating, 18) or 0))
    local armorPen = F.Call(GetArmorPenetration) or
        F.Call(GetCombatRatingBonus, 25) or 0
    Row(melee, "Armor Penetration", F.Num(F.Call(GetCombatRating, 25)) ..
        " (" .. F.Pct(F.Call(GetCombatRatingBonus, 25)) .. ")",
        string.format("Your melee attacks ignore %.2f%% of the target's armor (%d armor penetration rating)",
            armorPen, F.Call(GetCombatRating, 25) or 0))

    local ranged = Section("Ranged")
    -- Ranged colors like Melee: UnitRangedDamage returns
    -- the physical bonus from buffs (bonusPos/bonusNeg)
    -- and UnitRangedAttackPower returns posBuff/negBuff.
    -- Crit Chance follows the Agility buff amount. Speed
    -- and Hit Rating expose no buff amount, so stay white.
    local rSpeed, rLow, rHi, rDmgPos, rDmgNeg =
        F.Call(UnitRangedDamage, "player")
    local rapBase, rapPos, rapNeg = F.Call(UnitRangedAttackPower, "player")
    local rDmgNet = (rDmgPos or 0) + (rDmgNeg or 0) +
        (rapPos or 0) + (rapNeg or 0)
    Row(ranged, "Damage", F.Num(rLow) .. " - " .. F.Num(rHi),
        nil, BonusColor(nil, nil,
            math.max(rDmgNet, 0), math.min(rDmgNet, 0)))
    Row(ranged, "Speed", string.format("%.2f", rSpeed or 0))
    local rangedAP = (rapBase or 0) + (rapPos or 0) + (rapNeg or 0)
    Row(ranged, "Attack Power", F.Num(rangedAP),
        string.format("Increases ranged damage by %.1f damage per second",
            rangedAP / 14),
        BonusColor(nil, nil, rapPos, rapNeg))
    Row(ranged, "Hit Rating", F.Num(F.Call(GetCombatRating, 7)) ..
        " (" .. F.Pct(F.Call(GetCombatRatingBonus, 7)) .. ")",
        string.format("Increases your chance to hit with ranged attacks by %.2f%% (%d hit rating)",
            F.Call(GetCombatRatingBonus, 7) or 0,
            F.Call(GetCombatRating, 7) or 0))
    Row(ranged, "Crit Chance", F.Pct(F.Call(GetRangedCritChance)),
        string.format("Your ranged attacks have a %.2f%% chance to critically strike for extra damage",
            F.Call(GetRangedCritChance) or 0),
        BonusColor(nil, nil, primaryPos[2], primaryNeg[2]))

    local spell = Section("Spell")
    local schools = { "Holy", "Fire", "Nature", "Frost", "Shadow", "Arcane" }
    local bestBonus, bestSchool = 0, nil
    for school = 2, 7 do
        local bonus = F.Call(GetSpellBonusDamage, school) or 0
        if bonus > bestBonus then
            bestBonus, bestSchool = bonus, schools[school - 1]
        end
    end
    Row(spell, "Bonus Damage", F.Num(bestBonus) ..
        (bestSchool and (" (" .. bestSchool .. ")") or ""),
        "Increases the damage of your spells by up to " ..
        F.Num(bestBonus) .. (bestSchool and (" (" .. bestSchool ..
        " school shown)") or "") .. ".")
    local bonusHealing = F.Call(GetSpellBonusHealing)
    Row(spell, "Bonus Healing", F.Num(bonusHealing),
        "Increases the healing of your healing spells by up to " ..
        F.Num(bonusHealing) .. ".")
    Row(spell, "Hit Rating", F.Num(F.Call(GetCombatRating, 8)) ..
        " (" .. F.Pct(F.Call(GetCombatRatingBonus, 8)) .. ")",
        string.format("Increases your chance to hit with spells by %.2f%% (%d hit rating)",
            F.Call(GetCombatRatingBonus, 8) or 0,
            F.Call(GetCombatRating, 8) or 0))
    local bestCrit = nil
    for school = 2, 7 do
        local crit = F.Call(GetSpellCritChance, school)
        if crit and (not bestCrit or crit > bestCrit) then
            bestCrit = crit
        end
    end
    Row(spell, "Crit Chance", F.Pct(bestCrit),
        string.format("Your spells have a %.2f%% chance to critically strike for extra damage or healing (best school shown)",
            bestCrit or 0))
    Row(spell, "Haste Rating", F.Num(F.Call(GetCombatRating, 20)) ..
        " (" .. F.Pct(F.Call(GetCombatRatingBonus, 20)) .. ")",
        string.format("Increases your spell casting speed by %.2f%% (%d haste rating)",
            F.Call(GetCombatRatingBonus, 20) or 0,
            F.Call(GetCombatRating, 20) or 0))
    local manaRegen, manaRegenCasting = F.Call(GetManaRegen)
    Row(spell, "Mana Regen", F.Num((manaRegen or 0) * 5),
        F.GlobalTip("MANA_REGEN_TOOLTIP",
            "%d mana regenerated every 5 seconds while not casting\n" ..
            "%d mana regenerated every 5 seconds while casting",
            (manaRegen or 0) * 5, (manaRegenCasting or 0) * 5))

    local defense = Section("Defense")
    Row(defense, "Armor", F.Num(armor), armorTip,
        BonusColor(armorBase, armor, armorPos, armorNeg))
    local defBase, defMod = F.Call(UnitDefense, "player")
    local defenseSkill = (defBase or 0) + (defMod or 0)
    local defenseExtra = math.max(0, defenseSkill - playerLevel * 5)
    local defenseBonus = defenseExtra * 0.04
    Row(defense, "Defense", F.Num(defenseSkill),
        F.GlobalTip("STAT_DEFENSE_TOOLTIP",
            "Increases chance to Dodge, Block and Parry by %.2f%%\n" ..
            "Decreases chance to be hit and critically hit by %.2f%%",
            defenseBonus, defenseBonus))
    local dodgeChance = F.Call(GetDodgeChance) or 0
    Row(defense, "Dodge", F.Pct(dodgeChance),
        F.GlobalTip("STAT_DODGE_TOOLTIP",
            "Increases your chance to dodge by %.2f%% (%d dodge rating)",
            F.Call(GetCombatRatingBonus, 3) or 0,
            F.Call(GetCombatRating, 3) or 0))
    local parryChance = F.Call(GetParryChance) or 0
    Row(defense, "Parry", F.Pct(parryChance),
        F.GlobalTip("STAT_PARRY_TOOLTIP",
            "Increases your chance to parry by %.2f%% (%d parry rating)",
            F.Call(GetCombatRatingBonus, 4) or 0,
            F.Call(GetCombatRating, 4) or 0))
    local blockChance = F.Call(GetBlockChance) or 0
    Row(defense, "Block", F.Pct(blockChance),
        F.GlobalTip("STAT_BLOCK_TOOLTIP",
            "Increases your chance to block by %.2f%% (%d block rating)\n" ..
            "Blocked attacks will not damage you for more than your block value",
            F.Call(GetCombatRatingBonus, 5) or 0,
            F.Call(GetCombatRating, 5) or 0))
    local blockValue = F.Call(GetShieldBlock) or 0
    Row(defense, "Block Value", F.Num(blockValue),
        string.format("Blocked attacks deal %d less damage", blockValue))
    local resilience = F.Call(GetCombatRating, 15) or 0
    local resilienceBonus = F.Call(GetCombatRatingBonus, 15) or 0
    Row(defense, "Resilience", F.Num(resilience),
        F.GlobalTip("STAT_RESILIENCE_TOOLTIP",
            "Decreases chance to be critically hit by %.2f%%.\n" ..
            "Decreases damage taken from critical strikes by %.2f%%.\n" ..
            "Decreases all damage taken from players and their pets or minions by %.2f%%.",
            resilienceBonus,
            math.min(33, resilienceBonus * 2.2),
            math.min(30, resilienceBonus * 2)))

    -- The five stock resistance schools in stock order
    -- (Arcane, Fire, Nature, Frost, Shadow -- school ids
    -- 6, 2, 3, 4, 5); there is no Holy resistance stat
    -- in 3.3.5. The section itself was created after
    -- Base Stats above so it sits near the top.
    local resistSchools = {
        { name = "Arcane", school = 6,
            icon = "Interface\\Icons\\Spell_Arcane_Blast" },
        { name = "Fire", school = 2,
            icon = "Interface\\Icons\\Spell_Fire_FlameBolt" },
        { name = "Nature", school = 3,
            icon = "Interface\\Icons\\Spell_Nature_Lightning" },
        { name = "Frost", school = 4,
            icon = "Interface\\Icons\\Spell_Frost_FrostBolt02" },
        { name = "Shadow", school = 5,
            icon = "Interface\\Icons\\Spell_Shadow_ShadowBolt" },
    }
    for _, entry in ipairs(resistSchools) do
        -- Stock PaperDollFrame_SetResistances coloring:
        -- red when |negative| exceeds positive, white
        -- when they are equal, green otherwise. (The
        -- pet sheet differs: it colors by the value
        -- itself -- see F.SetResistanceValue.)
        local _, effective, posBuff, negBuff =
            F.Call(UnitResistance, "player", entry.school)
        local positive = posBuff or 0
        local negative = math.abs(negBuff or 0)
        local color = { 1, 1, 1 }
        if negative > positive then
            color = { 1, 0.2, 0.2 }
        elseif positive > negative then
            color = { 0.2, 1, 0.2 }
        end
        Row(resist, entry.name, F.Num(effective),
            string.format("Reduces %s damage taken. %d resistance",
                entry.name, effective or 0),
            color, entry.icon)
    end
    return sections
end

local statsChild, statsScroll
local RefreshStats

function F.GetStatRow(index)
    if statRows[index] then return statRows[index] end
    local row = CreateFrame("Button", nil, statsChild)
    row:SetWidth(212)
    row:SetHeight(20)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints(row)
    row.bg:SetTexture("Interface\\Tooltips\\UI-Tooltip-Background")
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetWidth(16)
    row.icon:SetHeight(16)
    row.icon:SetPoint("LEFT", 6, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.icon:Hide()
    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.label:SetPoint("LEFT", 8, 0)
    row.label:SetWidth(104)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
    row.value = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.value:SetPoint("RIGHT", -8, 0)
    row.value:SetWidth(92)
    row.value:SetJustifyH("RIGHT")
    row.value:SetWordWrap(false)
    row.arrow = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.arrow:SetPoint("RIGHT", -8, 0)
    -- 1.4.45: one script set per row, dispatching on the
    -- fields RefreshStats stamps (cfKind/cfSection/tip*).
    -- Refresh used to allocate ~3 closures and SetScript
    -- them for every row on every stat refresh.
    row:SetScript("OnEnter", function(self)
        if self.cfKind ~= "row" then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(self.tipLabel .. "  " ..
            (self.tipValue or ""), 1, 0.82, 0.25)
        if self.tipText then
            GameTooltip:AddLine(self.tipText, 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    row:SetScript("OnClick", function(self)
        if self.cfKind ~= "header" or not self.cfSection then
            return
        end
        local db = F.GetDB()
        db.collapsed[self.cfSection] =
            not db.collapsed[self.cfSection]
        RefreshStats()
    end)
    statRows[index] = row
    return row
end

-- Long labels ("Armor Penetration") and values shrink
-- instead of truncating with "...": reset to the template
-- font first (rows are reused), then step the size down
-- until the text fits its column.
function F.FitStatText(fontString, template, maxWidth)
    -- 1.4.45: same text/template/width already fitted on
    -- this fontstring: skip SetFontObject + width probes
    -- (every label/value, every stats refresh).
    local key = template .. "|" .. maxWidth .. "|" ..
        (fontString:GetText() or "")
    if fontString.cfFitKey == key then return end
    fontString.cfFitKey = key
    fontString:SetFontObject(template)
    local font, size, flags = fontString:GetFont()
    if not font or not size then return end
    while size > 8 and fontString:GetStringWidth() > maxWidth do
        size = size - 1
        fontString:SetFont(font, size, flags)
    end
end

RefreshStats = function()
    if not statsChild then return end
    -- 1.4.45: stats only exist on the Character tab with
    -- the side panel open; aura/stat bursts on other tabs
    -- (or collapsed) rebuilt all rows unseen. Switching
    -- back refreshes through SelectTab/RefreshAll.
    if not frame or not frame:IsShown() or
        currentTab ~= "character" or
        not F.GetDB().sidePanelOpen then
        return
    end
    local sections = F.BuildStats()
    local db = F.GetDB()
    if db.collapsed["Base Stats"] == nil and
        db.collapsed["Primary Attributes"] ~= nil then
        db.collapsed["Base Stats"] = db.collapsed["Primary Attributes"]
        db.collapsed["Primary Attributes"] = nil
    end
    local y = -12
    local index = 0
    for _, section in ipairs(sections) do
        index = index + 1
        local header = F.GetStatRow(index)
        header:ClearAllPoints()
        header:SetPoint("TOPLEFT", statsChild, "TOPLEFT", 6, y)
        header:SetHeight(24)
        header.bg:SetVertexColor(0.16, 0.11, 0.06, 1)
        header.icon:Hide()
        header.label:ClearAllPoints()
        header.label:SetPoint("LEFT", 8, 0)
        header.label:SetText(section.title)
        F.FitStatText(header.label, "GameFontNormal", 180)
        header.label:SetTextColor(1, 0.82, 0.25)
        header.value:SetText("")
        local collapsed = db.collapsed[section.title]
        header.arrow:SetText(collapsed and "+" or "-")
        header.arrow:SetTextColor(1, 0.82, 0.25)
        header.cfKind = "header"
        header.cfSection = section.title
        header:Show()
        y = y - 26
        if not collapsed then
            for _, data in ipairs(section.rows) do
                index = index + 1
                local row = F.GetStatRow(index)
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", statsChild, "TOPLEFT", 6, y)
                row:SetHeight(20)
                row.bg:SetVertexColor(0.05, 0.04, 0.03, 0.85)
                if data.icon then
                    row.icon:SetTexture(data.icon)
                    row.icon:Show()
                    row.label:ClearAllPoints()
                    row.label:SetPoint("LEFT", 26, 0)
                else
                    row.icon:Hide()
                    row.label:ClearAllPoints()
                    row.label:SetPoint("LEFT", 8, 0)
                end
                row.label:SetText(data.label)
                F.FitStatText(row.label, "GameFontNormal",
                    data.icon and 84 or 104)
                row.label:SetTextColor(0.92, 0.85, 0.65)
                row.value:SetText(data.value)
                F.FitStatText(row.value, "GameFontHighlightSmall", 92)
                if data.color then
                    row.value:SetTextColor(data.color[1], data.color[2],
                        data.color[3])
                else
                    row.value:SetTextColor(1, 1, 1)
                end
                row.arrow:SetText("")
                row.cfKind = "row"
                row.cfSection = nil
                row.tipLabel = data.label
                row.tipValue = data.value
                row.tipText = data.tip
                row:Show()
                y = y - 21
            end
        end
        y = y - 6
    end
    for i = index + 1, #statRows do
        statRows[i]:Hide()
    end
    statsChild:SetHeight(math.max(420, -y + 10))
end

-- Reputation / Currency ------------------------------------

local repChild, currencyChild

function F.GetListRow(pool, parent, index)
    if pool[index] then return pool[index] end
    local row = CreateFrame("Button", nil, parent)
    row:SetWidth(212)
    row:SetHeight(22)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints(row)
    row.bg:SetTexture("Interface\\Tooltips\\UI-Tooltip-Background")
    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.label:SetPoint("TOPLEFT", 8, -3)
    row.label:SetWidth(196)
    row.label:SetHeight(16)
    row.label:SetJustifyH("LEFT")
    row.detail = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.detail:SetPoint("TOPLEFT", 8, -20)
    row.detail:SetWidth(196)
    row.detail:SetHeight(14)
    row.detail:SetJustifyH("LEFT")
    row.detail:SetWordWrap(false)
    row.detail:SetTextColor(0.78, 0.72, 0.58)
    row.value = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.value:SetPoint("TOPRIGHT", -6, -4)
    row.value:SetWidth(46)
    row.value:SetHeight(14)
    row.value:SetJustifyH("RIGHT")
    row:SetScript("OnEnter", function(self)
        if self.tooltipText then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.tooltipText, 1, 0.82, 0.25)
            GameTooltip:Show()
        end
    end)
    row:SetScript("OnLeave", function(self)
        if GameTooltip:GetOwner() == self then
            GameTooltip:Hide()
        end
    end)
    pool[index] = row
    return row
end

local STANDING_NAMES = {
    "Hated", "Hostile", "Unfriendly", "Neutral",
    "Friendly", "Honored", "Revered", "Exalted",
}

-- Fallback standing colors, used only if the client's
-- FACTION_BAR_COLORS table is missing.
local STANDING_COLORS = {
    { 0.80, 0.13, 0.13 }, { 1.00, 0.25, 0.25 },
    { 0.93, 0.40, 0.13 }, { 0.90, 0.70, 0.00 },
    { 0.00, 0.70, 0.10 }, { 0.00, 0.60, 0.10 },
    { 0.00, 0.50, 0.10 }, { 0.00, 0.40, 0.10 },
}

function F.StandingColor(standing)
    local color = FACTION_BAR_COLORS and
        FACTION_BAR_COLORS[standing]
    if color and color.r then
        return color.r, color.g, color.b
    end
    color = STANDING_COLORS[standing] or STANDING_COLORS[4]
    return color[1], color[2], color[3]
end

function F.ReputationFraction(entry)
    local barMin = tonumber(entry.barMin) or 0
    local barMax = tonumber(entry.barMax) or 0
    local barValue = tonumber(entry.barValue) or barMin
    if barMax <= barMin then return 0, 0, 0 end
    local current = barValue - barMin
    local total = barMax - barMin
    if current < 0 then current = 0 end
    if current > total then current = total end
    return current / total, current, total
end

function F.GetReputationRow(index)
    if repRows[index] then return repRows[index] end
    local row = CreateFrame("Button", nil, repChild)
    row:SetWidth(368)
    row:SetHeight(32)
    row:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    row.label = row:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    row.label:SetPoint("LEFT", row, "LEFT", 18, 0)
    row.label:SetWidth(190)
    row.label:SetHeight(18)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)

    -- Standing pill on the right of the row, like the
    -- reference window: dark track, colored fill for the
    -- progress inside the current standing, standing name
    -- centered over it.
    row.pill = CreateFrame("Frame", nil, row)
    row.pill:SetWidth(150)
    row.pill:SetHeight(20)
    row.pill:SetPoint("RIGHT", row, "RIGHT", -8, 0)
    row.pill:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    row.pill:SetBackdropColor(0.02, 0.02, 0.02, 1)
    row.pill:SetBackdropBorderColor(0.45, 0.42, 0.36, 1)
    row.pillFill = row.pill:CreateTexture(nil, "ARTWORK")
    row.pillFill:SetPoint("TOPLEFT", row.pill, "TOPLEFT", 2, -2)
    row.pillFill:SetHeight(16)
    row.pillFill:SetWidth(1)
    row.pillFill:SetTexture(
        "Interface\\Tooltips\\UI-Tooltip-Background")
    row.pillText = row.pill:CreateFontString(nil, "OVERLAY",
        "GameFontHighlightSmall")
    row.pillText:SetPoint("CENTER", row.pill, "CENTER", 0, 0)
    row.pillText:SetJustifyH("CENTER")
    row.pillText:SetShadowColor(0, 0, 0, 1)
    row.pillText:SetShadowOffset(1, -1)

    -- Expand/collapse control for group headers, at the far
    -- right like the reference window.
    row.plus = CreateFrame("Button", nil, row)
    row.plus:SetWidth(24)
    row.plus:SetHeight(24)
    row.plus:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row.plusText = row.plus:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    row.plusText:SetPoint("CENTER", row.plus, "CENTER", 0, 1)
    row.plusText:SetTextColor(1, 0.82, 0.25)
    row.plus:SetScript("OnClick", function(self)
        local owner = self:GetParent()
        if owner.factionIndex then
            F.ToggleFactionHeader(owner.factionIndex,
                owner.isCollapsed)
        end
    end)

    row:SetScript("OnEnter", function(self)
        if not self.isSelected and not self.isHeader then
            self:SetBackdropColor(0.14, 0.11, 0.07, 1)
        end
        if self.tooltipText then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.tooltipText, 1, 0.82, 0.25)
            GameTooltip:Show()
        end
    end)
    row:SetScript("OnLeave", function(self)
        if self.baseColor then
            self:SetBackdropColor(self.baseColor[1],
                self.baseColor[2], self.baseColor[3],
                self.baseColor[4])
        end
        if GameTooltip:GetOwner() == self then
            GameTooltip:Hide()
        end
    end)
    repRows[index] = row
    return row
end

function F.ToggleFactionHeader(index, collapsed)
    if collapsed then
        if type(ExpandFactionHeader) == "function" then
            pcall(ExpandFactionHeader, index)
        end
    elseif type(CollapseFactionHeader) == "function" then
        pcall(CollapseFactionHeader, index)
    end
    F.RefreshReputation()
end

function F.SelectFaction(entry)
    if not entry then return end
    F.selectedFactionIndex = entry.index
    F.selectedFactionName = entry.name
    F.GetDB().reputationFaction = entry.name
    if type(SetSelectedFaction) == "function" then
        pcall(SetSelectedFaction, entry.index)
    end
    F.RefreshReputation()
end

function F.SetReputationCheck(check, checked, enabled)
    if not check then return end
    check.checked = checked and true or false
    check.enabled = enabled and true or false
    check.mark:SetText(checked and "x" or "")
    check:EnableMouse(enabled and true or false)
    check:SetAlpha(enabled and 1 or 0.45)
    check.label:SetTextColor(
        enabled and 0.92 or 0.45,
        enabled and 0.85 or 0.42,
        enabled and 0.65 or 0.36)
end

function F.UpdateReputationDetail(entry)
    local detail = F.repDetail
    if not detail then return end
    F.repDetailEntry = entry
    if not entry then
        detail.name:SetText("Reputation")
        detail.standing:SetText("")
        detail.barFill:Hide()
        detail.barText:SetText("")
        detail.description:SetText(
            "Select a faction on the left.")
        F.SetReputationCheck(detail.atWar, false, false)
        F.SetReputationCheck(detail.inactive, false, false)
        F.SetReputationCheck(detail.watched, false, false)
        return
    end

    detail.name:SetText(entry.name or "")
    detail.standing:SetText(
        STANDING_NAMES[entry.standing] or "")
    local fraction, current, total = F.ReputationFraction(entry)
    if fraction > 0 then
        detail.barFill:SetWidth(math.max(1, 212 * fraction))
        detail.barFill:SetVertexColor(
            F.StandingColor(entry.standing))
        detail.barFill:Show()
    else
        detail.barFill:Hide()
    end
    if total > 0 then
        detail.barText:SetText(F.FormatNum(current) .. " / " ..
            F.FormatNum(total))
    else
        detail.barText:SetText("")
    end
    local description = entry.description
    if not description or description == "" then
        description = "No description available."
    end
    detail.description:SetText(description)

    F.SetReputationCheck(detail.atWar, entry.atWarWith,
        entry.canToggleAtWar)
    local inactive = false
    if type(IsFactionInactive) == "function" then
        local ok, value = pcall(IsFactionInactive, entry.index)
        inactive = ok and value and true or false
    end
    F.SetReputationCheck(detail.inactive, inactive, true)
    F.SetReputationCheck(detail.watched, entry.isWatched, true)
end

function F.RefreshReputation()
    if not repChild or not F.repDetail then return end
    if type(GetNumFactions) ~= "function" or
        type(GetFactionInfo) ~= "function" then
        F.UpdateReputationDetail(nil)
        return
    end

    local entries = {}
    local okCount, count = pcall(GetNumFactions)
    count = okCount and tonumber(count) or 0
    for i = 1, count or 0 do
        local ok, name, description, standing, barMin, barMax,
            barValue, atWarWith, canToggleAtWar, isHeader,
            isCollapsed, hasRep, isWatched, isChild =
            pcall(GetFactionInfo, i)
        if ok and name then
            entries[#entries + 1] = {
                index = i,
                name = name,
                description = description,
                standing = tonumber(standing) or 4,
                barMin = barMin,
                barMax = barMax,
                barValue = barValue,
                atWarWith = atWarWith and true or false,
                canToggleAtWar = canToggleAtWar and true or false,
                isHeader = isHeader and true or false,
                isCollapsed = isCollapsed and true or false,
                hasRep = hasRep and true or false,
                isWatched = isWatched and true or false,
                isChild = isChild and true or false,
            }
        end
    end

    -- Selection survives list shifts (collapse, inactive):
    -- resolve by name among the visible rows, else fall back
    -- to the first selectable faction.
    local function Selectable(entry)
        return not entry.isHeader or entry.hasRep
    end
    local wantedName = F.selectedFactionName or
        F.GetDB().reputationFaction
    local selected
    for _, entry in ipairs(entries) do
        if Selectable(entry) and
            entry.index == F.selectedFactionIndex and
            entry.name == wantedName then
            selected = entry
            break
        end
    end
    if not selected and wantedName then
        for _, entry in ipairs(entries) do
            if Selectable(entry) and entry.name == wantedName then
                selected = entry
                break
            end
        end
    end
    if not selected then
        for _, entry in ipairs(entries) do
            if Selectable(entry) then
                selected = entry
                break
            end
        end
    end
    if selected then
        F.selectedFactionIndex = selected.index
        F.selectedFactionName = selected.name
        F.GetDB().reputationFaction = selected.name
    end

    local y = -6
    for position, entry in ipairs(entries) do
        local row = F.GetReputationRow(position)
        local isSelected = selected and
            entry.index == selected.index
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", repChild, "TOPLEFT", 3, y)
        row.factionIndex = entry.index
        row.isCollapsed = entry.isCollapsed
        row.isHeader = entry.isHeader
        row.isSelected = isSelected and true or false

        local indent = entry.isChild and 12 or 0
        row.label:ClearAllPoints()
        row.label:SetPoint("LEFT", row, "LEFT",
            (entry.isHeader and 10 or 18) + indent, 0)
        row.label:SetText(entry.name)
        if entry.isHeader then
            row:SetHeight(26)
            row.label:SetTextColor(1, 0.82, 0.25)
            row.baseColor = { 0.16, 0.11, 0.06, 1 }
            row:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
            row.plusText:SetText(entry.isCollapsed and "+" or "-")
            row.plus:Show()
            y = y - 27
        else
            row:SetHeight(32)
            row.label:SetTextColor(0.92, 0.85, 0.65)
            if isSelected then
                row.baseColor = { 0.30, 0.30, 0.30, 1 }
                row:SetBackdropBorderColor(1, 0.82, 0.25, 1)
                row.label:SetTextColor(1, 1, 1)
            else
                row.baseColor = { 0.04, 0.035, 0.025, 1 }
                row:SetBackdropBorderColor(0.20, 0.16, 0.10, 1)
            end
            row.plus:Hide()
            y = y - 33
        end
        if entry.isHeader and isSelected then
            row.baseColor = { 0.30, 0.30, 0.30, 1 }
            row:SetBackdropBorderColor(1, 0.82, 0.25, 1)
        end
        row:SetBackdropColor(row.baseColor[1], row.baseColor[2],
            row.baseColor[3], row.baseColor[4])

        if Selectable(entry) then
            local fraction, current, total =
                F.ReputationFraction(entry)
            row.label:SetWidth(entry.isHeader and 170 or 190)
            row.pill:ClearAllPoints()
            row.pill:SetPoint("RIGHT", row, "RIGHT",
                entry.isHeader and -32 or -8, 0)
            row.pillText:SetText(
                STANDING_NAMES[entry.standing] or "")
            if fraction > 0 then
                row.pillFill:SetWidth(
                    math.max(1, 146 * fraction))
                row.pillFill:SetVertexColor(
                    F.StandingColor(entry.standing))
                row.pillFill:Show()
            else
                row.pillFill:Hide()
            end
            row.pill:Show()
            row.tooltipText = entry.name .. " - " ..
                (STANDING_NAMES[entry.standing] or "") ..
                (total > 0 and ("  " .. F.FormatNum(current) ..
                    " / " .. F.FormatNum(total)) or "")
        else
            row.label:SetWidth(320)
            row.pill:Hide()
            row.tooltipText = nil
        end

        local clicked = entry
        row:SetScript("OnClick", function()
            if clicked.isHeader and not clicked.hasRep then
                F.ToggleFactionHeader(clicked.index,
                    clicked.isCollapsed)
            else
                F.SelectFaction(clicked)
            end
        end)
        row:Show()
    end
    for i = #entries + 1, #repRows do repRows[i]:Hide() end
    repChild:SetHeight(math.max(362, -y + 8))
    F.UpdateReputationDetail(selected)
end

-- Reputation tab, laid out like the reference window: the
-- grouped faction list on the left (group headers with +/-
-- on the right, standing pill per faction) and the selected
-- faction's detail on the right (name, standing, progress
-- bar, description, At War / Inactive / Show as Experience
-- Bar checkboxes). It spans the full window width under the
-- tabs, covering the paperdoll, so SyncSecureUseButtons
-- fades/disables the trinket/tabard overlays while it is
-- open. English UI text.
function F.CreateReputationPanel(parent)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, -88)
    panel:SetWidth(676)
    panel:SetHeight(420)
    F.ApplyPanelSkin(panel)
    -- Fully opaque, above the paperdoll: the shared panel
    -- skin is translucent (alpha 0.92), which let the 3D
    -- model and equipment icons bleed through the faction
    -- list. The paperdoll is also hidden while this view is
    -- open (UpdatePaperdollVisibility); this solid layer is
    -- the belt to that suspenders.
    panel:SetBackdropColor(0.03, 0.025, 0.02, 1)
    panel:SetFrameLevel(30)
    local panelBg = panel:CreateTexture(nil, "BACKGROUND")
    panelBg:SetPoint("TOPLEFT", panel, "TOPLEFT", 3, -3)
    panelBg:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -3, 3)
    panelBg:SetTexture(
        "Interface\\Tooltips\\UI-Tooltip-Background")
    panelBg:SetVertexColor(0.03, 0.025, 0.02, 1)
    -- Mouse enabled so clicks cannot fall through to the
    -- paperdoll/model underneath; dragging the panel (or its
    -- title bar) still moves the window.
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function()
        if frame then frame:StartMoving() end
    end)
    panel:SetScript("OnDragStop", function()
        if frame then
            frame:StopMovingOrSizing()
            F.SavePosition()
            F.SyncSecureUseButtons()
        end
    end)

    local titleBar = CreateFrame("Frame", nil, panel)
    titleBar:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -6)
    titleBar:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6, -6)
    titleBar:SetHeight(34)
    titleBar:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    titleBar:SetBackdropColor(0.16, 0.11, 0.06, 1)
    titleBar:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function()
        if frame then frame:StartMoving() end
    end)
    titleBar:SetScript("OnDragStop", function()
        if frame then
            frame:StopMovingOrSizing()
            F.SavePosition()
            F.SyncSecureUseButtons()
        end
    end)
    local titleIcon = titleBar:CreateTexture(nil, "ARTWORK")
    titleIcon:SetWidth(24)
    titleIcon:SetHeight(24)
    titleIcon:SetPoint("LEFT", titleBar, "LEFT", 8, 0)
    titleIcon:SetTexture("Interface\\Icons\\INV_Misc_Note_01")
    titleIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local title = titleBar:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    title:SetPoint("CENTER", titleBar, "CENTER", 0, 0)
    title:SetJustifyH("CENTER")
    title:SetTextColor(1, 0.82, 0.25)
    title:SetText("Reputation")

    -- Left: grouped faction list.
    local listFrame = CreateFrame("Frame", nil, panel)
    listFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -46)
    listFrame:SetWidth(408)
    listFrame:SetHeight(368)
    F.ApplyPanelSkin(listFrame)
    listFrame:SetBackdropColor(0.03, 0.025, 0.02, 1)
    listFrame:EnableMouse(true)
    local scroll = CreateFrame("ScrollFrame",
        "CharForeverReputationScroll", listFrame,
        "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", listFrame, "TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", listFrame, "BOTTOMRIGHT",
        -28, 6)
    repChild = CreateFrame("Frame", nil, scroll)
    repChild:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 0)
    repChild:SetWidth(374)
    repChild:SetHeight(362)
    scroll:SetScrollChild(repChild)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local bar = _G[self:GetName() .. "ScrollBar"]
        if bar then bar:SetValue(bar:GetValue() - delta * 64) end
    end)
    F.reputationScroll = scroll

    -- Right: selected faction detail.
    local detailFrame = CreateFrame("Frame", nil, panel)
    detailFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 422, -46)
    detailFrame:SetWidth(248)
    detailFrame:SetHeight(368)
    F.ApplyPanelSkin(detailFrame)
    detailFrame:SetBackdropColor(0.03, 0.025, 0.02, 1)
    detailFrame:EnableMouse(true)

    local detail = {}
    detail.name = detailFrame:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    detail.name:SetPoint("TOPLEFT", detailFrame, "TOPLEFT",
        16, -14)
    detail.name:SetWidth(216)
    detail.name:SetHeight(42)
    detail.name:SetJustifyH("CENTER")
    detail.name:SetJustifyV("TOP")
    detail.name:SetTextColor(1, 1, 1)

    detail.standing = detailFrame:CreateFontString(nil,
        "OVERLAY", "GameFontNormal")
    detail.standing:SetPoint("TOP", detailFrame, "TOP", 0, -58)
    detail.standing:SetWidth(216)
    detail.standing:SetJustifyH("CENTER")
    detail.standing:SetTextColor(0.92, 0.85, 0.65)

    detail.barFrame = CreateFrame("Frame", nil, detailFrame)
    detail.barFrame:SetPoint("TOPLEFT", detailFrame, "TOPLEFT",
        16, -84)
    detail.barFrame:SetWidth(216)
    detail.barFrame:SetHeight(20)
    detail.barFrame:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    detail.barFrame:SetBackdropColor(0.02, 0.02, 0.02, 1)
    detail.barFrame:SetBackdropBorderColor(0.45, 0.42, 0.36, 1)
    detail.barFill = detail.barFrame:CreateTexture(nil, "ARTWORK")
    detail.barFill:SetPoint("TOPLEFT", detail.barFrame,
        "TOPLEFT", 2, -2)
    detail.barFill:SetHeight(16)
    detail.barFill:SetWidth(1)
    detail.barFill:SetTexture(
        "Interface\\Tooltips\\UI-Tooltip-Background")
    detail.barText = detail.barFrame:CreateFontString(nil,
        "OVERLAY", "GameFontHighlightSmall")
    detail.barText:SetPoint("CENTER", detail.barFrame, "CENTER",
        0, 0)
    detail.barText:SetJustifyH("CENTER")
    detail.barText:SetShadowColor(0, 0, 0, 1)
    detail.barText:SetShadowOffset(1, -1)

    detail.description = detailFrame:CreateFontString(nil,
        "OVERLAY", "GameFontNormalSmall")
    detail.description:SetPoint("TOPLEFT", detailFrame,
        "TOPLEFT", 16, -116)
    detail.description:SetWidth(216)
    detail.description:SetHeight(140)
    detail.description:SetJustifyH("LEFT")
    detail.description:SetJustifyV("TOP")
    detail.description:SetTextColor(0.92, 0.85, 0.65)

    local function CreateCheck(y, text, onClick)
        local check = CreateFrame("Button", nil, detailFrame)
        check:SetWidth(216)
        check:SetHeight(28)
        check:SetPoint("TOPLEFT", detailFrame, "TOPLEFT", 16, y)
        local box = CreateFrame("Frame", nil, check)
        box:SetWidth(18)
        box:SetHeight(18)
        box:SetPoint("LEFT", check, "LEFT", 0, 0)
        box:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 10,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        box:SetBackdropColor(0.08, 0.06, 0.04, 1)
        box:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
        check.mark = box:CreateFontString(nil, "OVERLAY",
            "GameFontNormal")
        check.mark:SetPoint("CENTER", box, "CENTER", 0, 0)
        check.mark:SetTextColor(1, 0.82, 0.25)
        check.label = check:CreateFontString(nil, "OVERLAY",
            "GameFontNormal")
        check.label:SetPoint("LEFT", check, "LEFT", 26, 0)
        check.label:SetWidth(190)
        check.label:SetHeight(28)
        check.label:SetJustifyH("LEFT")
        check.label:SetJustifyV("MIDDLE")
        check.label:SetText(text)
        check:SetScript("OnClick", onClick)
        return check
    end

    detail.atWar = CreateCheck(-272, "At War", function(self)
        local entry = F.repDetailEntry
        if not entry or not self.enabled then return end
        if type(FactionToggleAtWar) == "function" then
            pcall(FactionToggleAtWar, entry.index)
        end
        F.RefreshReputation()
    end)
    detail.inactive = CreateCheck(-300, "Inactive", function(self)
        local entry = F.repDetailEntry
        if not entry or not self.enabled then return end
        if self.checked then
            if type(SetFactionActive) == "function" then
                pcall(SetFactionActive, entry.index)
            end
        elseif type(SetFactionInactive) == "function" then
            pcall(SetFactionInactive, entry.index)
        end
        F.RefreshReputation()
    end)
    detail.watched = CreateCheck(-328,
        "Show as Experience Bar", function(self)
            local entry = F.repDetailEntry
            if not entry or not self.enabled then return end
            if type(SetWatchedFactionIndex) == "function" then
                pcall(SetWatchedFactionIndex,
                    self.checked and 0 or entry.index)
            end
            F.RefreshReputation()
        end)

    -- Dragging empty list/detail space moves the window too,
    -- like dragging the panel itself.
    for _, area in ipairs({ listFrame, detailFrame }) do
        area:RegisterForDrag("LeftButton")
        area:SetScript("OnDragStart", function()
            if frame then frame:StartMoving() end
        end)
        area:SetScript("OnDragStop", function()
            if frame then
                frame:StopMovingOrSizing()
                F.SavePosition()
                F.SyncSecureUseButtons()
            end
        end)
    end

    F.repDetail = detail
    return panel
end

-- Currency tab, laid out like the reference window: the
-- grouped currency list on the left (group headers with
-- +/- on the right, emblem icon + count per currency) and
-- the selected currency's detail on the right (name, icon
-- and count, description, maximum, Unused / Show on
-- backpack checkboxes). Full window width under the tabs,
-- opaque, covering the paperdoll like Reputation/Skills.
-- English UI text.

-- 3.3.5 GetCurrencyListInfo returns: name, isHeader,
-- isExpanded, isUnused, isWatched, count,
-- extraCurrencyType (1 = arena points, 2 = honor points,
-- 0 = item currency), icon, itemID. The icon is only
-- valid for item currencies (emblems, shards, seals...);
-- honor/arena use the stock PvP icons, like TokenFrame.
function F.CurrencyIcon(entry)
    if entry.extraType == 1 then
        return "Interface\\PVPFrame\\PVP-ArenaPoints-Icon"
    elseif entry.extraType == 2 then
        local faction = UnitFactionGroup and
            UnitFactionGroup("player")
        if faction == "Alliance" then
            return "Interface\\PVPFrame\\PVP-Currency-Alliance"
        end
        return "Interface\\PVPFrame\\PVP-Currency-Horde"
    elseif entry.icon and entry.icon ~= "" then
        return entry.icon
    elseif entry.itemID and type(GetItemIcon) == "function" then
        local ok, icon = pcall(GetItemIcon, entry.itemID)
        if ok and icon then return icon end
    end
    return "Interface\\Icons\\INV_Misc_Coin_01"
end

-- The 3.3.5 currency API has no description or maximum
-- (those came in later expansions), so the detail panel
-- uses this table for the known currencies and a generic
-- line otherwise. Maximum 0/nil shows no maximum row.
local CURRENCY_INFO = {
    honor = {
        maximum = 25000,
        description = "Honor is earned by killing members " ..
            "of the opposing faction in PvP combat. Honor " ..
            "points can be used to purchase special items.",
    },
    arena = {
        maximum = 5000,
        description = "Arena points are earned by " ..
            "participating in rated arena matches. Arena " ..
            "points can be used to purchase special items.",
    },
    [29434] = { description = "Badge of Justice, earned " ..
        "in heroic dungeons and raids, can be exchanged " ..
        "for special items." },
    [40752] = { description = "Emblem of Heroism, earned " ..
        "in heroic dungeons and raids, can be exchanged " ..
        "for special items." },
    [40753] = { description = "Emblem of Valor, earned " ..
        "in raids, can be exchanged for special items." },
    [45624] = { description = "Emblem of Conquest, earned " ..
        "in raids, can be exchanged for special items." },
    [47241] = { description = "Emblem of Triumph, earned " ..
        "in raids and heroic dungeons, can be exchanged " ..
        "for special items." },
    [49426] = { description = "Emblem of Frost, earned " ..
        "in raids and heroic dungeons, can be exchanged " ..
        "for special items." },
    [43228] = { description = "Stone Keeper's Shards, " ..
        "earned while your faction controls Wintergrasp, " ..
        "can be exchanged for special items." },
    [43589] = { description = "Wintergrasp Marks of Honor " ..
        "can be exchanged for special items." },
    [44990] = { description = "Champion's Seals, earned " ..
        "at the Argent Tournament, can be exchanged for " ..
        "special items." },
    [41596] = { description = "Dalaran Jewelcrafter's " ..
        "Tokens can be exchanged for jewelcrafting " ..
        "patterns and materials." },
}

function F.CurrencyInfo(entry)
    if entry.extraType == 2 then return CURRENCY_INFO.honor end
    if entry.extraType == 1 then return CURRENCY_INFO.arena end
    if entry.itemID and CURRENCY_INFO[entry.itemID] then
        return CURRENCY_INFO[entry.itemID]
    end
    return {
        description = "This currency can be used to " ..
            "purchase special items.",
    }
end

function F.GetCurrencyRow(index)
    if currencyRows[index] then return currencyRows[index] end
    local row = CreateFrame("Button", nil, currencyChild)
    row:SetWidth(368)
    row:SetHeight(32)
    row:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetWidth(24)
    row.icon:SetHeight(24)
    row.icon:SetPoint("LEFT", row, "LEFT", 8, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.label = row:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    row.label:SetPoint("LEFT", row, "LEFT", 40, 0)
    row.label:SetWidth(230)
    row.label:SetHeight(18)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
    row.count = row:CreateFontString(nil, "OVERLAY",
        "GameFontHighlight")
    row.count:SetPoint("RIGHT", row, "RIGHT", -40, 0)
    row.count:SetWidth(70)
    row.count:SetHeight(18)
    row.count:SetJustifyH("RIGHT")
    row.countIcon = row:CreateTexture(nil, "ARTWORK")
    row.countIcon:SetWidth(18)
    row.countIcon:SetHeight(18)
    row.countIcon:SetPoint("RIGHT", row, "RIGHT", -12, 0)
    row.countIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.plus = CreateFrame("Button", nil, row)
    row.plus:SetWidth(24)
    row.plus:SetHeight(24)
    row.plus:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row.plusText = row.plus:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    row.plusText:SetPoint("CENTER", row.plus, "CENTER", 0, 1)
    row.plusText:SetTextColor(1, 0.82, 0.25)
    row.plus:SetScript("OnClick", function(self)
        local owner = self:GetParent()
        if owner.currencyIndex then
            F.ToggleCurrencyHeader(owner.currencyIndex,
                owner.isExpanded)
        end
    end)
    row:SetScript("OnEnter", function(self)
        if not self.isSelected and not self.isHeader then
            self:SetBackdropColor(0.14, 0.11, 0.07, 1)
        end
        if self.tooltipText then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.tooltipText, 1, 0.82, 0.25)
            GameTooltip:Show()
        end
    end)
    row:SetScript("OnLeave", function(self)
        if self.baseColor then
            self:SetBackdropColor(self.baseColor[1],
                self.baseColor[2], self.baseColor[3],
                self.baseColor[4])
        end
        if GameTooltip:GetOwner() == self then
            GameTooltip:Hide()
        end
    end)
    currencyRows[index] = row
    return row
end

function F.ToggleCurrencyHeader(index, expanded)
    if type(ExpandCurrencyList) == "function" then
        -- 3.3.5 takes a numeric state; try that first,
        -- then the boolean form some clients accept.
        local ok = pcall(ExpandCurrencyList, index,
            expanded and 0 or 1)
        if not ok then
            pcall(ExpandCurrencyList, index, not expanded)
        end
    end
    F.RefreshCurrency()
end

function F.SelectCurrency(entry)
    if not entry then return end
    F.selectedCurrencyIndex = entry.index
    F.selectedCurrencyName = entry.name
    F.GetDB().currencyName = entry.name
    F.RefreshCurrency()
end

function F.UpdateCurrencyDetail(entry)
    local detail = F.currencyDetail
    if not detail then return end
    F.currencyDetailEntry = entry
    if not entry then
        detail.name:SetText("Currency")
        detail.icon:Hide()
        detail.count:SetText("")
        detail.description:SetText(
            "Select a currency on the left.")
        detail.maxLabel:Hide()
        detail.maxValue:Hide()
        F.SetReputationCheck(detail.unused, false, false)
        F.SetReputationCheck(detail.watched, false, false)
        return
    end
    detail.name:SetText(entry.name or "")
    detail.icon:SetTexture(F.CurrencyIcon(entry))
    detail.icon:Show()
    detail.count:SetText(F.FormatNum(entry.count or 0))
    local info = F.CurrencyInfo(entry)
    local description = info.description or ""
    if entry.extraType == 2 and
        type(GetPVPLifetimeStats) == "function" then
        local ok, kills = pcall(GetPVPLifetimeStats)
        if ok and kills then
            description = description ..
                "\n\nLifetime honorable kills: " ..
                F.FormatNum(kills)
        end
    end
    detail.description:SetText(description)
    if info.maximum and info.maximum > 0 then
        detail.maxLabel:Show()
        detail.maxValue:SetText(F.FormatNum(info.maximum))
        detail.maxValue:Show()
    else
        detail.maxLabel:Hide()
        detail.maxValue:Hide()
    end
    F.SetReputationCheck(detail.unused, entry.isUnused, true)
    F.SetReputationCheck(detail.watched, entry.isWatched, true)
end

function F.RefreshCurrency()
    if not currencyChild or not F.currencyDetail then return end
    if type(GetCurrencyListSize) ~= "function" or
        type(GetCurrencyListInfo) ~= "function" then
        F.UpdateCurrencyDetail(nil)
        return
    end

    local entries = {}
    local okCount, count = pcall(GetCurrencyListSize)
    count = okCount and tonumber(count) or 0
    local headerExpanded = true
    for i = 1, count or 0 do
        local ok, name, isHeader, isExpanded, isUnused,
            isWatched, amount, extraType, icon, itemID =
            pcall(GetCurrencyListInfo, i)
        if ok and name then
            if isHeader then
                headerExpanded = isExpanded and true or false
                entries[#entries + 1] = {
                    index = i, name = name, isHeader = true,
                    isExpanded = headerExpanded,
                }
            elseif headerExpanded then
                entries[#entries + 1] = {
                    index = i, name = name, isHeader = false,
                    isUnused = isUnused and true or false,
                    isWatched = isWatched and true or false,
                    count = tonumber(amount) or 0,
                    extraType = tonumber(extraType) or 0,
                    icon = icon, itemID = tonumber(itemID),
                }
            end
        end
    end

    -- Selection survives list shifts (marking unused moves
    -- the currency under the Unused header): resolve by
    -- name among visible rows, else first currency.
    local wantedName = F.selectedCurrencyName or
        F.GetDB().currencyName
    local selected
    for _, entry in ipairs(entries) do
        if not entry.isHeader and
            entry.index == F.selectedCurrencyIndex and
            entry.name == wantedName then
            selected = entry
            break
        end
    end
    if not selected and wantedName then
        for _, entry in ipairs(entries) do
            if not entry.isHeader and
                entry.name == wantedName then
                selected = entry
                break
            end
        end
    end
    if not selected then
        for _, entry in ipairs(entries) do
            if not entry.isHeader then
                selected = entry
                break
            end
        end
    end
    if selected then
        F.selectedCurrencyIndex = selected.index
        F.selectedCurrencyName = selected.name
        F.GetDB().currencyName = selected.name
    end

    local y = -6
    for position, entry in ipairs(entries) do
        local row = F.GetCurrencyRow(position)
        local isSelected = selected and
            entry.index == selected.index
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", currencyChild, "TOPLEFT", 3, y)
        row.currencyIndex = entry.index
        row.isExpanded = entry.isExpanded
        row.isHeader = entry.isHeader
        row.isSelected = isSelected and true or false
        row.label:SetText(entry.name)
        if entry.isHeader then
            row:SetHeight(26)
            row.icon:Hide()
            row.count:SetText("")
            row.countIcon:Hide()
            row.label:ClearAllPoints()
            row.label:SetPoint("LEFT", row, "LEFT", 10, 0)
            row.label:SetWidth(320)
            row.label:SetTextColor(1, 0.82, 0.25)
            row.baseColor = { 0.16, 0.11, 0.06, 1 }
            row:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
            row.plusText:SetText(entry.isExpanded and "-" or "+")
            row.plus:Show()
            row.tooltipText = nil
            y = y - 27
        else
            row:SetHeight(32)
            local icon = F.CurrencyIcon(entry)
            row.icon:SetTexture(icon)
            row.icon:Show()
            row.countIcon:SetTexture(icon)
            row.countIcon:Show()
            row.count:SetText(F.FormatNum(entry.count or 0))
            row.label:ClearAllPoints()
            row.label:SetPoint("LEFT", row, "LEFT", 40, 0)
            row.label:SetWidth(230)
            if isSelected then
                row.baseColor = { 0.30, 0.30, 0.30, 1 }
                row:SetBackdropBorderColor(1, 0.82, 0.25, 1)
                row.label:SetTextColor(1, 1, 1)
            else
                row.baseColor = { 0.04, 0.035, 0.025, 1 }
                row:SetBackdropBorderColor(0.20, 0.16, 0.10, 1)
                row.label:SetTextColor(
                    entry.isUnused and 0.55 or 0.92,
                    entry.isUnused and 0.52 or 0.85,
                    entry.isUnused and 0.45 or 0.65)
            end
            row.plus:Hide()
            row.tooltipText = entry.name .. ": " ..
                F.FormatNum(entry.count or 0)
            y = y - 33
        end
        row:SetBackdropColor(row.baseColor[1], row.baseColor[2],
            row.baseColor[3], row.baseColor[4])
        local clicked = entry
        row:SetScript("OnClick", function()
            if clicked.isHeader then
                F.ToggleCurrencyHeader(clicked.index,
                    clicked.isExpanded)
            else
                F.SelectCurrency(clicked)
            end
        end)
        row:Show()
    end
    for i = #entries + 1, #currencyRows do
        currencyRows[i]:Hide()
    end
    currencyChild:SetHeight(math.max(362, -y + 8))
    F.UpdateCurrencyDetail(selected)
end

function F.CreateCurrencyPanel(parent)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, -88)
    panel:SetWidth(676)
    panel:SetHeight(420)
    F.ApplyPanelSkin(panel)
    panel:SetBackdropColor(0.03, 0.025, 0.02, 1)
    panel:SetFrameLevel(30)
    local panelBg = panel:CreateTexture(nil, "BACKGROUND")
    panelBg:SetPoint("TOPLEFT", panel, "TOPLEFT", 3, -3)
    panelBg:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -3, 3)
    panelBg:SetTexture(
        "Interface\\Tooltips\\UI-Tooltip-Background")
    panelBg:SetVertexColor(0.03, 0.025, 0.02, 1)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function()
        if frame then frame:StartMoving() end
    end)
    panel:SetScript("OnDragStop", function()
        if frame then
            frame:StopMovingOrSizing()
            F.SavePosition()
            F.SyncSecureUseButtons()
        end
    end)

    local titleBar = CreateFrame("Frame", nil, panel)
    titleBar:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -6)
    titleBar:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6, -6)
    titleBar:SetHeight(34)
    titleBar:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    titleBar:SetBackdropColor(0.16, 0.11, 0.06, 1)
    titleBar:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function()
        if frame then frame:StartMoving() end
    end)
    titleBar:SetScript("OnDragStop", function()
        if frame then
            frame:StopMovingOrSizing()
            F.SavePosition()
            F.SyncSecureUseButtons()
        end
    end)
    local titleIcon = titleBar:CreateTexture(nil, "ARTWORK")
    titleIcon:SetWidth(24)
    titleIcon:SetHeight(24)
    titleIcon:SetPoint("LEFT", titleBar, "LEFT", 8, 0)
    titleIcon:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
    titleIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local title = titleBar:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    title:SetPoint("CENTER", titleBar, "CENTER", 0, 0)
    title:SetJustifyH("CENTER")
    title:SetTextColor(1, 0.82, 0.25)
    title:SetText("Currency")

    local listFrame = CreateFrame("Frame", nil, panel)
    listFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -46)
    listFrame:SetWidth(408)
    listFrame:SetHeight(368)
    F.ApplyPanelSkin(listFrame)
    listFrame:SetBackdropColor(0.03, 0.025, 0.02, 1)
    listFrame:EnableMouse(true)
    local scroll = CreateFrame("ScrollFrame",
        "CharForeverCurrencyScroll", listFrame,
        "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", listFrame, "TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", listFrame, "BOTTOMRIGHT",
        -28, 6)
    currencyChild = CreateFrame("Frame", nil, scroll)
    currencyChild:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 0)
    currencyChild:SetWidth(374)
    currencyChild:SetHeight(362)
    scroll:SetScrollChild(currencyChild)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local bar = _G[self:GetName() .. "ScrollBar"]
        if bar then bar:SetValue(bar:GetValue() - delta * 64) end
    end)
    F.currencyScroll = scroll

    local detailFrame = CreateFrame("Frame", nil, panel)
    detailFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 422, -46)
    detailFrame:SetWidth(248)
    detailFrame:SetHeight(368)
    F.ApplyPanelSkin(detailFrame)
    detailFrame:SetBackdropColor(0.03, 0.025, 0.02, 1)
    detailFrame:EnableMouse(true)

    local detail = {}
    detail.name = detailFrame:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    detail.name:SetPoint("TOPLEFT", detailFrame, "TOPLEFT",
        16, -14)
    detail.name:SetWidth(216)
    detail.name:SetHeight(42)
    detail.name:SetJustifyH("CENTER")
    detail.name:SetJustifyV("TOP")
    detail.name:SetTextColor(1, 1, 1)

    detail.icon = detailFrame:CreateTexture(nil, "ARTWORK")
    detail.icon:SetWidth(20)
    detail.icon:SetHeight(20)
    detail.icon:SetPoint("TOP", detailFrame, "TOP", -28, -58)
    detail.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    detail.count = detailFrame:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    detail.count:SetPoint("LEFT", detail.icon, "RIGHT", 6, 0)
    detail.count:SetWidth(90)
    detail.count:SetHeight(20)
    detail.count:SetJustifyH("LEFT")
    detail.count:SetJustifyV("MIDDLE")
    detail.count:SetTextColor(0.92, 0.85, 0.65)

    detail.description = detailFrame:CreateFontString(nil,
        "OVERLAY", "GameFontNormalSmall")
    detail.description:SetPoint("TOPLEFT", detailFrame,
        "TOPLEFT", 16, -92)
    detail.description:SetWidth(216)
    detail.description:SetHeight(130)
    detail.description:SetJustifyH("LEFT")
    detail.description:SetJustifyV("TOP")
    detail.description:SetTextColor(0.92, 0.85, 0.65)

    detail.maxLabel = detailFrame:CreateFontString(nil,
        "OVERLAY", "GameFontNormal")
    detail.maxLabel:SetPoint("TOPLEFT", detailFrame,
        "TOPLEFT", 16, -232)
    detail.maxLabel:SetWidth(110)
    detail.maxLabel:SetHeight(18)
    detail.maxLabel:SetJustifyH("LEFT")
    detail.maxLabel:SetTextColor(1, 0.82, 0.25)
    detail.maxLabel:SetText("Maximum")
    detail.maxValue = detailFrame:CreateFontString(nil,
        "OVERLAY", "GameFontHighlight")
    detail.maxValue:SetPoint("TOPRIGHT", detailFrame,
        "TOPRIGHT", -16, -232)
    detail.maxValue:SetWidth(90)
    detail.maxValue:SetHeight(18)
    detail.maxValue:SetJustifyH("RIGHT")

    local function CreateCheck(y, text, onClick)
        local check = CreateFrame("Button", nil, detailFrame)
        check:SetWidth(216)
        check:SetHeight(28)
        check:SetPoint("TOPLEFT", detailFrame, "TOPLEFT", 16, y)
        local box = CreateFrame("Frame", nil, check)
        box:SetWidth(18)
        box:SetHeight(18)
        box:SetPoint("LEFT", check, "LEFT", 0, 0)
        box:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 10,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        box:SetBackdropColor(0.08, 0.06, 0.04, 1)
        box:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
        check.mark = box:CreateFontString(nil, "OVERLAY",
            "GameFontNormal")
        check.mark:SetPoint("CENTER", box, "CENTER", 0, 0)
        check.mark:SetTextColor(1, 0.82, 0.25)
        check.label = check:CreateFontString(nil, "OVERLAY",
            "GameFontNormal")
        check.label:SetPoint("LEFT", check, "LEFT", 26, 0)
        check.label:SetWidth(190)
        check.label:SetHeight(28)
        check.label:SetJustifyH("LEFT")
        check.label:SetJustifyV("MIDDLE")
        check.label:SetText(text)
        check:SetScript("OnClick", onClick)
        return check
    end

    detail.unused = CreateCheck(-300, "Unused",
        function(self)
            local entry = F.currencyDetailEntry
            if not entry or not self.enabled then return end
            if type(SetCurrencyUnused) == "function" then
                pcall(SetCurrencyUnused, entry.index,
                    self.checked and 0 or 1)
            end
            F.RefreshCurrency()
        end)
    detail.watched = CreateCheck(-328, "Show on backpack",
        function(self)
            local entry = F.currencyDetailEntry
            if not entry or not self.enabled then return end
            if type(SetCurrencyBackpack) == "function" then
                pcall(SetCurrencyBackpack, entry.index,
                    self.checked and 0 or 1)
            end
            F.RefreshCurrency()
        end)

    for _, area in ipairs({ listFrame, detailFrame }) do
        area:RegisterForDrag("LeftButton")
        area:SetScript("OnDragStart", function()
            if frame then frame:StartMoving() end
        end)
        area:SetScript("OnDragStop", function()
            if frame then
                frame:StopMovingOrSizing()
                F.SavePosition()
                F.SyncSecureUseButtons()
            end
        end)
    end

    F.currencyDetail = detail
    return panel
end

-- Equipment Sets -------------------------------------------
-- Two sources, switched by the Use Equipment Manager toggle:
-- Blizzard Equipment Manager sets, or CharForever's own
-- SavedVariables sets (per character, item link per slot).

function F.GetSets()
    local db = F.GetDB()
    if not db.sets then db.sets = {} end
    local key = (GetRealmName() or "?") .. "-" ..
        (UnitName("player") or "?")
    if not db.sets[key] then db.sets[key] = {} end
    return db.sets[key]
end


-- Blizzard Equipment Manager integration. Every Blizzard API
-- is type-checked (and pcall-guarded where a bad name/icon
-- could error) so clients without the manager simply fall
-- back to CharForever's own sets. In 3.3.5 there is no
-- CreateEquipmentSet: SaveEquipmentSet creates or overwrites.
-- If a client does provide CreateEquipmentSet it is used
-- first, then SaveEquipmentSet captures the worn gear.
function F.UseEquipmentManager()
    return F.GetDB().useEquipmentManager and true or false
end

function F.BlizzardEquipmentManagerAvailable()
    return type(GetNumEquipmentSets) == "function" and
        type(GetEquipmentSetInfo) == "function"
end

function F.NormalizeSetIcon(icon)
    if type(icon) == "number" then return icon end
    if type(icon) ~= "string" or icon == "" then
        return "Interface\\Icons\\INV_Chest_Chain_04"
    end
    if string.find(icon, "\\", 1, true) or
        string.find(icon, "/", 1, true) then
        return icon
    end
    return "Interface\\Icons\\" .. icon
end

function F.TextureBaseName(texture)
    if type(texture) ~= "string" then return nil end
    local base = string.match(texture, "([^\\/:]+)$") or texture
    base = string.gsub(base, "%.[^%.]+$", "")
    return string.lower(base)
end

function F.FindEquipmentSetIconIndex(texture)
    local wanted = F.TextureBaseName(texture)
    if not wanted then return 1 end
    local count
    if type(GetNumMacroIcons) == "function" then
        local ok, value = pcall(GetNumMacroIcons)
        if ok then count = tonumber(value) end
    end
    if count and type(GetMacroIconInfo) == "function" then
        for index = 1, count do
            local ok, icon = pcall(GetMacroIconInfo, index)
            if ok and F.TextureBaseName(icon) == wanted then
                return index
            end
        end
    end
    if count and type(GetEquipmentSetIconInfo) == "function" then
        for index = 1, count do
            local ok, icon = pcall(GetEquipmentSetIconInfo, index)
            if ok and F.TextureBaseName(icon) == wanted then
                return index
            end
        end
    end
    return 1
end

function F.PreferredSetIconTexture()
    for _, slot in ipairs({ 5, 1, 16, 3, 7 }) do
        local texture = GetInventoryItemTexture("player", slot)
        if texture then return texture end
    end
    return "Interface\\Icons\\INV_Chest_Chain_04"
end

function F.BlizzardSetItemIDs(name)
    if type(GetEquipmentSetItemIDs) ~= "function" then
        return nil
    end
    local ok, ids = pcall(GetEquipmentSetItemIDs, name)
    if ok and type(ids) == "table" then return ids end
    return nil
end

function F.BlizzardSetItemCount(name)
    local ids = F.BlizzardSetItemIDs(name)
    if not ids then return nil end
    local count = 0
    for slot = 1, 19 do
        if ids[slot] and ids[slot] > 0 then
            count = count + 1
        end
    end
    return count
end

function F.BlizzardSetIsEquipped(name, isEquipped)
    if isEquipped ~= nil then return isEquipped and true or false end
    local ids = F.BlizzardSetItemIDs(name)
    if not ids or type(GetInventoryItemID) ~= "function" then
        return false
    end
    local count = 0
    for slot = 1, 19 do
        local itemID = ids[slot]
        if itemID and itemID > 0 then
            count = count + 1
            if GetInventoryItemID("player", slot) ~= itemID then
                return false
            end
        end
    end
    return count > 0
end

function F.GetBlizzardSets()
    local sets = {}
    if not F.BlizzardEquipmentManagerAvailable() then
        return sets
    end
    local ok, count = pcall(GetNumEquipmentSets)
    count = ok and tonumber(count) or 0
    if not count or count < 0 then count = 0 end
    if count > 100 then count = 100 end
    for index = 1, count do
        local infoOk, name, icon, _, isEquipped, numItems =
            pcall(GetEquipmentSetInfo, index)
        if infoOk and type(name) == "string" and name ~= "" then
            table.insert(sets, {
                name = name,
                icon = F.NormalizeSetIcon(icon),
                index = index,
                source = "blizzard",
                equipped = F.BlizzardSetIsEquipped(name, isEquipped),
                numItems = tonumber(numItems),
            })
        end
    end
    return sets
end

-- The Sets panel shows one source at a time: Blizzard
-- Equipment Manager sets when the toggle is on, otherwise
-- CharForever's own SavedVariables sets.
function F.GetDisplayedSets()
    if F.UseEquipmentManager() then
        return F.GetBlizzardSets()
    end
    local displayed = {}
    for index, set in ipairs(F.GetSets()) do
        table.insert(displayed, {
            name = set.name,
            icon = set.icon,
            items = set.items,
            index = index,
            source = "own",
            set = set,
        })
    end
    return displayed
end

function F.GetSelectedSetIndex()
    if F.UseEquipmentManager() then
        return selectedBlizzardSetIndex
    end
    return selectedSetIndex
end

function F.SetSelectedSetIndex(index)
    if F.UseEquipmentManager() then
        selectedBlizzardSetIndex = index
    else
        selectedSetIndex = index
    end
end

function F.GetSelectedDisplayedSet()
    local sets = F.GetDisplayedSets()
    local index = F.GetSelectedSetIndex()
    return index and sets[index] or nil, sets
end

function F.SelectDisplayedSetByName(name)
    for index, set in ipairs(F.GetDisplayedSets()) do
        if set.name == name then
            F.SetSelectedSetIndex(index)
            return true
        end
    end
    return false
end

function F.CreateBlizzardSet(name, chosenIcon, chosenIconIndex)
    if InCombatLockdown() then
        F.Print("Blizzard equipment sets cannot be created " ..
            "in combat.")
        return false
    end
    if not F.BlizzardEquipmentManagerAvailable() then
        F.Print("Blizzard Equipment Manager is not available " ..
            "on this client.")
        return false
    end
    for _, set in ipairs(F.GetBlizzardSets()) do
        if set.name == name then
            F.SelectDisplayedSetByName(name)
            F.Print("Equipment set already exists: " .. name ..
                " (use Save to overwrite it)")
            if F.RefreshSets then F.RefreshSets() end
            return false
        end
    end
    local iconIndex = chosenIconIndex or
        F.FindEquipmentSetIconIndex(chosenIcon or
            F.PreferredSetIconTexture())
    local created = false
    if type(CreateEquipmentSet) == "function" then
        local ok = pcall(CreateEquipmentSet, name, iconIndex)
        created = ok
    end
    if type(SaveEquipmentSet) == "function" then
        local ok = pcall(SaveEquipmentSet, name, iconIndex)
        created = created or ok
    end
    if not created then
        F.Print("Could not create the Blizzard equipment set.")
        return false
    end
    if not F.SelectDisplayedSetByName(name) then
        F.Print("Could not create the Blizzard equipment set " ..
            "(set limit reached?)")
        if F.RefreshSets then F.RefreshSets() end
        return false
    end
    F.Print("Equipment set saved: " .. name ..
        " (Blizzard Equipment Manager)")
    if F.RefreshSets then F.RefreshSets() end
    return true
end

function F.SaveBlizzardSet(entry)
    if InCombatLockdown() then
        F.Print("Blizzard equipment sets cannot be saved " ..
            "in combat.")
        return false
    end
    local iconIndex = F.FindEquipmentSetIconIndex(entry.icon)
    local saved = false
    if type(SaveEquipmentSet) == "function" then
        local ok = pcall(SaveEquipmentSet, entry.name, iconIndex)
        saved = ok
    elseif type(CreateEquipmentSet) == "function" then
        local ok = pcall(CreateEquipmentSet, entry.name, iconIndex)
        saved = ok
    end
    if not saved then
        F.Print("Could not save the Blizzard equipment set.")
        return false
    end
    F.Print("Equipment set updated: " .. entry.name ..
        " (Blizzard Equipment Manager)")
    if F.RefreshSets then F.RefreshSets() end
    return true
end

function F.EquipBlizzardSet(entry)
    if type(UseEquipmentSet) ~= "function" then
        F.Print("Blizzard Equipment Manager is not available " ..
            "on this client.")
        return false
    end
    if InCombatLockdown() then
        F.Print("Blizzard equipment sets cannot be equipped " ..
            "in combat.")
        return false
    end
    local ok, success = pcall(UseEquipmentSet, entry.name)
    if ok and success then
        F.Print("Equipment set equipped: " .. entry.name)
    else
        F.Print("Could not equip set: " .. entry.name ..
            " (missing, locked or no bag space)")
    end
    F.RefreshEquipment()
    if F.RefreshModel then F.RefreshModel() end
    if F.RefreshSets then F.RefreshSets() end
    return ok and success and true or false
end

function F.RenameBlizzardSet(entry, newName)
    if InCombatLockdown() then
        F.Print("Blizzard equipment sets cannot be renamed " ..
            "in combat.")
        return false
    end
    if type(RenameEquipmentSet) ~= "function" then
        F.Print("Renaming Blizzard sets is not available " ..
            "on this client.")
        return false
    end
    local ok = pcall(RenameEquipmentSet, entry.name, newName)
    if not ok then
        F.Print("Could not rename the Blizzard equipment set.")
        return false
    end
    F.SelectDisplayedSetByName(newName)
    if F.RefreshSets then F.RefreshSets() end
    return true
end

function F.DeleteBlizzardSet(entry)
    if InCombatLockdown() then
        F.Print("Blizzard equipment sets cannot be deleted " ..
            "in combat.")
        return false
    end
    if type(DeleteEquipmentSet) ~= "function" then
        F.Print("Deleting Blizzard sets is not available " ..
            "on this client.")
        return false
    end
    local ok = pcall(DeleteEquipmentSet, entry.name)
    if not ok then
        F.Print("Could not delete the Blizzard equipment set.")
        return false
    end
    F.Print("Equipment set deleted: " .. entry.name ..
        " (Blizzard Equipment Manager)")
    selectedBlizzardSetIndex = nil
    if F.RefreshSets then F.RefreshSets() end
    return true
end

function F.ItemIDFromLink(link)
    if not link then return nil end
    return tonumber(string.match(link, "item:(%d+)"))
end

function F.CaptureCurrentGear(set, chosenIcon)
    set.items = {}
    set.icon = chosenIcon
    for slot = 1, 19 do
        local link = GetInventoryItemLink("player", slot)
        if link then
            set.items[slot] = link
            if not set.icon then
                set.icon = GetInventoryItemTexture("player", slot)
            end
        end
    end
    -- Prefer a visible piece as the set icon, unless the
    -- player picked one in the icon picker.
    if not chosenIcon then
        for _, slot in ipairs({ 5, 1, 16, 3, 7 }) do
            if set.items[slot] then
                set.icon = GetInventoryItemTexture("player", slot)
                break
            end
        end
    end
    if not set.icon then
        set.icon = "Interface\\Icons\\INV_Chest_Chain_04"
    end
end

function F.CreateNewSet(name, chosenIcon, chosenIconIndex)
    if not name or string.trim(name) == "" then
        name = "Set " .. (#F.GetDisplayedSets() + 1)
    end
    name = string.sub(string.trim(name), 1, 16)
    if F.UseEquipmentManager() then
        F.CreateBlizzardSet(name, chosenIcon, chosenIconIndex)
        return
    end
    local sets = F.GetSets()
    local set = { name = name }
    F.CaptureCurrentGear(set, chosenIcon)
    table.insert(sets, set)
    selectedSetIndex = #sets
    F.Print("Equipment set saved: " .. set.name)
    if F.RefreshSets then F.RefreshSets() end
end

function F.SaveSelectedSet()
    if F.UseEquipmentManager() then
        local entry = F.GetSelectedDisplayedSet()
        if not entry then
            F.ShowSetIconPicker()
            return
        end
        F.SaveBlizzardSet(entry)
        return
    end
    local sets = F.GetSets()
    local set = selectedSetIndex and sets[selectedSetIndex]
    if not set then
        F.ShowSetIconPicker()
        return
    end
    F.CaptureCurrentGear(set, set.icon)
    F.Print("Equipment set updated: " .. set.name)
    if F.RefreshSets then F.RefreshSets() end
end

function F.FindBagItem(link)
    local wantedID = F.ItemIDFromLink(link)
    local idMatchBag, idMatchSlot
    for bag = 0, 4 do
        for bagSlot = 1, (GetContainerNumSlots(bag) or 0) do
            local bagLink = GetContainerItemLink(bag, bagSlot)
            if bagLink then
                if bagLink == link then
                    return bag, bagSlot
                elseif wantedID and
                    F.ItemIDFromLink(bagLink) == wantedID and
                    not idMatchBag then
                    idMatchBag, idMatchSlot = bag, bagSlot
                end
            end
        end
    end
    return idMatchBag, idMatchSlot
end

function F.UnequipSlot(slot)
    if not GetInventoryItemTexture("player", slot) then return true end
    PickupInventoryItem(slot)
    if not CursorHasItem() then return false end
    if not F.PutCursorItemInBags() then
        ClearCursor()
        return false
    end
    return true
end

function F.EquipSelectedSet()
    if F.SpellTargeting() then
        F.Print("Finish or cancel the item targeting " ..
            "first (Esc cancels).")
        return
    end
    if F.UseEquipmentManager() then
        local entry = F.GetSelectedDisplayedSet()
        if not entry then
            F.Print("Select an equipment set first.")
            return
        end
        F.EquipBlizzardSet(entry)
        return
    end
    local sets = F.GetSets()
    local set = selectedSetIndex and sets[selectedSetIndex]
    if not set then
        F.Print("Select an equipment set first.")
        return
    end
    local inCombat = InCombatLockdown()
    if inCombat then
        -- The pickup swap is partially protected and can
        -- lock weapons in combat; secure plain click on
        -- the weapon slot is the in-combat swap path.
        F.Print("Equipment sets cannot be equipped in " ..
            "combat. Plain-click a weapon slot to swap it.")
        return
    end
    if CursorHasItem() then
        -- The pickup sequence below would swap the held
        -- item into a slot / bag it; refuse like Place
        -- In Bags does.
        F.Print("Put down what you are holding first.")
        return
    end
    local missing = {}
    local function Wanted(slot)
        return set.items and set.items[slot]
    end
    local function Allowed(slot)
        return not inCombat or F.IsWeaponSlot(slot)
    end
    -- Unequip slots the set leaves empty first (frees the off
    -- hand before a two-hander goes on, and so on).
    for slot = 1, 19 do
        if not Wanted(slot) and Allowed(slot) and
            GetInventoryItemTexture("player", slot) then
            if not F.UnequipSlot(slot) then
                table.insert(missing,
                    "No bag space to unequip " ..
                    (SLOT_NAMES[slot] or slot))
            end
        end
    end
    -- Weapons first, then armor.
    local order = { 16, 17, 18 }
    for slot = 1, 15 do table.insert(order, slot) end
    table.insert(order, 19)
    for _, slot in ipairs(order) do
        local link = Wanted(slot)
        if link and Allowed(slot) then
            local current = GetInventoryItemLink("player", slot)
            if current ~= link then
                local bag, bagSlot = F.FindBagItem(link)
                if bag then
                    PickupContainerItem(bag, bagSlot)
                    if CursorHasItem() then
                        PickupInventoryItem(slot)
                        -- Cursor holds the item swapped out:
                        -- bag it explicitly, ClearCursor can
                        -- swap it straight back (see
                        -- F.PutCursorItemInBags).
                        if CursorHasItem() and
                            not F.PutCursorItemInBags() then
                            ClearCursor()
                        end
                    end
                else
                    -- Maybe it is equipped in the paired slot
                    -- (rings/trinkets/weapons): swap from there.
                    local swapped = false
                    for other = 1, 19 do
                        if other ~= slot then
                            local otherLink =
                                GetInventoryItemLink("player", other)
                            if otherLink == link then
                                PickupInventoryItem(other)
                                if CursorHasItem() then
                                    PickupInventoryItem(slot)
                                    if CursorHasItem() and
                                        not F.PutCursorItemInBags() then
                                        ClearCursor()
                                    end
                                    swapped = true
                                end
                                break
                            end
                        end
                    end
                    if not swapped and
                        F.ItemIDFromLink(current) ~=
                        F.ItemIDFromLink(link) then
                        local name = F.ItemInfo(link) or
                            string.match(link, "%[(.-)%]") or link
                        table.insert(missing, name)
                    end
                end
            end
        end
    end
    if inCombat then
        F.Print("In combat only weapons were swapped for set: " ..
            set.name)
    else
        F.Print("Equipment set equipped: " .. set.name)
    end
    if #missing > 0 then
        F.Print("Missing from your bags: " ..
            table.concat(missing, ", "))
    end
    F.RefreshEquipment()
    if F.RefreshModel then F.RefreshModel() end
    if F.RefreshSets then F.RefreshSets() end
end

function F.RenameSelectedSet(newName)
    newName = string.trim(newName or "")
    if newName == "" then return end
    local entry = F.GetSelectedDisplayedSet()
    if not entry then return end
    if entry.source == "blizzard" then
        if newName ~= entry.name then
            for _, set in ipairs(F.GetDisplayedSets()) do
                if set.name == newName then
                    F.Print("Equipment set already exists: " ..
                        newName)
                    return
                end
            end
        end
        F.RenameBlizzardSet(entry, newName)
    elseif entry.set then
        entry.set.name = newName
        if F.RefreshSets then F.RefreshSets() end
    end
end

StaticPopupDialogs["CHARFOREVER_RENAME_SET"] = {
    text = "New name for this equipment set:",
    button1 = ACCEPT,
    button2 = CANCEL,
    hasEditBox = 1,
    maxLetters = 16,
    OnShow = function(self)
        local entry = F.GetSelectedDisplayedSet()
        self.editBox:SetText(entry and entry.name or "")
        self.editBox:HighlightText()
        self.editBox:SetFocus()
    end,
    OnAccept = function(self)
        F.RenameSelectedSet(self.editBox:GetText())
    end,
    EditBoxOnEnterPressed = function(self)
        F.RenameSelectedSet(self:GetText())
        self:GetParent():Hide()
    end,
    EditBoxOnEscapePressed = function(self)
        self:GetParent():Hide()
    end,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1,
}

StaticPopupDialogs["CHARFOREVER_DELETE_SET"] = {
    text = "Delete equipment set \"%s\"?",
    button1 = YES,
    button2 = NO,
    OnAccept = function()
        local entry = F.GetSelectedDisplayedSet()
        if not entry then return end
        if entry.source == "blizzard" then
            F.DeleteBlizzardSet(entry)
            return
        end
        local sets = F.GetSets()
        if selectedSetIndex and sets[selectedSetIndex] then
            F.Print("Equipment set deleted: " ..
                sets[selectedSetIndex].name)
            table.remove(sets, selectedSetIndex)
            selectedSetIndex = nil
            if F.RefreshSets then F.RefreshSets() end
        end
    end,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1,
}

-- Window ---------------------------------------------------

function F.RefreshHeader()
    local name = UnitName("player") or ""
    local className = UnitClass("player") or ""
    local raceName = UnitRace("player") or ""
    local level = UnitLevel("player") or 1
    if titleText then titleText:SetText(name) end
    if classText then
        local header = raceName .. " " .. className ..
            " - Level " .. level
        local gearScore = F.GearScore()
        if gearScore then
            local c = F.GearScoreColor(gearScore)
            header = header .. "  |cff" ..
                string.format("%02x%02x%02x",
                    math.floor(c[1] * 255 + 0.5),
                    math.floor(c[2] * 255 + 0.5),
                    math.floor(c[3] * 255 + 0.5)) ..
                "GearScore " .. gearScore .. "|r"
        end
        classText:SetText(header)
    end
    if versionText then
        versionText:SetText("|cff888888v" .. VERSION .. "|r")
    end
end

F.RefreshModel = function()
    if F.FormSignature then
        F.lastFormSignature = F.FormSignature()
    end
    -- 1.4.45: no ClearModel/SetUnit while the sheet is
    -- closed or the paperdoll is covered by a full-width
    -- tab (form changes on the Pets/Reputation tab used
    -- to reload the unseen model); SelectTab/OnShow
    -- reload it when the doll is visible again.
    if not frame or not frame:IsShown() or
        (dollFrame and not dollFrame:IsShown()) then
        F.modelDirty = true
        return
    end
    F.modelDirty = false
    F.lastModelReload = GetTime()
    if model then
        model:ClearModel()
        model:SetUnit("player")
        model:SetRotation(rotation)
        if model.SetModelScale then model:SetModelScale(1.25) end
        model:SetPosition(zoom, MODEL_CENTER_Y, -0.05)
    end
end

function F.RefreshAll(forcePanel)
    if not frame or not frame:IsShown() then return end
    F.RefreshHeader()
    F.RefreshEquipment()
    RefreshStats()
    -- 1.4.45: the side panel only rebuilds when its own
    -- events fired (F.panelDirty, set in the event
    -- handler) or the tab was just opened (forcePanel
    -- from SelectTab). Aura/stat bursts on the
    -- Reputation/Skills/Pets tab used to rescan factions,
    -- skill lines or companions every 0.15s for nothing.
    if not forcePanel and not F.panelDirty then return end
    F.panelDirty = nil
    if currentTab == "reputation" then F.RefreshReputation() end
    if currentTab == "currency" then F.RefreshCurrency() end
    if currentTab == "sets" and F.RefreshSets then F.RefreshSets() end
    if currentTab == "titles" and F.RefreshTitles then
        F.RefreshTitles()
    end
    if currentTab == "skills" and F.RefreshSkills then
        F.RefreshSkills()
    end
    if currentTab == "pets" and F.RefreshPets then
        F.RefreshPets()
    end
    if currentTab == "pet" and F.RefreshActivePet then
        F.RefreshActivePet()
    end
    -- 1.4.62: a refresh that hid the hovered row
    -- (search filter, list shrink) takes its tooltip
    -- with it; a still-visible owner keeps its own.
    F.HideStaleTooltip()
end

-- The full-width Reputation, Skills, Currency and Pets views
-- replace the paperdoll: hide the doll (model, equipment
-- slots, swap arrows) and the model button row while any
-- is open,
-- instead of merely covering them with a translucent panel
-- -- the model and item icons bled through the list.
-- Title/class are children of the window anchored to the
-- doll, so they stay visible in the header. Plain frames
-- only; the secure use overlays already fade/disable via
-- SyncSecureUseButtons.
function F.UpdatePaperdollVisibility()
    local covered = (currentTab == "reputation" or
        currentTab == "skills" or
        currentTab == "currency" or
        currentTab == "pets" or
        currentTab == "pet") and F.GetDB().sidePanelOpen
    if dollFrame then
        if covered then dollFrame:Hide() else dollFrame:Show() end
    end
    if modelButtonRow then
        if covered then
            modelButtonRow:Hide()
        else
            modelButtonRow:Show()
        end
    end
end

function F.SelectTab(tab, keepSidePanel)
    if tab == "pet" and not F.HasPetTab() then
        tab = "character"
    end
    currentTab = tab
    F.GetDB().tab = tab
    if not keepSidePanel and not F.GetDB().sidePanelOpen then
        -- Explicitly opening a tab expands the side panel.
        -- The window is plain (secure use buttons are separate
        -- overlays), so resizing works in combat too.
        if F.ApplySidePanel then
            F.ApplySidePanel(true)
        end
    end
    if tab == "reputation" or tab == "skills" or
        tab == "currency" or tab == "pets" or
        tab == "pet" then
        if F.CloseSwapMenu then F.CloseSwapMenu() end
    end
    for key, panel in pairs(panels) do
        if key == tab and F.GetDB().sidePanelOpen then
            panel:Show()
        else
            panel:Hide()
        end
    end
    for key, button in pairs(tabButtons) do
        if key == tab then
            button:SetBackdropBorderColor(1, 0.82, 0.25, 1)
            button:SetBackdropColor(0.25, 0.19, 0.07, 1)
        else
            button:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
            button:SetBackdropColor(0.08, 0.06, 0.04, 1)
        end
    end
    F.UpdatePaperdollVisibility()
    if F.modelDirty and dollFrame and dollFrame:IsShown() then
        F.RefreshModel()
        F.RefreshPortraits()
    end
    F.RefreshAll(true)
    F.SyncSecureUseButtons()
    -- 1.4.62: switching to a full-width tab covers
    -- the paperdoll; an equipment tooltip hovered at
    -- that moment must not float over the list. The
    -- clicked tab button is still visible, so its
    -- own tooltip is kept.
    F.HideStaleTooltip()
end

-- Expand/collapse arrow at the top right, under the close
-- button, like Forever: ">" when the side panel (tabs +
-- stats/sets/titles/skills/pets/reputation/currency) is
-- closed and the window is narrow, "<" when it is open and
-- the window is
-- wide. State is remembered in SavedVariables.
F.ApplySidePanel = function(open)
    if not frame then return end
    F.GetDB().sidePanelOpen = open
    frame:SetWidth(open and 700 or 424)
    for _, button in pairs(tabButtons) do
        if open then button:Show() else button:Hide() end
    end
    for key, panel in pairs(panels) do
        if open and key == currentTab then
            panel:Show()
        else
            panel:Hide()
        end
    end
    -- Title, class line and model buttons are centered over
    -- the paperdoll (doll at x=12, width 400, center x=212),
    -- not over the whole window: anchoring them to the doll
    -- keeps them centered whether the side panel is expanded
    -- (700px window) or collapsed (424px). The old frame
    -- offset put them 48px right of the paperdoll center when
    -- expanded. Doll top is 58px below the frame top, hence
    -- the positive offsets for title/class.
    if titleText and classText and dollFrame then
        titleText:ClearAllPoints()
        titleText:SetPoint("TOP", dollFrame, "TOP", 0, 46)
        classText:ClearAllPoints()
        classText:SetPoint("TOP", dollFrame, "TOP", 0, 24)
    end
    if modelButtonRow and dollFrame then
        modelButtonRow:ClearAllPoints()
        modelButtonRow:SetPoint("TOP", dollFrame, "TOP", 0, -6)
    end
    if expandText then
        expandText:SetText(open and "<" or ">")
    end
    F.UpdatePaperdollVisibility()
    F.SyncSecureUseButtons()
end

function F.ToggleSidePanel()
    -- Plain window: resize works in combat too.
    F.ApplySidePanel(not F.GetDB().sidePanelOpen)
    -- 1.4.62: collapsing hides tabs/panels; only a
    -- tooltip owned by one of those (not the expand
    -- arrow just clicked) is stale.
    F.HideStaleTooltip()
end

local scrollCounter = 0
function F.CreateScrollPanel(parent, x, y, width, height)
    scrollCounter = scrollCounter + 1
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    panel:SetWidth(width)
    panel:SetHeight(height)
    F.ApplyPanelSkin(panel)
    local scroll = CreateFrame("ScrollFrame",
        "CharForeverScroll" .. scrollCounter, panel,
        "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", -28, 6)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 0)
    child:SetWidth(width - 40)
    child:SetHeight(height)
    scroll:SetScrollChild(child)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local bar = _G[self:GetName() .. "ScrollBar"]
        if bar then
            bar:SetValue(bar:GetValue() - delta * 42)
        end
    end)
    return panel, scroll, child
end

-- Equipment Sets panel: title bar, Use Equipment Manager
-- toggle, set icons, then New Set / Equip / Save / Rename /
-- Delete, like Forever.
function F.CreateSetButton(parent, text, x, y, width, onClick)
    local button = CreateFrame("Button", nil, parent)
    button:SetWidth(width)
    button:SetHeight(28)
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    button:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    button:SetBackdropColor(0.10, 0.07, 0.04, 1)
    button:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    local label = button:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    label:SetPoint("CENTER", 0, 0)
    label:SetTextColor(1, 0.82, 0.25)
    label:SetText(text)
    button.label = label
    button:SetScript("OnClick", onClick)
    button:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(1, 0.82, 0.25, 1)
    end)
    button:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    end)
    return button
end

function F.GetSetIconButton(index)
    if setIconButtons[index] then return setIconButtons[index] end
    local button = CreateFrame("Button", nil, setsChild)
    button:SetWidth(44)
    button:SetHeight(62)
    button.iconFrame = CreateFrame("Frame", nil, button)
    button.iconFrame:SetWidth(40)
    button.iconFrame:SetHeight(40)
    button.iconFrame:SetPoint("TOP", button, "TOP", 0, 0)
    button.iconFrame:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    button.iconFrame:SetBackdropColor(0.08, 0.06, 0.04, 1)
    button.iconFrame:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
    button.icon = button.iconFrame:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("TOPLEFT", 2, -2)
    button.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button.label = button:CreateFontString(nil, "OVERLAY",
        "GameFontNormalSmall")
    button.label:SetPoint("TOP", button.iconFrame, "BOTTOM", 0, -2)
    button.label:SetWidth(44)
    button.label:SetHeight(20)
    button.label:SetJustifyH("CENTER")
    button.label:SetTextColor(0.92, 0.85, 0.65)
    button:SetScript("OnClick", function(self)
        F.SetSelectedSetIndex(self.setIndex)
        F.RefreshSets()
    end)
    button:SetScript("OnEnter", function(self)
        -- 1.4.55: reuse the entry RefreshSets computed;
        -- rescanning every displayed (Blizzard) set and
        -- its item IDs on each hover was pure waste.
        local set = self.setEntry or
            F.GetDisplayedSets()[self.setIndex]
        if not set then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        if set.source == "blizzard" and
            GameTooltip.SetEquipmentSet then
            local ok = pcall(GameTooltip.SetEquipmentSet,
                GameTooltip, set.name)
            if ok then
                GameTooltip:AddLine(
                    "Blizzard Equipment Manager set.",
                    0.5, 0.5, 0.5)
                GameTooltip:AddLine(
                    "Click to select, then Equip.",
                    0.5, 0.5, 0.5)
                GameTooltip:Show()
                return
            end
        end
        GameTooltip:SetText(set.name, 1, 0.82, 0.25)
        if set.source == "blizzard" then
            local ids = F.BlizzardSetItemIDs(set.name)
            if ids then
                for slot = 1, 19 do
                    local itemID = ids[slot]
                    if itemID and itemID > 0 then
                        local name = F.ItemInfo(itemID) or
                            ("Item #" .. itemID)
                        GameTooltip:AddDoubleLine(
                            SLOT_NAMES[slot] or slot, name,
                            0.78, 0.72, 0.58, 1, 1, 1)
                    end
                end
            end
            if set.equipped then
                GameTooltip:AddLine("Currently equipped.",
                    0.2, 1, 0.2)
            end
            GameTooltip:AddLine(
                "Blizzard Equipment Manager set.",
                0.5, 0.5, 0.5)
        else
            for slot = 1, 19 do
                local link = set.items and set.items[slot]
                if link then
                    local name = F.ItemInfo(link) or
                        string.match(link, "%[(.-)%]") or link
                    GameTooltip:AddDoubleLine(
                        SLOT_NAMES[slot] or slot, name,
                        0.78, 0.72, 0.58, 1, 1, 1)
                end
            end
        end
        GameTooltip:AddLine("Click to select, then Equip.",
            0.5, 0.5, 0.5)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    setIconButtons[index] = button
    return button
end

F.RefreshSets = function()
    if not setsChild then return end
    if equipmentManagerCheck then
        local available = F.BlizzardEquipmentManagerAvailable()
        equipmentManagerCheck.check:SetText(
            F.UseEquipmentManager() and "x" or "")
        if available or F.UseEquipmentManager() then
            equipmentManagerCheck.label:SetTextColor(0.92, 0.85, 0.65)
            equipmentManagerCheck:SetAlpha(1)
        else
            equipmentManagerCheck.label:SetTextColor(0.45, 0.42, 0.36)
            equipmentManagerCheck:SetAlpha(0.65)
        end
    end
    local sets = F.GetDisplayedSets()
    local selectedIndex = F.GetSelectedSetIndex()
    if selectedIndex and not sets[selectedIndex] then
        selectedIndex = nil
        F.SetSelectedSetIndex(nil)
    end
    if not selectedIndex and #sets > 0 then
        selectedIndex = 1
        F.SetSelectedSetIndex(1)
    end
    for index, set in ipairs(sets) do
        local button = F.GetSetIconButton(index)
        button.setIndex = index
        button.setEntry = set
        local column = (index - 1) % 5
        local row = math.floor((index - 1) / 5)
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", setsChild, "TOPLEFT",
            6 + column * 46, -8 - row * 66)
        button.icon:SetTexture(set.icon or
            "Interface\\Icons\\INV_Chest_Chain_04")
        button.label:SetText(set.name)
        if index == selectedIndex then
            button.iconFrame:SetBackdropBorderColor(1, 0.82, 0.25, 1)
            button.iconFrame:SetBackdropColor(0.25, 0.19, 0.07, 1)
            button.label:SetTextColor(1, 0.82, 0.25)
        elseif set.equipped then
            button.iconFrame:SetBackdropBorderColor(0.2, 0.8, 0.2, 1)
            button.iconFrame:SetBackdropColor(0.06, 0.14, 0.06, 1)
            button.label:SetTextColor(0.65, 1, 0.65)
        else
            button.iconFrame:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
            button.iconFrame:SetBackdropColor(0.08, 0.06, 0.04, 1)
            button.label:SetTextColor(0.92, 0.85, 0.65)
        end
        button:Show()
    end
    for index = #sets + 1, #setIconButtons do
        setIconButtons[index]:Hide()
    end
    local rows = math.ceil(#sets / 5)
    setsChild:SetHeight(math.max(212, rows * 66 + 16))
    if setsEmptyText then
        if #sets == 0 then
            if F.UseEquipmentManager() then
                if F.BlizzardEquipmentManagerAvailable() then
                    setsEmptyText:SetText(
                        "No Blizzard equipment sets yet. " ..
                        "Equip your gear, then click New Set " ..
                        "to save it in the Equipment Manager.")
                else
                    setsEmptyText:SetText(
                        "Blizzard Equipment Manager is not " ..
                        "available on this client. Uncheck " ..
                        "Use Equipment Manager to use " ..
                        "CharForever sets.")
                end
            else
                setsEmptyText:SetText(
                    "No equipment sets yet. Equip your " ..
                    "gear, then click New Set to save it.")
            end
            setsEmptyText:Show()
        else
            setsEmptyText:Hide()
        end
    end
    if selectedSetText then
        local set = selectedIndex and sets[selectedIndex]
        if set then
            local count
            if set.source == "blizzard" then
                count = set.numItems or
                    F.BlizzardSetItemCount(set.name)
            else
                count = 0
                for slot = 1, 19 do
                    if set.items and set.items[slot] then
                        count = count + 1
                    end
                end
            end
            local suffix = ""
            if count then
                suffix = "  (" .. count .. " items)"
            end
            if set.source == "blizzard" then
                suffix = suffix .. " - Blizzard"
                if set.equipped then
                    suffix = suffix .. ", equipped"
                end
            end
            selectedSetText:SetText(set.name .. suffix)
        else
            selectedSetText:SetText("No set selected")
        end
    end
end

function F.CreateSetsPanel(parent)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 424, -80)
    panel:SetWidth(264)
    panel:SetHeight(428)
    F.ApplyPanelSkin(panel)

    -- Title bar across the top of the panel, like Forever.
    local titleBar = CreateFrame("Frame", nil, panel)
    titleBar:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -6)
    titleBar:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6, -6)
    titleBar:SetHeight(34)
    titleBar:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    titleBar:SetBackdropColor(0.16, 0.11, 0.06, 1)
    titleBar:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    local titleIcon = titleBar:CreateTexture(nil, "ARTWORK")
    titleIcon:SetWidth(24)
    titleIcon:SetHeight(24)
    titleIcon:SetPoint("LEFT", titleBar, "LEFT", 8, 0)
    titleIcon:SetTexture(
        "Interface\\PaperDollInfoFrame\\UI-GearManager-Button")
    titleIcon:SetTexCoord(0, 1, 0, 1)
    local title = titleBar:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    title:SetPoint("CENTER", titleBar, "CENTER", 10, 0)
    title:SetJustifyH("CENTER")
    title:SetTextColor(1, 0.82, 0.25)
    title:SetText("Equipment Sets")

    -- Use Equipment Manager toggle: on = Blizzard sets,
    -- off = CharForever's own SavedVariables sets.
    equipmentManagerCheck = CreateFrame("Button", nil, panel)
    equipmentManagerCheck:SetWidth(232)
    equipmentManagerCheck:SetHeight(24)
    equipmentManagerCheck:SetPoint("TOPLEFT", panel, "TOPLEFT",
        16, -44)
    local checkBox = CreateFrame("Frame", nil,
        equipmentManagerCheck)
    checkBox:SetWidth(18)
    checkBox:SetHeight(18)
    checkBox:SetPoint("LEFT", equipmentManagerCheck, "LEFT", 0, 0)
    checkBox:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    checkBox:SetBackdropColor(0.08, 0.06, 0.04, 1)
    checkBox:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    equipmentManagerCheck.check = checkBox:CreateFontString(nil,
        "OVERLAY", "GameFontNormal")
    equipmentManagerCheck.check:SetPoint("CENTER", checkBox,
        "CENTER", 0, 1)
    equipmentManagerCheck.check:SetTextColor(0.2, 1, 0.2)
    equipmentManagerCheck.label =
        equipmentManagerCheck:CreateFontString(nil, "OVERLAY",
            "GameFontNormal")
    equipmentManagerCheck.label:SetPoint("LEFT", checkBox, "RIGHT",
        8, 0)
    equipmentManagerCheck.label:SetText("Use Equipment Manager")
    equipmentManagerCheck.label:SetTextColor(0.92, 0.85, 0.65)
    equipmentManagerCheck:SetScript("OnClick", function()
        local db = F.GetDB()
        if not db.useEquipmentManager and
            not F.BlizzardEquipmentManagerAvailable() then
            F.Print("Blizzard Equipment Manager is not " ..
                "available on this client.")
            return
        end
        db.useEquipmentManager = not db.useEquipmentManager
        if db.useEquipmentManager and not InCombatLockdown() and
            type(SetCVar) == "function" then
            pcall(SetCVar, "equipmentManager", "1")
        end
        F.RefreshSets()
    end)
    equipmentManagerCheck:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("Use Equipment Manager", 1, 0.82, 0.25)
        GameTooltip:AddLine(
            "This allows you to save sets of equipment. " ..
            "Checked: this panel uses Blizzard's Equipment " ..
            "Manager sets. Unchecked: it uses CharForever's " ..
            "own sets.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    equipmentManagerCheck:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    local scroll = CreateFrame("ScrollFrame", "CharForeverSetsScroll",
        panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -74)
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -28, 148)
    setsChild = CreateFrame("Frame", nil, scroll)
    setsChild:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 0)
    setsChild:SetWidth(224)
    setsChild:SetHeight(212)
    scroll:SetScrollChild(setsChild)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local bar = _G[self:GetName() .. "ScrollBar"]
        if bar then bar:SetValue(bar:GetValue() - delta * 66) end
    end)

    setsEmptyText = panel:CreateFontString(nil, "OVERLAY",
        "GameFontHighlightSmall")
    setsEmptyText:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -86)
    setsEmptyText:SetWidth(220)
    setsEmptyText:SetJustifyH("LEFT")
    setsEmptyText:SetTextColor(0.78, 0.72, 0.58)
    setsEmptyText:SetText("No equipment sets yet. Equip your " ..
        "gear, then click New Set to save it.")

    selectedSetText = panel:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    selectedSetText:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 16, 132)
    selectedSetText:SetWidth(232)
    selectedSetText:SetJustifyH("CENTER")
    selectedSetText:SetTextColor(1, 0.82, 0.25)

    local newButton = F.CreateSetButton(panel, "+  New Set",
        16, -316, 232, function()
            F.ShowSetIconPicker()
        end)
    newButton.label:SetTextColor(0.2, 1, 0.2)

    F.CreateSetButton(panel, "Equip", 16, -352, 112, function()
        F.EquipSelectedSet()
    end)
    F.CreateSetButton(panel, "Save", 136, -352, 112, function()
        F.SaveSelectedSet()
    end)
    F.CreateSetButton(panel, "Rename", 16, -388, 112, function()
        if F.GetSelectedDisplayedSet() then
            StaticPopup_Show("CHARFOREVER_RENAME_SET")
        else
            F.Print("Select an equipment set first.")
        end
    end)
    F.CreateSetButton(panel, "Delete", 136, -388, 112, function()
        local set = F.GetSelectedDisplayedSet()
        if set then
            StaticPopup_Show("CHARFOREVER_DELETE_SET", set.name)
        else
            F.Print("Select an equipment set first.")
        end
    end)
    return panel
end



-- Set icon picker ------------------------------------------------
-- New Set popup like the Blizzard Gear Manager: set name
-- (16 characters max), a scrollable icon grid, the current
-- selection previewed at the top right, and Ok/Cancel.
-- Icons come from GetEquipmentSetIconInfo when the client
-- provides it, then the macro icon list, then a curated
-- fallback list. Every API call is guarded.

local SET_ICON_FALLBACK = {
    "INV_Misc_QuestionMark", "INV_Chest_Chain_04",
    "INV_Helmet_03", "INV_Shoulder_05", "INV_Gauntlets_04",
    "INV_Belt_03", "INV_Pants_04", "INV_Boots_01",
    "INV_Bracer_02", "INV_Misc_Cape_02", "INV_Jewelry_Necklace_01",
    "INV_Jewelry_Ring_03", "INV_Jewelry_TrinketPVP_01",
    "INV_Sword_04", "INV_Axe_09", "INV_Mace_01",
    "INV_Staff_13", "INV_Wand_01", "INV_Weapon_Bow_07",
    "INV_Weapon_Rifle_01", "INV_Shield_04", "INV_Misc_Orb_01",
    "INV_Misc_Bag_08", "INV_Misc_Coin_01", "INV_Misc_Gem_Diamond_01",
    "INV_Potion_51", "INV_Drink_05", "INV_Misc_Food_11",
    "INV_Misc_Bandage_01", "INV_Scroll_03", "INV_Misc_Book_09",
    "INV_Misc_Key_03", "INV_Misc_Gear_01", "INV_Misc_Wrench_01",
    "Spell_Holy_SealOfProtection", "Spell_Fire_FlameBolt",
    "Spell_Frost_FrostBolt02", "Spell_Shadow_ShadowBolt",
    "Spell_Nature_Lightning", "Spell_Holy_Heal",
    "Ability_Warrior_Charge", "Ability_Rogue_Stealth",
    "Ability_Hunter_BeastCall", "Ability_Druid_CatForm",
    "Spell_DeathKnight_FrostPresence", "INV_Misc_Head_Dragon_01",
    "Achievement_BG_winAB", "Achievement_Arena_2v2_7",
    "INV_BannerPVP_01", "INV_BannerPVP_02",
}

local setIconList
local pickerFrame, pickerNameBox, pickerPreview
local pickerPreviewLabel, pickerCategoryButton
local pickerScrollBar
local pickerButtons = {}
local pickerCategory = "all"
local pickerScrollRow = 0
local pickerSelectedTexture, pickerSelectedIndex
local pickerRestoreTimer, pickerRestoreAt
local PICKER_COLS, PICKER_ROWS = 10, 8

function F.BuildSetIconList()
    if setIconList then return setIconList end
    local icons, seen = {}, {}
    local function AddIcon(texture, index)
        if texture == nil or texture == "" then return end
        local normalized = F.NormalizeSetIcon(texture)
        local key = F.TextureBaseName(normalized) or
            tostring(normalized)
        if seen[key] then return end
        seen[key] = true
        table.insert(icons, {
            texture = normalized,
            index = index,
            base = key,
        })
    end
    local count
    if type(GetNumMacroIcons) == "function" then
        local ok, value = pcall(GetNumMacroIcons)
        if ok then count = tonumber(value) end
    end
    if count and count > 2000 then count = 2000 end
    if count and type(GetEquipmentSetIconInfo) == "function" then
        for index = 1, count do
            local ok, texture =
                pcall(GetEquipmentSetIconInfo, index)
            if ok then AddIcon(texture, index) end
        end
    end
    if #icons < 10 and count and
        type(GetMacroIconInfo) == "function" then
        icons, seen = {}, {}
        for index = 1, count do
            local ok, texture = pcall(GetMacroIconInfo, index)
            if ok then AddIcon(texture, index) end
        end
    end
    if #icons < 10 then
        icons, seen = {}, {}
        for _, name in ipairs(SET_ICON_FALLBACK) do
            AddIcon(name, nil)
        end
    end
    setIconList = icons
    return icons
end

function F.PickerFilteredIcons()
    -- 1.4.45: category filter cached; grid refresh runs
    -- on hover-leave/scroll/click and re-filtered up to
    -- ~2000 icons each time.
    if F.pickerFilteredCache and
        F.pickerFilteredCategory == pickerCategory then
        return F.pickerFilteredCache
    end
    local filtered = {}
    for _, entry in ipairs(F.BuildSetIconList()) do
        local base = entry.base or ""
        local show = pickerCategory == "all" or
            (pickerCategory == "equipment" and
                string.sub(base, 1, 4) == "inv_") or
            (pickerCategory == "abilities" and
                (string.sub(base, 1, 6) == "spell_" or
                    string.sub(base, 1, 8) == "ability_")) or
            (pickerCategory == "other" and
                string.sub(base, 1, 4) ~= "inv_" and
                string.sub(base, 1, 6) ~= "spell_" and
                string.sub(base, 1, 8) ~= "ability_")
        if show then table.insert(filtered, entry) end
    end
    F.pickerFilteredCache = filtered
    F.pickerFilteredCategory = pickerCategory
    return filtered
end

function F.RefreshPickerPreview()
    if not pickerPreview then return end
    pickerPreview:SetTexture(pickerSelectedTexture or
        "Interface\\Icons\\INV_Misc_QuestionMark")
    pickerPreview:SetTexCoord(0.08, 0.92, 0.08, 0.92)
end

function F.RefreshPickerGrid()
    if not pickerFrame or not pickerButtons then return end
    local icons = F.PickerFilteredIcons()
    local rows = math.ceil(#icons / PICKER_COLS)
    local maxRow = math.max(0, rows - PICKER_ROWS)
    if pickerScrollRow > maxRow then pickerScrollRow = maxRow end
    if pickerScrollRow < 0 then pickerScrollRow = 0 end
    if pickerScrollBar then
        pickerScrollBar:SetMinMaxValues(0, maxRow)
        pickerScrollBar:SetValue(pickerScrollRow)
        if maxRow > 0 then
            pickerScrollBar:Show()
        else
            pickerScrollBar:Hide()
        end
    end
    for slot = 1, PICKER_COLS * PICKER_ROWS do
        local button = pickerButtons[slot]
        local entry = icons[pickerScrollRow * PICKER_COLS + slot]
        if button and entry then
            button.entry = entry
            button.icon:SetTexture(entry.texture)
            button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            if entry.texture == pickerSelectedTexture then
                button:SetBackdropBorderColor(1, 0.82, 0.25, 1)
                button:SetBackdropColor(0.25, 0.19, 0.07, 1)
            else
                button:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
                button:SetBackdropColor(0.08, 0.06, 0.04, 1)
            end
            button:Show()
        elseif button then
            button.entry = nil
            button:Hide()
        end
    end
    F.RefreshPickerPreview()
end

function F.CreateSetIconPicker()
    if pickerFrame then return pickerFrame end
    local picker = CreateFrame("Frame",
        "CharForeverSetIconPicker", UIParent)
    pickerFrame = picker
    picker:SetWidth(448)
    picker:SetHeight(540)
    picker:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    picker:SetFrameStrata("DIALOG")
    picker:SetToplevel(true)
    picker:SetMovable(true)
    picker:EnableMouse(true)
    picker:RegisterForDrag("LeftButton")
    picker:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    picker:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
    end)
    F.ApplyWindowSkin(picker)
    if UISpecialFrames then
        table.insert(UISpecialFrames, "CharForeverSetIconPicker")
    end

    local title = picker:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    title:SetPoint("TOP", picker, "TOP", 0, -14)
    title:SetTextColor(1, 0.82, 0.25)
    title:SetText("New Equipment Set")

    F.CreateCloseButton(picker, function() picker:Hide() end)

    local nameLabel = picker:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    nameLabel:SetPoint("TOPLEFT", picker, "TOPLEFT", 16, -46)
    nameLabel:SetTextColor(0.92, 0.85, 0.65)
    nameLabel:SetText("Set name (16 characters max):")

    pickerPreviewLabel = picker:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    pickerPreviewLabel:SetPoint("TOPRIGHT", picker, "TOPRIGHT",
        -64, -42)
    pickerPreviewLabel:SetJustifyH("RIGHT")
    pickerPreviewLabel:SetTextColor(1, 0.82, 0.25)
    pickerPreviewLabel:SetText("Current selection\n" ..
        "Click an icon in the list")

    local previewFrame = CreateFrame("Frame", nil, picker)
    previewFrame:SetWidth(44)
    previewFrame:SetHeight(44)
    previewFrame:SetPoint("TOPRIGHT", picker, "TOPRIGHT", -14, -40)
    previewFrame:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    previewFrame:SetBackdropColor(0.08, 0.06, 0.04, 1)
    previewFrame:SetBackdropBorderColor(1, 0.82, 0.25, 1)
    pickerPreview = previewFrame:CreateTexture(nil, "ARTWORK")
    pickerPreview:SetPoint("TOPLEFT", 2, -2)
    pickerPreview:SetPoint("BOTTOMRIGHT", -2, 2)

    pickerNameBox = CreateFrame("EditBox", nil, picker)
    pickerNameBox:SetWidth(252)
    pickerNameBox:SetHeight(28)
    pickerNameBox:SetPoint("TOPLEFT", picker, "TOPLEFT", 16, -68)
    pickerNameBox:SetAutoFocus(false)
    pickerNameBox:SetMaxLetters(16)
    pickerNameBox:SetFontObject(GameFontHighlight)
    pickerNameBox:SetTextInsets(8, 8, 0, 0)
    pickerNameBox:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    pickerNameBox:SetBackdropColor(0.03, 0.025, 0.02, 1)
    pickerNameBox:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    pickerNameBox:SetScript("OnEnterPressed", function()
        picker:Accept()
    end)
    pickerNameBox:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        picker:Hide()
    end)

    local selectLabel = picker:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    selectLabel:SetPoint("TOPLEFT", picker, "TOPLEFT", 16, -112)
    selectLabel:SetTextColor(0.92, 0.85, 0.65)
    selectLabel:SetText("Select an icon:")

    pickerCategoryButton = F.CreateSetButton(picker, "All icons",
        300, -104, 132, function()
            if pickerCategory == "all" then
                pickerCategory = "equipment"
                pickerCategoryButton.label:SetText("Equipment")
            elseif pickerCategory == "equipment" then
                pickerCategory = "abilities"
                pickerCategoryButton.label:SetText("Abilities")
            elseif pickerCategory == "abilities" then
                pickerCategory = "other"
                pickerCategoryButton.label:SetText("Other icons")
            else
                pickerCategory = "all"
                pickerCategoryButton.label:SetText("All icons")
            end
            pickerScrollRow = 0
            F.RefreshPickerGrid()
        end)

    local grid = CreateFrame("Frame", nil, picker)
    grid:SetPoint("TOPLEFT", picker, "TOPLEFT", 12, -140)
    grid:SetWidth(424)
    grid:SetHeight(332)
    F.ApplyPanelSkin(grid)
    grid:EnableMouseWheel(true)
    grid:SetScript("OnMouseWheel", function(_, delta)
        pickerScrollRow = pickerScrollRow - delta
        F.RefreshPickerGrid()
    end)

    if not pickerButtons then pickerButtons = {} end
    for slot = 1, PICKER_COLS * PICKER_ROWS do
        local column = (slot - 1) % PICKER_COLS
        local row = math.floor((slot - 1) / PICKER_COLS)
        local button = CreateFrame("Button", nil, grid)
        button:SetWidth(36)
        button:SetHeight(36)
        button:SetPoint("TOPLEFT", grid, "TOPLEFT",
            8 + column * 40, -8 - row * 40)
        button:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 8,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        button:SetBackdropColor(0.08, 0.06, 0.04, 1)
        button:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
        button.icon = button:CreateTexture(nil, "ARTWORK")
        button.icon:SetPoint("TOPLEFT", 2, -2)
        button.icon:SetPoint("BOTTOMRIGHT", -2, 2)
        button:SetScript("OnClick", function(self)
            if not self.entry then return end
            pickerSelectedTexture = self.entry.texture
            pickerSelectedIndex = self.entry.index
            F.RefreshPickerGrid()
        end)
        button:SetScript("OnEnter", function(self)
            if self.entry and self.entry.texture ~=
                pickerSelectedTexture then
                self:SetBackdropBorderColor(0.92, 0.85, 0.65, 1)
            end
        end)
        button:SetScript("OnLeave", function(self)
            -- 1.4.55: recolor this button only; leaving
            -- an icon used to rebuild all 80 grid buttons.
            if self.entry and self.entry.texture ==
                pickerSelectedTexture then
                self:SetBackdropBorderColor(1, 0.82, 0.25, 1)
                self:SetBackdropColor(0.25, 0.19, 0.07, 1)
            else
                self:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
                self:SetBackdropColor(0.08, 0.06, 0.04, 1)
            end
        end)
        pickerButtons[slot] = button
    end

    pickerScrollBar = CreateFrame("Slider", nil, grid)
    pickerScrollBar:SetOrientation("VERTICAL")
    pickerScrollBar:SetWidth(16)
    pickerScrollBar:SetHeight(316)
    pickerScrollBar:SetPoint("TOPRIGHT", grid, "TOPRIGHT", -4, -8)
    pickerScrollBar:SetMinMaxValues(0, 0)
    pickerScrollBar:SetValueStep(1)
    pickerScrollBar:SetThumbTexture(
        "Interface\\Buttons\\UI-ScrollBar-Knob")
    pickerScrollBar:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        tile = true, tileSize = 16,
        insets = { left = 4, right = 4, top = 0, bottom = 0 },
    })
    pickerScrollBar:SetBackdropColor(0.10, 0.07, 0.04, 0.8)
    pickerScrollBar:SetScript("OnValueChanged", function(_, value)
        local row = math.floor(value + 0.5)
        if row ~= pickerScrollRow then
            pickerScrollRow = row
            F.RefreshPickerGrid()
        end
    end)

    function picker:Accept()
        local name = pickerNameBox:GetText() or ""
        picker:Hide()
        F.CreateNewSet(name, pickerSelectedTexture,
            pickerSelectedIndex)
    end

    F.CreateSetButton(picker, "Ok", 228, -492, 96, function()
        picker:Accept()
    end)
    local cancel = F.CreateSetButton(picker, "Cancel",
        336, -492, 96, function()
            picker:Hide()
        end)
    cancel.label:SetTextColor(1, 0.35, 0.3)

    -- While the picker is open, Esc should cancel only the
    -- picker, not also close the character window behind it.
    -- The main frame goes back into UISpecialFrames a moment
    -- after the picker hides, so the same Esc press that
    -- closed the picker cannot then close the main window.
    pickerRestoreTimer = CreateFrame("Frame", nil, UIParent)
    pickerRestoreTimer:SetWidth(1)
    pickerRestoreTimer:SetHeight(1)
    pickerRestoreTimer:SetAlpha(0)
    pickerRestoreTimer:EnableMouse(false)
    pickerRestoreTimer:SetScript("OnUpdate", function(self)
        if not pickerRestoreAt or GetTime() < pickerRestoreAt then
            return
        end
        pickerRestoreAt = nil
        self:Hide()
        local swapMenuFrame = _G["CharForeverSwapMenu"]
        if UISpecialFrames and not pickerFrame:IsShown() and
            not (swapMenuFrame and swapMenuFrame:IsShown()) then
            local found = false
            for _, name in ipairs(UISpecialFrames) do
                if name == "CharForeverFrame" then
                    found = true
                    break
                end
            end
            if not found then
                table.insert(UISpecialFrames, "CharForeverFrame")
            end
        end
    end)
    pickerRestoreTimer:Hide()
    picker:SetScript("OnShow", function()
        pickerRestoreAt = nil
        if pickerRestoreTimer then pickerRestoreTimer:Hide() end
        if UISpecialFrames then
            for index = #UISpecialFrames, 1, -1 do
                if UISpecialFrames[index] == "CharForeverFrame" then
                    table.remove(UISpecialFrames, index)
                end
            end
        end
    end)
    picker:SetScript("OnHide", function()
        -- 1.4.62: no picker-owned tooltip outlives it.
        F.HideStaleTooltip()
        if pickerNameBox then pickerNameBox:ClearFocus() end
        pickerRestoreAt = GetTime() + 0.2
        if pickerRestoreTimer then pickerRestoreTimer:Show() end
    end)
    picker:Hide()
    return picker
end

F.ShowSetIconPicker = function()
    local picker = F.CreateSetIconPicker()
    pickerCategory = "all"
    if pickerCategoryButton then
        pickerCategoryButton.label:SetText("All icons")
    end
    pickerScrollRow = 0
    -- Start from the worn gear icon, like before, and
    -- highlight it in the grid when it is in the list.
    pickerSelectedTexture = F.PreferredSetIconTexture()
    pickerSelectedIndex = nil
    local wanted = F.TextureBaseName(pickerSelectedTexture)
    for index, entry in ipairs(F.BuildSetIconList()) do
        if entry.base == wanted then
            pickerSelectedTexture = entry.texture
            pickerSelectedIndex = entry.index
            pickerScrollRow = math.max(0,
                math.floor((index - 1) / PICKER_COLS) - 2)
            break
        end
    end
    pickerNameBox:SetText("Set " .. (#F.GetDisplayedSets() + 1))
    pickerNameBox:HighlightText()
    picker:Show()
    pickerNameBox:SetFocus()
    F.RefreshPickerGrid()
end


-- Titles ---------------------------------------------------
-- Known character titles, like the default Titles tab:
-- click a title to wear it, None clears it. All title APIs
-- are guarded; IsTitleKnown returns 1/0 on 3.3.5 (0 is
-- truthy in Lua, so it is checked explicitly).

function F.CurrentTitleID()
    if type(GetCurrentTitle) ~= "function" then return -1 end
    local ok, id = pcall(GetCurrentTitle)
    id = ok and tonumber(id) or -1
    if not id or id == 0 then return -1 end
    return id
end

function F.FormatTitleName(titleID)
    if not titleID or titleID <= 0 then return "None" end
    if type(GetTitleName) ~= "function" then return nil end
    local ok, name = pcall(GetTitleName, titleID)
    if not ok or type(name) ~= "string" or name == "" then
        return nil
    end
    local playerName = UnitName("player") or ""
    name = string.gsub(name, "%%s", function()
        return playerName
    end)
    return string.trim(name)
end

function F.GetKnownTitles()
    -- 1.4.55: cached until KNOWN_TITLES_UPDATE (event
    -- handler clears F.knownTitlesCache); the scan walks
    -- every title ID with pcall and ran on each refresh.
    if F.knownTitlesCache then
        return F.knownTitlesCache
    end
    local titles = {}
    if type(GetNumTitles) ~= "function" or
        type(IsTitleKnown) ~= "function" or
        type(GetTitleName) ~= "function" then
        return titles
    end
    local ok, maxID = pcall(GetNumTitles)
    maxID = ok and tonumber(maxID) or 0
    if not maxID or maxID < 0 then maxID = 0 end
    if maxID > 500 then maxID = 500 end
    for titleID = 1, maxID do
        local knownOk, known = pcall(IsTitleKnown, titleID)
        if knownOk and (known == true or known == 1) then
            local name = F.FormatTitleName(titleID)
            if name and name ~= "None" then
                table.insert(titles,
                    { id = titleID, name = name })
            end
        end
    end
    table.sort(titles, function(a, b)
        local aName = string.lower(a.name)
        local bName = string.lower(b.name)
        if aName == bName then return a.id < b.id end
        return aName < bName
    end)
    -- Do not cache a not-yet-loaded title list.
    if maxID and maxID > 0 then
        F.knownTitlesCache = titles
    end
    return titles
end

function F.GetTitleRow(index)
    if titleRows[index] then return titleRows[index] end
    local button = CreateFrame("Button", nil, titlesChild)
    button:SetWidth(212)
    button:SetHeight(28)
    button:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    button:SetBackdropColor(0.08, 0.06, 0.04, 1)
    button:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
    button.label = button:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    button.label:SetPoint("LEFT", button, "LEFT", 10, 0)
    button.label:SetWidth(150)
    button.label:SetJustifyH("LEFT")
    button.label:SetTextColor(0.92, 0.85, 0.65)
    button.tag = button:CreateFontString(nil, "OVERLAY",
        "GameFontNormalSmall")
    button.tag:SetPoint("RIGHT", button, "RIGHT", -10, 0)
    button.tag:SetJustifyH("RIGHT")
    button.tag:SetTextColor(0.2, 1, 0.2)
    button:SetScript("OnClick", function(self)
        if InCombatLockdown() then
            F.Print("Titles cannot be changed in combat.")
            return
        end
        if type(SetCurrentTitle) ~= "function" then
            F.Print("Titles are not available on this client.")
            return
        end
        local ok = pcall(SetCurrentTitle, self.titleID)
        if not ok then
            F.Print("Could not set that title.")
            return
        end
        if self.titleID and self.titleID > 0 then
            F.Print("Title set: " .. self.titleName)
        else
            F.Print("Title cleared.")
        end
        F.RefreshTitles()
        F.RefreshHeader()
    end)
    button:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(1, 0.82, 0.25, 1)
    end)
    button:SetScript("OnLeave", function(self)
        -- 1.4.55: recolor only; leaving a title row used
        -- to rescan every known title (RefreshTitles).
        if self.isCurrent then
            self:SetBackdropBorderColor(1, 0.82, 0.25, 1)
            self:SetBackdropColor(0.25, 0.19, 0.07, 1)
        else
            self:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
            self:SetBackdropColor(0.08, 0.06, 0.04, 1)
        end
    end)
    titleRows[index] = button
    return button
end

F.RefreshTitles = function()
    if not titlesChild then return end
    local known = F.GetKnownTitles()
    local currentID = F.CurrentTitleID()
    local entries = { { id = -1, name = "None" } }
    for _, title in ipairs(known) do
        table.insert(entries, title)
    end
    for index, entry in ipairs(entries) do
        local button = F.GetTitleRow(index)
        button.titleID = entry.id
        button.titleName = entry.name
        button.isCurrent = entry.id == currentID
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", titlesChild, "TOPLEFT",
            6, -8 - (index - 1) * 32)
        button.label:SetText(entry.name)
        if entry.id == currentID then
            button:SetBackdropBorderColor(1, 0.82, 0.25, 1)
            button:SetBackdropColor(0.25, 0.19, 0.07, 1)
            button.label:SetTextColor(1, 0.82, 0.25)
            button.tag:SetText("Current")
        else
            button:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
            button:SetBackdropColor(0.08, 0.06, 0.04, 1)
            button.label:SetTextColor(0.92, 0.85, 0.65)
            button.tag:SetText("")
        end
        button:Show()
    end
    for index = #entries + 1, #titleRows do
        titleRows[index]:Hide()
    end
    titlesChild:SetHeight(math.max(300, #entries * 32 + 16))
    if titlesEmptyText then
        if #known == 0 then titlesEmptyText:Show()
        else titlesEmptyText:Hide() end
    end
    if currentTitleText then
        local currentName = F.FormatTitleName(currentID) or "None"
        currentTitleText:SetText("Current: " .. currentName ..
            "  (" .. #known .. " known)")
    end
end

function F.CreateTitlesPanel(parent)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 424, -80)
    panel:SetWidth(264)
    panel:SetHeight(428)
    F.ApplyPanelSkin(panel)

    local titleBar = CreateFrame("Frame", nil, panel)
    titleBar:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -6)
    titleBar:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6, -6)
    titleBar:SetHeight(34)
    titleBar:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    titleBar:SetBackdropColor(0.16, 0.11, 0.06, 1)
    titleBar:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    local titleIcon = titleBar:CreateTexture(nil, "ARTWORK")
    titleIcon:SetWidth(24)
    titleIcon:SetHeight(24)
    titleIcon:SetPoint("LEFT", titleBar, "LEFT", 8, 0)
    titleIcon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
    titleIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local title = titleBar:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    title:SetPoint("CENTER", titleBar, "CENTER", 10, 0)
    title:SetJustifyH("CENTER")
    title:SetTextColor(1, 0.82, 0.25)
    title:SetText("Titles")

    currentTitleText = panel:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    currentTitleText:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -48)
    currentTitleText:SetWidth(232)
    currentTitleText:SetJustifyH("CENTER")
    currentTitleText:SetTextColor(1, 0.82, 0.25)

    local scroll = CreateFrame("ScrollFrame",
        "CharForeverTitlesScroll", panel,
        "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -74)
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -28, 12)
    titlesChild = CreateFrame("Frame", nil, scroll)
    titlesChild:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 0)
    titlesChild:SetWidth(224)
    titlesChild:SetHeight(300)
    scroll:SetScrollChild(titlesChild)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local bar = _G[self:GetName() .. "ScrollBar"]
        if bar then bar:SetValue(bar:GetValue() - delta * 64) end
    end)

    titlesEmptyText = panel:CreateFontString(nil, "OVERLAY",
        "GameFontHighlightSmall")
    titlesEmptyText:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -118)
    titlesEmptyText:SetWidth(220)
    titlesEmptyText:SetJustifyH("LEFT")
    titlesEmptyText:SetTextColor(0.78, 0.72, 0.58)
    titlesEmptyText:SetText("No titles earned yet.")
    return panel
end

-- Skills / Pets --------------------------------------------
-- Skills lists every skill line from the default Skills tab
-- (professions, secondary skills, weapon skills, class skills
-- and languages) in the reference layout: grouped list with
-- rank pills on the left, selected skill detail on the
-- right. Pets & Mounts is a full-width Collections view
-- in the retail / WoW Forever style (1.4.41): Pets and
-- Mounts tabs with counts and a name search over an icon
-- grid on the left, a large 3D preview of the selected
-- companion/mount on the right. Hovering only shows the
-- tooltip; a plain click selects/previews without
-- summoning, and summoning/dismissing happens only on
-- double-click, the Summon/Dismiss button or Random,
-- never from search, tab switches, hover or timers.
-- Drag an icon to
-- put it on an action bar. All 3.3.5 APIs are guarded.

local skillRows = {}
local skillsChild
local petButtons, petHeaders = {}, {}
local petsChild, petsSummaryText

function F.CreateSideListPanel(parent, titleTextValue, icon,
    scrollName, scrollTop)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 424, -80)
    panel:SetWidth(264)
    panel:SetHeight(428)
    F.ApplyPanelSkin(panel)

    local titleBar = CreateFrame("Frame", nil, panel)
    titleBar:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -6)
    titleBar:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6, -6)
    titleBar:SetHeight(34)
    titleBar:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    titleBar:SetBackdropColor(0.16, 0.11, 0.06, 1)
    titleBar:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    local titleIcon = titleBar:CreateTexture(nil, "ARTWORK")
    titleIcon:SetWidth(24)
    titleIcon:SetHeight(24)
    titleIcon:SetPoint("LEFT", titleBar, "LEFT", 8, 0)
    titleIcon:SetTexture(icon)
    titleIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local title = titleBar:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    title:SetPoint("CENTER", titleBar, "CENTER", 10, 0)
    title:SetJustifyH("CENTER")
    title:SetTextColor(1, 0.82, 0.25)
    title:SetText(titleTextValue)

    local summary = panel:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    summary:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -44)
    summary:SetWidth(232)
    summary:SetHeight(30)
    summary:SetJustifyH("CENTER")
    summary:SetJustifyV("TOP")
    summary:SetTextColor(1, 0.82, 0.25)

    local scroll = CreateFrame("ScrollFrame", scrollName, panel,
        "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, scrollTop)
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -28, 12)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 0)
    child:SetWidth(224)
    child:SetHeight(300)
    scroll:SetScrollChild(child)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local bar = _G[self:GetName() .. "ScrollBar"]
        if bar then bar:SetValue(bar:GetValue() - delta * 64) end
    end)
    return panel, child, summary
end

function F.SkillRankTitle(maxRank, headerName)
    if not headerName or
        not (string.find(headerName, "Profession", 1, true) or
            string.find(headerName, "Profiss", 1, true) or
            string.find(headerName, "Secondary", 1, true) or
            string.find(headerName, "Secund", 1, true)) then
        return nil
    end
    if maxRank >= 450 then return "Grand Master" end
    if maxRank >= 375 then return "Master" end
    if maxRank >= 300 then return "Artisan" end
    if maxRank >= 225 then return "Expert" end
    if maxRank >= 150 then return "Journeyman" end
    if maxRank >= 75 then return "Apprentice" end
    return nil
end

function F.GetSkillRow(index)
    if skillRows[index] then return skillRows[index] end
    local row = CreateFrame("Button", nil, skillsChild)
    row:SetWidth(368)
    row:SetHeight(32)
    row:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    row.label = row:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    row.label:SetPoint("LEFT", row, "LEFT", 18, 0)
    row.label:SetWidth(190)
    row.label:SetHeight(18)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)

    -- Rank pill on the right of the row, like the reference
    -- window: dark track, blue fill for progress toward the
    -- max rank, "rank / max" centered over it.
    row.pill = CreateFrame("Frame", nil, row)
    row.pill:SetWidth(150)
    row.pill:SetHeight(20)
    row.pill:SetPoint("RIGHT", row, "RIGHT", -8, 0)
    row.pill:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    row.pill:SetBackdropColor(0.02, 0.02, 0.02, 1)
    row.pill:SetBackdropBorderColor(0.45, 0.42, 0.36, 1)
    row.pillFill = row.pill:CreateTexture(nil, "ARTWORK")
    row.pillFill:SetPoint("TOPLEFT", row.pill, "TOPLEFT", 2, -2)
    row.pillFill:SetHeight(16)
    row.pillFill:SetWidth(1)
    row.pillFill:SetTexture(
        "Interface\\Tooltips\\UI-Tooltip-Background")
    row.pillText = row.pill:CreateFontString(nil, "OVERLAY",
        "GameFontHighlightSmall")
    row.pillText:SetPoint("CENTER", row.pill, "CENTER", 0, 0)
    row.pillText:SetJustifyH("CENTER")
    row.pillText:SetShadowColor(0, 0, 0, 1)
    row.pillText:SetShadowOffset(1, -1)

    -- Expand/collapse control for group headers, at the far
    -- right like the reference window.
    row.plus = CreateFrame("Button", nil, row)
    row.plus:SetWidth(24)
    row.plus:SetHeight(24)
    row.plus:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row.plusText = row.plus:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    row.plusText:SetPoint("CENTER", row.plus, "CENTER", 0, 1)
    row.plusText:SetTextColor(1, 0.82, 0.25)
    row.plus:SetScript("OnClick", function(self)
        local owner = self:GetParent()
        if owner.skillIndex then
            F.ToggleSkillHeader(owner.skillIndex,
                owner.isExpanded)
        end
    end)

    row:SetScript("OnEnter", function(self)
        if not self.isSelected and not self.isHeader then
            self:SetBackdropColor(0.14, 0.11, 0.07, 1)
        end
        if self.tooltipTitle then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.tooltipTitle, 1, 0.82, 0.25)
            if self.tooltipText and self.tooltipText ~= "" then
                GameTooltip:AddLine(self.tooltipText, 1, 1, 1, true)
            end
            GameTooltip:Show()
        end
    end)
    row:SetScript("OnLeave", function(self)
        if self.baseColor then
            self:SetBackdropColor(self.baseColor[1],
                self.baseColor[2], self.baseColor[3],
                self.baseColor[4])
        end
        if GameTooltip:GetOwner() == self then
            GameTooltip:Hide()
        end
    end)
    skillRows[index] = row
    return row
end

function F.ToggleSkillHeader(index, expanded)
    if expanded then
        if type(CollapseSkillHeader) == "function" then
            pcall(CollapseSkillHeader, index)
        end
    elseif type(ExpandSkillHeader) == "function" then
        pcall(ExpandSkillHeader, index)
    end
    F.RefreshSkills()
end

function F.SelectSkill(entry)
    if not entry then return end
    F.selectedSkillIndex = entry.index
    F.selectedSkillName = entry.name
    F.selectedSkillHeader = entry.header
    local db = F.GetDB()
    db.skillName = entry.name
    db.skillHeader = entry.header
    F.RefreshSkills()
end

-- Unlearn (remove) a profession, like the default Skills
-- tab: only skill lines the client flags isAbandonable
-- (primary professions) get the button, and a confirmation
-- popup guards the irreversible AbandonSkill call. The
-- pending name is re-resolved against a fresh skill list
-- on accept, so a list shift while the popup is open can
-- never abandon the wrong profession.
function F.ConfirmUnlearnProfession()
    local entry = F.skillDetailEntry
    if not entry or not entry.isAbandonable then return end
    if InCombatLockdown() then
        F.Print("You cannot unlearn a profession in combat.")
        return
    end
    if type(AbandonSkill) ~= "function" then
        F.Print("Unlearning professions is not available " ..
            "on this client.")
        return
    end
    F.pendingUnlearnName = entry.name
    StaticPopup_Show("CHARFOREVER_UNLEARN_PROFESSION",
        entry.name)
end

function F.UnlearnPendingProfession()
    local wanted = F.pendingUnlearnName
    F.pendingUnlearnName = nil
    if not wanted then return end
    if InCombatLockdown() then
        F.Print("You cannot unlearn a profession in combat.")
        return
    end
    if type(AbandonSkill) ~= "function" or
        type(GetNumSkillLines) ~= "function" or
        type(GetSkillLineInfo) ~= "function" then
        F.Print("Unlearning professions is not available " ..
            "on this client.")
        return
    end
    local okCount, numLines = pcall(GetNumSkillLines)
    numLines = okCount and tonumber(numLines) or 0
    for i = 1, numLines do
        local ok, name, isHeader, _, _, _, _, _,
            isAbandonable = pcall(GetSkillLineInfo, i)
        if ok and not isHeader and name == wanted and
            isAbandonable then
            local abandoned = pcall(AbandonSkill, i)
            if abandoned then
                F.Print("Profession unlearned: " .. wanted)
            else
                F.Print("Could not unlearn profession: " ..
                    wanted)
            end
            -- SKILL_LINES_CHANGED refreshes the list too;
            -- refresh now so the removed profession and its
            -- button do not linger if the event is delayed.
            F.RefreshSkills()
            return
        end
    end
    F.Print("Profession not found: " .. wanted)
    F.RefreshSkills()
end

StaticPopupDialogs["CHARFOREVER_UNLEARN_PROFESSION"] = {
    text = "Unlearn %s?\n\nYou will lose all skill " ..
        "points and recipes in this profession. " ..
        "This cannot be undone.",
    button1 = YES,
    button2 = NO,
    OnAccept = function()
        F.UnlearnPendingProfession()
    end,
    OnCancel = function()
        F.pendingUnlearnName = nil
    end,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1,
}

function F.UpdateSkillDetail(entry, total, maxed)
    local detail = F.skillDetail
    if not detail then return end
    F.skillDetailEntry = entry
    if detail.summary then
        if total and total > 0 then
            detail.summary:SetText(total .. " skills - " ..
                maxed .. " maxed")
        else
            detail.summary:SetText("")
        end
    end
    if not entry then
        detail.name:SetText("Skills")
        detail.rank:SetText("")
        detail.barFill:Hide()
        detail.barText:SetText("")
        detail.description:SetText(
            "Select a skill on the left.")
        detail.breakdown:SetText("")
        if detail.unlearnButton then
            detail.unlearnButton:Hide()
        end
        return
    end

    detail.name:SetText(entry.name or "")
    local rankTitle = F.SkillRankTitle(entry.maxRank,
        entry.header)
    local rankLine = rankTitle or entry.header or ""
    if entry.isMaxed then
        rankLine = rankLine ~= "" and (rankLine .. " - Maxed")
            or "Maxed"
    end
    detail.rank:SetText(rankLine)

    local fraction = 0
    if entry.maxRank > 0 then
        fraction = entry.effective / entry.maxRank
        if fraction < 0 then fraction = 0 end
        if fraction > 1 then fraction = 1 end
    end
    if fraction > 0 then
        detail.barFill:SetWidth(math.max(1, 212 * fraction))
        if entry.isMaxed then
            detail.barFill:SetVertexColor(0.20, 0.85, 0.25, 1)
        else
            detail.barFill:SetVertexColor(0.10, 0.35, 0.95, 1)
        end
        detail.barFill:Show()
    else
        detail.barFill:Hide()
    end
    if entry.maxRank > 0 then
        detail.barText:SetText(entry.effective .. " / " ..
            entry.maxRank)
    else
        detail.barText:SetText(tostring(entry.effective))
    end
    if entry.bonus > 0 then
        detail.barText:SetTextColor(0.2, 1, 0.2)
    elseif entry.bonus < 0 then
        detail.barText:SetTextColor(1, 0.25, 0.25)
    elseif entry.isMaxed then
        detail.barText:SetTextColor(1, 0.82, 0.25)
    else
        detail.barText:SetTextColor(1, 1, 1)
    end

    local description = entry.description
    if not description or description == "" then
        description = "No description available."
    end
    detail.description:SetText(description)

    if entry.bonus ~= 0 then
        detail.breakdown:SetText("Base " .. entry.rank ..
            ", bonus " .. (entry.bonus > 0 and "+" or "") ..
            entry.bonus)
    elseif entry.maxRank > 0 and not entry.isMaxed then
        detail.breakdown:SetText(math.floor(fraction * 100) ..
            "% toward max rank")
    else
        detail.breakdown:SetText("")
    end

    -- Remove-profession button: primary professions only
    -- (the client flags them isAbandonable, like the
    -- default Skills tab); hidden for secondary skills,
    -- weapon/class skills and languages.
    if detail.unlearnButton then
        if entry.isAbandonable then
            detail.unlearnButton:Show()
        else
            detail.unlearnButton:Hide()
        end
    end
end

F.RefreshSkills = function()
    if not skillsChild or not F.skillDetail then return end
    if type(GetNumSkillLines) ~= "function" or
        type(GetSkillLineInfo) ~= "function" then
        for i = 1, #skillRows do skillRows[i]:Hide() end
        F.UpdateSkillDetail(nil, 0, 0)
        F.skillDetail.description:SetText(
            "Skills are not available on this client.")
        return
    end
    local okCount, numLines = pcall(GetNumSkillLines)
    numLines = okCount and tonumber(numLines) or 0
    if not numLines or numLines < 0 then numLines = 0 end
    if numLines > 300 then numLines = 300 end

    local entries = {}
    local total, maxed = 0, 0
    local currentHeader = ""
    for i = 1, numLines do
        local ok, name, isHeader, isExpanded, rank, tempPoints,
            modifier, maxRank, isAbandonable, _, _, _, _,
            description = pcall(GetSkillLineInfo, i)
        if ok and name then
            if isHeader then
                currentHeader = name
                entries[#entries + 1] = {
                    index = i,
                    name = name,
                    isHeader = true,
                    isExpanded = isExpanded and true or false,
                }
            else
                total = total + 1
                rank = tonumber(rank) or 0
                tempPoints = tonumber(tempPoints) or 0
                modifier = tonumber(modifier) or 0
                maxRank = tonumber(maxRank) or 0
                local bonus = tempPoints + modifier
                local effective = rank + bonus
                local isMaxed = maxRank > 0 and
                    effective >= maxRank
                if isMaxed then maxed = maxed + 1 end
                entries[#entries + 1] = {
                    index = i,
                    name = name,
                    header = currentHeader,
                    rank = rank,
                    bonus = bonus,
                    effective = effective,
                    maxRank = maxRank,
                    isMaxed = isMaxed,
                    isAbandonable = isAbandonable and true
                        or false,
                    description = description,
                }
            end
        end
    end

    -- Selection survives list shifts (collapse, new skills):
    -- resolve by name + group among the visible rows, else
    -- fall back to the first skill.
    local db = F.GetDB()
    local wantedName = F.selectedSkillName or db.skillName
    local wantedHeader = F.selectedSkillHeader or db.skillHeader
    local selected
    for _, entry in ipairs(entries) do
        if not entry.isHeader and
            entry.index == F.selectedSkillIndex and
            entry.name == wantedName then
            selected = entry
            break
        end
    end
    if not selected and wantedName then
        for _, entry in ipairs(entries) do
            if not entry.isHeader and
                entry.name == wantedName and
                (not wantedHeader or
                    entry.header == wantedHeader) then
                selected = entry
                break
            end
        end
    end
    if not selected then
        for _, entry in ipairs(entries) do
            if not entry.isHeader then
                selected = entry
                break
            end
        end
    end
    if selected then
        F.selectedSkillIndex = selected.index
        F.selectedSkillName = selected.name
        F.selectedSkillHeader = selected.header
        db.skillName = selected.name
        db.skillHeader = selected.header
    end

    local y = -6
    for position, entry in ipairs(entries) do
        local row = F.GetSkillRow(position)
        local isSelected = selected and not entry.isHeader and
            entry.index == selected.index
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", skillsChild, "TOPLEFT", 3, y)
        row.skillIndex = entry.index
        row.isExpanded = entry.isExpanded
        row.isHeader = entry.isHeader and true or false
        row.isSelected = isSelected and true or false
        row.tooltipTitle = nil
        row.tooltipText = nil

        row.label:ClearAllPoints()
        row.label:SetPoint("LEFT", row, "LEFT",
            entry.isHeader and 10 or 18, 0)
        row.label:SetText(entry.name)
        if entry.isHeader then
            row:SetHeight(26)
            row.label:SetWidth(320)
            row.label:SetTextColor(1, 0.82, 0.25)
            row.baseColor = { 0.16, 0.11, 0.06, 1 }
            row:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
            row.plusText:SetText(entry.isExpanded and "-" or "+")
            row.plus:Show()
            row.pill:Hide()
            y = y - 27
        else
            row:SetHeight(32)
            row.label:SetWidth(190)
            if isSelected then
                row.baseColor = { 0.30, 0.30, 0.30, 1 }
                row:SetBackdropBorderColor(1, 0.82, 0.25, 1)
                row.label:SetTextColor(1, 1, 1)
            else
                row.baseColor = { 0.04, 0.035, 0.025, 1 }
                row:SetBackdropBorderColor(0.20, 0.16, 0.10, 1)
                row.label:SetTextColor(0.92, 0.85, 0.65)
            end
            row.plus:Hide()

            local fraction = 0
            if entry.maxRank > 0 then
                fraction = entry.effective / entry.maxRank
                if fraction < 0 then fraction = 0 end
                if fraction > 1 then fraction = 1 end
            end
            if fraction > 0 then
                row.pillFill:SetWidth(
                    math.max(1, 146 * fraction))
                if entry.isMaxed then
                    row.pillFill:SetVertexColor(
                        0.20, 0.85, 0.25, 1)
                else
                    row.pillFill:SetVertexColor(
                        0.10, 0.35, 0.95, 1)
                end
                row.pillFill:Show()
            else
                row.pillFill:Hide()
            end
            if entry.maxRank > 0 then
                row.pillText:SetText(entry.effective .. " / " ..
                    entry.maxRank)
            else
                row.pillText:SetText(tostring(entry.effective))
            end
            if entry.bonus > 0 then
                row.pillText:SetTextColor(0.2, 1, 0.2)
            elseif entry.bonus < 0 then
                row.pillText:SetTextColor(1, 0.25, 0.25)
            elseif entry.isMaxed then
                row.pillText:SetTextColor(1, 0.82, 0.25)
            else
                row.pillText:SetTextColor(1, 1, 1)
            end
            row.pill:Show()

            row.tooltipTitle = entry.name .. "  " ..
                entry.effective ..
                (entry.maxRank > 0 and
                    (" / " .. entry.maxRank) or "")
            local tip = entry.description or ""
            if entry.bonus ~= 0 then
                local breakdown = "Base " .. entry.rank ..
                    ", bonus " ..
                    (entry.bonus > 0 and "+" or "") ..
                    entry.bonus
                tip = tip ~= "" and (tip .. "\n" .. breakdown)
                    or breakdown
            end
            row.tooltipText = tip
            y = y - 33
        end
        row:SetBackdropColor(row.baseColor[1], row.baseColor[2],
            row.baseColor[3], row.baseColor[4])

        local clicked = entry
        row:SetScript("OnClick", function()
            if clicked.isHeader then
                F.ToggleSkillHeader(clicked.index,
                    clicked.isExpanded)
            else
                F.SelectSkill(clicked)
            end
        end)
        row:Show()
    end
    for i = #entries + 1, #skillRows do skillRows[i]:Hide() end
    skillsChild:SetHeight(math.max(362, -y + 8))
    F.UpdateSkillDetail(selected, total, maxed)
end

-- Skills tab, laid out like the reference window: the
-- grouped skill list on the left (group headers with +/-
-- on the right, blue rank pill per skill) and the selected
-- skill's detail on the right (name, rank title, progress
-- bar, description, Unlearn Profession button for primary
-- professions). It spans the full window width under
-- the tabs, covering the paperdoll, so the doll is hidden
-- and SyncSecureUseButtons fades/disables the trinket/
-- tabard overlays while it is open. Fully opaque, like the
-- Reputation view. English UI text.
function F.CreateSkillsPanel(parent)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, -88)
    panel:SetWidth(676)
    panel:SetHeight(420)
    F.ApplyPanelSkin(panel)
    panel:SetBackdropColor(0.03, 0.025, 0.02, 1)
    panel:SetFrameLevel(30)
    local panelBg = panel:CreateTexture(nil, "BACKGROUND")
    panelBg:SetPoint("TOPLEFT", panel, "TOPLEFT", 3, -3)
    panelBg:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -3, 3)
    panelBg:SetTexture(
        "Interface\\Tooltips\\UI-Tooltip-Background")
    panelBg:SetVertexColor(0.03, 0.025, 0.02, 1)
    -- Mouse enabled so clicks cannot fall through to the
    -- paperdoll/model underneath; dragging the panel (or its
    -- title bar) still moves the window.
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function()
        if frame then frame:StartMoving() end
    end)
    panel:SetScript("OnDragStop", function()
        if frame then
            frame:StopMovingOrSizing()
            F.SavePosition()
            F.SyncSecureUseButtons()
        end
    end)

    local titleBar = CreateFrame("Frame", nil, panel)
    titleBar:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -6)
    titleBar:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6, -6)
    titleBar:SetHeight(34)
    titleBar:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    titleBar:SetBackdropColor(0.16, 0.11, 0.06, 1)
    titleBar:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function()
        if frame then frame:StartMoving() end
    end)
    titleBar:SetScript("OnDragStop", function()
        if frame then
            frame:StopMovingOrSizing()
            F.SavePosition()
            F.SyncSecureUseButtons()
        end
    end)
    local titleIcon = titleBar:CreateTexture(nil, "ARTWORK")
    titleIcon:SetWidth(24)
    titleIcon:SetHeight(24)
    titleIcon:SetPoint("LEFT", titleBar, "LEFT", 8, 0)
    titleIcon:SetTexture(
        "Interface\\Icons\\Trade_Engineering")
    titleIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local title = titleBar:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    title:SetPoint("CENTER", titleBar, "CENTER", 0, 0)
    title:SetJustifyH("CENTER")
    title:SetTextColor(1, 0.82, 0.25)
    title:SetText("Skills")

    -- Left: grouped skill list.
    local listFrame = CreateFrame("Frame", nil, panel)
    listFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -46)
    listFrame:SetWidth(408)
    listFrame:SetHeight(368)
    F.ApplyPanelSkin(listFrame)
    listFrame:SetBackdropColor(0.03, 0.025, 0.02, 1)
    listFrame:EnableMouse(true)
    local scroll = CreateFrame("ScrollFrame",
        "CharForeverSkillsScroll", listFrame,
        "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", listFrame, "TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", listFrame, "BOTTOMRIGHT",
        -28, 6)
    skillsChild = CreateFrame("Frame", nil, scroll)
    skillsChild:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 0)
    skillsChild:SetWidth(374)
    skillsChild:SetHeight(362)
    scroll:SetScrollChild(skillsChild)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local bar = _G[self:GetName() .. "ScrollBar"]
        if bar then bar:SetValue(bar:GetValue() - delta * 64) end
    end)
    F.skillsScroll = scroll

    -- Right: selected skill detail.
    local detailFrame = CreateFrame("Frame", nil, panel)
    detailFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 422, -46)
    detailFrame:SetWidth(248)
    detailFrame:SetHeight(368)
    F.ApplyPanelSkin(detailFrame)
    detailFrame:SetBackdropColor(0.03, 0.025, 0.02, 1)
    detailFrame:EnableMouse(true)

    local detail = {}
    detail.name = detailFrame:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    detail.name:SetPoint("TOPLEFT", detailFrame, "TOPLEFT",
        16, -14)
    detail.name:SetWidth(216)
    detail.name:SetHeight(42)
    detail.name:SetJustifyH("CENTER")
    detail.name:SetJustifyV("TOP")
    detail.name:SetTextColor(1, 1, 1)

    detail.rank = detailFrame:CreateFontString(nil,
        "OVERLAY", "GameFontNormal")
    detail.rank:SetPoint("TOP", detailFrame, "TOP", 0, -58)
    detail.rank:SetWidth(216)
    detail.rank:SetJustifyH("CENTER")
    detail.rank:SetTextColor(0.92, 0.85, 0.65)

    detail.barFrame = CreateFrame("Frame", nil, detailFrame)
    detail.barFrame:SetPoint("TOPLEFT", detailFrame, "TOPLEFT",
        16, -84)
    detail.barFrame:SetWidth(216)
    detail.barFrame:SetHeight(20)
    detail.barFrame:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    detail.barFrame:SetBackdropColor(0.02, 0.02, 0.02, 1)
    detail.barFrame:SetBackdropBorderColor(0.45, 0.42, 0.36, 1)
    detail.barFill = detail.barFrame:CreateTexture(nil, "ARTWORK")
    detail.barFill:SetPoint("TOPLEFT", detail.barFrame,
        "TOPLEFT", 2, -2)
    detail.barFill:SetHeight(16)
    detail.barFill:SetWidth(1)
    detail.barFill:SetTexture(
        "Interface\\Tooltips\\UI-Tooltip-Background")
    detail.barText = detail.barFrame:CreateFontString(nil,
        "OVERLAY", "GameFontHighlightSmall")
    detail.barText:SetPoint("CENTER", detail.barFrame, "CENTER",
        0, 0)
    detail.barText:SetJustifyH("CENTER")
    detail.barText:SetShadowColor(0, 0, 0, 1)
    detail.barText:SetShadowOffset(1, -1)

    detail.description = detailFrame:CreateFontString(nil,
        "OVERLAY", "GameFontNormalSmall")
    detail.description:SetPoint("TOPLEFT", detailFrame,
        "TOPLEFT", 16, -116)
    detail.description:SetWidth(216)
    detail.description:SetHeight(148)
    detail.description:SetJustifyH("LEFT")
    detail.description:SetJustifyV("TOP")
    detail.description:SetTextColor(0.92, 0.85, 0.65)

    detail.breakdown = detailFrame:CreateFontString(nil,
        "OVERLAY", "GameFontHighlightSmall")
    detail.breakdown:SetPoint("TOPLEFT", detailFrame,
        "TOPLEFT", 16, -270)
    detail.breakdown:SetWidth(216)
    detail.breakdown:SetHeight(16)
    detail.breakdown:SetJustifyH("LEFT")
    detail.breakdown:SetTextColor(0.78, 0.72, 0.58)

    detail.unlearnButton = F.CreateSetButton(detailFrame,
        "Unlearn Profession", 16, -294, 216, function()
            F.ConfirmUnlearnProfession()
        end)
    detail.unlearnButton:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(1, 0.82, 0.25, 1)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Unlearn Profession",
            1, 0.82, 0.25)
        GameTooltip:AddLine(
            "Remove this profession. You will be asked " ..
            "to confirm first.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    detail.unlearnButton:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
        if GameTooltip:GetOwner() == self then
            GameTooltip:Hide()
        end
    end)
    detail.unlearnButton:Hide()

    detail.summary = detailFrame:CreateFontString(nil,
        "OVERLAY", "GameFontNormal")
    detail.summary:SetPoint("TOPLEFT", detailFrame,
        "TOPLEFT", 16, -336)
    detail.summary:SetWidth(216)
    detail.summary:SetHeight(16)
    detail.summary:SetJustifyH("CENTER")
    detail.summary:SetTextColor(1, 0.82, 0.25)

    -- Dragging empty list/detail space moves the window too,
    -- like dragging the panel itself.
    for _, area in ipairs({ listFrame, detailFrame }) do
        area:RegisterForDrag("LeftButton")
        area:SetScript("OnDragStart", function()
            if frame then frame:StartMoving() end
        end)
        area:SetScript("OnDragStop", function()
            if frame then
                frame:StopMovingOrSizing()
                F.SavePosition()
                F.SyncSecureUseButtons()
            end
        end)
    end

    F.skillDetail = detail
    return panel
end

function F.GetPetHeader(index)
    if petHeaders[index] then return petHeaders[index] end
    local header = CreateFrame("Frame", nil, petsChild)
    header:SetWidth(362)
    header:SetHeight(24)
    header.bg = header:CreateTexture(nil, "BACKGROUND")
    header.bg:SetAllPoints(header)
    header.bg:SetTexture("Interface\\Tooltips\\UI-Tooltip-Background")
    header.icon = header:CreateTexture(nil, "ARTWORK")
    header.icon:SetWidth(18)
    header.icon:SetHeight(18)
    header.icon:SetPoint("LEFT", header, "LEFT", 6, 0)
    header.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    header.label = header:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    header.label:SetPoint("LEFT", header, "LEFT", 30, 0)
    header.label:SetWidth(326)
    header.label:SetJustifyH("LEFT")
    header.label:SetTextColor(1, 0.82, 0.25)
    petHeaders[index] = header
    return header
end

function F.GetPetButton(index)
    if petButtons[index] then return petButtons[index] end
    local button = CreateFrame("Button", nil, petsChild)
    button:SetWidth(56)
    button:SetHeight(66)
    button:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    button:SetBackdropColor(0.08, 0.06, 0.04, 1)
    button:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetWidth(38)
    button.icon:SetHeight(38)
    button.icon:SetPoint("TOP", button, "TOP", 0, -4)
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button.cooldown = CreateFrame("Cooldown", nil, button,
        "CooldownFrameTemplate")
    button.cooldown:SetAllPoints(button.icon)
    button.tag = button:CreateFontString(nil, "OVERLAY",
        "GameFontNormalSmall")
    button.tag:SetPoint("TOP", button.icon, "BOTTOM", 0, 10)
    button.tag:SetTextColor(0.2, 1, 0.2)
    button.tag:SetShadowColor(0, 0, 0, 1)
    button.tag:SetShadowOffset(1, -1)
    button.label = button:CreateFontString(nil, "OVERLAY",
        "GameFontNormalSmall")
    button.label:SetPoint("BOTTOM", button, "BOTTOM", 0, 2)
    button.label:SetWidth(54)
    button.label:SetHeight(20)
    button.label:SetJustifyH("CENTER")
    button.label:SetJustifyV("TOP")
    button.label:SetTextColor(0.92, 0.85, 0.65)
    button:RegisterForDrag("LeftButton")
    -- 1.4.42: plain click only selects/previews so Alan
    -- can look at the mount/pet; summoning is double-click
    -- (or the Summon/Dismiss / Random buttons).
    button:SetScript("OnClick", function(self)
        if F.SelectPetPreview then F.SelectPetPreview(self) end
    end)
    button:SetScript("OnDoubleClick", function(self)
        if F.SelectPetPreview then F.SelectPetPreview(self) end
        if F.ToggleCompanion then
            F.ToggleCompanion(self.companionType,
                self.companionIndex, self.summoned)
        end
    end)
    button:SetScript("OnDragStart", function(self)
        if InCombatLockdown() then
            F.Print("Pets cannot be dragged to an action bar " ..
                "in combat.")
            return
        end
        if type(PickupCompanion) == "function" then
            pcall(PickupCompanion, self.companionType,
                self.companionIndex)
        end
    end)
    -- 1.4.42: hover is tooltip-only. It must not select,
    -- recolor the border as selected, or change the 3D
    -- preview -- selection happens on click.
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(self.companionName or "Pet",
            1, 0.82, 0.25)
        GameTooltip:AddLine(self.companionType == "MOUNT" and
            "Mount" or "Companion", 0.78, 0.72, 0.58)
        GameTooltip:AddLine("Click to preview.", 1, 1, 1)
        GameTooltip:AddLine(self.summoned and
            "Double-click to dismiss." or
            "Double-click to summon.", 1, 1, 1)
        GameTooltip:AddLine("Drag to an action bar.", 0.78, 0.72, 0.58)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function(self)
        GameTooltip:Hide()
    end)
    petButtons[index] = button
    return button
end


-- Summon/dismiss shared by grid double-clicks and the
-- preview button. Companions may be summoned/dismissed in combat;
-- mounts keep the combat/flying/indoors restrictions.
function F.ToggleCompanion(kind, index, summoned)
    if not kind or not index then return end
    if InCombatLockdown() and kind == "MOUNT" then
        F.Print("Mounts cannot be summoned or dismissed in combat.")
        return
    end
    if not summoned and kind == "MOUNT" and
        type(IsIndoors) == "function" and IsIndoors() then
        F.Print("Mounts cannot be summoned indoors.")
        return
    end
    if summoned then
        if kind == "MOUNT" and type(IsFlying) == "function" and
            IsFlying() then
            F.Print("Land before dismissing your mount.")
            return
        end
        if type(DismissCompanion) == "function" then
            pcall(DismissCompanion, kind)
        end
    elseif type(CallCompanion) == "function" then
        pcall(CallCompanion, kind, index)
    end
    if F.RefreshPets then F.RefreshPets() end
end

-- Visual preview at the top of the Pets & Mounts tab: a 3D
-- model of the selected companion/mount when the client can
-- show one, with the big icon as fallback, plus name,
-- status and Summon/Dismiss. Normally the model is
-- PlayerModel:SetCreature (guarded). 1.4.59: a summoned
-- companion whose live "pet" unit is that same companion
-- (name checked) previews through SetUnit("pet") instead,
-- so character-model companions whose baked texture
-- SetCreature leaves white (the two Winter helpers with
-- the HD patch) show in color once summoned. A combat
-- pet on the "pet" unit never matches by name here, so
-- it is never shown in a companion's place.
function F.UpdatePetPreview(entry, kind)
    if not F.petPreview then return end
    local preview = F.petPreview
    F.petPreviewEntry = entry
    F.petPreviewKind = kind
    local isMount = kind == "MOUNT"
    local fallback = isMount and
        "Interface\\Icons\\Ability_Mount_RidingHorse" or
        "Interface\\Icons\\INV_Box_PetCarrier_01"
    if not entry then
        F.petPreviewModelKey = nil
        F.petPreviewSource = "icon"
        preview.icon:SetTexture(fallback)
        preview.icon:Show()
        if preview.model then preview.model:Hide() end
        preview.name:SetText(isMount and "No mounts" or "No pets")
        preview.status:SetText(isMount and
            "No mounts learned yet." or
            "No companions learned yet.")
        preview.status:SetTextColor(0.78, 0.72, 0.58)
        if preview.summonButton then
            preview.summonButton.label:SetText("Summon")
        end
        return
    end
    preview.icon:SetTexture(entry.icon or fallback)
    local modelShown = false
    F.petPreviewSource = "icon"
    -- 1.4.59: live-unit preview for a summoned companion.
    -- Only when the "pet" unit exists and is this very
    -- companion (same name): with a combat pet out, the
    -- "pet" unit is that pet, the name differs, and the
    -- preview stays on SetCreature below.
    local useLivePet = false
    if not isMount and entry.summoned and preview.model and
        preview.model.SetUnit and entry.name and
        type(UnitExists) == "function" and
        type(UnitName) == "function" then
        local okExists, petExists = pcall(UnitExists, "pet")
        if okExists and petExists then
            local okName, petName = pcall(UnitName, "pet")
            useLivePet = okName and petName == entry.name
        end
    end
    if preview.model and
        ((useLivePet) or
        (tonumber(entry.creatureID) and
        tonumber(entry.creatureID) > 0 and
        preview.model.SetCreature)) then
        -- 1.4.45: only reload the model when the selection
        -- actually changes. Every RefreshPets (aura/stat
        -- bursts, search keystrokes, toggle hover) used to
        -- SetCreature the same mount/pet again. The key
        -- clears when the model hides (tab/sheet close),
        -- so returning reloads it. 1.4.59: the key also
        -- carries the source, so summoning/dismissing the
        -- selected companion reloads between the live
        -- unit and the creature preview.
        local modelKey = kind .. ":" ..
            tostring(entry.creatureID) .. ":" ..
            (useLivePet and "unit" or "creature")
        if F.petPreviewModelKey == modelKey and
            preview.model:IsShown() then
            modelShown = true
            F.petPreviewSource = useLivePet and
                "unit" or "creature"
        else
            local ok, result
            if useLivePet then
                ok, result = pcall(preview.model.SetUnit,
                    preview.model, "pet")
                -- Some clients answer false when the unit
                -- cannot be shown; fall back to the plain
                -- creature preview then.
                if ok and result == false and
                    preview.model.SetCreature and
                    tonumber(entry.creatureID) and
                    tonumber(entry.creatureID) > 0 then
                    useLivePet = false
                    modelKey = kind .. ":" ..
                        tostring(entry.creatureID) ..
                        ":creature"
                    ok = pcall(preview.model.SetCreature,
                        preview.model, entry.creatureID)
                end
            else
                ok = pcall(preview.model.SetCreature,
                    preview.model, entry.creatureID)
            end
            if ok then
                F.petPreviewModelKey = modelKey
                F.petPreviewSource = useLivePet and
                    "unit" or "creature"
                preview.model:Show()
                if preview.model.SetFacing then
                    pcall(preview.model.SetFacing,
                        preview.model,
                        F.petPreviewFacing or 0.6)
                end
                if preview.model.SetPosition then
                    pcall(preview.model.SetPosition,
                        preview.model, 0, 0, 0)
                end
                modelShown = true
            else
                F.petPreviewModelKey = nil
            end
        end
    else
        F.petPreviewModelKey = nil
    end
    if modelShown then
        preview.icon:Hide()
    else
        if preview.model then preview.model:Hide() end
        preview.icon:Show()
    end
    preview.name:SetText(entry.name or "")
    if entry.summoned then
        preview.status:SetText((isMount and "Mount" or "Companion") ..
            " - Active")
        preview.status:SetTextColor(0.2, 1, 0.2)
    elseif not isMount and
        (tonumber(entry.creatureID) == 15698 or
        tonumber(entry.creatureID) == 15705) then
        -- The two Winter helpers preview white through
        -- SetCreature with the HD patch; summoned, the
        -- live-unit preview above shows them in color.
        preview.status:SetText("Companion - Summon for color")
        preview.status:SetTextColor(0.78, 0.72, 0.58)
    else
        preview.status:SetText(isMount and "Mount" or "Companion")
        preview.status:SetTextColor(0.78, 0.72, 0.58)
    end
    if preview.summonButton then
        preview.summonButton.label:SetText(entry.summoned and
            "Dismiss" or "Summon")
    end
end

-- Clicking a grid icon selects it in the preview
-- (remembered per section) and moves the gold border.
-- Hover never calls this (1.4.42).
function F.SelectPetPreview(button)
    if not button or not button.companionType then return end
    F.petSelected = F.petSelected or {}
    F.petSelected[button.companionType] = button.companionIndex
    F.UpdatePetPreview({
        index = button.companionIndex,
        name = button.companionName,
        icon = button.companionIcon,
        creatureID = button.creatureID,
        summoned = button.summoned,
    }, button.companionType)
    for _, other in ipairs(petButtons) do
        if other:IsShown() and not other.summoned then
            other:SetBackdropBorderColor(
                other == button and 1 or 0.34,
                other == button and 0.82 or 0.27,
                other == button and 0.25 or 0.17, 1)
        end
    end
end

-- Open the tab on a given section (slash commands); already
-- open on the tab just switches section instead of closing.
function F.OpenPetsSection(kind)
    F.petSection = kind == "MOUNT" and "MOUNT" or "CRITTER"
    F.GetDB().petsSection = F.petSection
    if frame and frame:IsShown() and currentTab == "pets" then
        if F.RefreshPets then F.RefreshPets() end
    else
        F.ToggleCharForever("pets")
    end
end

function F.SummonRandomCompanion(kind)
    if kind == "MOUNT" and InCombatLockdown() then
        F.Print("Mounts cannot be summoned in combat.")
        return
    end
    if kind == "MOUNT" and type(IsFlying) == "function" and
        IsFlying() then
        F.Print("Land before summoning another mount.")
        return
    end
    if kind == "MOUNT" and type(IsIndoors) == "function" and
        IsIndoors() then
        F.Print("Mounts cannot be summoned indoors.")
        return
    end
    if type(GetNumCompanions) ~= "function" or
        type(GetCompanionInfo) ~= "function" or
        type(CallCompanion) ~= "function" then
        F.Print("Pets are not available on this client.")
        return
    end
    local okCount, count = pcall(GetNumCompanions, kind)
    count = okCount and tonumber(count) or 0
    local candidates = {}
    for i = 1, count or 0 do
        local ok, _, _, _, _, summoned =
            pcall(GetCompanionInfo, kind, i)
        if ok and not summoned then
            candidates[#candidates + 1] = i
        end
    end
    if #candidates == 0 then
        if (count or 0) > 0 then
            F.Print(kind == "MOUNT" and
                "No other mount to summon." or
                "No other companion to summon.")
        else
            F.Print(kind == "MOUNT" and "No mounts learned yet." or
                "No companions learned yet.")
        end
        return
    end
    pcall(CallCompanion, kind,
        candidates[math.random(1, #candidates)])
    if F.RefreshPets then F.RefreshPets() end
end

F.RefreshPets = function()
    if not petsChild then return end
    local counts = { CRITTER = 0, MOUNT = 0 }
    if type(GetNumCompanions) == "function" then
        for kind in pairs(counts) do
            local ok, count = pcall(GetNumCompanions, kind)
            counts[kind] = ok and tonumber(count) or 0
        end
    end

    -- Separate Pets / Mounts sections: the toggle at the top
    -- picks which one fills the preview + grid below.
    local sectionKind = F.petSection or F.GetDB().petsSection
    if sectionKind ~= "MOUNT" then sectionKind = "CRITTER" end
    F.petSection = sectionKind
    local section = sectionKind == "MOUNT" and {
        kind = "MOUNT", title = "Mounts",
        empty = "No mounts learned yet.",
        fallback = "Interface\\Icons\\Ability_Mount_RidingHorse",
    } or {
        kind = "CRITTER", title = "Pets",
        empty = "No companions learned yet.",
        fallback = "Interface\\Icons\\INV_Box_PetCarrier_01",
    }

    if F.petToggleButtons then
        for kind, toggle in pairs(F.petToggleButtons) do
            local selected = kind == sectionKind
            toggle.label:SetText((kind == "MOUNT" and "Mounts" or
                "Pets") .. " (" .. counts[kind] .. ")")
            toggle:SetBackdropBorderColor(
                selected and 1 or 0.34,
                selected and 0.82 or 0.27,
                selected and 0.25 or 0.17, 1)
            toggle:SetBackdropColor(
                selected and 0.25 or 0.08,
                selected and 0.19 or 0.06,
                selected and 0.07 or 0.04, 1)
        end
    end
    if F.petPreview and F.petPreview.randomButton then
        F.petPreview.randomButton.label:SetText(
            sectionKind == "MOUNT" and "Random Mount" or
            "Random Pet")
    end

    if petsSummaryText then
        -- 1.4.49: no active-pet line here (its Health /
        -- Armor / Damage under a mount preview looked
        -- wrong); that lives on the Pet tab now.
        petsSummaryText:SetText(counts.CRITTER ..
            " companions - " .. counts.MOUNT .. " mounts" ..
            "\nClick to preview, double-click to summon.")
    end

    local entries = {}
    if type(GetCompanionInfo) == "function" then
        for i = 1, counts[section.kind] do
            local ok, creatureID, name, spellID, icon, summoned =
                pcall(GetCompanionInfo, section.kind, i)
            if ok and name then
                entries[#entries + 1] = {
                    index = i, name = name, icon = icon,
                    creatureID = creatureID, spellID = spellID,
                    summoned = summoned and true or false,
                    lowerName = string.lower(name),
                }
            end
        end
    end
    table.sort(entries, function(a, b)
        if a.summoned ~= b.summoned then return a.summoned end
        return a.lowerName < b.lowerName
    end)

    -- Collections search (1.4.41): plain name filter over
    -- the learned companions/mounts of this tab only.
    -- Display only -- filtering never summons anything.
    local totalEntries = #entries
    local searchText = string.lower(F.petSearchText or "")
    if searchText ~= "" then
        local filtered = {}
        for _, entry in ipairs(entries) do
            if string.find(entry.lowerName,
                searchText, 1, true) then
                filtered[#filtered + 1] = entry
            end
        end
        entries = filtered
    end
    if F.petSearchPlaceholder then
        if searchText == "" then
            F.petSearchPlaceholder:Show()
        else
            F.petSearchPlaceholder:Hide()
        end
    end

    -- Preview selection: the remembered pick for this section,
    -- else the summoned one, else the first in the grid.
    F.petSelected = F.petSelected or {}
    local selectedEntry
    for _, entry in ipairs(entries) do
        if entry.index == F.petSelected[section.kind] then
            selectedEntry = entry
            break
        end
    end
    if not selectedEntry then
        for _, entry in ipairs(entries) do
            if entry.summoned then
                selectedEntry = entry
                break
            end
        end
    end
    selectedEntry = selectedEntry or entries[1]
    if selectedEntry then
        F.petSelected[section.kind] = selectedEntry.index
    end
    F.UpdatePetPreview(selectedEntry, section.kind)
    if not selectedEntry and totalEntries > 0 and
        searchText ~= "" and F.petPreview then
        F.petPreview.name:SetText("No results")
        F.petPreview.status:SetText(sectionKind == "MOUNT" and
            "No mounts match your search." or
            "No pets match your search.")
        F.petPreview.status:SetTextColor(0.78, 0.72, 0.58)
    end

    local y, buttonIndex, headerIndex = -8, 0, 0
    headerIndex = headerIndex + 1
    local header = F.GetPetHeader(headerIndex)
    header:ClearAllPoints()
    header:SetPoint("TOPLEFT", petsChild, "TOPLEFT", 6, y)
    header.bg:SetVertexColor(0.16, 0.11, 0.06, 1)
    header.icon:SetTexture(section.fallback)
    header.icon:Show()
    header.label:SetPoint("LEFT", header, "LEFT", 30, 0)
    header.label:SetTextColor(1, 0.82, 0.25)
    if searchText ~= "" and #entries ~= totalEntries then
        header.label:SetText(section.title .. " (" ..
            #entries .. " / " .. totalEntries .. ")")
    else
        header.label:SetText(section.title .. " (" ..
            counts[section.kind] .. ")")
    end
    header:Show()
    y = y - 28

    if #entries == 0 then
        headerIndex = headerIndex + 1
        local empty = F.GetPetHeader(headerIndex)
        empty:ClearAllPoints()
        empty:SetPoint("TOPLEFT", petsChild, "TOPLEFT", 6, y)
        empty.bg:SetVertexColor(0.05, 0.04, 0.03, 0.85)
        empty.icon:Hide()
        empty.label:SetPoint("LEFT", empty, "LEFT", 8, 0)
        empty.label:SetTextColor(0.78, 0.72, 0.58)
        empty.label:SetText(totalEntries > 0 and
            (sectionKind == "MOUNT" and
                "No mounts match your search." or
                "No pets match your search.") or
            section.empty)
        empty:Show()
        y = y - 28
    else
        for position, entry in ipairs(entries) do
            buttonIndex = buttonIndex + 1
            local button = F.GetPetButton(buttonIndex)
            local column = (position - 1) % 6
            local row = math.floor((position - 1) / 6)
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", petsChild, "TOPLEFT",
                6 + column * 60, y - row * 70)
            button.companionType = section.kind
            button.companionIndex = entry.index
            button.companionName = entry.name
            button.companionIcon = entry.icon or section.fallback
            button.creatureID = entry.creatureID
            button.summoned = entry.summoned
            button.icon:SetTexture(entry.icon or section.fallback)
            button.label:SetText(entry.name)
            button.label:SetFontObject("GameFontNormalSmall")
            local fontFile, _, fontFlags = button.label:GetFont()
            if fontFile then
                button.label:SetFont(fontFile,
                    #entry.name > 18 and 8 or 9, fontFlags)
            end
            if entry.summoned then
                button:SetBackdropBorderColor(0.2, 1, 0.2, 1)
                button:SetBackdropColor(0.07, 0.16, 0.07, 1)
                button.tag:SetText("Active")
            elseif selectedEntry and
                entry.index == selectedEntry.index then
                button:SetBackdropBorderColor(1, 0.82, 0.25, 1)
                button:SetBackdropColor(0.16, 0.11, 0.06, 1)
                button.tag:SetText("")
            else
                button:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
                button:SetBackdropColor(0.08, 0.06, 0.04, 1)
                button.tag:SetText("")
            end
            if button.cooldown then
                local start, duration = 0, 0
                if type(GetCompanionCooldown) == "function" then
                    local ok, cooldownStart, cooldownDuration =
                        pcall(GetCompanionCooldown, section.kind,
                            entry.index)
                    if ok then
                        start = tonumber(cooldownStart) or 0
                        duration = tonumber(cooldownDuration) or 0
                    end
                end
                button.cooldown:SetCooldown(start, duration)
            end
            button:Show()
        end
        y = y - math.ceil(#entries / 6) * 70 - 6
    end
    for i = buttonIndex + 1, #petButtons do petButtons[i]:Hide() end
    for i = headerIndex + 1, #petHeaders do petHeaders[i]:Hide() end
    petsChild:SetHeight(math.max(290, -y + 10))
end

-- Pets & Mounts tab, laid out like the retail / WoW
-- Forever Collections window (Alan, 1.4.41): full width
-- under the tabs, covering the paperdoll like Skills /
-- Reputation / Currency. Left: Pets and Mounts tabs with
-- counts, a name search box and the icon grid of learned
-- companions/mounts (only what was collected, like
-- Forever). Right: large 3D preview of the selected one
-- (drag to rotate, big icon as fallback), name, status,
-- counts / active-pet summary and Summon/Dismiss + Random
-- buttons. Plain click selects/previews only; summoning
-- is double-click, Summon or Random. Hover only shows a
-- tooltip and never changes the selection/preview.
-- Fully opaque; English UI text.
function F.CreatePetsPanel(parent)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, -88)
    panel:SetWidth(676)
    panel:SetHeight(420)
    F.ApplyPanelSkin(panel)
    panel:SetBackdropColor(0.03, 0.025, 0.02, 1)
    panel:SetFrameLevel(30)
    local panelBg = panel:CreateTexture(nil, "BACKGROUND")
    panelBg:SetPoint("TOPLEFT", panel, "TOPLEFT", 3, -3)
    panelBg:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -3, 3)
    panelBg:SetTexture(
        "Interface\\Tooltips\\UI-Tooltip-Background")
    panelBg:SetVertexColor(0.03, 0.025, 0.02, 1)
    -- Mouse enabled so clicks cannot fall through to the
    -- paperdoll/model underneath; dragging the panel (or
    -- its title bar) still moves the window.
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function()
        if frame then frame:StartMoving() end
    end)
    panel:SetScript("OnDragStop", function()
        if frame then
            frame:StopMovingOrSizing()
            F.SavePosition()
            F.SyncSecureUseButtons()
        end
    end)

    local titleBar = CreateFrame("Frame", nil, panel)
    titleBar:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -6)
    titleBar:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6, -6)
    titleBar:SetHeight(34)
    titleBar:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    titleBar:SetBackdropColor(0.16, 0.11, 0.06, 1)
    titleBar:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function()
        if frame then frame:StartMoving() end
    end)
    titleBar:SetScript("OnDragStop", function()
        if frame then
            frame:StopMovingOrSizing()
            F.SavePosition()
            F.SyncSecureUseButtons()
        end
    end)
    local titleIcon = titleBar:CreateTexture(nil, "ARTWORK")
    titleIcon:SetWidth(24)
    titleIcon:SetHeight(24)
    titleIcon:SetPoint("LEFT", titleBar, "LEFT", 8, 0)
    titleIcon:SetTexture(
        "Interface\\Icons\\INV_Box_PetCarrier_01")
    titleIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local title = titleBar:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    title:SetPoint("CENTER", titleBar, "CENTER", 0, 0)
    title:SetJustifyH("CENTER")
    title:SetTextColor(1, 0.82, 0.25)
    title:SetText("Pets & Mounts")

    F.petSection = F.GetDB().petsSection
    F.petSearchText = F.petSearchText or ""

    -- Left: Collections tabs, search and icon grid.
    local listFrame = CreateFrame("Frame", nil, panel)
    listFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -46)
    listFrame:SetWidth(408)
    listFrame:SetHeight(368)
    F.ApplyPanelSkin(listFrame)
    listFrame:SetBackdropColor(0.03, 0.025, 0.02, 1)
    listFrame:EnableMouse(true)

    -- Separate Pets / Mounts tabs, each with its own icon
    -- and collected count; the selected one keeps the
    -- gold border. Switching tab clears the search.
    F.petToggleButtons = {}
    local toggles = {
        { kind = "CRITTER", text = "Pets", x = 6,
            icon = "Interface\\Icons\\INV_Box_PetCarrier_01" },
        { kind = "MOUNT", text = "Mounts", x = 202,
            icon = "Interface\\Icons\\Ability_Mount_RidingHorse" },
    }
    for _, toggle in ipairs(toggles) do
        local kind = toggle.kind
        local button = F.CreateSetButton(listFrame,
            toggle.text, toggle.x, -6, 190, function()
                F.petSection = kind
                F.GetDB().petsSection = kind
                F.petSearchText = ""
                if F.petSearchBox then
                    F.petSearchBox:SetText("")
                end
                if F.petsScroll then
                    F.petsScroll:SetVerticalScroll(0)
                end
                F.RefreshPets()
            end)
        local icon = button:CreateTexture(nil, "ARTWORK")
        icon:SetWidth(20)
        icon:SetHeight(20)
        icon:SetPoint("LEFT", button, "LEFT", 6, 0)
        icon:SetTexture(toggle.icon)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        button.label:ClearAllPoints()
        button.label:SetPoint("CENTER", button, "CENTER", 12, 0)
        -- CreateSetButton resets the border on leave;
        -- restore the selected-tab highlight instead.
        -- 1.4.45: recolor this toggle only; a full
        -- RefreshPets per hover-leave rebuilt the grid
        -- and reloaded the preview model.
        button:SetScript("OnLeave", function(self)
            local selected = F.petSection == kind
            self:SetBackdropBorderColor(
                selected and 1 or 0.34,
                selected and 0.82 or 0.27,
                selected and 0.25 or 0.17, 1)
            self:SetBackdropColor(
                selected and 0.25 or 0.08,
                selected and 0.19 or 0.06,
                selected and 0.07 or 0.04, 1)
        end)
        F.petToggleButtons[kind] = button
    end

    -- Name search over the learned companions/mounts of
    -- the current tab, like the Collections search box.
    local searchBox = CreateFrame("EditBox", nil, listFrame)
    searchBox:SetWidth(396)
    searchBox:SetHeight(26)
    searchBox:SetPoint("TOPLEFT", listFrame, "TOPLEFT", 6, -40)
    searchBox:SetAutoFocus(false)
    searchBox:SetMaxLetters(40)
    searchBox:SetFontObject(GameFontHighlight)
    searchBox:SetTextInsets(8, 24, 0, 0)
    searchBox:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    searchBox:SetBackdropColor(0.03, 0.025, 0.02, 1)
    searchBox:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    searchBox:SetText(F.petSearchText or "")
    local searchPlaceholder = searchBox:CreateFontString(nil,
        "OVERLAY", "GameFontDisable")
    searchPlaceholder:SetPoint("LEFT", searchBox, "LEFT", 8, 0)
    searchPlaceholder:SetText("Search")
    F.petSearchPlaceholder = searchPlaceholder
    local clearButton = CreateFrame("Button", nil, searchBox)
    clearButton:SetWidth(20)
    clearButton:SetHeight(20)
    clearButton:SetPoint("RIGHT", searchBox, "RIGHT", -3, 0)
    clearButton.label = clearButton:CreateFontString(nil,
        "OVERLAY", "GameFontNormal")
    clearButton.label:SetPoint("CENTER", clearButton,
        "CENTER", 0, 0)
    clearButton.label:SetTextColor(0.78, 0.72, 0.58)
    clearButton.label:SetText("x")
    clearButton:SetScript("OnClick", function()
        searchBox:SetText("")
        searchBox:ClearFocus()
    end)
    clearButton:SetScript("OnEnter", function(self)
        self.label:SetTextColor(1, 0.82, 0.25)
    end)
    clearButton:SetScript("OnLeave", function(self)
        self.label:SetTextColor(0.78, 0.72, 0.58)
    end)
    searchBox:SetScript("OnTextChanged", function(self)
        F.petSearchText = self:GetText() or ""
        if F.petsScroll then
            F.petsScroll:SetVerticalScroll(0)
        end
        -- 1.4.45: coalesce keystrokes into one grid
        -- rebuild (scheduler "pets" kind).
        if F.ScheduleRefresh then
            F.ScheduleRefresh("pets", 0.1)
        elseif F.RefreshPets then
            F.RefreshPets()
        end
    end)
    searchBox:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)
    searchBox:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        self:ClearFocus()
    end)
    F.petSearchBox = searchBox

    local scroll = CreateFrame("ScrollFrame",
        "CharForeverPetsScroll", listFrame,
        "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", listFrame, "TOPLEFT", 6, -72)
    scroll:SetPoint("BOTTOMRIGHT", listFrame, "BOTTOMRIGHT",
        -28, 6)
    petsChild = CreateFrame("Frame", nil, scroll)
    petsChild:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 0)
    petsChild:SetWidth(374)
    petsChild:SetHeight(290)
    scroll:SetScrollChild(petsChild)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local bar = _G[self:GetName() .. "ScrollBar"]
        if bar then bar:SetValue(bar:GetValue() - delta * 64) end
    end)
    F.petsScroll = scroll

    -- Right: large 3D preview of the selected pet/mount,
    -- name/status, summary and the summon buttons.
    local detailFrame = CreateFrame("Frame", nil, panel)
    detailFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 422, -46)
    detailFrame:SetWidth(248)
    detailFrame:SetHeight(368)
    F.ApplyPanelSkin(detailFrame)
    detailFrame:SetBackdropColor(0.03, 0.025, 0.02, 1)
    detailFrame:EnableMouse(true)

    local preview = CreateFrame("Frame", nil, detailFrame)
    preview:SetPoint("TOPLEFT", detailFrame, "TOPLEFT", 8, -8)
    preview:SetWidth(232)
    preview:SetHeight(216)
    preview:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    preview:SetBackdropColor(0.05, 0.035, 0.025, 1)
    preview:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    preview.icon = preview:CreateTexture(nil, "ARTWORK")
    preview.icon:SetWidth(96)
    preview.icon:SetHeight(96)
    preview.icon:SetPoint("CENTER", preview, "CENTER", 0, 0)
    preview.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local okModel, model = pcall(CreateFrame, "PlayerModel",
        nil, preview)
    if okModel and model then
        preview.model = model
        model:SetPoint("TOPLEFT", preview, "TOPLEFT", 4, -4)
        model:SetPoint("BOTTOMRIGHT", preview,
            "BOTTOMRIGHT", -4, 4)
        model:EnableMouse(true)
        -- Drag the visual to rotate it.
        -- 1.4.45: OnUpdate exists only while dragging.
        local function PetModelUpdate(self)
            local x = GetCursorPosition()
            local delta = x - (self.lastX or x)
            self.lastX = x
            F.petPreviewFacing =
                (F.petPreviewFacing or 0.6) + delta * 0.02
            if self.SetFacing then
                pcall(self.SetFacing, self,
                    F.petPreviewFacing)
            end
        end
        model:SetScript("OnMouseDown", function(self, mouseButton)
            if mouseButton == "LeftButton" then
                self.dragging = true
                self.lastX = GetCursorPosition()
                self:SetScript("OnUpdate", PetModelUpdate)
            end
        end)
        model:SetScript("OnMouseUp", function(self)
            self.dragging = false
            self:SetScript("OnUpdate", nil)
        end)
        model:SetScript("OnHide", function(self)
            self.dragging = false
            self:SetScript("OnUpdate", nil)
            F.petPreviewModelKey = nil
        end)
    end
    preview.name = detailFrame:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    preview.name:SetPoint("TOPLEFT", detailFrame, "TOPLEFT",
        16, -232)
    preview.name:SetWidth(216)
    preview.name:SetHeight(22)
    preview.name:SetJustifyH("CENTER")
    preview.name:SetJustifyV("TOP")
    preview.name:SetTextColor(1, 0.82, 0.25)
    preview.status = detailFrame:CreateFontString(nil,
        "OVERLAY", "GameFontNormal")
    preview.status:SetPoint("TOPLEFT", detailFrame, "TOPLEFT",
        16, -256)
    preview.status:SetWidth(216)
    preview.status:SetHeight(16)
    preview.status:SetJustifyH("CENTER")
    preview.status:SetTextColor(0.78, 0.72, 0.58)
    petsSummaryText = detailFrame:CreateFontString(nil,
        "OVERLAY", "GameFontNormalSmall")
    petsSummaryText:SetPoint("TOPLEFT", detailFrame,
        "TOPLEFT", 16, -274)
    petsSummaryText:SetWidth(216)
    petsSummaryText:SetHeight(42)
    petsSummaryText:SetJustifyH("CENTER")
    petsSummaryText:SetJustifyV("TOP")
    petsSummaryText:SetTextColor(0.92, 0.85, 0.65)
    preview.summonButton = F.CreateSetButton(detailFrame,
        "Summon", 16, -318, 104, function()
            local entry = F.petPreviewEntry
            if entry then
                F.ToggleCompanion(F.petPreviewKind,
                    entry.index, entry.summoned)
            else
                F.Print(F.petPreviewKind == "MOUNT" and
                    "No mounts learned yet." or
                    "No companions learned yet.")
            end
        end)
    preview.randomButton = F.CreateSetButton(detailFrame,
        "Random Pet", 128, -318, 104, function()
            F.SummonRandomCompanion(F.petSection or "CRITTER")
        end)
    F.petPreview = preview

    -- Dragging empty list/detail space moves the window
    -- too, like dragging the panel itself.
    for _, area in ipairs({ listFrame, detailFrame }) do
        area:RegisterForDrag("LeftButton")
        area:SetScript("OnDragStart", function()
            if frame then frame:StartMoving() end
        end)
        area:SetScript("OnDragStop", function()
            if frame then
                frame:StopMovingOrSizing()
                F.SavePosition()
                F.SyncSecureUseButtons()
            end
        end)
    end

    return panel
end

-- Active pet tab (1.4.46) --------------------------------
-- The stock pet paperdoll / reference photo (Devilsaur):
-- model on the left, level/family and the stat table
-- below/right, resistances down the side, experience
-- bar at the bottom. Covers the Hunter pet, Warlock
-- demon, Mage Water Elemental and Death Knight ghoul
-- -- anything on the "pet" unit. Below the bars sits
-- the stock pet action bar (slots 1-10) plus, for
-- Hunters, Feed Pet (6991): one click, one stock
-- action, through secure overlays; nothing automated
-- and no food is ever chosen for the player.
-- Every pet API is guarded by type, so a class/client
-- without one value shows "-" instead of erroring.

function F.ActivePetBar(parent, x, y, width, color)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    bar:SetWidth(width)
    bar:SetHeight(18)
    bar:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    bar:SetBackdropColor(0.02, 0.02, 0.02, 1)
    bar:SetBackdropBorderColor(0.45, 0.42, 0.36, 1)
    bar.fill = bar:CreateTexture(nil, "ARTWORK")
    bar.fill:SetPoint("TOPLEFT", bar, "TOPLEFT", 2, -2)
    bar.fill:SetHeight(14)
    bar.fill:SetWidth(1)
    bar.fill:SetTexture(
        "Interface\\Tooltips\\UI-Tooltip-Background")
    bar.fill:SetVertexColor(color[1], color[2], color[3], 1)
    bar.text = bar:CreateFontString(nil, "OVERLAY",
        "GameFontHighlightSmall")
    bar.text:SetPoint("CENTER", bar, "CENTER", 0, 0)
    bar.text:SetJustifyH("CENTER")
    bar.text:SetShadowColor(0, 0, 0, 1)
    bar.text:SetShadowOffset(1, -1)
    bar.innerWidth = width - 4
    return bar
end

function F.SetActivePetBar(bar, value, maximum, text, color)
    if not bar then return end
    if color then
        bar.fill:SetVertexColor(color[1], color[2], color[3], 1)
    end
    local fraction = 0
    if value and maximum and maximum > 0 then
        fraction = value / maximum
        if fraction < 0 then fraction = 0 end
        if fraction > 1 then fraction = 1 end
    end
    if fraction > 0 then
        bar.fill:SetWidth(math.max(1,
            bar.innerWidth * fraction))
        bar.fill:Show()
    else
        bar.fill:Hide()
    end
    bar.text:SetText(text or "")
end

function F.ActivePetRow(parent, x, y, width, label, icon)
    local row = CreateFrame("Frame", nil, parent)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    row:SetWidth(width)
    row:SetHeight(20)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints(row)
    row.bg:SetTexture(
        "Interface\\Tooltips\\UI-Tooltip-Background")
    row.bg:SetVertexColor(0.05, 0.04, 0.03, 0.85)
    local labelX = 8
    if icon then
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetWidth(16)
        row.icon:SetHeight(16)
        row.icon:SetPoint("LEFT", row, "LEFT", 6, 0)
        row.icon:SetTexture(icon)
        row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        labelX = 28
    end
    row.label = row:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    row.label:SetPoint("LEFT", row, "LEFT", labelX, 0)
    row.label:SetWidth(width - labelX - 76)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
    row.label:SetTextColor(1, 0.82, 0.25)
    row.label:SetText(label .. ":")
    row.value = row:CreateFontString(nil, "OVERLAY",
        "GameFontHighlightSmall")
    row.value:SetPoint("RIGHT", row, "RIGHT", -8, 0)
    row.value:SetWidth(72)
    row.value:SetJustifyH("RIGHT")
    row.value:SetWordWrap(false)
    row.value:SetText("-")
    return row
end

function F.SetActivePetValue(row, text, posBuff, negBuff)
    if not row then return end
    row.value:SetText(text or "-")
    -- Stock pet paperdoll coloring: white normally,
    -- green only with a positive buff amount, red with
    -- a negative one. The 3.3.5 APIs report negBuff as
    -- a negative number (UnitStat, UnitArmor,
    -- UnitAttackPower, UnitDamage, UnitResistance),
    -- and any negative amount wins over a positive
    -- one, like the player sheet.
    if negBuff and negBuff < 0 then
        row.value:SetTextColor(1, 0.25, 0.25)
    elseif posBuff and posBuff > 0 then
        row.value:SetTextColor(0.2, 1, 0.2)
    else
        row.value:SetTextColor(1, 1, 1)
    end
end

-- Pet resistance values color by the value itself,
-- exactly like stock PetPaperDollFrame_SetResistances:
-- green above 0, white at 0, red below 0 -- not from
-- buff amounts. Alan's Devilsaur has 70 in every
-- school with no buff up, and stock shows those green.
function F.SetResistanceValue(row, text, effective)
    if not row then return end
    local value = effective or 0
    F.SetActivePetValue(row, text,
        value > 0 and value or nil,
        value < 0 and value or nil)
end

-- Stock pet action bar + Feed Pet (1.4.54) ------------
-- Plain icon buttons carry the visuals; secure overlays
-- parented to UIParent (never anchored into the window)
-- carry the clicks, preset out of combat and synced by
-- F.SyncSecurePetButtons like the trinket/tabard use
-- overlays. Left-click: secure type "pet" with the
-- stock pet-bar slot (CastPetAction), or type "spell"
-- for Feed Pet. Right-click on a pet ability toggles
-- autocast in PreClick, like the default pet bar --
-- TogglePetAutocast is protected, so in combat it
-- refuses with a chat message instead of erroring.
-- The overlays stay shown and mouse-armed faded; a
-- secure enter snippet hides one the mouse crosses
-- while the sheet/Pet tab is not up, so a faded
-- overlay never eats a click behind the closed sheet,
-- and shows it again on hover when the tab is up
-- (opening the tab already in combat works on hover;
-- position/attributes re-sync out of combat).
function F.SyncSecurePetButtons()
    local buttons = F.securePetButtons
    if not buttons then return end
    local open = frame and frame:IsShown() and
        currentTab == "pet" and F.GetDB().sidePanelOpen and
        panels.pet and panels.pet:IsShown()
    local lockdown = InCombatLockdown()
    local noop = ATTRIBUTE_NOOP or ""
    for _, overlay in ipairs(buttons) do
        overlay:SetAlpha(open and 1 or 0)
        if not lockdown then
            local plain = overlay.plainButton
            overlay:Show()
            overlay:SetFrameStrata("MEDIUM")
            overlay:SetFrameLevel(1000)
            overlay:RegisterForClicks("LeftButtonUp",
                "RightButtonUp")
            -- One stock action on plain left-click only;
            -- every modified click is a noop, like the
            -- default pet bar buttons.
            if plain and plain.cfEnabled then
                if plain.cfKind == "feed" then
                    overlay:SetAttribute("type1", "spell")
                    overlay:SetAttribute("spell1",
                        plain.cfSpellName or "Feed Pet")
                else
                    overlay:SetAttribute("type1", "pet")
                    overlay:SetAttribute("action1",
                        plain.cfSlot)
                end
            else
                overlay:SetAttribute("type1", noop)
            end
            overlay:SetAttribute("type2", noop)
            -- Preset for the secure PreClick wrap: it
            -- re-arms type1 only while the sheet and Pet
            -- tab are actually shown, so a faded overlay
            -- under a stationary mouse can never cast
            -- behind the closed sheet.
            overlay:SetAttribute("cfkind",
                plain and plain.cfKind or "")
            overlay:SetAttribute("cfaction",
                plain and plain.cfSlot or 0)
            overlay:SetAttribute("cfspell",
                plain and plain.cfSpellName or "")
            overlay:SetAttribute("cfenabled",
                plain and plain.cfEnabled and 1 or 0)
            overlay:SetAttribute("cfnoop", noop)
            for _, mod in ipairs({ "shift", "ctrl", "alt",
                "alt-shift", "ctrl-shift", "alt-ctrl",
                "alt-ctrl-shift" }) do
                overlay:SetAttribute(mod .. "-type1", noop)
                overlay:SetAttribute(mod .. "-type2", noop)
            end
            if plain and plain.GetLeft and plain:GetLeft() and
                plain:GetTop() then
                local ratio = plain:GetEffectiveScale() /
                    UIParent:GetEffectiveScale()
                overlay:SetWidth(plain:GetWidth() * ratio)
                overlay:SetHeight(plain:GetHeight() * ratio)
                overlay:ClearAllPoints()
                overlay:SetPoint("TOPLEFT", UIParent,
                    "BOTTOMLEFT", plain:GetLeft() * ratio,
                    plain:GetTop() * ratio)
            end
            overlay:EnableMouse(true)
            overlay:SetHitRectInsets(0, 0, 0, 0)
        end
    end
end

function F.RefreshPetAbilities()
    local view = F.activePetView
    if not view or not view.abilityButtons then return end
    local hasPet = UnitExists and UnitExists("pet") and
        UnitName and UnitName("pet")
    for _, button in ipairs(view.abilityButtons) do
        if button.cfKind == "feed" then
            -- Stock Feed Pet (6991), Hunter only: click
            -- the spell, then click the food in your
            -- bags yourself. Nothing is auto-fed.
            local name, _, icon
            if type(GetSpellInfo) == "function" then
                name, _, icon = GetSpellInfo(6991)
            end
            button.cfSpellName = name or "Feed Pet"
            button.cfName = button.cfSpellName
            local known = true
            if type(IsSpellKnown) == "function" then
                known = IsSpellKnown(6991) and true or false
            end
            local usable = known and hasPet
            if usable and type(IsUsableSpell) ==
                "function" then
                usable = IsUsableSpell(6991) and true or
                    false
            end
            button.cfEnabled = known and hasPet and
                true or false
            button.icon:SetTexture(icon or
                "Interface\\Icons\\Ability_Hunter_BeastCall")
            button.icon:SetDesaturated(not usable)
            button:SetBackdropBorderColor(
                usable and 0.85 or 0.34,
                usable and 0.68 or 0.27,
                usable and 0.25 or 0.17, 1)
            local start, duration, enable = 0, 0, 0
            if type(GetSpellCooldown) == "function" then
                start, duration, enable =
                    GetSpellCooldown(6991)
            end
            if button.cooldown then
                button.cooldown:SetCooldown(start or 0,
                    duration or 0)
            end
        else
            local slot = button.cfSlot
            local name, subtext, texture, isToken, isActive,
                autoCastAllowed, autoCastEnabled
            if type(GetPetActionInfo) == "function" then
                name, subtext, texture, isToken, isActive,
                    autoCastAllowed, autoCastEnabled =
                    GetPetActionInfo(slot)
            end
            if isToken then
                -- Stock tokens: name/texture are global
                -- string/texture keys (PET_ACTION_ATTACK
                -- and friends), resolved like PetActionBar.
                name = name and _G[name] or name
                texture = texture and _G[texture] or texture
            end
            button.cfName = name
            button.cfSubtext = subtext
            button.cfAutoCastAllowed = autoCastAllowed
            button.cfAutoCastEnabled = autoCastEnabled
            button.cfEnabled = hasPet and name and
                true or false
            if name and texture then
                button.icon:SetTexture(texture)
                button.icon:Show()
            else
                button.icon:Hide()
            end
            local usable = button.cfEnabled
            if usable and type(GetPetActionSlotUsable) ==
                "function" then
                usable = GetPetActionSlotUsable(slot) and
                    true or false
            end
            button.icon:SetDesaturated(not usable)
            if isActive then
                button:SetBackdropBorderColor(0.2, 1, 0.2, 1)
            elseif usable then
                button:SetBackdropBorderColor(0.48, 0.38,
                    0.19, 1)
            else
                button:SetBackdropBorderColor(0.34, 0.27,
                    0.17, 1)
            end
            if button.autoCast then
                if autoCastAllowed then
                    button.autoCast:Show()
                    if autoCastEnabled then
                        button.autoCast:SetVertexColor(
                            0.2, 1, 0.2, 1)
                    else
                        button.autoCast:SetVertexColor(
                            0.45, 0.45, 0.45, 1)
                    end
                else
                    button.autoCast:Hide()
                end
            end
            local start, duration = 0, 0
            if type(GetPetActionCooldown) == "function" then
                start, duration = GetPetActionCooldown(slot)
            end
            if button.cooldown then
                button.cooldown:SetCooldown(start or 0,
                    duration or 0)
            end
        end
    end
    F.SyncSecurePetButtons()
end

F.RefreshActivePet = function()
    local view = F.activePetView
    if not view then return end
    local hasPet = UnitExists and UnitExists("pet") and
        UnitName and UnitName("pet")
    if not hasPet then
        F.activePetModelKey = nil
        view.title:SetText("Pet")
        view.name:SetText("No active pet")
        view.levelLine:SetText("")
        view.happiness:SetText("")
        if view.happinessIcon then
            view.happinessIcon:Hide()
        end
        view.empty:Show()
        if view.model then view.model:Hide() end
        view.icon:SetTexture(
            "Interface\\Icons\\Ability_Hunter_BeastCall")
        view.icon:Show()
        F.SetActivePetBar(view.healthBar, 0, 1, "Health -")
        F.SetActivePetBar(view.powerBar, 0, 1, "Power -")
        F.SetActivePetBar(view.xpBar, 0, 1, "Experience -")
        for _, row in pairs(view.rows) do
            F.SetActivePetValue(row, "-")
        end
        for _, row in pairs(view.resistRows) do
            F.SetActivePetValue(row, "-")
        end
        view.diet:SetText("")
        view.extra:SetText("")
        F.RefreshPetAbilities()
        return
    end
    view.empty:Hide()

    local name = UnitName("pet")
    local family = UnitCreatureFamily and
        UnitCreatureFamily("pet")
    local creatureType = UnitCreatureType and
        UnitCreatureType("pet")
    local level = UnitLevel and UnitLevel("pet")
    view.title:SetText(name)
    view.name:SetText(name)
    local levelLine = "Level " .. (level or "?")
    if family and family ~= "" then
        levelLine = levelLine .. " " .. family
    elseif creatureType and creatureType ~= "" then
        levelLine = levelLine .. " " .. creatureType
    end
    view.levelLine:SetText(levelLine)

    -- Happiness (Hunter pets): 1 Unhappy, 2 Content,
    -- 3 Happy, plus the damage percentage it gives.
    local happinessText = ""
    if view.happinessIcon then
        view.happinessIcon:Hide()
    end
    if type(GetPetHappiness) == "function" then
        local ok, happiness, damagePct, loyaltyRate =
            pcall(GetPetHappiness)
        if ok and happiness then
            local word = happiness == 3 and "Happy" or
                happiness == 2 and "Content" or
                happiness == 1 and "Unhappy" or nil
            if word then
                happinessText = "Happiness: " .. word
                if damagePct and damagePct ~= 100 then
                    happinessText = happinessText .. " (" ..
                        damagePct .. "% damage)"
                end
                if happiness == 3 then
                    view.happiness:SetTextColor(0.2, 1, 0.2)
                elseif happiness == 2 then
                    view.happiness:SetTextColor(1, 0.82, 0.25)
                else
                    view.happiness:SetTextColor(1, 0.25, 0.25)
                end
                -- Stock happiness face, like the original
                -- pet panel: UI-PetHappiness texcoords per
                -- level (3 happy green, 2 content, 1
                -- unhappy), stock tooltip on hover.
                if view.happinessIcon and
                    view.happinessIcon.texture then
                    local left = (3 - happiness) * 0.1875
                    view.happinessIcon.texture:SetTexCoord(
                        left, left + 0.1875, 0, 0.359375)
                    view.happinessIcon.happiness = happiness
                    view.happinessIcon.damagePct = damagePct
                    view.happinessIcon.loyaltyRate =
                        loyaltyRate
                    view.happinessIcon:Show()
                end
            end
        end
    end
    view.happiness:SetText(happinessText)

    -- Model: reload only when the pet itself changes
    -- (GUID, else name+family+level), never on the
    -- stat/health refresh bursts.
    local guid = UnitGUID and UnitGUID("pet")
    local modelKey = guid or (name .. ":" ..
        (family or creatureType or "") .. ":" ..
        (level or ""))
    local modelShown = false
    if view.model and view.model.SetUnit then
        if F.activePetModelKey == modelKey and
            view.model:IsShown() then
            modelShown = true
        else
            local ok = pcall(view.model.SetUnit,
                view.model, "pet")
            if ok then
                F.activePetModelKey = modelKey
                view.model:Show()
                if view.model.SetFacing then
                    pcall(view.model.SetFacing, view.model,
                        F.activePetFacing or 0.6)
                end
                if view.model.SetPosition then
                    pcall(view.model.SetPosition,
                        view.model, 0, 0, 0)
                end
                modelShown = true
            else
                F.activePetModelKey = nil
            end
        end
    end
    if modelShown then
        view.icon:Hide()
    else
        if view.model then view.model:Hide() end
        local petIcon
        if type(GetPetIcon) == "function" then
            local ok, icon = pcall(GetPetIcon)
            if ok then petIcon = icon end
        end
        view.icon:SetTexture(petIcon or
            "Interface\\Icons\\Ability_Hunter_BeastCall")
        view.icon:Show()
    end
    if view.portrait then
        pcall(SetPortraitTexture, view.portrait, "pet")
    end

    local health = UnitHealth and UnitHealth("pet")
    local healthMax = UnitHealthMax and UnitHealthMax("pet")
    F.SetActivePetBar(view.healthBar, health, healthMax,
        "Health " .. F.FormatNum(health) .. " / " ..
        F.FormatNum(healthMax))
    local powerType, powerToken
    if type(UnitPowerType) == "function" then
        powerType, powerToken = UnitPowerType("pet")
    end
    local power, powerMax
    if type(UnitPower) == "function" then
        power = UnitPower("pet")
        powerMax = UnitPowerMax and UnitPowerMax("pet")
    end
    local powerName = powerToken and
        string.upper(string.sub(powerToken, 1, 1)) ..
        string.lower(string.sub(powerToken, 2)) or "Power"
    local powerColors = {
        MANA = { 0.10, 0.35, 0.95 },
        FOCUS = { 1, 0.50, 0.10 },
        ENERGY = { 0.95, 0.85, 0.10 },
        RAGE = { 0.90, 0.10, 0.10 },
    }
    F.SetActivePetBar(view.powerBar, power, powerMax,
        powerName .. " " .. F.FormatNum(power) .. " / " ..
        F.FormatNum(powerMax),
        powerColors[powerToken or ""] or
        { 0.10, 0.35, 0.95 })

    -- Experience: Hunter pets level with XP; demons,
    -- elementals and ghouls report no next level.
    local xpText = "Experience -"
    local currXP, nextXP
    if type(GetPetExperience) == "function" then
        local ok, curr, nxt = pcall(GetPetExperience)
        if ok then currXP, nextXP = curr, nxt end
    end
    if currXP and nextXP and nextXP > 0 then
        xpText = "Experience " .. F.FormatNum(currXP) ..
            " / " .. F.FormatNum(nextXP)
    elseif level and UnitLevel and
        level >= (UnitLevel("player") or level) then
        xpText = "Experience - (at your level)"
    end
    F.SetActivePetBar(view.xpBar, currXP, nextXP, xpText)

    -- Base stats, effective value with stock buff
    -- coloring: white normally, green only when the
    -- API reports a positive buff amount, red when it
    -- reports a negative one (negBuff is negative).
    local statLabels = { "Strength", "Agility", "Stamina",
        "Intellect", "Spirit" }
    for i, label in ipairs(statLabels) do
        local _, effective, posBuff, negBuff =
            F.Call(UnitStat, "pet", i)
        F.SetActivePetValue(view.rows[label],
            F.Num(effective), posBuff, negBuff)
    end
    local apBase, apPos, apNeg =
        F.Call(UnitAttackPower, "pet")
    local attackPower = apBase and
        (apBase + (apPos or 0) + (apNeg or 0)) or nil
    F.SetActivePetValue(view.rows.Power,
        F.FormatNum(attackPower), apPos, apNeg)
    -- Stock PaperDollFrame_SetDamage colors Damage from
    -- the total bonus: physical bonus amounts plus the
    -- percent modifier (UnitDamage's seventh return),
    -- with an epsilon around zero.
    local dmgLow, dmgHigh, _, _, dmgPos, dmgNeg,
        dmgPercent = F.Call(UnitDamage, "pet")
    local damageText = "-"
    local dmgBonus = 0
    if dmgLow and dmgHigh then
        damageText = math.floor(dmgLow) .. " - " ..
            math.floor(dmgHigh)
        local percent = dmgPercent or 1
        if percent ~= 0 then
            local baseAvg = ((dmgLow / percent) +
                (dmgHigh / percent)) * 0.5 -
                (dmgPos or 0) - (dmgNeg or 0)
            dmgBonus = (baseAvg + (dmgPos or 0) +
                (dmgNeg or 0)) * percent - baseAvg
            if dmgBonus < 0.1 and dmgBonus > -0.1 then
                dmgBonus = 0
            end
        end
    end
    F.SetActivePetValue(view.rows.Damage, damageText,
        dmgBonus > 0 and dmgBonus or nil,
        dmgBonus < 0 and dmgBonus or nil)
    local spellBonus
    if type(GetPetSpellBonusDamage) == "function" then
        local ok, value = pcall(GetPetSpellBonusDamage)
        if ok then spellBonus = tonumber(value) end
    end
    -- Spell Bonus is itself a bonus amount (inherited
    -- spell damage): the stock pet sheet shows it
    -- green when positive (Alan's photo: +201 green),
    -- white at zero.
    F.SetActivePetValue(view.rows["Spell Bonus"],
        spellBonus and
        ((spellBonus > 0 and "+" or "") ..
            F.FormatNum(spellBonus)) or "-",
        spellBonus and spellBonus > 0 and spellBonus or nil,
        spellBonus and spellBonus < 0 and spellBonus or nil)
    -- UnitArmor returns base, effective, armor, posBuff,
    -- negBuff: the buff amounts are the fourth/fifth
    -- returns. Reading the third (the armor value
    -- itself) as posBuff made Armor always green.
    local _, armor, _, armorPos, armorNeg =
        F.Call(UnitArmor, "pet")
    F.SetActivePetValue(view.rows.Armor,
        F.FormatNum(armor), armorPos, armorNeg)

    for _, entry in ipairs(view.resistSchools) do
        local _, effective =
            F.Call(UnitResistance, "pet", entry.school)
        F.SetResistanceValue(view.resistRows[entry.name],
            F.Num(effective), effective)
    end

    -- Diet: its own row under Resistances, gold label
    -- and white value like the stock pet sheet. Read
    -- every food type (a bear eats six; the old code
    -- stopped at five), falling back to the stable
    -- API for the current pet (slot 0) if needed.
    local foodTypes = {}
    local function CollectFoodTypes(fn, arg)
        if type(fn) ~= "function" then return end
        local results = { pcall(fn, arg) }
        if not results[1] then return end
        for i = 2, #results do
            local part = results[i]
            if type(part) == "table" then
                for _, item in ipairs(part) do
                    if type(item) == "string" and
                        item ~= "" then
                        foodTypes[#foodTypes + 1] = item
                    end
                end
            elseif type(part) == "string" and
                part ~= "" then
                foodTypes[#foodTypes + 1] = part
            end
        end
    end
    CollectFoodTypes(GetPetFoodTypes)
    if #foodTypes == 0 then
        CollectFoodTypes(GetStablePetFoodTypes, 0)
    end
    if #foodTypes > 0 then
        view.diet:SetText("|cffffd100Diet:|r " ..
            table.concat(foodTypes, ", "))
    else
        view.diet:SetText("")
    end
    -- Loyalty / remaining time, where reported, under
    -- the diet row (or in its place when there is no
    -- diet, e.g. a demon, elemental or ghoul).
    local extra = {}
    if type(GetPetLoyalty) == "function" then
        local ok, loyalty = pcall(GetPetLoyalty)
        if ok and loyalty and loyalty ~= "" then
            extra[#extra + 1] = "Loyalty: " .. loyalty
        end
    end
    if type(GetPetTimeRemaining) == "function" then
        local ok, remaining = pcall(GetPetTimeRemaining)
        remaining = ok and tonumber(remaining) or nil
        if remaining and remaining > 0 then
            local seconds = math.floor(remaining / 1000)
            extra[#extra + 1] = "Time remaining: " ..
                math.floor(seconds / 60) .. ":" ..
                string.format("%02d", seconds % 60)
        end
    end
    view.extra:ClearAllPoints()
    view.extra:SetPoint("TOPLEFT", view.dietParent,
        "TOPLEFT", 10, #foodTypes > 0 and -336 or -306)
    view.extra:SetText(table.concat(extra, "\n"))
    F.RefreshPetAbilities()
end

function F.CreateActivePetPanel(parent)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, -88)
    panel:SetWidth(676)
    panel:SetHeight(420)
    F.ApplyPanelSkin(panel)
    panel:SetBackdropColor(0.03, 0.025, 0.02, 1)
    panel:SetFrameLevel(30)
    local panelBg = panel:CreateTexture(nil, "BACKGROUND")
    panelBg:SetPoint("TOPLEFT", panel, "TOPLEFT", 3, -3)
    panelBg:SetPoint("BOTTOMRIGHT", panel,
        "BOTTOMRIGHT", -3, 3)
    panelBg:SetTexture(
        "Interface\\Tooltips\\UI-Tooltip-Background")
    panelBg:SetVertexColor(0.03, 0.025, 0.02, 1)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function()
        if frame then frame:StartMoving() end
    end)
    panel:SetScript("OnDragStop", function()
        if frame then
            frame:StopMovingOrSizing()
            F.SavePosition()
            F.SyncSecureUseButtons()
        end
    end)

    local view = { rows = {}, resistRows = {} }
    F.activePetView = view

    local titleBar = CreateFrame("Frame", nil, panel)
    titleBar:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -6)
    titleBar:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6, -6)
    titleBar:SetHeight(34)
    titleBar:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    titleBar:SetBackdropColor(0.16, 0.11, 0.06, 1)
    titleBar:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function()
        if frame then frame:StartMoving() end
    end)
    titleBar:SetScript("OnDragStop", function()
        if frame then
            frame:StopMovingOrSizing()
            F.SavePosition()
            F.SyncSecureUseButtons()
        end
    end)
    local titleIcon = titleBar:CreateTexture(nil, "ARTWORK")
    titleIcon:SetWidth(24)
    titleIcon:SetHeight(24)
    titleIcon:SetPoint("LEFT", titleBar, "LEFT", 8, 0)
    titleIcon:SetTexture(
        "Interface\\Icons\\Ability_Hunter_BeastCall")
    titleIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    view.title = titleBar:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    view.title:SetPoint("CENTER", titleBar, "CENTER", 0, 0)
    view.title:SetJustifyH("CENTER")
    view.title:SetTextColor(1, 0.82, 0.25)
    view.title:SetText("Pet")

    -- Left: model, identity and bars, like the photo.
    local leftFrame = CreateFrame("Frame", nil, panel)
    leftFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -46)
    leftFrame:SetWidth(408)
    leftFrame:SetHeight(368)
    F.ApplyPanelSkin(leftFrame)
    leftFrame:SetBackdropColor(0.03, 0.025, 0.02, 1)
    leftFrame:EnableMouse(true)

    view.portrait = leftFrame:CreateTexture(nil, "ARTWORK")
    view.portrait:SetWidth(40)
    view.portrait:SetHeight(40)
    view.portrait:SetPoint("TOPLEFT", leftFrame,
        "TOPLEFT", 10, -8)
    view.portrait:SetTexture(
        "Interface\\Icons\\Ability_Hunter_BeastCall")
    view.portrait:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    view.name = leftFrame:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    view.name:SetPoint("TOPLEFT", leftFrame, "TOPLEFT",
        58, -8)
    view.name:SetWidth(190)
    view.name:SetHeight(22)
    view.name:SetJustifyH("LEFT")
    view.name:SetTextColor(1, 1, 1)
    view.levelLine = leftFrame:CreateFontString(nil,
        "OVERLAY", "GameFontNormal")
    view.levelLine:SetPoint("TOPLEFT", leftFrame,
        "TOPLEFT", 58, -30)
    view.levelLine:SetWidth(340)
    view.levelLine:SetJustifyH("LEFT")
    view.levelLine:SetTextColor(1, 0.82, 0.25)
    view.happiness = leftFrame:CreateFontString(nil,
        "OVERLAY", "GameFontNormalSmall")
    view.happiness:SetPoint("TOPRIGHT", leftFrame,
        "TOPRIGHT", -10, -10)
    view.happiness:SetWidth(180)
    view.happiness:SetJustifyH("RIGHT")

    local modelFrame = CreateFrame("Frame", nil, leftFrame)
    modelFrame:SetPoint("TOPLEFT", leftFrame, "TOPLEFT",
        8, -54)
    modelFrame:SetWidth(392)
    modelFrame:SetHeight(178)
    modelFrame:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    modelFrame:SetBackdropColor(0.05, 0.035, 0.025, 1)
    modelFrame:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    view.icon = modelFrame:CreateTexture(nil, "ARTWORK")
    view.icon:SetWidth(96)
    view.icon:SetHeight(96)
    view.icon:SetPoint("CENTER", modelFrame, "CENTER", 0, 0)
    view.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local okModel, petModel = pcall(CreateFrame,
        "PlayerModel", nil, modelFrame)
    if okModel and petModel then
        view.model = petModel
        petModel:SetPoint("TOPLEFT", modelFrame,
            "TOPLEFT", 4, -4)
        petModel:SetPoint("BOTTOMRIGHT", modelFrame,
            "BOTTOMRIGHT", -4, 4)
        petModel:EnableMouse(true)
        -- Drag to rotate; OnUpdate only while dragging.
        local function ActivePetModelUpdate(self)
            local x = GetCursorPosition()
            local delta = x - (self.lastX or x)
            self.lastX = x
            F.activePetFacing =
                (F.activePetFacing or 0.6) + delta * 0.02
            if self.SetFacing then
                pcall(self.SetFacing, self,
                    F.activePetFacing)
            end
        end
        petModel:SetScript("OnMouseDown",
            function(self, mouseButton)
                if mouseButton == "LeftButton" then
                    self.lastX = GetCursorPosition()
                    self:SetScript("OnUpdate",
                        ActivePetModelUpdate)
                end
            end)
        petModel:SetScript("OnMouseUp", function(self)
            self:SetScript("OnUpdate", nil)
        end)
        petModel:SetScript("OnHide", function(self)
            self:SetScript("OnUpdate", nil)
            F.activePetModelKey = nil
        end)
    end
    -- Stock pet panel top-left icons (Alan's photo):
    -- rotate left / rotate right over the model, with
    -- the happiness face under them. Hold a rotate
    -- button to keep turning; dragging still works.
    local function RotatePetModel(step)
        F.activePetFacing =
            (F.activePetFacing or 0.6) + step
        if view.model and view.model.SetFacing then
            pcall(view.model.SetFacing, view.model,
                F.activePetFacing)
        end
    end
    if F.CreateModelButton then
        local rotLeft = F.CreateModelButton(modelFrame,
            "rotleft", 8, -8, function(elapsed)
                RotatePetModel(-(elapsed and
                    elapsed * 1.6 or 0.18))
            end, "Rotate left (hold)", true)
        local rotRight = F.CreateModelButton(modelFrame,
            "rotright", 40, -8, function(elapsed)
                RotatePetModel(elapsed and
                    elapsed * 1.6 or 0.18)
            end, "Rotate right (hold)", true)
        local level = modelFrame:GetFrameLevel() + 5
        rotLeft:SetFrameLevel(level)
        rotRight:SetFrameLevel(level)
    end
    local happinessIcon = CreateFrame("Frame", nil,
        modelFrame)
    happinessIcon:SetWidth(30)
    happinessIcon:SetHeight(30)
    happinessIcon:SetPoint("TOPLEFT", modelFrame,
        "TOPLEFT", 8, -38)
    happinessIcon:SetFrameLevel(
        modelFrame:GetFrameLevel() + 5)
    happinessIcon:EnableMouse(true)
    happinessIcon.texture =
        happinessIcon:CreateTexture(nil, "OVERLAY")
    happinessIcon.texture:SetAllPoints(happinessIcon)
    happinessIcon.texture:SetTexture(
        "Interface\\PetPaperDollFrame\\UI-PetHappiness")
    happinessIcon.texture:SetTexCoord(0, 0.1875,
        0, 0.359375)
    happinessIcon:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local word = _G["PET_HAPPINESS" ..
            (self.happiness or 3)]
        GameTooltip:SetText(word or "Happiness")
        if self.damagePct and PET_DAMAGE_PERCENTAGE then
            GameTooltip:AddLine(string.format(
                PET_DAMAGE_PERCENTAGE, self.damagePct),
                1, 1, 1)
        end
        if self.loyaltyRate and
            self.loyaltyRate > 0 and GAINING_LOYALTY then
            GameTooltip:AddLine(GAINING_LOYALTY,
                0.2, 1, 0.2)
        end
        GameTooltip:Show()
    end)
    happinessIcon:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    happinessIcon:Hide()
    view.happinessIcon = happinessIcon
    view.empty = modelFrame:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    view.empty:SetPoint("TOPLEFT", modelFrame, "TOPLEFT",
        24, -112)
    view.empty:SetWidth(344)
    view.empty:SetHeight(56)
    view.empty:SetJustifyH("CENTER")
    view.empty:SetJustifyV("TOP")
    view.empty:SetTextColor(0.78, 0.72, 0.58)
    view.empty:SetText("Summon your Hunter pet, Warlock " ..
        "demon, Mage Water Elemental or Death Knight " ..
        "ghoul to see it here.")

    view.healthBar = F.ActivePetBar(leftFrame, 8, -238,
        392, { 0.10, 0.75, 0.20 })
    view.powerBar = F.ActivePetBar(leftFrame, 8, -260,
        392, { 0.10, 0.35, 0.95 })
    view.xpBar = F.ActivePetBar(leftFrame, 8, -282,
        392, { 0.55, 0.25, 0.85 })

    -- Stock pet action bar + Feed Pet (1.4.54): the
    -- default pet bar's ten slots in stock order, with
    -- the Hunter Feed Pet spell first for Hunters.
    -- Plain buttons show icon/cooldown/autocast; the
    -- secure overlays (UIParent, not anchored here)
    -- carry the clicks. See F.RefreshPetAbilities.
    local abilitiesTitle = leftFrame:CreateFontString(nil,
        "OVERLAY", "GameFontNormal")
    abilitiesTitle:SetPoint("TOPLEFT", leftFrame,
        "TOPLEFT", 8, -304)
    abilitiesTitle:SetTextColor(1, 0.82, 0.25)
    abilitiesTitle:SetText("Pet Abilities")
    local abilitiesHint = leftFrame:CreateFontString(nil,
        "OVERLAY", "GameFontNormalSmall")
    abilitiesHint:SetPoint("TOPRIGHT", leftFrame,
        "TOPRIGHT", -8, -306)
    abilitiesHint:SetJustifyH("RIGHT")
    abilitiesHint:SetTextColor(0.78, 0.72, 0.58)
    abilitiesHint:SetText("Right-click: autocast")
    view.abilityButtons = {}
    F.securePetButtons = {}
    local _, playerClass = UnitClass("player")
    local isHunter = playerClass == "HUNTER"
    local abilityCount = isHunter and 11 or 10
    local abilitySize = isHunter and 32 or 34
    local abilityGap = isHunter and 3 or 5
    local function PetAbilityEnter(self)
        local plain = self.plainButton or self
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if plain.cfKind == "feed" then
            local shown = false
            if GameTooltip.SetSpellByID then
                shown = pcall(GameTooltip.SetSpellByID,
                    GameTooltip, 6991)
            end
            if not shown then
                GameTooltip:SetText(plain.cfName or
                    "Feed Pet", 1, 0.82, 0.25)
                GameTooltip:AddLine("Feed your pet the " ..
                    "selected item. Feeding your pet " ..
                    "increases happiness.", 1, 1, 1, true)
            end
            GameTooltip:AddLine("Click, then click the " ..
                "food in your bags.", 0.78, 0.72, 0.58)
        elseif plain.cfName then
            local shown = false
            if GameTooltip.SetPetAction then
                shown = pcall(GameTooltip.SetPetAction,
                    GameTooltip, plain.cfSlot)
            end
            if not shown then
                GameTooltip:SetText(plain.cfName,
                    1, 0.82, 0.25)
                if plain.cfSubtext and
                    plain.cfSubtext ~= "" then
                    GameTooltip:AddLine(plain.cfSubtext,
                        0.78, 0.72, 0.58)
                end
            end
            if plain.cfAutoCastAllowed then
                GameTooltip:AddLine(plain.cfAutoCastEnabled
                    and "Autocast on. Right-click to " ..
                        "turn it off."
                    or "Autocast off. Right-click to " ..
                        "turn it on.", 0.78, 0.72, 0.58)
            end
        else
            GameTooltip:SetText("Empty pet action slot",
                0.78, 0.72, 0.58)
        end
        GameTooltip:Show()
    end
    local function PetAbilityLeave()
        GameTooltip:Hide()
    end
    for index = 1, abilityCount do
        local kind = (isHunter and index == 1) and
            "feed" or "pet"
        local slot = isHunter and (index - 1) or index
        local button = CreateFrame("Button", nil, leftFrame)
        button:SetWidth(abilitySize)
        button:SetHeight(abilitySize)
        button:SetPoint("TOPLEFT", leftFrame, "TOPLEFT",
            8 + (index - 1) * (abilitySize + abilityGap),
            -322)
        button:SetBackdrop({
            bgFile = "Interface\\Tooltips\\" ..
                "UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\" ..
                "UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 10,
            insets = { left = 2, right = 2, top = 2,
                bottom = 2 },
        })
        button:SetBackdropColor(0.05, 0.04, 0.03, 1)
        button:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
        button:EnableMouse(false)
        button.cfKind = kind
        button.cfSlot = slot
        button.icon = button:CreateTexture(nil, "ARTWORK")
        button.icon:SetPoint("TOPLEFT", button,
            "TOPLEFT", 2, -2)
        button.icon:SetPoint("BOTTOMRIGHT", button,
            "BOTTOMRIGHT", -2, 2)
        button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        button.autoCast = button:CreateTexture(nil,
            "OVERLAY")
        button.autoCast:SetAllPoints(button)
        button.autoCast:SetTexture(
            "Interface\\Buttons\\UI-AutoCastableOverlay")
        button.autoCast:Hide()
        button.cooldown = CreateFrame("Cooldown", nil,
            button, "CooldownFrameTemplate")
        button.cooldown:SetAllPoints(button.icon)
        view.abilityButtons[index] = button
        -- Secure overlay: UIParent child, position and
        -- attributes synced out of combat only; alpha
        -- and the enter snippet cover combat.
        local overlay = CreateFrame("Button",
            "CharForeverPetAction" .. index, UIParent,
            "SecureActionButtonTemplate, " ..
            "SecureHandlerEnterLeaveTemplate, " ..
            "SecureHandlerClickTemplate")
        overlay.plainButton = button
        overlay:SetWidth(abilitySize)
        overlay:SetHeight(abilitySize)
        overlay:SetPoint("TOPLEFT", UIParent,
            "TOPLEFT", 0, 0)
        overlay:SetAlpha(0)
        overlay:EnableMouse(true)
        overlay:SetHitRectInsets(0, 0, 0, 0)
        overlay:SetFrameStrata("MEDIUM")
        overlay:SetFrameLevel(1000)
        overlay:RegisterForClicks("LeftButtonUp",
            "RightButtonUp")
        overlay:RegisterForDrag("LeftButton")
        local overlayHighlight = overlay:CreateTexture(
            nil, "HIGHLIGHT")
        overlayHighlight:SetAllPoints(overlay)
        overlayHighlight:SetTexture(
            "Interface\\Buttons\\ButtonHilight-Square")
        overlayHighlight:SetBlendMode("ADD")
        if frame then
            overlay:SetFrameRef("sheet", frame)
        end
        overlay:SetFrameRef("petpanel", panel)
        overlay:SetAttribute("_onenter", [[
            local sheet = self:GetFrameRef("sheet")
            local petpanel = self:GetFrameRef("petpanel")
            if sheet and sheet:IsShown() and petpanel and
                petpanel:IsShown() then
                if not self:IsShown() then self:Show() end
            elseif self:IsShown() then
                self:Hide()
            end
        ]])
        overlay:SetScript("PreClick",
            function(self, mouseButton)
                local plain = self.plainButton
                if not (frame and frame:IsShown() and
                    currentTab == "pet" and panels.pet and
                    panels.pet:IsShown()) then
                    return
                end
                if mouseButton ~= "RightButton" or
                    IsAltKeyDown() or IsShiftKeyDown() or
                    IsControlKeyDown() then
                    return
                end
                if not plain or plain.cfKind ~= "pet" or
                    not plain.cfAutoCastAllowed then
                    return
                end
                if InCombatLockdown() then
                    F.Print("Autocast cannot be changed " ..
                        "in combat.")
                    return
                end
                if type(TogglePetAutocast) == "function" then
                    pcall(TogglePetAutocast, plain.cfSlot)
                end
                F.ScheduleRefresh("all", 0.15)
            end)
        overlay:SetScript("OnDragStart", function(self)
            local plain = self.plainButton
            if not (frame and frame:IsShown() and
                currentTab == "pet" and panels.pet and
                panels.pet:IsShown()) then
                return
            end
            if not plain or plain.cfKind ~= "pet" or
                not plain.cfEnabled then
                return
            end
            if InCombatLockdown() then
                F.Print("Pet actions cannot be dragged " ..
                    "in combat.")
                return
            end
            if type(PickupPetAction) == "function" then
                pcall(PickupPetAction, plain.cfSlot)
            end
        end)
        if type(overlay.WrapScript) == "function" then
            overlay:WrapScript(overlay, "PreClick", [[
                local sheet = self:GetFrameRef("sheet")
                local petpanel =
                    self:GetFrameRef("petpanel")
                if button == "LeftButton" and sheet and
                    sheet:IsShown() and petpanel and
                    petpanel:IsShown() and
                    self:GetAttribute("cfenabled") == 1 then
                    if self:GetAttribute("cfkind") ==
                        "feed" then
                        self:SetAttribute("type1", "spell")
                        self:SetAttribute("spell1",
                            self:GetAttribute("cfspell"))
                    else
                        self:SetAttribute("type1", "pet")
                        self:SetAttribute("action1",
                            self:GetAttribute("cfaction"))
                    end
                else
                    self:SetAttribute("type1",
                        self:GetAttribute("cfnoop"))
                end
                self:SetAttribute("type2",
                    self:GetAttribute("cfnoop"))
            ]])
        end
        overlay:HookScript("OnEnter", PetAbilityEnter)
        overlay:HookScript("OnLeave", PetAbilityLeave)
        F.securePetButtons[index] = overlay
    end

    -- Right: stat table + resistances, like the photo.
    local rightFrame = CreateFrame("Frame", nil, panel)
    rightFrame:SetPoint("TOPLEFT", panel, "TOPLEFT",
        422, -46)
    rightFrame:SetWidth(248)
    rightFrame:SetHeight(368)
    F.ApplyPanelSkin(rightFrame)
    rightFrame:SetBackdropColor(0.03, 0.025, 0.02, 1)
    rightFrame:EnableMouse(true)

    local statsTitle = rightFrame:CreateFontString(nil,
        "OVERLAY", "GameFontNormal")
    statsTitle:SetPoint("TOPLEFT", rightFrame, "TOPLEFT",
        10, -8)
    statsTitle:SetTextColor(1, 0.82, 0.25)
    statsTitle:SetText("Stats")
    local statLabels = { "Strength", "Agility", "Stamina",
        "Intellect", "Spirit", "Power", "Damage",
        "Spell Bonus", "Armor" }
    for i, label in ipairs(statLabels) do
        view.rows[label] = F.ActivePetRow(rightFrame, 8,
            -26 - (i - 1) * 18, 232, label)
    end

    local resistTitle = rightFrame:CreateFontString(nil,
        "OVERLAY", "GameFontNormal")
    resistTitle:SetPoint("TOPLEFT", rightFrame, "TOPLEFT",
        10, -192)
    resistTitle:SetTextColor(1, 0.82, 0.25)
    resistTitle:SetText("Resistances")
    view.resistSchools = {
        { name = "Arcane", school = 6,
            icon = "Interface\\Icons\\Spell_Arcane_Blast" },
        { name = "Fire", school = 2,
            icon = "Interface\\Icons\\Spell_Fire_FlameBolt" },
        { name = "Nature", school = 3,
            icon = "Interface\\Icons\\Spell_Nature_Lightning" },
        { name = "Frost", school = 4,
            icon = "Interface\\Icons\\Spell_Frost_FrostBolt02" },
        { name = "Shadow", school = 5,
            icon = "Interface\\Icons\\Spell_Shadow_ShadowBolt" },
    }
    for i, entry in ipairs(view.resistSchools) do
        view.resistRows[entry.name] = F.ActivePetRow(
            rightFrame, 8, -210 - (i - 1) * 18, 232,
            entry.name, entry.icon)
    end
    -- Diet row: full-size, clear of the bottom border
    -- (it used to be small faded text squeezed at the
    -- very bottom, easy to miss). Wraps to two lines
    -- for pets that eat many food types.
    view.dietParent = rightFrame
    view.diet = rightFrame:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    view.diet:SetPoint("TOPLEFT", rightFrame, "TOPLEFT",
        10, -306)
    view.diet:SetWidth(228)
    view.diet:SetHeight(28)
    view.diet:SetJustifyH("LEFT")
    view.diet:SetJustifyV("TOP")
    view.diet:SetTextColor(1, 1, 1)
    view.extra = rightFrame:CreateFontString(nil, "OVERLAY",
        "GameFontNormalSmall")
    view.extra:SetPoint("TOPLEFT", rightFrame, "TOPLEFT",
        10, -336)
    view.extra:SetWidth(228)
    view.extra:SetHeight(28)
    view.extra:SetJustifyH("LEFT")
    view.extra:SetJustifyV("TOP")
    view.extra:SetTextColor(0.78, 0.72, 0.58)

    for _, area in ipairs({ leftFrame, rightFrame }) do
        area:RegisterForDrag("LeftButton")
        area:SetScript("OnDragStart", function()
            if frame then frame:StartMoving() end
        end)
        area:SetScript("OnDragStop", function()
            if frame then
                frame:StopMovingOrSizing()
                F.SavePosition()
                F.SyncSecureUseButtons()
            end
        end)
    end
    return panel
end


local MEDIA = "Interface\\AddOns\\CharForever\\media\\"

function F.CreateModelButton(parent, icon, x, y, onClick, tooltip, holdToRepeat)
    local button = CreateFrame("Button", nil, parent)
    button:SetWidth(26)
    button:SetHeight(22)
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    button:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    button:SetBackdropColor(0.09, 0.06, 0.04, 1)
    button:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    local texture = button:CreateTexture(nil, "OVERLAY")
    texture:SetWidth(16)
    texture:SetHeight(16)
    texture:SetPoint("CENTER", 0, 0)
    texture:SetTexture(MEDIA .. icon)
    if holdToRepeat then
        -- Hold to repeat: one step on press, then continuous
        -- rotation/zoom while the mouse stays down.
        -- 1.4.45: OnUpdate exists only while holding (four
        -- buttons ran it every frame the sheet was open).
        local function HoldUpdate(self, elapsed)
            self.holdTime = (self.holdTime or 0) + elapsed
            if self.holdTime > 0.25 then
                onClick(elapsed)
            end
        end
        button:SetScript("OnMouseDown", function(self, mouseButton)
            if mouseButton == "LeftButton" then
                self.holding = true
                self.holdTime = 0
                self:SetScript("OnUpdate", HoldUpdate)
                onClick()
            end
        end)
        button:SetScript("OnMouseUp", function(self)
            self.holding = false
            self:SetScript("OnUpdate", nil)
        end)
        button:SetScript("OnHide", function(self)
            self.holding = false
            self:SetScript("OnUpdate", nil)
        end)
    else
        button:SetScript("OnClick", onClick)
    end
    button:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(1, 0.82, 0.25, 1)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(tooltip)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function(self)
        self.holding = false
        self:SetScript("OnUpdate", nil)
        self:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
        GameTooltip:Hide()
    end)
    return button
end

-- Refresh both player portraits: the clean one in the
-- header and the face on the Character tab button (which
-- replaces the generic head icon). Called on show, on
-- PLAYER_PORTRAIT_UPDATE and after shapeshift settles, so
-- the tab face always matches the current form/helm.
function F.RefreshPortraits()
    -- 1.4.45: closed sheet does no portrait work; OnShow
    -- refreshes both.
    if not frame or not frame:IsShown() then return end
    if frame.portrait then
        SetPortraitTexture(frame.portrait, "player")
    end
    local tab = tabButtons.character
    if tab and tab.portraitTexture then
        SetPortraitTexture(tab.portraitTexture, "player")
        -- Full portrait, no icon-style crop: SetPortraitTexture
        -- already frames the face, cropping would cut it.
        tab.portraitTexture:SetTexCoord(0, 1, 0, 1)
    end
end

function F.CreateTabButton(parent, key, icon, x, tooltip)
    local button = CreateFrame("Button", nil, parent)
    button:SetWidth(28)
    button:SetHeight(28)
    button:SetPoint("TOPRIGHT", parent, "TOPRIGHT", x, -36)
    button:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    button:SetBackdropColor(0.08, 0.06, 0.04, 1)
    button:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
    local texture = button:CreateTexture(nil, "ARTWORK")
    texture:SetPoint("TOPLEFT", 3, -3)
    texture:SetPoint("BOTTOMRIGHT", -3, 3)
    if key == "character" then
        -- The player's own face instead of a generic head
        -- icon; refreshed by F.RefreshPortraits.
        button.portraitTexture = texture
        SetPortraitTexture(texture, "player")
        texture:SetTexCoord(0, 1, 0, 1)
    elseif key == "sets" then
        -- Blizzard's own Equipment Manager button art
        -- (GearManagerToggleButton in 3.3.5 PaperDollFrame.xml:
        -- NormalTexture UI-GearManager-Button, whole texture).
        -- No icon-style crop: it is a full button texture,
        -- cropping would cut the helm/sword art.
        texture:SetTexture(icon)
        texture:SetTexCoord(0, 1, 0, 1)
    else
        texture:SetTexture(icon)
        texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    button:SetScript("OnClick", function() F.SelectTab(key) end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(tooltip)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    tabButtons[key] = button
    return button
end

-- The window itself is plain (the secure trinket buttons
-- are separate overlays), so opening/closing works during
-- combat like the default character sheet.
function F.HideCharForever()
    if not frame then return end
    frame:Hide()
    -- 1.4.62: frame OnHide already cleared a stale
    -- tooltip; this also covers an already-hidden
    -- sheet (OnHide does not fire again).
    F.HideStaleTooltip()
end

function F.CreateMainFrame()
    frame = CreateFrame("Frame", "CharForeverFrame", UIParent)
    frame:SetWidth(700)
    frame:SetHeight(520)
    frame:SetFrameStrata("MEDIUM")
    -- Not SetToplevel: raising the sheet on click could lift
    -- its plain equipment slots over the separate secure
    -- trinket overlays (same MEDIUM strata), swallowing the
    -- right-click that uses the trinket.
    frame:SetToplevel(false)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        F.SavePosition()
        F.SyncSecureUseButtons()
    end)
    F.ApplyWindowSkin(frame)
    frame:Hide()
    tinsert(UISpecialFrames, "CharForeverFrame")

    -- Portrait, top-left, clean without a ring over the photo.
    local iconFrame = CreateFrame("Frame", nil, frame)
    iconFrame:SetWidth(40)
    iconFrame:SetHeight(40)
    iconFrame:SetPoint("TOPLEFT", 6, -3)
    local portrait = iconFrame:CreateTexture(nil, "ARTWORK")
    portrait:SetAllPoints(iconFrame)
    SetPortraitTexture(portrait, "player")
    frame.portrait = portrait

    titleText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    titleText:SetPoint("TOP", frame, "TOP", -138, -12)
    titleText:SetJustifyH("CENTER")
    titleText:SetTextColor(1, 1, 1)

    classText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    classText:SetPoint("TOP", frame, "TOP", -138, -34)
    classText:SetJustifyH("CENTER")
    classText:SetTextColor(1, 0.82, 0.25)

    versionText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    versionText:SetPoint("LEFT", titleText, "RIGHT", 8, -2)

    F.CreateCloseButton(frame, F.HideCharForever)

    -- Expand/collapse arrow under the close button.
    expandButton = CreateFrame("Button", nil, frame)
    expandButton:SetWidth(24)
    expandButton:SetHeight(24)
    expandButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -34)
    expandButton:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    expandButton:SetBackdropColor(0.09, 0.06, 0.04, 1)
    expandButton:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    expandText = expandButton:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    expandText:SetPoint("CENTER", 0, 0)
    expandText:SetTextColor(1, 0.82, 0.25)
    expandText:SetText(F.GetDB().sidePanelOpen and "<" or ">")
    expandButton:SetScript("OnClick", F.ToggleSidePanel)
    expandButton:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(1, 0.82, 0.25, 1)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(F.GetDB().sidePanelOpen and
            "Collapse panel" or "Expand panel")
        GameTooltip:Show()
    end)
    expandButton:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
        GameTooltip:Hide()
    end)

    -- Left: paperdoll + model.
    local doll = CreateFrame("Frame", nil, frame)
    dollFrame = doll
    doll:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -58)
    doll:SetWidth(400)
    doll:SetHeight(448)
    F.ApplyPanelSkin(doll)

    model = CreateFrame("PlayerModel", nil, doll)
    model:SetPoint("TOPLEFT", doll, "TOPLEFT", 46, -34)
    model:SetPoint("BOTTOMRIGHT", doll, "BOTTOMRIGHT", -46, 62)
    model:EnableMouse(true)
    -- 1.4.45: OnUpdate exists only while dragging.
    local function ModelDragUpdate(self)
        local x = GetCursorPosition()
        rotation = rotation + (x - lastCursorX) * 0.01
        lastCursorX = x
        self:SetRotation(rotation)
    end
    model:SetScript("OnMouseDown", function(self, button)
        if button == "LeftButton" then
            draggingModel = true
            local x = GetCursorPosition()
            lastCursorX = x
            self:SetScript("OnUpdate", ModelDragUpdate)
        end
    end)
    model:SetScript("OnMouseUp", function(self)
        draggingModel = false
        self:SetScript("OnUpdate", nil)
    end)
    model:SetScript("OnHide", function(self)
        draggingModel = false
        self:SetScript("OnUpdate", nil)
    end)
    model:SetScript("OnMouseWheel", function(self, delta)
        zoom = math.max(-1.2, math.min(0.8, zoom + delta * 0.12))
        self:SetPosition(zoom, MODEL_CENTER_Y, -0.05)
    end)
    model:EnableMouseWheel(true)

    for i, slot in ipairs(LEFT_SLOTS) do
        local y = -10 - (i - 1) * 46
        F.CreateEquipButton(doll, slot, 8, y)
        F.CreateSwapArrow(doll, slot, 48, y - 10, "left")
    end
    for i, slot in ipairs(RIGHT_SLOTS) do
        local y = -10 - (i - 1) * 46
        F.CreateEquipButton(doll, slot, 354, y)
        F.CreateSwapArrow(doll, slot, 338, y - 10, "right")
    end
    for i, slot in ipairs(BOTTOM_SLOTS) do
        local x = 128 + (i - 1) * 52
        F.CreateEquipButton(doll, slot, x, -390)
        F.CreateSwapArrow(doll, slot, x + 10, -374, "bottom")
    end
    F.CreateSwapMenu()

    -- Centered row under the class/level line, like Forever.
    -- Five 26px buttons with 4px gaps span 146px; anchored by
    -- its top-center to the paperdoll center so it stays
    -- centered with the side panel expanded or collapsed
    -- (ApplySidePanel re-anchors title/class/buttons the
    -- same way).
    modelButtonRow = CreateFrame("Frame", nil, frame)
    modelButtonRow:SetWidth(146)
    modelButtonRow:SetHeight(22)
    modelButtonRow:SetPoint("TOP", doll, "TOP", 0, -6)
    F.CreateModelButton(modelButtonRow, "zoomin", 0, 0, function(elapsed)
        zoom = math.min(0.8, zoom + (elapsed and elapsed * 0.9 or 0.15))
        model:SetPosition(zoom, MODEL_CENTER_Y, -0.05)
    end, "Zoom in (hold)", true)
    F.CreateModelButton(modelButtonRow, "zoomout", 30, 0, function(elapsed)
        zoom = math.max(-1.2, zoom - (elapsed and elapsed * 0.9 or 0.15))
        model:SetPosition(zoom, MODEL_CENTER_Y, -0.05)
    end, "Zoom out (hold)", true)
    F.CreateModelButton(modelButtonRow, "rotleft", 60, 0, function(elapsed)
        rotation = rotation - (elapsed and elapsed * 2.0 or 0.35)
        model:SetRotation(rotation)
    end, "Rotate left (hold)", true)
    F.CreateModelButton(modelButtonRow, "rotright", 90, 0, function(elapsed)
        rotation = rotation + (elapsed and elapsed * 2.0 or 0.35)
        model:SetRotation(rotation)
    end, "Rotate right (hold)", true)
    F.CreateModelButton(modelButtonRow, "reset", 120, 0, function()
        rotation, zoom = 0, 0.45
        F.RefreshModel()
    end, "Reset view")

    -- Right: tabs + panels. The Pet tab button exists
    -- only for the stock pet classes; without it the
    -- row starts one slot further right so no gap is
    -- left where it would have been.
    local tabX = F.HasPetTab() and -286 or -254
    F.CreateTabButton(frame, "character",
        "Interface\\Icons\\INV_Misc_Head_Human_01", tabX, "Character")
    tabX = tabX + 32
    F.CreateTabButton(frame, "sets",
        "Interface\\PaperDollInfoFrame\\UI-GearManager-Button",
        tabX, "Equipment Sets")
    tabX = tabX + 32
    F.CreateTabButton(frame, "titles",
        "Interface\\Icons\\INV_Misc_Book_09", tabX, "Titles")
    tabX = tabX + 32
    F.CreateTabButton(frame, "skills",
        "Interface\\Icons\\Trade_Engineering", tabX, "Skills")
    tabX = tabX + 32
    if F.HasPetTab() then
        F.CreateTabButton(frame, "pet",
            "Interface\\Icons\\Ability_Hunter_BeastCall", tabX, "Pet")
        tabX = tabX + 32
    end
    F.CreateTabButton(frame, "pets",
        "Interface\\Icons\\INV_Box_PetCarrier_01", tabX, "Pets & Mounts")
    tabX = tabX + 32
    F.CreateTabButton(frame, "reputation",
        "Interface\\Icons\\INV_Misc_Note_01", tabX, "Reputation")
    tabX = tabX + 32
    F.CreateTabButton(frame, "currency",
        "Interface\\Icons\\INV_Misc_Coin_01", tabX, "Currency")

    local statsPanel
    statsPanel, statsScroll, statsChild =
        F.CreateScrollPanel(frame, 424, -80, 264, 428)
    panels.character = statsPanel

    panels.reputation = F.CreateReputationPanel(frame)

    panels.currency = F.CreateCurrencyPanel(frame)
    panels.sets = F.CreateSetsPanel(frame)
    panels.titles = F.CreateTitlesPanel(frame)
    panels.skills = F.CreateSkillsPanel(frame)
    panels.pets = F.CreatePetsPanel(frame)
    if F.HasPetTab() then
        panels.pet = F.CreateActivePetPanel(frame)
    end
    F.ApplySidePanel(F.GetDB().sidePanelOpen)

    frame:SetScript("OnHide", function()
        -- 1.4.62 (Alan photo): closing the sheet while
        -- hovering an item left its tooltip floating
        -- over the world -- GameTooltip is not a child
        -- of the sheet and the slot OnLeave does not
        -- fire when the parent window hides. Clear a
        -- CharForever-owned tooltip and the hover
        -- state first, on every close path (C toggle,
        -- close button, Esc via UISpecialFrames,
        -- /charforever); other addons' tooltips and
        -- the alpha-0 weapon preset (sheet was already
        -- closed, owner still visible or not ours)
        -- are untouched.
        F.HideStaleTooltip()
        hoveredEquipButton = nil
        hoveredSwapArrow = nil
        if F.SetSwapArrowsHighlighted then
            F.SetSwapArrowsHighlighted(false)
        end
        if F.presettingSwap then return end
        if F.altFlyoutWatcher then
            F.altFlyoutWatcher:Hide()
        end
        F.SyncSecureUseButtons()
        F.CloseSwapMenu()
    end)
    frame:SetScript("OnShow", function()
        if F.presettingSwap then return end
        if F.altFlyoutWatcher then
            F.altFlyoutWatcher:Show()
        end
        -- SelectTab already refreshes everything and syncs
        -- the secure buttons; doing both here too doubled
        -- the open cost (1.4.29 freeze on pressing C).
        -- 1.4.45: opening straight onto a full-width tab
        -- skips the model reload (doll covered); it loads
        -- when a doll tab is selected.
        local tab = F.openingTab or F.GetDB().tab or
            "character"
        F.openingTab = nil
        F.RefreshPortraits()
        local covered = (tab == "reputation" or
            tab == "skills" or tab == "currency" or
            tab == "pets" or tab == "pet") and
            F.GetDB().sidePanelOpen
        if covered then
            F.modelDirty = true
        else
            F.RefreshModel()
        end
        F.SelectTab(tab, true)
    end)
    F.RestorePosition()
    F.SyncSecureUseButtons()
end

function F.ToggleCharForever(tab)
    if not frame then
        if InCombatLockdown() then
            -- Only reachable if the sheet was never built
            -- before combat (the secure use overlays
            -- cannot be created/set up in combat). The frame
            -- is built eagerly on login, so this is just a
            -- fallback: queue the open for combat end.
            if pendingShowTab ~= nil then
                pendingShowTab = nil
                F.Print("CharForever will stay closed.")
            else
                pendingShowTab = tab or ""
                F.Print("CharForever will open when combat ends.")
            end
            return
        end
        F.CreateMainFrame()
    end
    pendingShowTab = nil
    if frame:IsShown() and (not tab or tab == currentTab) then
        F.HideCharForever()
    elseif frame:IsShown() then
        if tab then F.SelectTab(tab) end
    else
        -- OnShow selects the requested tab and syncs once;
        -- re-selecting here after Show() refreshed the
        -- whole sheet (and re-preset weapon lists) twice
        -- per C press.
        F.RestorePosition()
        F.openingTab = tab
        frame:Show()
    end
end

-- Events / hooks -------------------------------------------

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("UNIT_STATS")
eventFrame:RegisterEvent("UNIT_ATTACK_POWER")
eventFrame:RegisterEvent("UNIT_RANGED_ATTACK_POWER")
eventFrame:RegisterEvent("UNIT_DAMAGE")
eventFrame:RegisterEvent("UNIT_ATTACK_SPEED")
eventFrame:RegisterEvent("UNIT_RESISTANCES")
eventFrame:RegisterEvent("UNIT_MAXHEALTH")
eventFrame:RegisterEvent("UNIT_MAXMANA")
eventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
eventFrame:RegisterEvent("UPDATE_INVENTORY_DURABILITY")
eventFrame:RegisterEvent("PLAYER_LEVEL_UP")
eventFrame:RegisterEvent("PLAYER_XP_UPDATE")
eventFrame:RegisterEvent("UPDATE_FACTION")
eventFrame:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
eventFrame:RegisterEvent("PLAYER_PORTRAIT_UPDATE")
eventFrame:RegisterEvent("BAG_UPDATE")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
pcall(eventFrame.RegisterEvent, eventFrame,
    "BAG_UPDATE_COOLDOWN")
pcall(eventFrame.RegisterEvent, eventFrame,
    "EQUIPMENT_SETS_CHANGED")
pcall(eventFrame.RegisterEvent, eventFrame,
    "WEAR_EQUIPMENT_SET")
pcall(eventFrame.RegisterEvent, eventFrame,
    "KNOWN_TITLES_UPDATE")
pcall(eventFrame.RegisterEvent, eventFrame,
    "SKILL_LINES_CHANGED")
pcall(eventFrame.RegisterEvent, eventFrame,
    "CHAT_MSG_SKILL")
pcall(eventFrame.RegisterEvent, eventFrame,
    "COMPANION_LEARNED")
pcall(eventFrame.RegisterEvent, eventFrame,
    "COMPANION_UNLEARNED")
pcall(eventFrame.RegisterEvent, eventFrame,
    "COMPANION_UPDATE")
pcall(eventFrame.RegisterEvent, eventFrame,
    "PET_UI_UPDATE")
pcall(eventFrame.RegisterEvent, eventFrame,
    "UNIT_PET")
pcall(eventFrame.RegisterEvent, eventFrame,
    "UNIT_NAME_UPDATE")
pcall(eventFrame.RegisterEvent, eventFrame,
    "PET_BAR_UPDATE")
pcall(eventFrame.RegisterEvent, eventFrame,
    "PET_BAR_UPDATE_COOLDOWN")
pcall(eventFrame.RegisterEvent, eventFrame,
    "SPELLS_CHANGED")
pcall(eventFrame.RegisterEvent, eventFrame,
    "UNIT_PET_EXPERIENCE")
pcall(eventFrame.RegisterEvent, eventFrame,
    "UNIT_HEALTH")
pcall(eventFrame.RegisterEvent, eventFrame,
    "UNIT_POWER")
pcall(eventFrame.RegisterEvent, eventFrame,
    "UNIT_MANA")
pcall(eventFrame.RegisterEvent, eventFrame,
    "UNIT_ENERGY")
pcall(eventFrame.RegisterEvent, eventFrame,
    "UNIT_FOCUS")
pcall(eventFrame.RegisterEvent, eventFrame,
    "MODIFIER_STATE_CHANGED")
-- Shapeshift/form changes (druid forms, etc.): refresh the
-- 3D model so leaving Tree Form shows the character again
-- without closing/reopening the sheet.
pcall(eventFrame.RegisterEvent, eventFrame,
    "UPDATE_SHAPESHIFT_FORM")
pcall(eventFrame.RegisterEvent, eventFrame,
    "UPDATE_SHAPESHIFT_FORMS")
pcall(eventFrame.RegisterEvent, eventFrame,
    "UNIT_MODEL_CHANGED")
pcall(eventFrame.RegisterEvent, eventFrame,
    "UNIT_DISPLAYPOWER")
-- Buffs/debuffs that move crit, spell power, haste or the
-- green/red coloring without a UNIT_STATS-style event.
pcall(eventFrame.RegisterEvent, eventFrame,
    "UNIT_AURA")
-- Trinket/tabard cooldown spiral starting while the sheet is open.
pcall(eventFrame.RegisterEvent, eventFrame,
    "SPELL_UPDATE_COOLDOWN")

-- 1.4.44: coalesced refresh scheduler. A form change
-- (Metamorphosis cast/expire, druid shapeshift) fires a
-- burst of events at once; before, each one rebuilt the
-- model and the whole sheet immediately, plus two more
-- full refreshes were scheduled per form event -- over
-- a dozen full rebuilds per form change, in combat.
-- Now each kind (model, whole sheet, equipment) keeps
-- only its earliest deadline, so the burst becomes one
-- refresh of each kind ~0.15-0.2s later, and a stream
-- of events never postpones it forever. Display only:
-- nothing here equips, uses or casts anything.
function F.FormSignature()
    local form = 0
    if type(GetShapeshiftForm) == "function" then
        form = GetShapeshiftForm() or 0
    end
    -- Metamorphosis (47241) is an aura, not a stance:
    -- it swaps the model without a shapeshift index.
    local meta = 0
    if type(UnitAura) == "function" then
        for i = 1, 40 do
            local name, _, _, _, _, _, _, _, _, _, spellId =
                UnitAura("player", i, "HELPFUL")
            if not name then break end
            if spellId == 47241 then meta = 1 break end
        end
    end
    return form .. ":" .. meta
end

-- 1.4.45: one scheduler closure for the addon's life
-- (ScheduleRefresh used to allocate + SetScript a new
-- OnUpdate on every event of a burst), a "pets" kind for
-- search keystrokes, and equipment+all due together run
-- as the single RefreshAll pass that already includes
-- equipment.
local function RefreshSchedulerUpdate(self)
    local pending = F.pendingRefresh
    if not pending then
        F.refreshTimerArmed = nil
        self:SetScript("OnUpdate", nil)
        return
    end
    local now = GetTime()
    local shown = frame and frame:IsShown()
    if pending.model and now >= pending.model then
        pending.model = nil
        if shown then
            F.RefreshModel()
            F.RefreshPortraits()
        else
            -- Closed sheet does no model work; the
            -- model reloads when it opens (OnShow /
            -- SelectTab back to the paperdoll).
            F.modelDirty = true
        end
    end
    -- 1.4.56: in combat, full-sheet and equipment
    -- refreshes run at most once per 0.5s. Aura,
    -- proc and stat events arrive in a steady
    -- stream with many units around; coalescing to
    -- the earliest 0.15s deadline still rebuilt the
    -- whole sheet ~6x a second while it was open.
    -- A throttled refresh keeps its pending slot
    -- with a pushed deadline, so the final state
    -- always lands; out of combat nothing changes.
    local lockdown = InCombatLockdown()
    local allDue = pending.all and now >= pending.all
    if allDue and lockdown and F.lastAllRefreshAt
        and now - F.lastAllRefreshAt < 0.5 then
        pending.all = F.lastAllRefreshAt + 0.5
        allDue = false
    end
    if pending.equipment
        and now >= pending.equipment then
        if lockdown and not allDue
            and F.lastEquipmentRefreshAt
            and now - F.lastEquipmentRefreshAt < 0.5 then
            pending.equipment =
                F.lastEquipmentRefreshAt + 0.5
        else
            pending.equipment = nil
            if shown and not allDue then
                F.lastEquipmentRefreshAt = now
                F.RefreshEquipment()
            end
        end
    end
    if allDue then
        pending.all = nil
        if shown then
            F.lastAllRefreshAt = now
            F.RefreshAll()
        end
    end
    if pending.petpanel and now >= pending.petpanel then
        pending.petpanel = nil
        if shown and currentTab == "pet"
            and F.RefreshActivePet then
            -- The pet panel is current again; other
            -- tabs force a rebuild on SelectTab.
            F.panelDirty = nil
            F.RefreshActivePet()
        end
    end
    if pending.pets and now >= pending.pets then
        pending.pets = nil
        if shown and currentTab == "pets" and
            F.RefreshPets then
            F.RefreshPets()
        end
    end
    if pending.petbar and now >= pending.petbar then
        pending.petbar = nil
        if shown and currentTab == "pet" and
            F.RefreshPetAbilities then
            F.RefreshPetAbilities()
        end
    end
    if not pending.model and not pending.equipment and
        not pending.all and not pending.pets and
        not pending.petbar and not pending.petpanel then
        F.pendingRefresh = nil
        F.refreshTimerArmed = nil
        self:SetScript("OnUpdate", nil)
    end
end

function F.ScheduleRefresh(kind, delay)
    F.pendingRefresh = F.pendingRefresh or {}
    local deadline = GetTime() + (delay or 0.15)
    local current = F.pendingRefresh[kind]
    if not current or deadline < current then
        F.pendingRefresh[kind] = deadline
    end
    if not F.refreshTimerArmed then
        F.refreshTimerArmed = true
        eventFrame:SetScript("OnUpdate",
            RefreshSchedulerUpdate)
    end
end

eventFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "PLAYER_REGEN_ENABLED" then
        -- Re-apply the secure overlays' position/mouse/
        -- hit-rect state now that protected toggles are
        -- allowed again (also covers a window moved or
        -- scaled during combat).
        F.SyncSecureUseButtons()
        if F.GetDB().useEquipmentManager and
            type(SetCVar) == "function" then
            pcall(SetCVar, "equipmentManager", "1")
        end
        if pendingShowTab ~= nil then
            local tab = pendingShowTab
            pendingShowTab = nil
            F.ToggleCharForever(tab ~= "" and tab or nil)
        end
        return
    end
    if event == "BAG_UPDATE_COOLDOWN" or
        event == "SPELL_UPDATE_COOLDOWN" or
        event == "PET_BAR_UPDATE_COOLDOWN" then
        if frame and frame:IsShown() then
            -- 1.4.55: coalesce pet-bar cooldown refreshes
            -- (SPELL_UPDATE_COOLDOWN fires on every GCD);
            -- BAG_UPDATE_COOLDOWN only moves equipment
            -- cooldowns, never the pet bar.
            if event ~= "BAG_UPDATE_COOLDOWN" and
                currentTab == "pet" and
                F.RefreshPetAbilities then
                F.ScheduleRefresh("petbar", 0.1)
            end
            -- 1.4.56: only BAG_UPDATE_COOLDOWN moves
            -- equipment cooldown spirals (trinkets and
            -- tabard are items). SPELL_UPDATE_COOLDOWN
            -- fires on every GCD in combat and used to
            -- schedule an equipment refresh each time.
            if event == "BAG_UPDATE_COOLDOWN" then
                F.ScheduleRefresh("equipment", 0.15)
            end
        end
        return
    end
    -- 1.4.56: current health/power only. The sheet
    -- shows max health/power (UNIT_MAXHEALTH /
    -- UNIT_MAXMANA below still refresh), so every
    -- hit, heal and mana/energy/focus tick on the
    -- player used to schedule a full rebuild for
    -- nothing. The Pet tab does show current bars:
    -- refresh just that panel, coalesced. Every
    -- other unit (target, party, raid, focus,
    -- mouseover, the nameplate crowd) returns here
    -- at once, before any panel work.
    if event == "UNIT_HEALTH" or event == "UNIT_POWER"
        or event == "UNIT_MANA" or event == "UNIT_ENERGY"
        or event == "UNIT_FOCUS" then
        if arg1 == "pet" and frame and frame:IsShown()
            and currentTab == "pet" then
            F.ScheduleRefresh("petpanel", 0.25)
        end
        return
    end
    -- 1.4.55: unit events for anyone but player/pet
    -- (target, raid, focus, ...) used to fall through to
    -- the bottom ScheduleRefresh("all"), rebuilding the
    -- sheet every 0.15s while it was open in a raid.
    -- Pet-only stat/health/power events likewise only
    -- refresh while the Pet tab is up; they still mark
    -- the panel dirty for the next tab open.
    if event == "UNIT_STATS" or
        event == "UNIT_ATTACK_POWER" or
        event == "UNIT_RANGED_ATTACK_POWER" or
        event == "UNIT_DAMAGE" or
        event == "UNIT_ATTACK_SPEED" or
        event == "UNIT_RESISTANCES" or
        event == "UNIT_MAXHEALTH" or
        event == "UNIT_MAXMANA" or
        event == "UNIT_HEALTH" or
        event == "UNIT_POWER" or
        event == "UNIT_MANA" or
        event == "UNIT_ENERGY" or
        event == "UNIT_FOCUS" or
        event == "UNIT_NAME_UPDATE" or
        event == "PLAYER_PORTRAIT_UPDATE" or
        event == "UNIT_DISPLAYPOWER" or
        event == "UNIT_MODEL_CHANGED" then
        if arg1 ~= "player" and arg1 ~= "pet" then
            return
        end
        if arg1 == "pet" and
            event ~= "UNIT_MODEL_CHANGED" and
            not (frame and frame:IsShown() and
                currentTab == "pet") then
            F.panelDirty = true
            return
        end
    end
    if event == "KNOWN_TITLES_UPDATE" then
        F.knownTitlesCache = nil
    end
    -- 1.4.45: bag/equipment changes bump the bag version
    -- (invalidates weapon-signature / flyout-list caches)
    -- and mark the side panel dirty (sets availability).
    -- Panel-relevant events mark it too; generic stat/aura
    -- bursts no longer rebuild the open side panel.
    if event == "BAG_UPDATE" or
        event == "PLAYER_EQUIPMENT_CHANGED" then
        F.bagVersion = (F.bagVersion or 0) + 1
        F.panelDirty = true
    elseif event == "UPDATE_FACTION" or
        event == "CURRENCY_DISPLAY_UPDATE" or
        event == "KNOWN_TITLES_UPDATE" or
        event == "SKILL_LINES_CHANGED" or
        event == "CHAT_MSG_SKILL" or
        event == "COMPANION_LEARNED" or
        event == "COMPANION_UNLEARNED" or
        event == "COMPANION_UPDATE" or
        event == "PET_UI_UPDATE" or
        event == "PET_BAR_UPDATE" or
        event == "SPELLS_CHANGED" or
        event == "UNIT_PET_EXPERIENCE" or
        event == "UNIT_PET" or
        arg1 == "pet" or
        event == "UNIT_NAME_UPDATE" or
        event == "EQUIPMENT_SETS_CHANGED" or
        event == "WEAR_EQUIPMENT_SET" or
        event == "PLAYER_LEVEL_UP" then
        F.panelDirty = true
    end
    -- 1.4.56: events that only move one side panel
    -- (or nothing on the sheet) used to fall
    -- through to the ScheduleRefresh("all") at the
    -- bottom -- reputation gains, durability loss,
    -- companion updates and other players' pets
    -- rebuilt header + equipment + stats in combat
    -- even on the Character tab. They already marked
    -- the panel dirty above; refresh now only while
    -- their own tab is up (SelectTab forces a
    -- rebuild when the tab opens), and return.
    if event == "ADDON_LOADED" and arg1 ~= ADDON then
        return
    end
    if event == "PLAYER_XP_UPDATE" then
        -- XP is not shown on the sheet; level-ups
        -- refresh the header through PLAYER_LEVEL_UP.
        return
    end
    if event == "UPDATE_INVENTORY_DURABILITY" then
        if frame and frame:IsShown() then
            F.ScheduleRefresh("equipment", 0.25)
        end
        return
    end
    if event == "UNIT_PET" and arg1 ~= "player" then
        -- Another unit's pet appeared/changed.
        return
    end
    if arg1 == "pet" and event ~= "UNIT_AURA"
        and event ~= "UNIT_MODEL_CHANGED" then
        -- Pet stats/name/power-type: only the Pet
        -- panel shows them (model changes keep their
        -- own handler below).
        if frame and frame:IsShown()
            and currentTab == "pet" then
            F.ScheduleRefresh("petpanel", 0.25)
        end
        return
    end
    local sideTab
    if event == "UPDATE_FACTION" then
        sideTab = "reputation"
    elseif event == "CURRENCY_DISPLAY_UPDATE" then
        sideTab = "currency"
    elseif event == "KNOWN_TITLES_UPDATE" then
        sideTab = "titles"
    elseif event == "SKILL_LINES_CHANGED"
        or event == "CHAT_MSG_SKILL" then
        sideTab = "skills"
    elseif event == "EQUIPMENT_SETS_CHANGED"
        or event == "WEAR_EQUIPMENT_SET" then
        sideTab = "sets"
    elseif event == "COMPANION_LEARNED"
        or event == "COMPANION_UNLEARNED"
        or event == "COMPANION_UPDATE" then
        sideTab = "pets"
    elseif event == "PET_UI_UPDATE"
        or event == "PET_BAR_UPDATE"
        or event == "SPELLS_CHANGED"
        or event == "UNIT_PET"
        or event == "UNIT_PET_EXPERIENCE" then
        sideTab = "pet"
    end
    if sideTab then
        if frame and frame:IsShown()
            and currentTab == sideTab then
            if sideTab == "pet" then
                F.ScheduleRefresh("petpanel", 0.25)
            else
                F.ScheduleRefresh("all", 0.25)
            end
        end
        return
    end
    if event == "UNIT_AURA" and arg1 == "pet" then
        if frame and frame:IsShown() and
            currentTab == "pet" then
            F.ScheduleRefresh("petpanel", 0.25)
        end
        return
    end
    if event == "UNIT_AURA" and arg1 ~= "player" then
        return
    end
    if event == "MODIFIER_STATE_CHANGED" then
        -- 1.4.32: pressing Alt in combat froze the client.
        -- Only Shift changes the hover UI (compare tooltip,
        -- arrow highlight), so only a Shift press/release --
        -- or releasing Alt/Ctrl while Shift is held, which
        -- brings the compare back -- rebuilds the tooltip
        -- through the stored cfEnter handler. Never call
        -- GetScript("OnEnter") here: on a weapon overlay
        -- that is the secure enter/leave template script,
        -- and running it from insecure code in combat
        -- re-executes the secure _onenter snippet tainted.
        -- A plain Ctrl press just dims the arrows and
        -- hides any compare tooltip. 1.4.36: pressing Alt
        -- alone while hovering a slot opens its
        -- swap/remove flyout at once (stock behavior);
        -- releasing Alt never closes it here -- the
        -- watcher closes it after the mouse leaves
        -- slot+flyout, so releasing Alt inside the flyout
        -- keeps it open to click.
        local shiftOnly = IsShiftKeyDown() and
            not IsAltKeyDown() and not IsControlKeyDown()
        local altOnly = IsAltKeyDown() and
            not IsShiftKeyDown() and not IsControlKeyDown()
        if altOnly and hoveredEquipButton then
            F.altFlyoutSuppressedSlot = nil
        end
        if altOnly and hoveredEquipButton and
            F.OpenAltSwapMenu and
            F.OpenAltSwapMenu(hoveredEquipButton.slot) then
            F.SetSwapArrowsHighlighted(true)
            GameTooltip:Hide()
            if ShoppingTooltip1 then
                ShoppingTooltip1:Hide()
            end
        elseif hoveredEquipButton and
            (arg1 == "LSHIFT" or arg1 == "RSHIFT" or
             shiftOnly) then
            local onEnter = hoveredEquipButton.cfEnter
            if onEnter then onEnter(hoveredEquipButton) end
        else
            F.SetSwapArrowsHighlighted(shiftOnly or altOnly)
            if not shiftOnly and ShoppingTooltip1 then
                ShoppingTooltip1:Hide()
            end
        end
        return
    end
    if event == "ADDON_LOADED" and arg1 == ADDON then
        if F.GetDB().useEquipmentManager and
            type(SetCVar) == "function" then
            pcall(SetCVar, "equipmentManager", "1")
        end
        if not originalToggleCharacter then
            originalToggleCharacter = ToggleCharacter
            ToggleCharacter = function(tab)
                if tab == "PaperDollFrame" or tab == nil then
                    F.ToggleCharForever("character")
                elseif tab == "ReputationFrame" then
                    F.ToggleCharForever("reputation")
                elseif tab == "TokenFrame" then
                    F.ToggleCharForever("currency")
                elseif tab == "SkillFrame" then
                    F.ToggleCharForever("skills")
                elseif tab == "PetPaperDollFrame" then
                    F.ToggleCharForever("pet")
                else
                    originalToggleCharacter(tab)
                end
            end
        end
        -- Build the sheet (and its secure use overlays)
        -- now, out of combat, so it can open in combat later.
        if not frame and not InCombatLockdown() then
            F.CreateMainFrame()
        end
        return
    end
    if event == "PLAYER_ENTERING_WORLD" then
        if not frame and not InCombatLockdown() then
            F.CreateMainFrame()
        end
    end
    if event == "PLAYER_PORTRAIT_UPDATE" then
        -- Portraits only; this used to also fall
        -- through to a full sheet refresh.
        F.RefreshPortraits()
        return
    end
    if event == "UNIT_AURA" then
        -- arg1 == "player" here (others returned above).
        -- Ordinary auras only move stats/colors; the model
        -- reloads only when the form signature changed
        -- (Metamorphosis gained/lost). All coalesced, so a
        -- buff/proc burst in combat stays one refresh.
        if F.FormSignature() ~= F.lastFormSignature then
            F.ScheduleRefresh("model", 0.2)
        end
        if frame and frame:IsShown() then
            F.ScheduleRefresh("all", 0.2)
        end
        return
    end
    if event == "UNIT_MODEL_CHANGED" and arg1 == "pet" then
        F.activePetModelKey = nil
        if frame and frame:IsShown() and
            currentTab == "pet" then
            -- RefreshActivePet reloads the pet model
            -- when the key was cleared above.
            F.ScheduleRefresh("petpanel", 0.2)
        end
        return
    end
    if event == "UPDATE_SHAPESHIFT_FORM" or
        event == "UPDATE_SHAPESHIFT_FORMS" or
        (event == "UNIT_DISPLAYPOWER" and arg1 == "player") or
        (event == "UNIT_MODEL_CHANGED" and arg1 == "player") then
        -- One coalesced reload with portraits/stats, not
        -- an immediate rebuild plus two scheduled ones.
        -- A repeated model event with the same signature
        -- right after a reload is the echo of our own
        -- SetUnit; ignore it instead of looping.
        local signature = F.FormSignature()
        local echo = event == "UNIT_MODEL_CHANGED" and
            signature == F.lastFormSignature and
            F.lastModelReload and
            GetTime() - F.lastModelReload < 1
        if not echo then
            F.ScheduleRefresh("model", 0.2)
        end
        if frame and frame:IsShown() then
            F.ScheduleRefresh("all", 0.2)
        end
        return
    end
    if event == "BAG_UPDATE" or
        event == "PLAYER_EQUIPMENT_CHANGED" then
        if not InCombatLockdown() then
            -- 1.4.45: hidden-sheet bag bursts debounce;
            -- equipment changes and an open sheet sync now.
            if event == "BAG_UPDATE" and
                not (frame and frame:IsShown()) and
                F.ScheduleWeaponSync then
                F.ScheduleWeaponSync()
            else
                F.SyncSecureWeaponButtons()
            end
        end
    end
    if event == "PLAYER_EQUIPMENT_CHANGED" then
        F.gearScoreCache = nil
    end
    if frame and frame:IsShown() then
        if event == "PLAYER_EQUIPMENT_CHANGED" then
            F.CloseSwapMenu()
            F.SyncSecureUseButtons()
            F.ScheduleRefresh("equipment", 0.15)
            F.ScheduleRefresh("model", 0.15)
        end
        -- Stat/aura-adjacent events arrive in bursts (a
        -- form change fires many UNIT_* at once); one
        -- coalesced sheet refresh covers them all.
        F.ScheduleRefresh("all", 0.15)
    end
end)

SLASH_CHARFOREVER1 = "/charforever"
SLASH_CHARFOREVER2 = "/cforever"
SlashCmdList["CHARFOREVER"] = function(msg)
    msg = string.lower(string.trim(msg or ""))
    if msg == "" then
        F.ToggleCharForever()
    elseif msg == "default" then
        if originalToggleCharacter then
            originalToggleCharacter("PaperDollFrame")
        end
    elseif msg == "reputation" or msg == "rep" then
        F.ToggleCharForever("reputation")
    elseif msg == "currency" then
        F.ToggleCharForever("currency")
    elseif msg == "sets" or msg == "set" then
        F.ToggleCharForever("sets")
    elseif msg == "titles" or msg == "title" then
        F.ToggleCharForever("titles")
    elseif msg == "skills" or msg == "skill" then
        F.ToggleCharForever("skills")
    elseif msg == "pet" then
        if F.HasPetTab() then
            F.ToggleCharForever("pet")
        else
            F.Print("The Pet tab is only for Hunter, " ..
                "Warlock, Mage and Death Knight, " ..
                "like the stock sheet.")
            F.ToggleCharForever("character")
        end
    elseif msg == "pets" or msg == "companions" then
        F.OpenPetsSection("CRITTER")
    elseif msg == "mounts" or msg == "mount" then
        F.OpenPetsSection("MOUNT")
    elseif msg == "reset" then
        local db = F.GetDB()
        db.point, db.relPoint, db.x, db.y = nil, nil, nil, nil
        db.scale = 1
        db.sidePanelOpen = true
        if frame then
            F.RestorePosition()
            F.ApplySidePanel(true)
            F.SyncSecureUseButtons()
        end
        F.Print("Position and scale reset.")
    elseif string.sub(msg, 1, 5) == "scale" then
        local value = tonumber(string.sub(msg, 7))
        if value and value >= 0.5 and value <= 1.5 then
            F.GetDB().scale = value
            if frame then
                frame:SetScale(value)
                F.SyncSecureUseButtons()
            end
            F.Print("Scale set to " .. value .. ".")
        else
            F.Print("Usage: /charforever scale 0.5-1.5")
        end
    elseif msg == "debug" then
        F.Print("Version " .. VERSION .. " shown=" ..
            tostring(frame and frame:IsShown()) ..
            " lockdown=" .. tostring(InCombatLockdown()) ..
            " petPreviewSource=" ..
            tostring(F.petPreviewSource))
        for _, slot in ipairs({ 6, 13, 14, 19 }) do
            local overlay = secureUseButtons[slot]
            local plain = equipButtons[slot]
            if overlay and plain then
                local left, right, top, bottom =
                    overlay:GetHitRectInsets()
                F.Print("use slot " .. slot ..
                    " overlay mouse=" ..
                    tostring(overlay:IsMouseEnabled()) ..
                    " alpha=" ..
                    string.format("%.2f", overlay:GetAlpha()) ..
                    " strata=" .. overlay:GetFrameStrata() ..
                    " level=" .. overlay:GetFrameLevel() ..
                    " type2=" ..
                    tostring(overlay:GetAttribute("type2")) ..
                    " slot=" ..
                    tostring(overlay:GetAttribute("slot")) ..
                    " hit=" .. tostring(left) .. "," ..
                    tostring(right) .. "," .. tostring(top) ..
                    "," .. tostring(bottom) ..
                    " at " ..
                    string.format("%.0f,%.0f",
                        overlay:GetLeft() or -1,
                        overlay:GetTop() or -1) ..
                    " plain level=" .. plain:GetFrameLevel() ..
                    " at " ..
                    string.format("%.0f,%.0f",
                        plain:GetLeft() or -1,
                        plain:GetTop() or -1))
            else
                F.Print("use slot " .. slot .. " overlay missing")
            end
        end
        for _, slot in ipairs({ 16, 17, 18 }) do
            local overlay = secureWeaponButtons[slot]
            if overlay then
                F.Print("weapon slot " .. slot ..
                    " overlay shown=" ..
                    tostring(overlay:IsShown()) ..
                    " mouse=" ..
                    tostring(overlay:IsMouseEnabled()) ..
                    " alpha=" ..
                    string.format("%.2f", overlay:GetAlpha()) ..
                    " type1=" ..
                    tostring(overlay:GetAttribute("type1")) ..
                    " macro=" ..
                    tostring(overlay:GetAttribute(
                        "macrotext1")) ..
                    " alt-type1=" ..
                    tostring(overlay:GetAttribute(
                        "alt-type1")) ..
                    " alt-macro=" ..
                    tostring(overlay:GetAttribute(
                        "alt-macrotext1")) ..
                    " cfform=" ..
                    tostring(overlay:GetAttribute(
                        "state-cfform")) ..
                    " expected=" ..
                    tostring(overlay.expectedLink) ..
                    " locked=" ..
                    tostring(F.WeaponSwapLocked(slot,
                        overlay.bag, overlay.bagSlot)) ..
                    " at " ..
                    string.format("%.0f,%.0f",
                        overlay:GetLeft() or -1,
                        overlay:GetTop() or -1))
            else
                F.Print("weapon slot " .. slot ..
                    " overlay missing")
            end
            local rows = secureWeaponSwapButtons[slot]
            local armed, shownRows = 0, 0
            if rows then
                for _, rowOverlay in ipairs(rows) do
                    if rowOverlay.expectedLink then
                        armed = armed + 1
                    end
                    if rowOverlay:IsShown() then
                        shownRows = shownRows + 1
                    end
                end
            end
            local poolCount = 0
            if F.weaponPool and F.weaponPool[slot] then
                for _ in pairs(F.weaponPool[slot]) do
                    poolCount = poolCount + 1
                end
            end
            F.Print("weapon swap list " .. slot ..
                " preset rows=" .. armed ..
                " pool=" .. poolCount ..
                " shown rows=" .. shownRows ..
                " menu shown=" ..
                tostring(swapMenu and swapMenu:IsShown()) ..
                " menu slot=" .. tostring(swapSlot))
        end
    elseif msg == "version" then
        F.Print("Version " .. VERSION)
    else
        F.Print("Commands: /charforever, reputation, currency, " ..
            "sets, titles, skills, pet, pets, mounts, default, " ..
            "reset, " ..
            "debug, " ..
            "scale <0.5-1.5>, version")
    end
end
