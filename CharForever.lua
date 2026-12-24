-- CharForever 1.4.0
-- Character sheet in WoW Forever style for WoW 3.3.5a.
-- Dark window, paperdoll + 3D model on the left, stats on
-- the right, plus Sets, Titles, Skills, Pets, Reputation
-- and Currency tabs.

local VERSION = "1.4.0"
local ADDON = "CharForever"

local frame
local model
local titleText, classText, versionText
local equipButtons = {}
local hoveredEquipButton
local altBagButton, altBagOwner, altBagHideAt
local altFlyout, altFlyoutButtons, altFlyoutOwner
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
local pendingHide = false
local dollFrame, swapMenu, swapCatcher, swapTitle, swapEmpty
local swapRows, swapScroll, swapChild
local swapSlot
local swapArrows = {}
local hoveredSwapArrow
local shiftArrowsHighlighted = false
local RefreshSets
local RefreshModel
local selectedSetIndex
local selectedBlizzardSetIndex
local setIconButtons = {}
local setsChild, setsEmptyText, selectedSetText
local equipmentManagerCheck
local RefreshTitles
local RefreshSkills
local RefreshPets
local ShowSetIconPicker
local titlesChild, titlesEmptyText, currentTitleText
local titleRows = {}
local expandButton, expandText
local modelButtonRow
local ApplySidePanel
local pendingSidePanelOpen

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd140CharForever:|r " .. msg)
end

local function GetDB()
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
    return db
end

local function Round(value, digits)
    local mult = 10 ^ (digits or 0)
    return math.floor(value * mult + 0.5) / mult
end

local function Num(value)
    if value == nil then return "-" end
    return tostring(math.floor(value + 0.5))
end

-- Thousands separator for large counts (honor, kills, rep).
local function FormatNum(value)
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

local function Pct(value)
    if value == nil then return "-" end
    return string.format("%.2f%%", value)
end

-- Call a stat API only if it exists on this client; a missing
-- API returns nil (shown as "-") instead of breaking the sheet.
local function Call(fn, ...)
    if fn then return fn(...) end
    return nil
end

local function ApplyWindowSkin(window)
    window:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    window:SetBackdropColor(0.05, 0.035, 0.025, 0.97)
    window:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
end

local function ApplyPanelSkin(panel)
    panel:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    panel:SetBackdropColor(0.03, 0.025, 0.02, 0.92)
    panel:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
end

local function CreateCloseButton(window, onClick)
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

local function SavePosition()
    if not frame then return end
    local db = GetDB()
    local point, _, relPoint, x, y = frame:GetPoint()
    db.point, db.relPoint, db.x, db.y = point, relPoint, x, y
end

local function RestorePosition()
    local db = GetDB()
    frame:ClearAllPoints()
    if db.point then
        frame:SetPoint(db.point, UIParent, db.relPoint or db.point,
            db.x or 0, db.y or 0)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", -80, 0)
    end
    frame:SetScale(db.scale or 1)
end

-- Equipment ------------------------------------------------

local LEFT_SLOTS = { 1, 2, 3, 15, 5, 4, 19, 9 }
local RIGHT_SLOTS = { 10, 6, 7, 8, 11, 12, 13, 14 }
local BOTTOM_SLOTS = { 16, 17, 18 }

local SLOT_TEXTURES = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulder", [4] = "Shirt",
    [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet",
    [9] = "Wrist", [10] = "Hands", [11] = "Finger", [12] = "Finger",
    [13] = "Trinket", [14] = "Trinket", [15] = "Chest",
    [16] = "MainHand", [17] = "SecondaryHand", [18] = "Ranged",
    [19] = "Tabard",
}

local SLOT_NAMES = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulder", [4] = "Shirt",
    [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet",
    [9] = "Wrist", [10] = "Hands", [11] = "Finger", [12] = "Finger",
    [13] = "Trinket", [14] = "Trinket", [15] = "Back",
    [16] = "Main Hand", [17] = "Off Hand", [18] = "Ranged",
    [19] = "Tabard",
}

local function RefreshEquipButton(button)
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

local function RefreshEquipment()
    for _, button in pairs(equipButtons) do
        RefreshEquipButton(button)
    end
end

local function EquipClick(button, mouseButton)
    -- Right-click does nothing here: unequip only by dragging
    -- the item to your bags, or swap with the arrows /
    -- Alt+click. Trinket slots (13/14) are secure buttons
    -- whose right-click uses the trinket (see
    -- CreateEquipButton); UseInventoryItem is protected, so
    -- calling it from addon code would be blocked.
    if mouseButton == "RightButton" then
        return
    end
    local slot = button.slot
    if IsShiftKeyDown() and mouseButton == "LeftButton" then
        local link = GetInventoryItemLink("player", slot)
        if link then
            ChatEdit_InsertLink(link)
        end
        return
    end
    if IsControlKeyDown() and mouseButton == "LeftButton" then
        local link = GetInventoryItemLink("player", slot)
        if link then
            DressUpItemLink(link)
        end
        return
    end
    if InCombatLockdown() then
        Print("You cannot change equipment in combat.")
        return
    end
    if CursorHasItem() then
        PickupInventoryItem(slot)
    else
        PickupInventoryItem(slot)
    end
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
}

local function CloseSwapMenu()
    if swapMenu then swapMenu:Hide() end
    if swapCatcher then swapCatcher:Hide() end
    swapSlot = nil
end

local function EquipBagItem(bag, bagSlot, slot, link)
    if not slot then return false end
    if InCombatLockdown() and slot < 16 then
        Print("You cannot change armor in combat. Weapons only.")
        return false
    end
    -- Equip directly by link into the exact slot first. The old
    -- pickup swap (PickupContainerItem + PickupInventoryItem +
    -- ClearCursor) could silently do nothing / undo itself:
    -- after the swap the cursor holds the previously equipped
    -- item, and ClearCursor returns it to where it came from,
    -- which can swap the old item straight back. EquipItemByName
    -- with a slot also lands rings/trinkets/weapons in the slot
    -- that was clicked, in and out of combat (weapon swap is
    -- allowed in combat; armor is guarded above).
    if link then
        EquipItemByName(link, slot)
        if GetInventoryItemLink("player", slot) == link then
            CloseSwapMenu()
            return true
        end
    end
    if InCombatLockdown() then
        CloseSwapMenu()
        return false
    end
    -- Fallback pickup swap, only while that bag slot still
    -- holds the item we meant to equip.
    if bag and bagSlot and
        (not link or GetContainerItemLink(bag, bagSlot) == link) then
        if CursorHasItem() then ClearCursor() end
        PickupContainerItem(bag, bagSlot)
        if CursorHasItem() then
            PickupInventoryItem(slot)
        end
        if CursorHasItem() then
            -- Cursor now holds the previously equipped item:
            -- put it in the bags explicitly instead of
            -- ClearCursor, which can swap it back.
            PutItemInBackpack()
            if CursorHasItem() then
                for bagIndex = 1, 4 do
                    PutItemInBag(bagIndex + 19)
                    if not CursorHasItem() then break end
                end
            end
            if CursorHasItem() then ClearCursor() end
        end
    end
    CloseSwapMenu()
    return link and
        GetInventoryItemLink("player", slot) == link or false
end

local function GetSwapRow(index)
    if swapRows[index] then return swapRows[index] end
    local row = CreateFrame("Button", nil, swapChild)
    row:SetWidth(238)
    row:SetHeight(30)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints(row)
    row.bg:SetTexture("Interface\\Tooltips\\UI-Tooltip-Background")
    row.bg:SetVertexColor(0.05, 0.04, 0.03, 0.9)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetWidth(24)
    row.icon:SetHeight(24)
    row.icon:SetPoint("LEFT", 4, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.label:SetPoint("LEFT", 34, 0)
    row.label:SetWidth(200)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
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
    row:SetScript("OnClick", function(self)
        -- Click or Alt+click a bag alternative to equip it
        -- into the slot this list was opened for.
        EquipBagItem(self.bag, self.bagSlot, swapSlot, self.link)
    end)
    swapRows[index] = row
    return row
end

local function CreateSwapMenu()
    swapCatcher = CreateFrame("Button", nil, frame)
    swapCatcher:SetAllPoints(UIParent)
    swapCatcher:SetFrameStrata("DIALOG")
    swapCatcher:RegisterForClicks("AnyUp")
    swapCatcher:SetScript("OnClick", CloseSwapMenu)
    swapCatcher:Hide()

    swapMenu = CreateFrame("Frame", "CharForeverSwapMenu", frame)
    swapMenu:SetWidth(272)
    swapMenu:SetFrameStrata("FULLSCREEN_DIALOG")
    swapMenu:SetToplevel(true)
    ApplyWindowSkin(swapMenu)
    swapMenu:Hide()
    tinsert(UISpecialFrames, "CharForeverSwapMenu")

    swapTitle = swapMenu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    swapTitle:SetPoint("TOPLEFT", 10, -8)
    swapTitle:SetTextColor(1, 0.82, 0.25)

    swapEmpty = swapMenu:CreateFontString(nil, "OVERLAY",
        "GameFontHighlightSmall")
    swapEmpty:SetPoint("TOPLEFT", 10, -32)
    swapEmpty:SetWidth(250)
    swapEmpty:SetJustifyH("LEFT")
    swapEmpty:SetText("No items in your bags for this slot.")

    swapScroll = CreateFrame("ScrollFrame", "CharForeverSwapScroll",
        swapMenu, "UIPanelScrollFrameTemplate")
    swapScroll:SetPoint("TOPLEFT", 6, -28)
    swapScroll:SetPoint("BOTTOMRIGHT", -28, 6)
    swapChild = CreateFrame("Frame", nil, swapScroll)
    swapChild:SetWidth(238)
    swapChild:SetHeight(30)
    swapScroll:SetScrollChild(swapChild)
    swapScroll:EnableMouseWheel(true)
    swapScroll:SetScript("OnMouseWheel", function(self, delta)
        local bar = _G[self:GetName() .. "ScrollBar"]
        if bar then bar:SetValue(bar:GetValue() - delta * 62) end
    end)
    swapRows = {}
end

local function OpenSwapMenu(slot, anchor, side)
    if swapSlot == slot and swapMenu and swapMenu:IsShown() then
        CloseSwapMenu()
        return
    end
    swapSlot = slot
    local items = {}
    for bag = 0, 4 do
        for bagSlot = 1, GetContainerNumSlots(bag) do
            local link = GetContainerItemLink(bag, bagSlot)
            if link then
                local name, _, quality, itemLevel, _, _, _, _, equipLoc,
                    texture = GetItemInfo(link)
                local slots = equipLoc and EQUIP_LOC_SLOTS[equipLoc]
                if name and slots then
                    for _, candidate in ipairs(slots) do
                        if candidate == slot then
                            table.insert(items, {
                                bag = bag, bagSlot = bagSlot, link = link,
                                name = name, quality = quality or 1,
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
        if a.quality ~= b.quality then return a.quality > b.quality end
        if a.itemLevel ~= b.itemLevel then
            return a.itemLevel > b.itemLevel
        end
        return a.name < b.name
    end)

    swapTitle:SetText((SLOT_NAMES[slot] or "Slot") .. " (" ..
        #items .. ")")
    local visible = math.min(#items, 10)
    swapMenu:SetHeight(38 + math.max(visible, 1) * 31)
    if #items == 0 then
        swapEmpty:Show()
        swapScroll:Hide()
    else
        swapEmpty:Hide()
        swapScroll:Show()
    end
    for index, item in ipairs(items) do
        local row = GetSwapRow(index)
        row.bag, row.bagSlot, row.link = item.bag, item.bagSlot, item.link
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", swapChild, "TOPLEFT", 0,
            -(index - 1) * 31)
        row.icon:SetTexture(item.texture)
        row.label:SetText(item.name)
        local color = ITEM_QUALITY_COLORS[item.quality]
        if color then
            row.label:SetTextColor(color.r, color.g, color.b)
        else
            row.label:SetTextColor(1, 1, 1)
        end
        row:Show()
    end
    for index = #items + 1, #swapRows do swapRows[index]:Hide() end
    swapChild:SetHeight(math.max(30, #items * 31))
    local bar = _G["CharForeverSwapScrollScrollBar"]
    if bar then bar:SetValue(0) end

    swapMenu:ClearAllPoints()
    if side == "left" then
        swapMenu:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 4, 10)
    elseif side == "right" then
        swapMenu:SetPoint("TOPRIGHT", anchor, "TOPLEFT", -4, 10)
    else
        swapMenu:SetPoint("BOTTOM", anchor, "TOP", 0, 4)
    end
    swapCatcher:Show()
    swapMenu:Show()
    swapMenu:Raise()
    -- Keep the menu inside the window vertically.
    local menuTop = swapMenu:GetTop()
    local frameTop = frame:GetTop()
    local menuBottom = swapMenu:GetBottom()
    local frameBottom = frame:GetBottom()
    if menuTop and frameTop and menuTop > frameTop - 4 then
        local point, relative, relPoint, x, y = swapMenu:GetPoint()
        swapMenu:SetPoint(point, relative, relPoint, x,
            y - (menuTop - (frameTop - 4)))
        menuBottom = swapMenu:GetBottom()
    end
    if menuBottom and frameBottom and menuBottom < frameBottom + 4 then
        local point, relative, relPoint, x, y = swapMenu:GetPoint()
        swapMenu:SetPoint(point, relative, relPoint, x,
            y + ((frameBottom + 4) - menuBottom))
    end
end

local function StyleSwapArrow(arrow, highlighted)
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

-- Holding Shift over an equipped item lights up every swap
-- arrow, so the swap affordance is obvious.
local function SetSwapArrowsHighlighted(highlighted)
    shiftArrowsHighlighted = highlighted and true or false
    for _, arrow in pairs(swapArrows) do
        StyleSwapArrow(arrow,
            shiftArrowsHighlighted or arrow == hoveredSwapArrow)
    end
end

local function CreateSwapArrow(parent, slot, x, y, side)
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
        OpenSwapMenu(slot, self, side)
    end)
    arrow:SetScript("OnEnter", function(self)
        hoveredSwapArrow = self
        StyleSwapArrow(self, true)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Swap " .. (SLOT_NAMES[slot] or "item"))
        GameTooltip:AddLine(
            "Alt+click the equipped item equips the best bag alternative.",
            0.5, 0.5, 0.5)
        GameTooltip:Show()
    end)
    arrow:SetScript("OnLeave", function(self)
        if hoveredSwapArrow == self then hoveredSwapArrow = nil end
        StyleSwapArrow(self, shiftArrowsHighlighted)
        GameTooltip:Hide()
    end)
    return arrow
end


-- Stat difference between a candidate item and the equipped one,
-- shown under the comparison tooltip while holding Alt/Shift.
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
local function AddStatDiffLines(tip, newLink, equippedLink)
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
        if line.diff > 0 then
            tip:AddLine(sign .. line.diff .. " " .. line.name, 0.2, 1, 0.2)
        else
            tip:AddLine(sign .. line.diff .. " " .. line.name, 1, 0.25, 0.25)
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
}
-- Best alternative for an equipment slot sitting in the bags
-- (highest item level, then quality), for Shift comparison.
local function BestBagItemForSlot(slot)
    local bestLink, bestLevel, bestQuality, bestBag, bestBagSlot
    local equippedLink = GetInventoryItemLink("player", slot)
    for bag = 0, 4 do
        for bagSlot = 1, (GetContainerNumSlots(bag) or 0) do
            local link = GetContainerItemLink(bag, bagSlot)
            if link and link ~= equippedLink then
                local _, _, quality, itemLevel, _, _, _, _, equipLoc =
                    GetItemInfo(link)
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


-- "Place In Bags" bag icon, like the default sheet in Alan's
-- photos: holding Alt over an equipped item shows a small bag
-- button between the slot and its tooltip (the tooltip shifts
-- right to make room, comparison tooltip stays to its right).
-- Clicking the bag unequips that item into the bags. Moving
-- the mouse from the slot onto the bag must not dismiss it, so
-- hiding is delayed briefly and cancelled while the mouse is
-- over either the slot or the bag; releasing Alt while already
-- over the bag also keeps it clickable.
local function HideAltBagButton(hideTooltips)
    altBagHideAt = nil
    altBagOwner = nil
    altFlyoutOwner = nil
    if altBagButton then altBagButton:Hide() end
    if altFlyout then altFlyout:Hide() end
    if hideTooltips then
        if ShoppingTooltip1 then ShoppingTooltip1:Hide() end
        GameTooltip:Hide()
    end
end

local function ScheduleAltBagHide()
    if (altBagButton and altBagButton:IsShown()) or
        (altFlyout and altFlyout:IsShown()) then
        altBagHideAt = GetTime() + 0.35
    end
end

local function PlaceEquippedInBags(slot)
    if not GetInventoryItemTexture("player", slot) then return end
    if CursorHasItem() then
        Print("Put down the item on your cursor first.")
        return
    end
    if InCombatLockdown() and slot < 16 then
        Print("You cannot change armor in combat. Weapons only.")
        return
    end
    PickupInventoryItem(slot)
    if not CursorHasItem() then return end
    PutItemInBackpack()
    if CursorHasItem() then
        for bag = 1, 4 do
            PutItemInBag(bag + 19)
            if not CursorHasItem() then break end
        end
    end
    if CursorHasItem() then
        ClearCursor()
        Print("Your bags are full.")
    end
    HideAltBagButton(true)
    RefreshEquipment()
    if RefreshModel then RefreshModel() end
end

local function CreateAltBagButton()
    if altBagButton then return altBagButton end
    local button = CreateFrame("Button", "CharForeverPlaceInBags",
        UIParent)
    button:SetWidth(44)
    button:SetHeight(44)
    button:SetFrameStrata("TOOLTIP")
    button:SetFrameLevel(1000)
    button:SetAlpha(1)
    button:EnableMouse(true)
    button:SetToplevel(true)
    button:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    button:SetBackdropColor(0.08, 0.06, 0.04, 1)
    button:SetBackdropBorderColor(1, 0.82, 0.25, 1)
    button:RegisterForClicks("LeftButtonUp")
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", -2, 2)
    icon:SetTexture("Interface\\Icons\\INV_Misc_Bag_08")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    -- Green down arrow over the bag, like the photos.
    local arrow = button:CreateTexture(nil, "OVERLAY")
    arrow:SetWidth(20)
    arrow:SetHeight(20)
    arrow:SetPoint("TOP", 0, -1)
    arrow:SetTexture("Interface\\Buttons\\Arrow-Down-Up")
    arrow:SetVertexColor(0.2, 1, 0.2)
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(button)
    highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    highlight:SetBlendMode("ADD")
    button:SetScript("OnEnter", function(self)
        altBagHideAt = nil
        if ShoppingTooltip1 then ShoppingTooltip1:Hide() end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Place In Bags")
        if altBagOwner then
            local link = GetInventoryItemLink("player",
                altBagOwner.slot)
            if link then
                GameTooltip:AddLine(link, 0.5, 0.5, 0.5)
            end
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        ScheduleAltBagHide()
    end)
    button:SetScript("OnClick", function()
        if altBagOwner then
            PlaceEquippedInBags(altBagOwner.slot)
        end
    end)
    button:SetScript("OnUpdate", function(self)
        if not altBagHideAt then return end
        if self:IsMouseOver() or
            (altFlyout and altFlyout:IsMouseOver()) or
            (altBagOwner and altBagOwner:IsMouseOver()) then
            altBagHideAt = nil
            return
        end
        if GetTime() >= altBagHideAt then
            local owner = GameTooltip:GetOwner()
            HideAltBagButton(owner == self or
                owner == altBagOwner)
        end
    end)
    button:Hide()
    altBagButton = button
    return button
end

local function ShowAltBagButton(owner)
    local button = CreateAltBagButton()
    altBagOwner = owner
    altBagHideAt = nil
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", owner, "TOPRIGHT", 4, 0)
    button:SetAlpha(1)
    button:EnableMouse(true)
    button:Show()
    button:Raise()
end

-- Alt-hover swap flyout: holding Alt over a slot shows the
-- alternative items for that slot from your bags as clickable
-- icons beside the slot (like the equipment flyout), next to
-- the "Place In Bags" bag icon. Hover an icon for its tooltip
-- and stat change, click it to equip/swap. Moving the mouse
-- from the slot onto the flyout must not dismiss it (shared
-- delayed hide with the bag icon), and releasing Alt while
-- already over the flyout keeps it clickable.
local function BagAlternativesForSlot(slot)
    local items = {}
    local equippedLink = GetInventoryItemLink("player", slot)
    for bag = 0, 4 do
        for bagSlot = 1, (GetContainerNumSlots(bag) or 0) do
            local link = GetContainerItemLink(bag, bagSlot)
            if link and link ~= equippedLink then
                local name, _, quality, itemLevel, _, _, _, _,
                    equipLoc, texture = GetItemInfo(link)
                local slots = equipLoc and EQUIP_LOC_SLOTS[equipLoc]
                if name and slots then
                    for _, candidate in ipairs(slots) do
                        if candidate == slot then
                            local _, count = GetContainerItemInfo(
                                bag, bagSlot)
                            items[#items + 1] = {
                                bag = bag, bagSlot = bagSlot,
                                link = link, name = name,
                                quality = quality or 1,
                                itemLevel = itemLevel or 0,
                                texture = texture, count = count,
                            }
                            break
                        end
                    end
                end
            end
        end
    end
    table.sort(items, function(a, b)
        if a.quality ~= b.quality then return a.quality > b.quality end
        if a.itemLevel ~= b.itemLevel then
            return a.itemLevel > b.itemLevel
        end
        return a.name < b.name
    end)
    return items
end

local function CreateAltFlyout()
    if altFlyout then return altFlyout end
    local flyout = CreateFrame("Frame", "CharForeverAltFlyout",
        UIParent)
    flyout:SetFrameStrata("TOOLTIP")
    flyout:SetFrameLevel(900)
    flyout:SetAlpha(1)
    flyout:EnableMouse(true)
    flyout:SetToplevel(true)
    flyout:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    flyout:SetBackdropColor(0.08, 0.06, 0.04, 1)
    flyout:SetBackdropBorderColor(1, 0.82, 0.25, 1)
    flyout.title = flyout:CreateFontString(nil, "OVERLAY",
        "GameFontNormalSmall")
    flyout.title:SetPoint("TOPLEFT", 8, -6)
    flyout.title:SetTextColor(1, 0.82, 0.25)
    flyout.empty = flyout:CreateFontString(nil, "OVERLAY",
        "GameFontHighlightSmall")
    flyout.empty:SetPoint("TOPLEFT", 8, -24)
    flyout.empty:SetWidth(190)
    flyout.empty:SetJustifyH("LEFT")
    flyout.empty:SetText("No items in your bags for this slot.")
    flyout.more = flyout:CreateFontString(nil, "OVERLAY",
        "GameFontHighlightSmall")
    flyout.more:SetTextColor(0.6, 0.6, 0.6)
    flyout:SetScript("OnEnter", function() altBagHideAt = nil end)
    flyout:SetScript("OnLeave", ScheduleAltBagHide)
    flyout:SetScript("OnUpdate", function(self)
        if not altBagHideAt then return end
        if self:IsMouseOver() or
            (altBagButton and altBagButton:IsMouseOver()) or
            (altFlyoutOwner and altFlyoutOwner:IsMouseOver()) then
            altBagHideAt = nil
            return
        end
        if GetTime() >= altBagHideAt then
            HideAltBagButton(true)
        end
    end)
    altFlyoutButtons = {}
    flyout:Hide()
    altFlyout = flyout
    return flyout
end

local function GetAltFlyoutButton(index)
    if altFlyoutButtons[index] then return altFlyoutButtons[index] end
    local button = CreateFrame("Button", nil, altFlyout)
    button:SetWidth(38)
    button:SetHeight(38)
    -- A plain Button does not reliably receive Alt+clicks
    -- without explicit click registration, and the flyout
    -- parent/tooltip must never sit over the icons: register
    -- every click, enable the mouse and lift the icons above
    -- the flyout (TOOLTIP/900) and the bag icon (TOOLTIP/1000).
    button:RegisterForClicks("AnyUp")
    button:EnableMouse(true)
    button:SetFrameStrata("TOOLTIP")
    button:SetFrameLevel(1002)
    button:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    button:SetBackdropColor(0.08, 0.06, 0.04, 1)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("TOPLEFT", 2, -2)
    button.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button.count = button:CreateFontString(nil, "OVERLAY",
        "NumberFontNormal")
    button.count:SetPoint("BOTTOMRIGHT", -2, 2)
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(button)
    highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    highlight:SetBlendMode("ADD")
    button:SetScript("OnEnter", function(self)
        altBagHideAt = nil
        if ShoppingTooltip1 then ShoppingTooltip1:Hide() end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetBagItem(self.bag, self.bagSlot)
        GameTooltip:AddLine("Click to equip / swap", 0.2, 1, 0.2)
        if altFlyoutOwner then
            local equippedLink = GetInventoryItemLink("player",
                altFlyoutOwner.slot)
            if equippedLink then
                AddStatDiffLines(GameTooltip, self.link, equippedLink)
            end
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", ScheduleAltBagHide)
    local function FlyoutButtonClick(self, mouseButton)
        if mouseButton and mouseButton ~= "LeftButton" then
            return
        end
        -- Use the slot stored on the button when the flyout was
        -- shown, not altFlyoutOwner: the delayed-hide timer can
        -- clear the owner between mouse down and up, which made
        -- the click do nothing. OnMouseUp and OnClick both call
        -- this (Alt+click can swallow one of them), debounced so
        -- the item is equipped exactly once.
        local now = GetTime()
        if self.lastFlyoutClick and
            now - self.lastFlyoutClick < 0.5 then
            return
        end
        self.lastFlyoutClick = now
        local slot = self.targetSlot or
            (altFlyoutOwner and altFlyoutOwner.slot)
        if slot and self.bag and self.bagSlot then
            EquipBagItem(self.bag, self.bagSlot, slot, self.link)
            HideAltBagButton(true)
            RefreshEquipment()
            if RefreshModel then RefreshModel() end
        end
    end
    button:SetScript("OnMouseUp", FlyoutButtonClick)
    button:SetScript("OnClick", FlyoutButtonClick)
    altFlyoutButtons[index] = button
    return button
end

local function ShowAltFlyout(owner)
    local flyout = CreateAltFlyout()
    altFlyoutOwner = owner
    altBagHideAt = nil
    local items = BagAlternativesForSlot(owner.slot)
    local shown = math.min(#items, 20)
    local cols = math.max(1, math.min(shown, 5))
    if shown == 0 then
        flyout:SetWidth(206)
        flyout:SetHeight(48)
        flyout.empty:Show()
        flyout.more:Hide()
    else
        local rows = math.ceil(shown / cols)
        flyout:SetWidth(math.max(cols * 42 + 10, 170))
        flyout:SetHeight(26 + rows * 42 +
            (#items > shown and 16 or 6))
        flyout.empty:Hide()
        if #items > shown then
            flyout.more:SetText("+" .. (#items - shown) ..
                " more (use the swap arrow list)")
            flyout.more:ClearAllPoints()
            flyout.more:SetPoint("BOTTOMLEFT", 8, 6)
            flyout.more:Show()
        else
            flyout.more:Hide()
        end
    end
    flyout.title:SetText("Click to swap (" .. #items .. ")")
    for index = 1, shown do
        local item = items[index]
        local button = GetAltFlyoutButton(index)
        button.bag, button.bagSlot, button.link =
            item.bag, item.bagSlot, item.link
        button.targetSlot = owner.slot
        button:EnableMouse(true)
        button:SetFrameStrata("TOOLTIP")
        button:SetFrameLevel(1002)
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", flyout, "TOPLEFT",
            6 + ((index - 1) % cols) * 42,
            -24 - math.floor((index - 1) / cols) * 42)
        button.icon:SetTexture(item.texture)
        local color = ITEM_QUALITY_COLORS[item.quality]
        if color then
            button:SetBackdropBorderColor(color.r, color.g, color.b, 1)
        else
            button:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
        end
        if item.count and item.count > 1 then
            button.count:SetText(item.count)
        else
            button.count:SetText("")
        end
        button:Show()
    end
    for index = shown + 1, #altFlyoutButtons do
        altFlyoutButtons[index]:Hide()
    end
    flyout:ClearAllPoints()
    if owner.swapSide == "right" then
        flyout:SetPoint("TOPRIGHT", owner, "TOPLEFT", -52, 0)
    elseif owner.swapSide == "bottom" then
        flyout:SetPoint("BOTTOM", owner, "TOP", 0, 52)
    else
        flyout:SetPoint("TOPLEFT", owner, "TOPRIGHT", 52, 0)
    end
    flyout:SetAlpha(1)
    flyout:EnableMouse(true)
    flyout:Show()
    flyout:Raise()
    return flyout
end

local function CreateEquipButton(parent, slot, x, y)
    -- Trinket slots are secure action buttons: right-click
    -- uses the equipped trinket through the secure handler
    -- (type2="item" + slot attribute, no bag, so the secure
    -- code calls UseInventoryItem(slot)), which works in
    -- combat and never triggers a blocked-action error.
    -- Every other slot is a plain button and right-click
    -- does nothing. Because the window then contains secure
    -- buttons, showing/hiding/moving it is deferred while
    -- in combat (see ToggleCharForever).
    local isTrinket = (slot == 13 or slot == 14)
    local button
    if isTrinket then
        button = CreateFrame("Button",
            "CharForeverTrinketSlot" .. slot, parent,
            "SecureActionButtonTemplate")
        button:SetAttribute("type1", nil)
        button:SetAttribute("type2", "item")
        button:SetAttribute("slot", slot)
    else
        button = CreateFrame("Button", nil, parent)
    end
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
        "Interface\\PaperDoll\\UI-PaperDoll-Slot-" .. SLOT_TEXTURES[slot])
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
        -- Alt+click an equipped (or empty) slot equips the
        -- best alternative for that slot from your bags
        -- (highest item level, then quality). The swap
        -- arrows still open the full list to pick manually.
        if mouseButton == "LeftButton" and IsAltKeyDown() and
            not CursorHasItem() then
            local link, bag, bagSlot = BestBagItemForSlot(self.slot)
            if link and bag and bagSlot then
                EquipBagItem(bag, bagSlot, self.slot, link)
            else
                Print("No items in your bags for this slot.")
            end
            return
        end
        EquipClick(self, mouseButton)
    end
    if isTrinket then
        -- Do not override OnClick: it belongs to the secure
        -- template (right-click trinket use). Left-click
        -- handling runs in PreClick.
        button:SetScript("PreClick", EquipButtonClick)
    else
        button:SetScript("OnClick", EquipButtonClick)
    end
    button:SetScript("OnDragStart", function(self)
        if not InCombatLockdown() and not IsAltKeyDown() then
            PickupInventoryItem(self.slot)
        end
    end)
    button:SetScript("OnReceiveDrag", function(self)
        if InCombatLockdown() then
            Print("You cannot change equipment in combat.")
        else
            PickupInventoryItem(self.slot)
        end
    end)
    button:SetScript("OnEnter", function(self)
        hoveredEquipButton = self
        SetSwapArrowsHighlighted(IsAltKeyDown() or IsShiftKeyDown())
        local equipped = GetInventoryItemTexture("player", self.slot)
        local showAlt = IsAltKeyDown()
        local showBag = equipped and showAlt
        if showBag then
            -- Show the bag first, unconditionally: it does
            -- not depend on a comparison alternative existing.
            ShowAltBagButton(self)
        elseif altBagButton then
            altBagButton:Hide()
            altBagOwner = nil
        end
        -- Alt also shows the alternative bag items visually
        -- as clickable icons beside the slot, to swap.
        local flyout
        if showAlt then
            flyout = ShowAltFlyout(self)
        elseif altFlyout then
            altFlyout:Hide()
            altFlyoutOwner = nil
        end
        if flyout then
            GameTooltip:SetOwner(self, "ANCHOR_NONE")
            GameTooltip:ClearAllPoints()
            if self.swapSide == "right" then
                GameTooltip:SetPoint("TOPRIGHT", flyout,
                    "TOPLEFT", -4, 0)
            else
                GameTooltip:SetPoint("TOPLEFT", flyout,
                    "TOPRIGHT", 4, 0)
            end
        elseif showBag then
            GameTooltip:SetOwner(self, "ANCHOR_NONE")
            GameTooltip:ClearAllPoints()
            GameTooltip:SetPoint("TOPLEFT", altBagButton,
                "TOPRIGHT", 4, 0)
        else
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        end
        if equipped then
            GameTooltip:SetInventoryItem("player", self.slot)
            GameTooltip:AddLine(
                "Hold Alt: click a bag item beside the slot to swap; Alt+click equips best (Shift compares)", 0.5, 0.5, 0.5)
            if showBag then
                GameTooltip:AddLine(
                    "Click the bag icon to place in bags",
                    0.5, 0.5, 0.5)
            end
            if self.slot == 13 or self.slot == 14 then
                GameTooltip:AddLine(
                    "Right-click to use this trinket",
                    0.5, 0.5, 0.5)
            end
            GameTooltip:AddLine(
                "Drag to your bags to unequip", 0.5, 0.5, 0.5)
        else
            GameTooltip:SetText(SLOT_NAMES[self.slot] or "Empty")
            GameTooltip:AddLine(
                "Alt+click to equip best from your bags", 0.5, 0.5, 0.5)
        end
        GameTooltip:Show()
        if showBag then ShowAltBagButton(self) end
        if flyout then flyout:Show(); flyout:Raise() end
        -- Alt/Shift hover comparison, like the default sheet: the item
        -- on the cursor if there is one, otherwise the best
        -- alternative for this slot from the bags, with the stat
        -- change versus the equipped item.
        if (IsAltKeyDown() or IsShiftKeyDown()) and ShoppingTooltip1 then
            local kind, _, cursorLink = GetCursorInfo()
            local compareLink, compareLabel
            if kind == "item" and cursorLink then
                compareLink, compareLabel = cursorLink, "On Cursor"
            else
                compareLink = BestBagItemForSlot(self.slot)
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
                    AddStatDiffLines(ShoppingTooltip1, compareLink,
                        equippedLink)
                end
                ShoppingTooltip1:Show()
            else
                ShoppingTooltip1:Hide()
            end
        elseif ShoppingTooltip1 then
            ShoppingTooltip1:Hide()
        end
    end)
    button:SetScript("OnUpdate", function(self)
        if hoveredEquipButton == self and IsAltKeyDown() and
            not (altFlyout and altFlyout:IsShown() and
                altFlyoutOwner == self) then
            local onEnter = self:GetScript("OnEnter")
            if onEnter then onEnter(self) end
        end
    end)
    button:SetScript("OnLeave", function(self)
        if hoveredEquipButton == self then hoveredEquipButton = nil end
        SetSwapArrowsHighlighted(false)
        if (altBagButton and altBagButton:IsShown() and
            altBagOwner == self) or
            (altFlyout and altFlyout:IsShown() and
            altFlyoutOwner == self) then
            -- Mouse may be heading for the bag/flyout: keep the
            -- tooltips up briefly instead of dismissing them.
            ScheduleAltBagHide()
        else
            if ShoppingTooltip1 then ShoppingTooltip1:Hide() end
            GameTooltip:Hide()
        end
    end)
    equipButtons[slot] = button
    return button
end

-- Stats ----------------------------------------------------

local function AverageItemLevel()
    local total, count = 0, 0
    for slot = 1, 18 do
        if slot ~= 4 then
            local link = GetInventoryItemLink("player", slot)
            if link then
                local _, _, _, itemLevel = GetItemInfo(link)
                if itemLevel then
                    total = total + itemLevel
                    count = count + 1
                end
            end
        end
    end
    if count == 0 then return "-" end
    return Num(total / count)
end


-- Exact Blizzard-style stat tooltip helpers. Prefer the client's
-- own GlobalStrings (localized, exact wording) when present;
-- fall back to the English 3.3.5 wording with the same values.
local function GlobalTip(name, fallback, ...)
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

local function ArmorReduction(armor, level)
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

local function BuildStats()
    local sections = {}
    local function Section(title)
        local section = { title = title, rows = {} }
        table.insert(sections, section)
        return section
    end
    local STAT_TIPS = {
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
        ["Resistances|Holy"] = "Reduces Holy damage taken.",
        ["Resistances|Fire"] = "Reduces Fire damage taken.",
        ["Resistances|Nature"] = "Reduces Nature damage taken.",
        ["Resistances|Frost"] = "Reduces Frost damage taken.",
        ["Resistances|Shadow"] = "Reduces Shadow damage taken.",
        ["Resistances|Arcane"] = "Reduces Arcane damage taken.",
    }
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
        local net = (posBuff or 0) + (negBuff or 0)
        if net > 0 then return { 0.2, 1, 0.2 } end
        if net < 0 then return { 1, 0.2, 0.2 } end
        if base and effective then
            if effective > base then return { 0.2, 1, 0.2 } end
            if effective < base then return { 1, 0.2, 0.2 } end
        end
        return { 1, 1, 1 }
    end

    local general = Section("General")
    Row(general, "Health", Num(Call(UnitHealthMax, "player")))
    local powerType, powerToken = Call(UnitPowerType, "player")
    local powerNames = {
        MANA = "Mana", RAGE = "Rage", FOCUS = "Focus",
        ENERGY = "Energy", RUNIC_POWER = "Runic Power",
        HAPPINESS = "Happiness",
    }
    Row(general, powerNames[powerToken] or "Mana",
        Num(Call(UnitPowerMax, "player", powerType)))
    local speed = Call(GetUnitSpeed, "player") or 7
    Row(general, "Movement Speed", Pct(speed / 7 * 100))
    Row(general, "Level", Call(UnitLevel, "player") or "-")
    local xp, xpMax = Call(UnitXP, "player"), Call(UnitXPMax, "player")
    if xp and xpMax and xpMax > 0 then
        Row(general, "Experience",
            xp .. " / " .. xpMax .. " (" .. Pct(xp / xpMax * 100) .. ")")
    end
    local rested = Call(GetXPExhaustion)
    if rested and rested > 0 then
        Row(general, "Rested", Num(rested))
    end
    Row(general, "Average Item Level", AverageItemLevel())
    local armorBase, armor, _, armorPos, armorNeg = Call(UnitArmor, "player")
    local playerLevel = Call(UnitLevel, "player") or 80
    local armorTip = GlobalTip("STAT_ARMOR_TOOLTIP",
        "Reduces Physical Damage taken by %.2f%%",
        ArmorReduction(armor, playerLevel))
    Row(general, "Armor", Num(armor), armorTip,
        BonusColor(armorBase, armor, armorPos, armorNeg))

    local primary = Section("Base Stats")
    local names = { "Strength", "Agility", "Stamina", "Intellect", "Spirit" }
    local primaryValues = {}
    local primaryColors = {}
    local primaryPos = {}
    local primaryNeg = {}
    for i = 1, 5 do
        local base, effective, posBuff, negBuff =
            Call(UnitStat, "player", i)
        primaryValues[i] = effective
        primaryColors[i] = BonusColor(base, effective, posBuff, negBuff)
        primaryPos[i] = posBuff
        primaryNeg[i] = negBuff
    end
    local function PrimaryTip(i)
        local effective = primaryValues[i]
        if not effective then return nil end
        if i == 1 then
            local attackPower = Call(GetAttackPowerForStat, 1, effective) or 0
            local blockValue = math.floor(effective / 20)
            return GlobalTip("STAT_STRENGTH_TOOLTIP",
                "Increases Attack Power by %d\n" ..
                "Increases the amount of damage that can be blocked with a shield by %d",
                attackPower, blockValue)
        elseif i == 2 then
            local attackPower = Call(GetAttackPowerForStat, 2, effective) or 0
            local critChance = Call(GetCritChanceFromAgility, "player") or 0
            return GlobalTip("STAT_AGILITY_TOOLTIP",
                "Increases Attack Power by %d\n" ..
                "Increases the chance to score a critical hit by %.2f%%\n" ..
                "Increases Armor by %d",
                attackPower, critChance, effective * 2)
        elseif i == 3 then
            local health = effective
            if effective > 20 then
                health = (effective - 20) * 10 + 20
            end
            return GlobalTip("STAT_STAMINA_TOOLTIP",
                "Increases Health by %d", health)
        elseif i == 4 then
            local mana = effective
            if effective > 20 then
                mana = (effective - 20) * 15 + 20
            end
            local critChance = Call(GetSpellCritChanceFromIntellect, "player") or 0
            return GlobalTip("STAT_INTELLECT_TOOLTIP",
                "Increases Mana by %d\n" ..
                "Increases chance to score a critical hit with spells by %.2f%%",
                mana, critChance)
        else
            local healthRegen = Call(GetUnitHealthRegenRateFromSpirit, "player")
            local manaRegenRate = Call(GetUnitManaRegenRateFromSpirit, "player")
            if healthRegen and manaRegenRate then
                return GlobalTip("STAT_SPIRIT_TOOLTIP",
                    "Increases Health Regeneration by %d per 5 seconds while not in combat\n" ..
                    "Increases Mana Regeneration by %d per 5 seconds while not casting",
                    healthRegen * 5, manaRegenRate * 5)
            end
            local baseRegen, castingRegen = Call(GetManaRegen)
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
        Row(primary, names[i], Num(primaryValues[i]), PrimaryTip(i),
            primaryColors[i])
    end
    Row(primary, "Armor", Num(armor), armorTip,
        BonusColor(armorBase, armor, armorPos, armorNeg))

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
        Call(UnitDamage, "player")
    local apBase, apPos, apNeg = Call(UnitAttackPower, "player")
    -- UnitDamage's physical bonus can stay 0 while buffs
    -- raise Attack Power (Agility/Strength), leaving Melee
    -- Damage white next to a green Attack Power (Alan's
    -- screenshot: Damage 176 - 201 white, Attack Power
    -- 1664 green). Color Melee Damage from every amount
    -- that feeds it -- the physical bonus, the Attack
    -- Power buff, and the Strength/Agility buffs behind
    -- that Attack Power -- so it goes green with the buff.
    local dmgColor = BonusColor(nil, nil,
        (dmgPos or 0) + (apPos or 0) +
            (primaryPos[1] or 0) + (primaryPos[2] or 0),
        (dmgNeg or 0) + (apNeg or 0) +
            (primaryNeg[1] or 0) + (primaryNeg[2] or 0))
    Row(melee, "Damage", Num(lowDmg) .. " - " .. Num(hiDmg),
        nil, dmgColor)
    if offLow and offLow > 0 then
        Row(melee, "Off Hand Damage", Num(offLow) .. " - " .. Num(offHi),
            nil, dmgColor)
    end
    local mainSpeed, offSpeed = Call(UnitAttackSpeed, "player")
    Row(melee, "Speed", string.format("%.2f", mainSpeed or 0) ..
        (offSpeed and (" / " .. string.format("%.2f", offSpeed)) or ""))
    local meleeAP = (apBase or 0) + (apPos or 0) + (apNeg or 0)
    Row(melee, "Attack Power", Num(meleeAP),
        string.format("Increases melee damage by %.1f damage per second",
            meleeAP / 14),
        BonusColor(nil, nil, apPos, apNeg))
    Row(melee, "Hit Rating", Num(Call(GetCombatRating, 6)) ..
        " (" .. Pct(Call(GetCombatRatingBonus, 6)) .. ")",
        string.format("Increases your chance to hit with melee attacks by %.2f%% (%d hit rating)",
            Call(GetCombatRatingBonus, 6) or 0,
            Call(GetCombatRating, 6) or 0))
    Row(melee, "Crit Chance", Pct(Call(GetCritChance)),
        string.format("Your melee attacks have a %.2f%% chance to critically strike for extra damage",
            Call(GetCritChance) or 0),
        BonusColor(nil, nil, primaryPos[2], primaryNeg[2]))
    local expertiseMain, expertiseOff = Call(GetExpertisePercent)
    Row(melee, "Expertise", Num(Call(GetExpertise)),
        string.format("Reduces the chance your melee attacks are dodged or parried by %.2f%%",
            expertiseMain or 0) ..
            (expertiseOff and expertiseOff ~= expertiseMain and
                string.format(" (off hand %.2f%%)", expertiseOff) or ""))
    Row(melee, "Haste Rating", Num(Call(GetCombatRating, 18)) ..
        " (" .. Pct(Call(GetCombatRatingBonus, 18)) .. ")",
        string.format("Increases your melee attack speed by %.2f%% (%d haste rating)",
            Call(GetCombatRatingBonus, 18) or 0,
            Call(GetCombatRating, 18) or 0))
    local armorPen = Call(GetArmorPenetration) or
        Call(GetCombatRatingBonus, 25) or 0
    Row(melee, "Armor Penetration", Num(Call(GetCombatRating, 25)) ..
        " (" .. Pct(Call(GetCombatRatingBonus, 25)) .. ")",
        string.format("Your melee attacks ignore %.2f%% of the target's armor (%d armor penetration rating)",
            armorPen, Call(GetCombatRating, 25) or 0))

    local ranged = Section("Ranged")
    -- Ranged colors like Melee: UnitRangedDamage returns
    -- the physical bonus from buffs (bonusPos/bonusNeg)
    -- and UnitRangedAttackPower returns posBuff/negBuff.
    -- Crit Chance follows the Agility buff amount. Speed
    -- and Hit Rating expose no buff amount, so stay white.
    local rSpeed, rLow, rHi, rDmgPos, rDmgNeg =
        Call(UnitRangedDamage, "player")
    local rapBase, rapPos, rapNeg = Call(UnitRangedAttackPower, "player")
    Row(ranged, "Damage", Num(rLow) .. " - " .. Num(rHi),
        nil, BonusColor(nil, nil,
            (rDmgPos or 0) + (rapPos or 0),
            (rDmgNeg or 0) + (rapNeg or 0)))
    Row(ranged, "Speed", string.format("%.2f", rSpeed or 0))
    local rangedAP = (rapBase or 0) + (rapPos or 0) + (rapNeg or 0)
    Row(ranged, "Attack Power", Num(rangedAP),
        string.format("Increases ranged damage by %.1f damage per second",
            rangedAP / 14),
        BonusColor(nil, nil, rapPos, rapNeg))
    Row(ranged, "Hit Rating", Num(Call(GetCombatRating, 7)) ..
        " (" .. Pct(Call(GetCombatRatingBonus, 7)) .. ")",
        string.format("Increases your chance to hit with ranged attacks by %.2f%% (%d hit rating)",
            Call(GetCombatRatingBonus, 7) or 0,
            Call(GetCombatRating, 7) or 0))
    Row(ranged, "Crit Chance", Pct(Call(GetRangedCritChance)),
        string.format("Your ranged attacks have a %.2f%% chance to critically strike for extra damage",
            Call(GetRangedCritChance) or 0),
        BonusColor(nil, nil, primaryPos[2], primaryNeg[2]))

    local spell = Section("Spell")
    local schools = { "Holy", "Fire", "Nature", "Frost", "Shadow", "Arcane" }
    local bestBonus, bestSchool = 0, nil
    for school = 2, 7 do
        local bonus = Call(GetSpellBonusDamage, school) or 0
        if bonus > bestBonus then
            bestBonus, bestSchool = bonus, schools[school - 1]
        end
    end
    Row(spell, "Bonus Damage", Num(bestBonus) ..
        (bestSchool and (" (" .. bestSchool .. ")") or ""),
        "Increases the damage of your spells by up to " ..
        Num(bestBonus) .. (bestSchool and (" (" .. bestSchool ..
        " school shown)") or "") .. ".")
    local bonusHealing = Call(GetSpellBonusHealing)
    Row(spell, "Bonus Healing", Num(bonusHealing),
        "Increases the healing of your healing spells by up to " ..
        Num(bonusHealing) .. ".")
    Row(spell, "Hit Rating", Num(Call(GetCombatRating, 8)) ..
        " (" .. Pct(Call(GetCombatRatingBonus, 8)) .. ")",
        string.format("Increases your chance to hit with spells by %.2f%% (%d hit rating)",
            Call(GetCombatRatingBonus, 8) or 0,
            Call(GetCombatRating, 8) or 0))
    local bestCrit = nil
    for school = 2, 7 do
        local crit = Call(GetSpellCritChance, school)
        if crit and (not bestCrit or crit > bestCrit) then
            bestCrit = crit
        end
    end
    Row(spell, "Crit Chance", Pct(bestCrit),
        string.format("Your spells have a %.2f%% chance to critically strike for extra damage or healing (best school shown)",
            bestCrit or 0))
    Row(spell, "Haste Rating", Num(Call(GetCombatRating, 20)) ..
        " (" .. Pct(Call(GetCombatRatingBonus, 20)) .. ")",
        string.format("Increases your spell casting speed by %.2f%% (%d haste rating)",
            Call(GetCombatRatingBonus, 20) or 0,
            Call(GetCombatRating, 20) or 0))
    local manaRegen, manaRegenCasting = Call(GetManaRegen)
    Row(spell, "Mana Regen", Num((manaRegen or 0) * 5),
        GlobalTip("MANA_REGEN_TOOLTIP",
            "%d mana regenerated every 5 seconds while not casting\n" ..
            "%d mana regenerated every 5 seconds while casting",
            (manaRegen or 0) * 5, (manaRegenCasting or 0) * 5))

    local defense = Section("Defense")
    Row(defense, "Armor", Num(armor), armorTip,
        BonusColor(armorBase, armor, armorPos, armorNeg))
    local defBase, defMod = Call(UnitDefense, "player")
    local defenseSkill = (defBase or 0) + (defMod or 0)
    local defenseExtra = math.max(0, defenseSkill - playerLevel * 5)
    local defenseBonus = defenseExtra * 0.04
    Row(defense, "Defense", Num(defenseSkill),
        GlobalTip("STAT_DEFENSE_TOOLTIP",
            "Increases chance to Dodge, Block and Parry by %.2f%%\n" ..
            "Decreases chance to be hit and critically hit by %.2f%%",
            defenseBonus, defenseBonus))
    local dodgeChance = Call(GetDodgeChance) or 0
    Row(defense, "Dodge", Pct(dodgeChance),
        GlobalTip("STAT_DODGE_TOOLTIP",
            "Increases your chance to dodge by %.2f%% (%d dodge rating)",
            Call(GetCombatRatingBonus, 3) or 0,
            Call(GetCombatRating, 3) or 0))
    local parryChance = Call(GetParryChance) or 0
    Row(defense, "Parry", Pct(parryChance),
        GlobalTip("STAT_PARRY_TOOLTIP",
            "Increases your chance to parry by %.2f%% (%d parry rating)",
            Call(GetCombatRatingBonus, 4) or 0,
            Call(GetCombatRating, 4) or 0))
    local blockChance = Call(GetBlockChance) or 0
    Row(defense, "Block", Pct(blockChance),
        GlobalTip("STAT_BLOCK_TOOLTIP",
            "Increases your chance to block by %.2f%% (%d block rating)\n" ..
            "Blocked attacks will not damage you for more than your block value",
            Call(GetCombatRatingBonus, 5) or 0,
            Call(GetCombatRating, 5) or 0))
    local blockValue = Call(GetShieldBlock) or 0
    Row(defense, "Block Value", Num(blockValue),
        string.format("Blocked attacks deal %d less damage", blockValue))
    local resilience = Call(GetCombatRating, 15) or 0
    local resilienceBonus = Call(GetCombatRatingBonus, 15) or 0
    Row(defense, "Resilience", Num(resilience),
        GlobalTip("STAT_RESILIENCE_TOOLTIP",
            "Decreases chance to be critically hit by %.2f%%.\n" ..
            "Decreases damage taken from critical strikes by %.2f%%.\n" ..
            "Decreases all damage taken from players and their pets or minions by %.2f%%.",
            resilienceBonus,
            math.min(33, resilienceBonus * 2.2),
            math.min(30, resilienceBonus * 2)))

    local resist = Section("Resistances")
    local resistNames = { "Holy", "Fire", "Nature", "Frost", "Shadow", "Arcane" }
    local resistIcons = {
        "Interface\\Icons\\Spell_Holy_SealOfProtection",
        "Interface\\Icons\\Spell_Fire_FlameBolt",
        "Interface\\Icons\\Spell_Nature_Lightning",
        "Interface\\Icons\\Spell_Frost_FrostBolt02",
        "Interface\\Icons\\Spell_Shadow_ShadowBolt",
        "Interface\\Icons\\Spell_Arcane_Blast",
    }
    for school = 1, 6 do
        -- UnitResistance returns base, effective, posBuff,
        -- negBuff, like UnitStat: color the value green
        -- when buffs boost it (e.g. 75 from Mark of the
        -- Wild), red when reduced, white otherwise, the
        -- same Blizzard coloring as Base Stats/Armor.
        local base, effective, posBuff, negBuff =
            Call(UnitResistance, "player", school)
        Row(resist, resistNames[school], Num(effective),
            string.format("Reduces %s damage taken. %d resistance",
                resistNames[school], effective or 0),
            BonusColor(base, effective, posBuff, negBuff),
            resistIcons[school])
    end
    return sections
end

local statsChild, statsScroll
local RefreshStats

local function GetStatRow(index)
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
    statRows[index] = row
    return row
end

-- Long labels ("Armor Penetration") and values shrink
-- instead of truncating with "...": reset to the template
-- font first (rows are reused), then step the size down
-- until the text fits its column.
local function FitStatText(fontString, template, maxWidth)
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
    local sections = BuildStats()
    local db = GetDB()
    if db.collapsed["Base Stats"] == nil and
        db.collapsed["Primary Attributes"] ~= nil then
        db.collapsed["Base Stats"] = db.collapsed["Primary Attributes"]
        db.collapsed["Primary Attributes"] = nil
    end
    local y = -12
    local index = 0
    for _, section in ipairs(sections) do
        index = index + 1
        local header = GetStatRow(index)
        header:ClearAllPoints()
        header:SetPoint("TOPLEFT", statsChild, "TOPLEFT", 6, y)
        header:SetHeight(24)
        header.bg:SetVertexColor(0.16, 0.11, 0.06, 1)
        header.icon:Hide()
        header.label:ClearAllPoints()
        header.label:SetPoint("LEFT", 8, 0)
        header.label:SetText(section.title)
        FitStatText(header.label, "GameFontNormal", 180)
        header.label:SetTextColor(1, 0.82, 0.25)
        header.value:SetText("")
        local collapsed = db.collapsed[section.title]
        header.arrow:SetText(collapsed and "+" or "-")
        header.arrow:SetTextColor(1, 0.82, 0.25)
        header:SetScript("OnEnter", nil)
        header:SetScript("OnLeave", function() GameTooltip:Hide() end)
        header:SetScript("OnClick", function()
            db.collapsed[section.title] = not db.collapsed[section.title]
            RefreshStats()
        end)
        header:Show()
        y = y - 26
        if not collapsed then
            for _, data in ipairs(section.rows) do
                index = index + 1
                local row = GetStatRow(index)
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
                FitStatText(row.label, "GameFontNormal",
                    data.icon and 84 or 104)
                row.label:SetTextColor(0.92, 0.85, 0.65)
                row.value:SetText(data.value)
                FitStatText(row.value, "GameFontHighlightSmall", 92)
                if data.color then
                    row.value:SetTextColor(data.color[1], data.color[2],
                        data.color[3])
                else
                    row.value:SetTextColor(1, 1, 1)
                end
                row.arrow:SetText("")
                row:SetScript("OnClick", nil)
                row.tipLabel = data.label
                row.tipValue = data.value
                row.tipText = data.tip
                row:SetScript("OnEnter", function(self)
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

local function GetListRow(pool, parent, index)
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

local function RefreshReputation()
    if not repChild then return end
    local y, index = -12, 0
    for i = 1, GetNumFactions() do
        local name, _, standing, barMin, barMax, barValue,
            _, _, isHeader, isCollapsed = GetFactionInfo(i)
        if name then
            index = index + 1
            local row = GetListRow(repRows, repChild, index)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", repChild, "TOPLEFT", 6, y)
            row.tooltipText = nil
            if isHeader then
                row:SetHeight(22)
                row.label:SetWidth(196)
                row.bg:SetVertexColor(0.16, 0.11, 0.06, 1)
                row.label:SetText((isCollapsed and "+ " or "- ") .. name)
                row.label:SetTextColor(1, 0.82, 0.25)
                row.detail:SetText("")
                row.value:SetText("")
                y = y - 23
                local factionIndex, collapsed = i, isCollapsed
                row:SetScript("OnClick", function()
                    if collapsed then
                        ExpandFactionHeader(factionIndex)
                    else
                        CollapseFactionHeader(factionIndex)
                    end
                    RefreshReputation()
                end)
            else
                row:SetHeight(36)
                row.label:SetWidth(196)
                row.bg:SetVertexColor(0.05, 0.04, 0.03, 0.85)
                row.label:SetText(name)
                row.label:SetTextColor(0.92, 0.85, 0.65)
                local standingName = STANDING_NAMES[standing] or ""
                if barMax and barMax > barMin then
                    row.detail:SetText(standingName .. "  " ..
                        FormatNum(barValue - barMin) .. " / " .. FormatNum(barMax - barMin))
                else
                    row.detail:SetText(standingName)
                end
                row.value:SetText("")
                row:SetScript("OnClick", nil)
                y = y - 37
            end
            row:Show()
        end
    end
    for i = index + 1, #repRows do repRows[i]:Hide() end
    repChild:SetHeight(math.max(420, -y + 10))
end

local function RefreshCurrency()
    if not currencyChild then return end
    local y, index = -12, 0
    local function AddRow(label, value, header)
        index = index + 1
        local row = GetListRow(currencyRows, currencyChild, index)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", currencyChild, "TOPLEFT", 6, y)
        row:SetHeight(22)
        row.detail:SetText("")
        row.tooltipText = nil
        if header then
            row.label:SetFontObject("GameFontNormal")
            row.label:SetWidth(196)
            row.bg:SetVertexColor(0.16, 0.11, 0.06, 1)
            row.label:SetText(label)
            row.label:SetTextColor(1, 0.82, 0.25)
            row.value:SetText("")
        else
            -- Balanced columns in the 212px row: 150px name +
            -- 46px value (8px left / 6px right margins). Both
            -- fonts shrink for long text so neither the name
            -- ("Lifetime Honorable Kills", "Strand of the
            -- Ancients Mark of Honor") nor large values
            -- (honor 46,802) truncate. Tooltip is the backup.
            local numericValue = tonumber(value)
            local valueText = numericValue and FormatNum(numericValue)
                or tostring(value)
            row.label:SetFontObject("GameFontHighlightSmall")
            local fontFile, _, fontFlags = row.label:GetFont()
            if fontFile then
                local size = 10
                if #label > 32 then size = 8
                elseif #label > 26 then size = 9 end
                row.label:SetFont(fontFile, size, fontFlags)
            end
            row.label:SetWidth(150)
            row.label:SetWordWrap(false)
            row.bg:SetVertexColor(0.05, 0.04, 0.03, 0.85)
            row.label:SetText(label)
            row.label:SetTextColor(0.92, 0.85, 0.65)
            row.value:SetFontObject("GameFontHighlightSmall")
            local valueFont, _, valueFlags = row.value:GetFont()
            if valueFont then
                local valueSize = 10
                if #valueText > 8 then valueSize = 8
                elseif #valueText > 6 then valueSize = 9 end
                row.value:SetFont(valueFont, valueSize, valueFlags)
            end
            row.value:SetWidth(46)
            row.value:SetWordWrap(false)
            row.value:SetText(valueText)
            row.tooltipText = label .. ": " .. valueText
        end
        row:SetScript("OnClick", nil)
        row:Show()
        y = y - 23
    end
    AddRow("Player vs. Player", "", true)
    if GetHonorCurrency then AddRow("Honor Points", GetHonorCurrency()) end
    if GetArenaCurrency then AddRow("Arena Points", GetArenaCurrency()) end
    local kills = GetPVPLifetimeStats and GetPVPLifetimeStats()
    if kills then AddRow("Lifetime Honorable Kills", kills) end
    if GetCurrencyListSize then
        AddRow("Currency", "", true)
        for i = 1, GetCurrencyListSize() do
            local name, isHeader, _, _, _, count = GetCurrencyListInfo(i)
            if name and not isHeader then
                AddRow(name, count or 0)
            elseif name and isHeader then
                AddRow(name, "", true)
            end
        end
    end
    for i = index + 1, #currencyRows do currencyRows[i]:Hide() end
    currencyChild:SetHeight(math.max(420, -y + 10))
end

-- Equipment Sets -------------------------------------------
-- Two sources, switched by the Use Equipment Manager toggle:
-- Blizzard Equipment Manager sets, or CharForever's own
-- SavedVariables sets (per character, item link per slot).

local function GetSets()
    local db = GetDB()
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
local function UseEquipmentManager()
    return GetDB().useEquipmentManager and true or false
end

local function BlizzardEquipmentManagerAvailable()
    return type(GetNumEquipmentSets) == "function" and
        type(GetEquipmentSetInfo) == "function"
end

local function NormalizeSetIcon(icon)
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

local function TextureBaseName(texture)
    if type(texture) ~= "string" then return nil end
    local base = string.match(texture, "([^\\/:]+)$") or texture
    base = string.gsub(base, "%.[^%.]+$", "")
    return string.lower(base)
end

local function FindEquipmentSetIconIndex(texture)
    local wanted = TextureBaseName(texture)
    if not wanted then return 1 end
    local count
    if type(GetNumMacroIcons) == "function" then
        local ok, value = pcall(GetNumMacroIcons)
        if ok then count = tonumber(value) end
    end
    if count and type(GetMacroIconInfo) == "function" then
        for index = 1, count do
            local ok, icon = pcall(GetMacroIconInfo, index)
            if ok and TextureBaseName(icon) == wanted then
                return index
            end
        end
    end
    if count and type(GetEquipmentSetIconInfo) == "function" then
        for index = 1, count do
            local ok, icon = pcall(GetEquipmentSetIconInfo, index)
            if ok and TextureBaseName(icon) == wanted then
                return index
            end
        end
    end
    return 1
end

local function PreferredSetIconTexture()
    for _, slot in ipairs({ 5, 1, 16, 3, 7 }) do
        local texture = GetInventoryItemTexture("player", slot)
        if texture then return texture end
    end
    return "Interface\\Icons\\INV_Chest_Chain_04"
end

local function BlizzardSetItemIDs(name)
    if type(GetEquipmentSetItemIDs) ~= "function" then
        return nil
    end
    local ok, ids = pcall(GetEquipmentSetItemIDs, name)
    if ok and type(ids) == "table" then return ids end
    return nil
end

local function BlizzardSetItemCount(name)
    local ids = BlizzardSetItemIDs(name)
    if not ids then return nil end
    local count = 0
    for slot = 1, 19 do
        if ids[slot] and ids[slot] > 0 then
            count = count + 1
        end
    end
    return count
end

local function BlizzardSetIsEquipped(name, isEquipped)
    if isEquipped ~= nil then return isEquipped and true or false end
    local ids = BlizzardSetItemIDs(name)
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

local function GetBlizzardSets()
    local sets = {}
    if not BlizzardEquipmentManagerAvailable() then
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
                icon = NormalizeSetIcon(icon),
                index = index,
                source = "blizzard",
                equipped = BlizzardSetIsEquipped(name, isEquipped),
                numItems = tonumber(numItems),
            })
        end
    end
    return sets
end

-- The Sets panel shows one source at a time: Blizzard
-- Equipment Manager sets when the toggle is on, otherwise
-- CharForever's own SavedVariables sets.
local function GetDisplayedSets()
    if UseEquipmentManager() then
        return GetBlizzardSets()
    end
    local displayed = {}
    for index, set in ipairs(GetSets()) do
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

local function GetSelectedSetIndex()
    if UseEquipmentManager() then
        return selectedBlizzardSetIndex
    end
    return selectedSetIndex
end

local function SetSelectedSetIndex(index)
    if UseEquipmentManager() then
        selectedBlizzardSetIndex = index
    else
        selectedSetIndex = index
    end
end

local function GetSelectedDisplayedSet()
    local sets = GetDisplayedSets()
    local index = GetSelectedSetIndex()
    return index and sets[index] or nil, sets
end

local function SelectDisplayedSetByName(name)
    for index, set in ipairs(GetDisplayedSets()) do
        if set.name == name then
            SetSelectedSetIndex(index)
            return true
        end
    end
    return false
end

local function CreateBlizzardSet(name, chosenIcon, chosenIconIndex)
    if not BlizzardEquipmentManagerAvailable() then
        Print("Blizzard Equipment Manager is not available " ..
            "on this client.")
        return false
    end
    for _, set in ipairs(GetBlizzardSets()) do
        if set.name == name then
            SelectDisplayedSetByName(name)
            Print("Equipment set already exists: " .. name ..
                " (use Save to overwrite it)")
            if RefreshSets then RefreshSets() end
            return false
        end
    end
    local iconIndex = chosenIconIndex or
        FindEquipmentSetIconIndex(chosenIcon or
            PreferredSetIconTexture())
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
        Print("Could not create the Blizzard equipment set.")
        return false
    end
    if not SelectDisplayedSetByName(name) then
        Print("Could not create the Blizzard equipment set " ..
            "(set limit reached?)")
        if RefreshSets then RefreshSets() end
        return false
    end
    Print("Equipment set saved: " .. name ..
        " (Blizzard Equipment Manager)")
    if RefreshSets then RefreshSets() end
    return true
end

local function SaveBlizzardSet(entry)
    local iconIndex = FindEquipmentSetIconIndex(entry.icon)
    local saved = false
    if type(SaveEquipmentSet) == "function" then
        local ok = pcall(SaveEquipmentSet, entry.name, iconIndex)
        saved = ok
    elseif type(CreateEquipmentSet) == "function" then
        local ok = pcall(CreateEquipmentSet, entry.name, iconIndex)
        saved = ok
    end
    if not saved then
        Print("Could not save the Blizzard equipment set.")
        return false
    end
    Print("Equipment set updated: " .. entry.name ..
        " (Blizzard Equipment Manager)")
    if RefreshSets then RefreshSets() end
    return true
end

local function EquipBlizzardSet(entry)
    if type(UseEquipmentSet) ~= "function" then
        Print("Blizzard Equipment Manager is not available " ..
            "on this client.")
        return false
    end
    if InCombatLockdown() then
        Print("Blizzard equipment sets cannot be equipped " ..
            "in combat.")
        return false
    end
    local ok, success = pcall(UseEquipmentSet, entry.name)
    if ok and success then
        Print("Equipment set equipped: " .. entry.name)
    else
        Print("Could not equip set: " .. entry.name ..
            " (missing, locked or no bag space)")
    end
    RefreshEquipment()
    if RefreshModel then RefreshModel() end
    if RefreshSets then RefreshSets() end
    return ok and success and true or false
end

local function RenameBlizzardSet(entry, newName)
    if type(RenameEquipmentSet) ~= "function" then
        Print("Renaming Blizzard sets is not available " ..
            "on this client.")
        return false
    end
    local ok = pcall(RenameEquipmentSet, entry.name, newName)
    if not ok then
        Print("Could not rename the Blizzard equipment set.")
        return false
    end
    SelectDisplayedSetByName(newName)
    if RefreshSets then RefreshSets() end
    return true
end

local function DeleteBlizzardSet(entry)
    if type(DeleteEquipmentSet) ~= "function" then
        Print("Deleting Blizzard sets is not available " ..
            "on this client.")
        return false
    end
    local ok = pcall(DeleteEquipmentSet, entry.name)
    if not ok then
        Print("Could not delete the Blizzard equipment set.")
        return false
    end
    Print("Equipment set deleted: " .. entry.name ..
        " (Blizzard Equipment Manager)")
    selectedBlizzardSetIndex = nil
    if RefreshSets then RefreshSets() end
    return true
end

local function ItemIDFromLink(link)
    if not link then return nil end
    return tonumber(string.match(link, "item:(%d+)"))
end

local function CaptureCurrentGear(set, chosenIcon)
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

local function CreateNewSet(name, chosenIcon, chosenIconIndex)
    if not name or string.trim(name) == "" then
        name = "Set " .. (#GetDisplayedSets() + 1)
    end
    name = string.sub(string.trim(name), 1, 16)
    if UseEquipmentManager() then
        CreateBlizzardSet(name, chosenIcon, chosenIconIndex)
        return
    end
    local sets = GetSets()
    local set = { name = name }
    CaptureCurrentGear(set, chosenIcon)
    table.insert(sets, set)
    selectedSetIndex = #sets
    Print("Equipment set saved: " .. set.name)
    if RefreshSets then RefreshSets() end
end

local function SaveSelectedSet()
    if UseEquipmentManager() then
        local entry = GetSelectedDisplayedSet()
        if not entry then
            ShowSetIconPicker()
            return
        end
        SaveBlizzardSet(entry)
        return
    end
    local sets = GetSets()
    local set = selectedSetIndex and sets[selectedSetIndex]
    if not set then
        ShowSetIconPicker()
        return
    end
    CaptureCurrentGear(set, set.icon)
    Print("Equipment set updated: " .. set.name)
    if RefreshSets then RefreshSets() end
end

local function FindBagItem(link)
    local wantedID = ItemIDFromLink(link)
    local idMatchBag, idMatchSlot
    for bag = 0, 4 do
        for bagSlot = 1, GetContainerNumSlots(bag) do
            local bagLink = GetContainerItemLink(bag, bagSlot)
            if bagLink then
                if bagLink == link then
                    return bag, bagSlot
                elseif wantedID and
                    ItemIDFromLink(bagLink) == wantedID and
                    not idMatchBag then
                    idMatchBag, idMatchSlot = bag, bagSlot
                end
            end
        end
    end
    return idMatchBag, idMatchSlot
end

local function UnequipSlot(slot)
    if not GetInventoryItemTexture("player", slot) then return true end
    PickupInventoryItem(slot)
    if not CursorHasItem() then return false end
    PutItemInBackpack()
    if CursorHasItem() then
        for bag = 1, 4 do
            PutItemInBag(bag + 19)
            if not CursorHasItem() then break end
        end
    end
    if CursorHasItem() then
        ClearCursor()
        return false
    end
    return true
end

local function EquipSelectedSet()
    if UseEquipmentManager() then
        local entry = GetSelectedDisplayedSet()
        if not entry then
            Print("Select an equipment set first.")
            return
        end
        EquipBlizzardSet(entry)
        return
    end
    local sets = GetSets()
    local set = selectedSetIndex and sets[selectedSetIndex]
    if not set then
        Print("Select an equipment set first.")
        return
    end
    local inCombat = InCombatLockdown()
    local missing = {}
    local function Wanted(slot)
        return set.items and set.items[slot]
    end
    local function Allowed(slot)
        return not inCombat or slot >= 16
    end
    -- Unequip slots the set leaves empty first (frees the off
    -- hand before a two-hander goes on, and so on).
    for slot = 1, 19 do
        if not Wanted(slot) and Allowed(slot) and
            GetInventoryItemTexture("player", slot) then
            if not UnequipSlot(slot) then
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
                local bag, bagSlot = FindBagItem(link)
                if bag then
                    PickupContainerItem(bag, bagSlot)
                    if CursorHasItem() then
                        PickupInventoryItem(slot)
                        if CursorHasItem() then ClearCursor() end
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
                                    if CursorHasItem() then
                                        ClearCursor()
                                    end
                                    swapped = true
                                end
                                break
                            end
                        end
                    end
                    if not swapped and
                        ItemIDFromLink(current) ~=
                        ItemIDFromLink(link) then
                        local name = GetItemInfo(link) or
                            string.match(link, "%[(.-)%]") or link
                        table.insert(missing, name)
                    end
                end
            end
        end
    end
    if inCombat then
        Print("In combat only weapons were swapped for set: " ..
            set.name)
    else
        Print("Equipment set equipped: " .. set.name)
    end
    if #missing > 0 then
        Print("Missing from your bags: " ..
            table.concat(missing, ", "))
    end
    RefreshEquipment()
    if RefreshModel then RefreshModel() end
    if RefreshSets then RefreshSets() end
end

local function RenameSelectedSet(newName)
    newName = string.trim(newName or "")
    if newName == "" then return end
    local entry = GetSelectedDisplayedSet()
    if not entry then return end
    if entry.source == "blizzard" then
        if newName ~= entry.name then
            for _, set in ipairs(GetDisplayedSets()) do
                if set.name == newName then
                    Print("Equipment set already exists: " ..
                        newName)
                    return
                end
            end
        end
        RenameBlizzardSet(entry, newName)
    elseif entry.set then
        entry.set.name = newName
        if RefreshSets then RefreshSets() end
    end
end

StaticPopupDialogs["CHARFOREVER_RENAME_SET"] = {
    text = "New name for this equipment set:",
    button1 = ACCEPT,
    button2 = CANCEL,
    hasEditBox = 1,
    maxLetters = 16,
    OnShow = function(self)
        local entry = GetSelectedDisplayedSet()
        self.editBox:SetText(entry and entry.name or "")
        self.editBox:HighlightText()
        self.editBox:SetFocus()
    end,
    OnAccept = function(self)
        RenameSelectedSet(self.editBox:GetText())
    end,
    EditBoxOnEnterPressed = function(self)
        RenameSelectedSet(self:GetText())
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
        local entry = GetSelectedDisplayedSet()
        if not entry then return end
        if entry.source == "blizzard" then
            DeleteBlizzardSet(entry)
            return
        end
        local sets = GetSets()
        if selectedSetIndex and sets[selectedSetIndex] then
            Print("Equipment set deleted: " ..
                sets[selectedSetIndex].name)
            table.remove(sets, selectedSetIndex)
            selectedSetIndex = nil
            if RefreshSets then RefreshSets() end
        end
    end,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1,
}

-- Window ---------------------------------------------------

local function RefreshHeader()
    local name = UnitName("player") or ""
    local className = UnitClass("player") or ""
    local raceName = UnitRace("player") or ""
    local level = UnitLevel("player") or 1
    if titleText then titleText:SetText(name) end
    if classText then
        classText:SetText(raceName .. " " .. className ..
            " - Level " .. level)
    end
    if versionText then
        versionText:SetText("|cff888888v" .. VERSION .. "|r")
    end
end

RefreshModel = function()
    if model then
        model:ClearModel()
        model:SetUnit("player")
        model:SetRotation(rotation)
        if model.SetModelScale then model:SetModelScale(1.25) end
        model:SetPosition(zoom, MODEL_CENTER_Y, -0.05)
    end
end

local function RefreshAll()
    RefreshHeader()
    RefreshEquipment()
    RefreshStats()
    if currentTab == "reputation" then RefreshReputation() end
    if currentTab == "currency" then RefreshCurrency() end
    if currentTab == "sets" and RefreshSets then RefreshSets() end
    if currentTab == "titles" and RefreshTitles then
        RefreshTitles()
    end
    if currentTab == "skills" and RefreshSkills then
        RefreshSkills()
    end
    if currentTab == "pets" and RefreshPets then
        RefreshPets()
    end
end

local function SelectTab(tab, keepSidePanel)
    currentTab = tab
    GetDB().tab = tab
    if not keepSidePanel and not GetDB().sidePanelOpen then
        -- Explicitly opening a tab expands the side panel;
        -- in combat the resize is queued (secure children).
        if InCombatLockdown() then
            pendingSidePanelOpen = true
        elseif ApplySidePanel then
            ApplySidePanel(true)
        end
    end
    for key, panel in pairs(panels) do
        if key == tab and GetDB().sidePanelOpen then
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
    RefreshAll()
end

-- Expand/collapse arrow at the top right, under the close
-- button, like Forever: ">" when the side panel (tabs +
-- stats/sets/titles/skills/pets/reputation/currency) is
-- closed and the window is narrow, "<" when it is open and
-- the window is
-- wide. State is remembered in SavedVariables.
ApplySidePanel = function(open)
    if not frame then return end
    GetDB().sidePanelOpen = open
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
end

local function ToggleSidePanel()
    local target
    if pendingSidePanelOpen ~= nil then
        target = not pendingSidePanelOpen
    else
        target = not GetDB().sidePanelOpen
    end
    if InCombatLockdown() then
        -- Resizing a window with secure trinket buttons is
        -- protected in combat, so queue it like open/close.
        if target == GetDB().sidePanelOpen then
            pendingSidePanelOpen = nil
            Print("CharForever side panel will stay " ..
                (target and "open." or "closed."))
        else
            pendingSidePanelOpen = target
            Print("CharForever side panel will " ..
                (target and "expand" or "collapse") ..
                " when combat ends.")
        end
        return
    end
    pendingSidePanelOpen = nil
    ApplySidePanel(target)
end

local scrollCounter = 0
local function CreateScrollPanel(parent, x, y, width, height)
    scrollCounter = scrollCounter + 1
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    panel:SetWidth(width)
    panel:SetHeight(height)
    ApplyPanelSkin(panel)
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
local function CreateSetButton(parent, text, x, y, width, onClick)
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
    if holdToRepeat then
        -- Hold to repeat: one step on press, then continuous
        -- rotation/zoom while the mouse stays down.
        button:SetScript("OnMouseDown", function(self, mouseButton)
            if mouseButton == "LeftButton" then
                self.holding = true
                self.holdTime = 0
                onClick()
            end
        end)
        button:SetScript("OnMouseUp", function(self)
            self.holding = false
        end)
        button:SetScript("OnUpdate", function(self, elapsed)
            if self.holding then
                self.holdTime = (self.holdTime or 0) + elapsed
                if self.holdTime > 0.25 then
                    onClick(elapsed)
                end
            end
        end)
        button:SetScript("OnHide", function(self)
            self.holding = false
        end)
    else
        button:SetScript("OnClick", onClick)
    end
    button:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(1, 0.82, 0.25, 1)
    end)
    button:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
    end)
    return button
end

local function GetSetIconButton(index)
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
        SetSelectedSetIndex(self.setIndex)
        RefreshSets()
    end)
    button:SetScript("OnEnter", function(self)
        local set = GetDisplayedSets()[self.setIndex]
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
            local ids = BlizzardSetItemIDs(set.name)
            if ids then
                for slot = 1, 19 do
                    local itemID = ids[slot]
                    if itemID and itemID > 0 then
                        local name = GetItemInfo(itemID) or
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
                    local name = GetItemInfo(link) or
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

RefreshSets = function()
    if not setsChild then return end
    if equipmentManagerCheck then
        local available = BlizzardEquipmentManagerAvailable()
        equipmentManagerCheck.check:SetText(
            UseEquipmentManager() and "x" or "")
        if available or UseEquipmentManager() then
            equipmentManagerCheck.label:SetTextColor(0.92, 0.85, 0.65)
            equipmentManagerCheck:SetAlpha(1)
        else
            equipmentManagerCheck.label:SetTextColor(0.45, 0.42, 0.36)
            equipmentManagerCheck:SetAlpha(0.65)
        end
    end
    local sets = GetDisplayedSets()
    local selectedIndex = GetSelectedSetIndex()
    if selectedIndex and not sets[selectedIndex] then
        selectedIndex = nil
        SetSelectedSetIndex(nil)
    end
    if not selectedIndex and #sets > 0 then
        selectedIndex = 1
        SetSelectedSetIndex(1)
    end
    for index, set in ipairs(sets) do
        local button = GetSetIconButton(index)
        button.setIndex = index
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
            if UseEquipmentManager() then
                if BlizzardEquipmentManagerAvailable() then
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
                    BlizzardSetItemCount(set.name)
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

local function CreateSetsPanel(parent)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 424, -80)
    panel:SetWidth(264)
    panel:SetHeight(428)
    ApplyPanelSkin(panel)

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
    titleIcon:SetTexture("Interface\\Icons\\INV_Chest_Chain_04")
    titleIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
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
        local db = GetDB()
        if not db.useEquipmentManager and
            not BlizzardEquipmentManagerAvailable() then
            Print("Blizzard Equipment Manager is not " ..
                "available on this client.")
            return
        end
        db.useEquipmentManager = not db.useEquipmentManager
        if db.useEquipmentManager and
            type(SetCVar) == "function" then
            pcall(SetCVar, "equipmentManager", "1")
        end
        RefreshSets()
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

    local newButton = CreateSetButton(panel, "+  New Set",
        16, -316, 232, function()
            ShowSetIconPicker()
        end)
    newButton.label:SetTextColor(0.2, 1, 0.2)

    CreateSetButton(panel, "Equip", 16, -352, 112, function()
        EquipSelectedSet()
    end)
    CreateSetButton(panel, "Save", 136, -352, 112, function()
        SaveSelectedSet()
    end)
    CreateSetButton(panel, "Rename", 16, -388, 112, function()
        if GetSelectedDisplayedSet() then
            StaticPopup_Show("CHARFOREVER_RENAME_SET")
        else
            Print("Select an equipment set first.")
        end
    end)
    CreateSetButton(panel, "Delete", 136, -388, 112, function()
        local set = GetSelectedDisplayedSet()
        if set then
            StaticPopup_Show("CHARFOREVER_DELETE_SET", set.name)
        else
            Print("Select an equipment set first.")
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

local function BuildSetIconList()
    if setIconList then return setIconList end
    local icons, seen = {}, {}
    local function AddIcon(texture, index)
        if texture == nil or texture == "" then return end
        local normalized = NormalizeSetIcon(texture)
        local key = TextureBaseName(normalized) or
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

local function PickerFilteredIcons()
    local filtered = {}
    for _, entry in ipairs(BuildSetIconList()) do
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
    return filtered
end

local function RefreshPickerPreview()
    if not pickerPreview then return end
    pickerPreview:SetTexture(pickerSelectedTexture or
        "Interface\\Icons\\INV_Misc_QuestionMark")
    pickerPreview:SetTexCoord(0.08, 0.92, 0.08, 0.92)
end

local function RefreshPickerGrid()
    if not pickerFrame or not pickerButtons then return end
    local icons = PickerFilteredIcons()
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
    RefreshPickerPreview()
end

local function CreateSetIconPicker()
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
    ApplyWindowSkin(picker)
    if UISpecialFrames then
        table.insert(UISpecialFrames, "CharForeverSetIconPicker")
    end

    local title = picker:CreateFontString(nil, "OVERLAY",
        "GameFontNormalLarge")
    title:SetPoint("TOP", picker, "TOP", 0, -14)
    title:SetTextColor(1, 0.82, 0.25)
    title:SetText("New Equipment Set")

    CreateCloseButton(picker, function() picker:Hide() end)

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

    pickerCategoryButton = CreateSetButton(picker, "All icons",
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
            RefreshPickerGrid()
        end)

    local grid = CreateFrame("Frame", nil, picker)
    grid:SetPoint("TOPLEFT", picker, "TOPLEFT", 12, -140)
    grid:SetWidth(424)
    grid:SetHeight(332)
    ApplyPanelSkin(grid)
    grid:EnableMouseWheel(true)
    grid:SetScript("OnMouseWheel", function(_, delta)
        pickerScrollRow = pickerScrollRow - delta
        RefreshPickerGrid()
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
            RefreshPickerGrid()
        end)
        button:SetScript("OnEnter", function(self)
            if self.entry and self.entry.texture ~=
                pickerSelectedTexture then
                self:SetBackdropBorderColor(0.92, 0.85, 0.65, 1)
            end
        end)
        button:SetScript("OnLeave", function()
            RefreshPickerGrid()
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
            RefreshPickerGrid()
        end
    end)

    function picker:Accept()
        local name = pickerNameBox:GetText() or ""
        picker:Hide()
        CreateNewSet(name, pickerSelectedTexture,
            pickerSelectedIndex)
    end

    CreateSetButton(picker, "Ok", 228, -492, 96, function()
        picker:Accept()
    end)
    local cancel = CreateSetButton(picker, "Cancel",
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
        if UISpecialFrames and not pickerFrame:IsShown() then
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
        if pickerNameBox then pickerNameBox:ClearFocus() end
        pickerRestoreAt = GetTime() + 0.2
        if pickerRestoreTimer then pickerRestoreTimer:Show() end
    end)
    picker:Hide()
    return picker
end

ShowSetIconPicker = function()
    local picker = CreateSetIconPicker()
    pickerCategory = "all"
    if pickerCategoryButton then
        pickerCategoryButton.label:SetText("All icons")
    end
    pickerScrollRow = 0
    -- Start from the worn gear icon, like before, and
    -- highlight it in the grid when it is in the list.
    pickerSelectedTexture = PreferredSetIconTexture()
    pickerSelectedIndex = nil
    local wanted = TextureBaseName(pickerSelectedTexture)
    for index, entry in ipairs(BuildSetIconList()) do
        if entry.base == wanted then
            pickerSelectedTexture = entry.texture
            pickerSelectedIndex = entry.index
            pickerScrollRow = math.max(0,
                math.floor((index - 1) / PICKER_COLS) - 2)
            break
        end
    end
    pickerNameBox:SetText("Set " .. (#GetDisplayedSets() + 1))
    pickerNameBox:HighlightText()
    picker:Show()
    pickerNameBox:SetFocus()
    RefreshPickerGrid()
end


-- Titles ---------------------------------------------------
-- Known character titles, like the default Titles tab:
-- click a title to wear it, None clears it. All title APIs
-- are guarded; IsTitleKnown returns 1/0 on 3.3.5 (0 is
-- truthy in Lua, so it is checked explicitly).

local function CurrentTitleID()
    if type(GetCurrentTitle) ~= "function" then return -1 end
    local ok, id = pcall(GetCurrentTitle)
    id = ok and tonumber(id) or -1
    if not id or id == 0 then return -1 end
    return id
end

local function FormatTitleName(titleID)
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

local function GetKnownTitles()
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
            local name = FormatTitleName(titleID)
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
    return titles
end

local function GetTitleRow(index)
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
        if type(SetCurrentTitle) ~= "function" then
            Print("Titles are not available on this client.")
            return
        end
        local ok = pcall(SetCurrentTitle, self.titleID)
        if not ok then
            Print("Could not set that title.")
            return
        end
        if self.titleID and self.titleID > 0 then
            Print("Title set: " .. self.titleName)
        else
            Print("Title cleared.")
        end
        RefreshTitles()
        RefreshHeader()
    end)
    button:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(1, 0.82, 0.25, 1)
    end)
    button:SetScript("OnLeave", function()
        RefreshTitles()
    end)
    titleRows[index] = button
    return button
end

RefreshTitles = function()
    if not titlesChild then return end
    local known = GetKnownTitles()
    local currentID = CurrentTitleID()
    local entries = { { id = -1, name = "None" } }
    for _, title in ipairs(known) do
        table.insert(entries, title)
    end
    for index, entry in ipairs(entries) do
        local button = GetTitleRow(index)
        button.titleID = entry.id
        button.titleName = entry.name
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
        local currentName = FormatTitleName(currentID) or "None"
        currentTitleText:SetText("Current: " .. currentName ..
            "  (" .. #known .. " known)")
    end
end

local function CreateTitlesPanel(parent)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 424, -80)
    panel:SetWidth(264)
    panel:SetHeight(428)
    ApplyPanelSkin(panel)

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
-- and languages) with rank, progress bar and expandable
-- headers. Pets lists learned companions and mounts as
-- clickable icons: click to summon/dismiss, drag to put the
-- companion on an action bar. All 3.3.5 APIs are guarded.

local skillRows = {}
local skillsChild, skillsSummaryText
local petButtons, petHeaders = {}, {}
local petsChild, petsSummaryText

local function CreateSideListPanel(parent, titleTextValue, icon,
    scrollName, scrollTop)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 424, -80)
    panel:SetWidth(264)
    panel:SetHeight(428)
    ApplyPanelSkin(panel)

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

local function SkillRankTitle(maxRank, headerName)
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

local function GetSkillRow(index)
    if skillRows[index] then return skillRows[index] end
    local row = CreateFrame("Button", nil, skillsChild)
    row:SetWidth(212)
    row:SetHeight(36)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints(row)
    row.bg:SetTexture("Interface\\Tooltips\\UI-Tooltip-Background")
    row.label = row:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    row.label:SetPoint("TOPLEFT", 8, -3)
    row.label:SetWidth(138)
    row.label:SetHeight(16)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
    row.value = row:CreateFontString(nil, "OVERLAY",
        "GameFontHighlightSmall")
    row.value:SetPoint("TOPRIGHT", -6, -4)
    row.value:SetWidth(58)
    row.value:SetHeight(14)
    row.value:SetJustifyH("RIGHT")
    row.value:SetWordWrap(false)
    row.detail = row:CreateFontString(nil, "OVERLAY",
        "GameFontHighlightSmall")
    row.detail:SetPoint("TOPLEFT", 8, -19)
    row.detail:SetWidth(196)
    row.detail:SetHeight(12)
    row.detail:SetJustifyH("LEFT")
    row.detail:SetWordWrap(false)
    row.detail:SetTextColor(0.78, 0.72, 0.58)
    row.barBg = row:CreateTexture(nil, "ARTWORK")
    row.barBg:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 8, 3)
    row.barBg:SetWidth(196)
    row.barBg:SetHeight(4)
    row.barBg:SetTexture("Interface\\Tooltips\\UI-Tooltip-Background")
    row.barBg:SetVertexColor(0.02, 0.02, 0.02, 1)
    row.bar = row:CreateTexture(nil, "OVERLAY")
    row.bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 8, 3)
    row.bar:SetWidth(1)
    row.bar:SetHeight(4)
    row.bar:SetTexture("Interface\\Tooltips\\UI-Tooltip-Background")
    row:SetScript("OnEnter", function(self)
        self.bg:SetVertexColor(0.16, 0.11, 0.06, 1)
        if self.tooltipTitle then
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText(self.tooltipTitle, 1, 0.82, 0.25)
            if self.tooltipText and self.tooltipText ~= "" then
                GameTooltip:AddLine(self.tooltipText, 1, 1, 1, true)
            end
            GameTooltip:Show()
        end
    end)
    row:SetScript("OnLeave", function(self)
        if GameTooltip:GetOwner() == self then
            GameTooltip:Hide()
        end
        if RefreshSkills then RefreshSkills() end
    end)
    skillRows[index] = row
    return row
end

RefreshSkills = function()
    if not skillsChild then return end
    if type(GetNumSkillLines) ~= "function" or
        type(GetSkillLineInfo) ~= "function" then
        if skillsSummaryText then
            skillsSummaryText:SetText("Skills are not available " ..
                "on this client.")
        end
        return
    end
    local okCount, numLines = pcall(GetNumSkillLines)
    numLines = okCount and tonumber(numLines) or 0
    if not numLines or numLines < 0 then numLines = 0 end
    if numLines > 300 then numLines = 300 end

    local y, index, total, maxed = -8, 0, 0, 0
    local currentHeader = ""
    for i = 1, numLines do
        local ok, name, isHeader, isExpanded, rank, tempPoints,
            modifier, maxRank, _, _, _, _, _, description =
            pcall(GetSkillLineInfo, i)
        if ok and name then
            index = index + 1
            local row = GetSkillRow(index)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", skillsChild, "TOPLEFT", 6, y)
            row.tooltipTitle = nil
            row.tooltipText = nil
            if isHeader then
                currentHeader = name
                row:SetHeight(24)
                row.bg:SetVertexColor(0.16, 0.11, 0.06, 1)
                row.label:SetWidth(196)
                row.label:SetText((isExpanded and "- " or "+ ") .. name)
                row.label:SetTextColor(1, 0.82, 0.25)
                row.value:SetText("")
                row.detail:SetText("")
                row.barBg:Hide()
                row.bar:Hide()
                local skillIndex, expanded = i, isExpanded
                row:SetScript("OnClick", function()
                    if expanded then
                        if type(CollapseSkillHeader) == "function" then
                            pcall(CollapseSkillHeader, skillIndex)
                        end
                    elseif type(ExpandSkillHeader) == "function" then
                        pcall(ExpandSkillHeader, skillIndex)
                    end
                    RefreshSkills()
                end)
                y = y - 25
            else
                total = total + 1
                rank = tonumber(rank) or 0
                tempPoints = tonumber(tempPoints) or 0
                modifier = tonumber(modifier) or 0
                maxRank = tonumber(maxRank) or 0
                local bonus = tempPoints + modifier
                local effective = rank + bonus
                local isMaxed = maxRank > 0 and effective >= maxRank
                if isMaxed then maxed = maxed + 1 end

                row:SetHeight(36)
                row.bg:SetVertexColor(0.05, 0.04, 0.03, 0.85)
                row.label:SetWidth(138)
                row.label:SetText(name)
                row.label:SetTextColor(0.92, 0.85, 0.65)
                if maxRank > 0 then
                    row.value:SetText(effective .. " / " .. maxRank)
                else
                    row.value:SetText(tostring(effective))
                end
                if bonus > 0 then
                    row.value:SetTextColor(0.2, 1, 0.2)
                elseif bonus < 0 then
                    row.value:SetTextColor(1, 0.25, 0.25)
                elseif isMaxed then
                    row.value:SetTextColor(1, 0.82, 0.25)
                else
                    row.value:SetTextColor(1, 1, 1)
                end

                local detail = SkillRankTitle(maxRank, currentHeader)
                if isMaxed then
                    detail = detail and (detail .. " - Maxed") or "Maxed"
                elseif maxRank > 0 then
                    local pct = math.floor(effective / maxRank * 100)
                    detail = detail and (detail .. " - " .. pct .. "%")
                        or (pct .. "%")
                end
                if bonus ~= 0 then
                    local bonusText = (bonus > 0 and "+" or "") ..
                        bonus .. " bonus"
                    detail = detail and (detail .. " (" .. bonusText .. ")")
                        or bonusText
                end
                row.detail:SetText(detail or "")

                if maxRank > 0 then
                    local fraction = effective / maxRank
                    if fraction < 0 then fraction = 0 end
                    if fraction > 1 then fraction = 1 end
                    row.barBg:Show()
                    row.bar:SetWidth(math.max(1, 196 * fraction))
                    if isMaxed then
                        row.bar:SetVertexColor(0.2, 0.85, 0.25, 1)
                    else
                        row.bar:SetVertexColor(0.85, 0.65, 0.2, 1)
                    end
                    row.bar:Show()
                else
                    row.barBg:Hide()
                    row.bar:Hide()
                end

                row.tooltipTitle = name .. "  " .. effective ..
                    (maxRank > 0 and (" / " .. maxRank) or "")
                local tip = description or ""
                if bonus ~= 0 then
                    local breakdown = "Base " .. rank .. ", bonus " ..
                        (bonus > 0 and "+" or "") .. bonus
                    tip = tip ~= "" and (tip .. "\n" .. breakdown)
                        or breakdown
                end
                row.tooltipText = tip
                row:SetScript("OnClick", nil)
                y = y - 37
            end
            row:Show()
        end
    end
    for i = index + 1, #skillRows do skillRows[i]:Hide() end
    skillsChild:SetHeight(math.max(340, -y + 10))
    if skillsSummaryText then
        if total == 0 then
            skillsSummaryText:SetText("No skills learned yet.")
        else
            skillsSummaryText:SetText(total .. " skills - " ..
                maxed .. " maxed")
        end
    end
end

local function CreateSkillsPanel(parent)
    local panel, child, summary = CreateSideListPanel(parent,
        "Skills", "Interface\\Icons\\Trade_Engineering",
        "CharForeverSkillsScroll", -74)
    skillsChild = child
    skillsSummaryText = summary
    return panel
end

local function GetPetHeader(index)
    if petHeaders[index] then return petHeaders[index] end
    local header = CreateFrame("Frame", nil, petsChild)
    header:SetWidth(212)
    header:SetHeight(24)
    header.bg = header:CreateTexture(nil, "BACKGROUND")
    header.bg:SetAllPoints(header)
    header.bg:SetTexture("Interface\\Tooltips\\UI-Tooltip-Background")
    header.label = header:CreateFontString(nil, "OVERLAY",
        "GameFontNormal")
    header.label:SetPoint("LEFT", header, "LEFT", 8, 0)
    header.label:SetWidth(196)
    header.label:SetJustifyH("LEFT")
    header.label:SetTextColor(1, 0.82, 0.25)
    petHeaders[index] = header
    return header
end

local function GetPetButton(index)
    if petButtons[index] then return petButtons[index] end
    local button = CreateFrame("Button", nil, petsChild)
    button:SetWidth(50)
    button:SetHeight(60)
    button:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    button:SetBackdropColor(0.08, 0.06, 0.04, 1)
    button:SetBackdropBorderColor(0.34, 0.27, 0.17, 1)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetWidth(34)
    button.icon:SetHeight(34)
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
    button.label:SetWidth(48)
    button.label:SetHeight(20)
    button.label:SetJustifyH("CENTER")
    button.label:SetJustifyV("TOP")
    button.label:SetTextColor(0.92, 0.85, 0.65)
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnClick", function(self)
        if InCombatLockdown() then
            Print("Pets cannot be summoned or dismissed in combat.")
            return
        end
        if self.summoned then
            if self.companionType == "MOUNT" and
                type(IsFlying) == "function" and IsFlying() then
                Print("Land before dismissing your mount.")
                return
            end
            if type(DismissCompanion) == "function" then
                pcall(DismissCompanion, self.companionType)
            end
        elseif type(CallCompanion) == "function" then
            pcall(CallCompanion, self.companionType,
                self.companionIndex)
        end
        if RefreshPets then RefreshPets() end
    end)
    button:SetScript("OnDragStart", function(self)
        if type(PickupCompanion) == "function" then
            pcall(PickupCompanion, self.companionType,
                self.companionIndex)
        end
    end)
    button:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(1, 0.82, 0.25, 1)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(self.companionName or "Pet",
            1, 0.82, 0.25)
        GameTooltip:AddLine(self.companionType == "MOUNT" and
            "Mount" or "Companion", 0.78, 0.72, 0.58)
        GameTooltip:AddLine(self.summoned and
            "Click to dismiss." or "Click to summon.", 1, 1, 1)
        GameTooltip:AddLine("Drag to an action bar.", 0.78, 0.72, 0.58)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function(self)
        GameTooltip:Hide()
        if RefreshPets then RefreshPets() end
    end)
    petButtons[index] = button
    return button
end

local function SummonRandomCompanion(kind)
    if InCombatLockdown() then
        Print("Pets cannot be summoned in combat.")
        return
    end
    if kind == "MOUNT" and type(IsFlying) == "function" and
        IsFlying() then
        Print("Land before summoning another mount.")
        return
    end
    if kind == "MOUNT" and type(IsIndoors) == "function" and
        IsIndoors() then
        Print("Mounts cannot be summoned indoors.")
        return
    end
    if type(GetNumCompanions) ~= "function" or
        type(GetCompanionInfo) ~= "function" or
        type(CallCompanion) ~= "function" then
        Print("Pets are not available on this client.")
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
        Print(kind == "MOUNT" and "No mounts learned yet." or
            "No companions learned yet.")
        return
    end
    pcall(CallCompanion, kind,
        candidates[math.random(1, #candidates)])
    if RefreshPets then RefreshPets() end
end

RefreshPets = function()
    if not petsChild then return end
    local counts = { CRITTER = 0, MOUNT = 0 }
    if type(GetNumCompanions) == "function" then
        for kind in pairs(counts) do
            local ok, count = pcall(GetNumCompanions, kind)
            counts[kind] = ok and tonumber(count) or 0
        end
    end

    if petsSummaryText then
        local summary = counts.CRITTER .. " companions - " ..
            counts.MOUNT .. " mounts"
        if UnitExists and UnitExists("pet") and UnitName("pet") then
            local family = UnitCreatureFamily and
                UnitCreatureFamily("pet")
            summary = summary .. "\nActive pet: " .. UnitName("pet") ..
                (family and (" (" .. family .. ")") or "") ..
                " - Level " .. (UnitLevel("pet") or "?")
            if type(GetPetHappiness) == "function" then
                local happiness = GetPetHappiness()
                local happinessText = happiness == 3 and "Happy" or
                    happiness == 2 and "Content" or
                    happiness == 1 and "Unhappy" or nil
                if happinessText then
                    summary = summary .. " - " .. happinessText
                end
            end
        else
            summary = summary .. "\nClick to summon, drag to a bar."
        end
        petsSummaryText:SetText(summary)
    end

    local sections = {
        { kind = "CRITTER", title = "Companions",
            empty = "No companions learned yet.",
            fallback = "Interface\\Icons\\INV_Box_PetCarrier_01" },
        { kind = "MOUNT", title = "Mounts",
            empty = "No mounts learned yet.",
            fallback = "Interface\\Icons\\Ability_Mount_RidingHorse" },
    }
    local y, buttonIndex, headerIndex = -8, 0, 0
    for _, section in ipairs(sections) do
        headerIndex = headerIndex + 1
        local header = GetPetHeader(headerIndex)
        header:ClearAllPoints()
        header:SetPoint("TOPLEFT", petsChild, "TOPLEFT", 6, y)
        header.bg:SetVertexColor(0.16, 0.11, 0.06, 1)
        header.label:SetTextColor(1, 0.82, 0.25)
        header.label:SetText(section.title .. " (" ..
            counts[section.kind] .. ")")
        header:Show()
        y = y - 28

        local entries = {}
        if type(GetCompanionInfo) == "function" then
            for i = 1, counts[section.kind] do
                local ok, _, name, _, icon, summoned =
                    pcall(GetCompanionInfo, section.kind, i)
                if ok and name then
                    entries[#entries + 1] = {
                        index = i, name = name, icon = icon,
                        summoned = summoned and true or false,
                    }
                end
            end
        end
        table.sort(entries, function(a, b)
            if a.summoned ~= b.summoned then return a.summoned end
            return string.lower(a.name) < string.lower(b.name)
        end)

        if #entries == 0 then
            headerIndex = headerIndex + 1
            local empty = GetPetHeader(headerIndex)
            empty:ClearAllPoints()
            empty:SetPoint("TOPLEFT", petsChild, "TOPLEFT", 6, y)
            empty.bg:SetVertexColor(0.05, 0.04, 0.03, 0.85)
            empty.label:SetTextColor(0.78, 0.72, 0.58)
            empty.label:SetText(section.empty)
            empty:Show()
            y = y - 28
        else
            for position, entry in ipairs(entries) do
                buttonIndex = buttonIndex + 1
                local button = GetPetButton(buttonIndex)
                local column = (position - 1) % 4
                local row = math.floor((position - 1) / 4)
                button:ClearAllPoints()
                button:SetPoint("TOPLEFT", petsChild, "TOPLEFT",
                    6 + column * 54, y - row * 64)
                button.companionType = section.kind
                button.companionIndex = entry.index
                button.companionName = entry.name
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
            y = y - math.ceil(#entries / 4) * 64 - 6
        end
    end
    for i = buttonIndex + 1, #petButtons do petButtons[i]:Hide() end
    for i = headerIndex + 1, #petHeaders do petHeaders[i]:Hide() end
    petsChild:SetHeight(math.max(300, -y + 10))
end

local function CreatePetsPanel(parent)
    local panel, child, summary = CreateSideListPanel(parent,
        "Pets", "Interface\\Icons\\INV_Box_PetCarrier_01",
        "CharForeverPetsScroll", -112)
    petsChild = child
    petsSummaryText = summary
    CreateSetButton(panel, "Random Pet", 12, -82, 116, function()
        SummonRandomCompanion("CRITTER")
    end)
    CreateSetButton(panel, "Random Mount", 136, -82, 116, function()
        SummonRandomCompanion("MOUNT")
    end)
    return panel
end


local MEDIA = "Interface\\AddOns\\CharForever\\media\\"

local function CreateModelButton(parent, icon, x, y, onClick, tooltip, holdToRepeat)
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
        button:SetScript("OnMouseDown", function(self, mouseButton)
            if mouseButton == "LeftButton" then
                self.holding = true
                self.holdTime = 0
                onClick()
            end
        end)
        button:SetScript("OnMouseUp", function(self)
            self.holding = false
        end)
        button:SetScript("OnUpdate", function(self, elapsed)
            if self.holding then
                self.holdTime = (self.holdTime or 0) + elapsed
                if self.holdTime > 0.25 then
                    onClick(elapsed)
                end
            end
        end)
        button:SetScript("OnHide", function(self)
            self.holding = false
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
        self:SetBackdropBorderColor(0.48, 0.38, 0.19, 1)
        GameTooltip:Hide()
    end)
    return button
end

local function CreateTabButton(parent, key, icon, x, tooltip)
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
    texture:SetTexture(icon)
    texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button:SetScript("OnClick", function() SelectTab(key) end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(tooltip)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    tabButtons[key] = button
    return button
end

-- The window contains secure trinket buttons, so it cannot
-- be shown, hidden or moved by addon code during combat.
-- Requests made in combat are queued and applied on
-- PLAYER_REGEN_ENABLED.
local function HideCharForever()
    if not frame then return end
    if InCombatLockdown() then
        if pendingHide then
            pendingHide = false
            Print("CharForever will stay open.")
        else
            pendingHide = true
            Print("CharForever will close when combat ends.")
        end
        return
    end
    pendingHide = false
    frame:Hide()
end

local function CreateMainFrame()
    frame = CreateFrame("Frame", "CharForeverFrame", UIParent)
    frame:SetWidth(700)
    frame:SetHeight(520)
    frame:SetFrameStrata("MEDIUM")
    frame:SetToplevel(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        if not InCombatLockdown() then self:StartMoving() end
    end)
    frame:SetScript("OnDragStop", function(self)
        if not InCombatLockdown() then
            self:StopMovingOrSizing()
            SavePosition()
        end
    end)
    ApplyWindowSkin(frame)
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

    CreateCloseButton(frame, HideCharForever)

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
    expandText:SetText(GetDB().sidePanelOpen and "<" or ">")
    expandButton:SetScript("OnClick", ToggleSidePanel)
    expandButton:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(1, 0.82, 0.25, 1)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(GetDB().sidePanelOpen and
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
    ApplyPanelSkin(doll)

    model = CreateFrame("PlayerModel", nil, doll)
    model:SetPoint("TOPLEFT", doll, "TOPLEFT", 46, -34)
    model:SetPoint("BOTTOMRIGHT", doll, "BOTTOMRIGHT", -46, 62)
    model:EnableMouse(true)
    model:SetScript("OnMouseDown", function(self, button)
        if button == "LeftButton" then
            draggingModel = true
            local x = GetCursorPosition()
            lastCursorX = x
        end
    end)
    model:SetScript("OnMouseUp", function()
        draggingModel = false
    end)
    model:SetScript("OnUpdate", function(self)
        if draggingModel then
            local x = GetCursorPosition()
            rotation = rotation + (x - lastCursorX) * 0.01
            lastCursorX = x
            self:SetRotation(rotation)
        end
    end)
    model:SetScript("OnMouseWheel", function(self, delta)
        zoom = math.max(-1.2, math.min(0.8, zoom + delta * 0.12))
        self:SetPosition(zoom, MODEL_CENTER_Y, -0.05)
    end)
    model:EnableMouseWheel(true)

    for i, slot in ipairs(LEFT_SLOTS) do
        local y = -10 - (i - 1) * 46
        CreateEquipButton(doll, slot, 8, y)
        CreateSwapArrow(doll, slot, 48, y - 10, "left")
    end
    for i, slot in ipairs(RIGHT_SLOTS) do
        local y = -10 - (i - 1) * 46
        CreateEquipButton(doll, slot, 354, y)
        CreateSwapArrow(doll, slot, 338, y - 10, "right")
    end
    for i, slot in ipairs(BOTTOM_SLOTS) do
        local x = 128 + (i - 1) * 52
        CreateEquipButton(doll, slot, x, -390)
        CreateSwapArrow(doll, slot, x + 10, -374, "bottom")
    end
    CreateSwapMenu()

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
    CreateModelButton(modelButtonRow, "zoomin", 0, 0, function(elapsed)
        zoom = math.min(0.8, zoom + (elapsed and elapsed * 0.9 or 0.15))
        model:SetPosition(zoom, MODEL_CENTER_Y, -0.05)
    end, "Zoom in (hold)", true)
    CreateModelButton(modelButtonRow, "zoomout", 30, 0, function(elapsed)
        zoom = math.max(-1.2, zoom - (elapsed and elapsed * 0.9 or 0.15))
        model:SetPosition(zoom, MODEL_CENTER_Y, -0.05)
    end, "Zoom out (hold)", true)
    CreateModelButton(modelButtonRow, "rotleft", 60, 0, function(elapsed)
        rotation = rotation - (elapsed and elapsed * 2.0 or 0.35)
        model:SetRotation(rotation)
    end, "Rotate left (hold)", true)
    CreateModelButton(modelButtonRow, "rotright", 90, 0, function(elapsed)
        rotation = rotation + (elapsed and elapsed * 2.0 or 0.35)
        model:SetRotation(rotation)
    end, "Rotate right (hold)", true)
    CreateModelButton(modelButtonRow, "reset", 120, 0, function()
        rotation, zoom = 0, 0.45
        RefreshModel()
    end, "Reset view")

    -- Right: tabs + panels.
    CreateTabButton(frame, "character",
        "Interface\\Icons\\INV_Misc_Head_Human_01", -254, "Character")
    CreateTabButton(frame, "sets",
        "Interface\\Icons\\INV_Chest_Chain_04", -222, "Equipment Sets")
    CreateTabButton(frame, "titles",
        "Interface\\Icons\\INV_Misc_Book_09", -190, "Titles")
    CreateTabButton(frame, "skills",
        "Interface\\Icons\\Trade_Engineering", -158, "Skills")
    CreateTabButton(frame, "pets",
        "Interface\\Icons\\INV_Box_PetCarrier_01", -126, "Pets")
    CreateTabButton(frame, "reputation",
        "Interface\\Icons\\INV_Misc_Note_01", -94, "Reputation")
    CreateTabButton(frame, "currency",
        "Interface\\Icons\\INV_Misc_Coin_01", -62, "Currency")

    local statsPanel
    statsPanel, statsScroll, statsChild =
        CreateScrollPanel(frame, 424, -80, 264, 428)
    panels.character = statsPanel

    local repPanel, _, repChildFrame =
        CreateScrollPanel(frame, 424, -80, 264, 428)
    repChild = repChildFrame
    panels.reputation = repPanel

    local currencyPanel, _, currencyChildFrame =
        CreateScrollPanel(frame, 424, -80, 264, 428)
    currencyChild = currencyChildFrame
    panels.currency = currencyPanel
    panels.sets = CreateSetsPanel(frame)
    panels.titles = CreateTitlesPanel(frame)
    panels.skills = CreateSkillsPanel(frame)
    panels.pets = CreatePetsPanel(frame)
    ApplySidePanel(GetDB().sidePanelOpen)

    frame:SetScript("OnHide", function()
        pendingHide = false
        CloseSwapMenu()
        HideAltBagButton(true)
    end)
    frame:SetScript("OnShow", function()
        SetPortraitTexture(frame.portrait, "player")
        RefreshModel()
        SelectTab(GetDB().tab or "character", true)
    end)
end

local function ToggleCharForever(tab)
    if InCombatLockdown() then
        if frame and frame:IsShown() and
            (not tab or tab == currentTab) then
            HideCharForever()
        elseif frame and frame:IsShown() then
            -- Already open: switching tabs only shows/hides
            -- plain panels, which is allowed in combat.
            if tab then SelectTab(tab) end
        elseif pendingShowTab ~= nil then
            pendingShowTab = nil
            Print("CharForever will stay closed.")
        else
            pendingShowTab = tab or ""
            Print("CharForever will open when combat ends.")
        end
        return
    end
    pendingShowTab = nil
    if not frame then CreateMainFrame() end
    if frame:IsShown() and (not tab or tab == currentTab) then
        HideCharForever()
    else
        RestorePosition()
        frame:Show()
        if tab then SelectTab(tab) end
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

-- The form event can fire a moment before the new model is
-- ready, so refresh once immediately and again shortly
-- after (0.15s and 0.6s) to catch the settled model.
local modelRefreshTimers = {}
local function ScheduleModelRefresh()
    modelRefreshTimers = { 0.15, 0.6 }
    eventFrame:SetScript("OnUpdate", function(self, elapsed)
        local remaining = {}
        for _, delay in ipairs(modelRefreshTimers) do
            delay = delay - elapsed
            if delay <= 0 then
                if frame and frame:IsShown() then
                    RefreshModel()
                    RefreshAll()
                    if frame.portrait then
                        SetPortraitTexture(frame.portrait,
                            "player")
                    end
                end
            else
                remaining[#remaining + 1] = delay
            end
        end
        modelRefreshTimers = remaining
        if #remaining == 0 then
            self:SetScript("OnUpdate", nil)
        end
    end)
end

eventFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "PLAYER_REGEN_ENABLED" then
        if pendingSidePanelOpen ~= nil and frame then
            local open = pendingSidePanelOpen
            pendingSidePanelOpen = nil
            ApplySidePanel(open)
        end
        if pendingHide then
            HideCharForever()
        elseif pendingShowTab ~= nil then
            local tab = pendingShowTab
            pendingShowTab = nil
            ToggleCharForever(tab ~= "" and tab or nil)
        end
        return
    end
    if event == "BAG_UPDATE_COOLDOWN" then
        if frame and frame:IsShown() then RefreshEquipment() end
        return
    end
    if event == "MODIFIER_STATE_CHANGED" then
        -- Pressing/releasing Alt/Shift while hovering an equipped
        -- item lights/dims the swap arrows and refreshes
        -- the tooltip/compare right away.
        if hoveredEquipButton then
            local onEnter = hoveredEquipButton:GetScript("OnEnter")
            if onEnter then onEnter(hoveredEquipButton) end
        else
            SetSwapArrowsHighlighted(false)
        end
        return
    end
    if event == "ADDON_LOADED" and arg1 == ADDON then
        if GetDB().useEquipmentManager and
            type(SetCVar) == "function" then
            pcall(SetCVar, "equipmentManager", "1")
        end
        if not originalToggleCharacter then
            originalToggleCharacter = ToggleCharacter
            ToggleCharacter = function(tab)
                if tab == "PaperDollFrame" or tab == nil then
                    ToggleCharForever("character")
                elseif tab == "ReputationFrame" then
                    ToggleCharForever("reputation")
                elseif tab == "TokenFrame" then
                    ToggleCharForever("currency")
                elseif tab == "SkillFrame" then
                    ToggleCharForever("skills")
                elseif tab == "PetPaperDollFrame" then
                    ToggleCharForever("pets")
                else
                    originalToggleCharacter(tab)
                end
            end
        end
        return
    end
    if event == "PLAYER_PORTRAIT_UPDATE" and frame and frame.portrait then
        SetPortraitTexture(frame.portrait, "player")
    end
    if event == "UPDATE_SHAPESHIFT_FORM" or
        event == "UPDATE_SHAPESHIFT_FORMS" or
        (event == "UNIT_DISPLAYPOWER" and arg1 == "player") or
        (event == "UNIT_MODEL_CHANGED" and arg1 == "player") then
        if frame and frame:IsShown() then
            RefreshModel()
            RefreshAll()
            ScheduleModelRefresh()
        end
        return
    end
    if frame and frame:IsShown() then
        if event == "PLAYER_EQUIPMENT_CHANGED" then
            CloseSwapMenu()
            RefreshEquipment()
            RefreshModel()
        end
        RefreshAll()
    end
end)

SLASH_CHARFOREVER1 = "/charforever"
SLASH_CHARFOREVER2 = "/cforever"
SlashCmdList["CHARFOREVER"] = function(msg)
    msg = string.lower(string.trim(msg or ""))
    if msg == "" then
        ToggleCharForever()
    elseif msg == "default" then
        if originalToggleCharacter then
            originalToggleCharacter("PaperDollFrame")
        end
    elseif msg == "reputation" or msg == "rep" then
        ToggleCharForever("reputation")
    elseif msg == "currency" then
        ToggleCharForever("currency")
    elseif msg == "sets" or msg == "set" then
        ToggleCharForever("sets")
    elseif msg == "titles" or msg == "title" then
        ToggleCharForever("titles")
    elseif msg == "skills" or msg == "skill" then
        ToggleCharForever("skills")
    elseif msg == "pets" or msg == "pet" or
        msg == "mounts" or msg == "companions" then
        ToggleCharForever("pets")
    elseif msg == "reset" then
        local db = GetDB()
        db.point, db.relPoint, db.x, db.y = nil, nil, nil, nil
        db.scale = 1
        db.sidePanelOpen = true
        pendingSidePanelOpen = nil
        if frame and not InCombatLockdown() then
            RestorePosition()
            ApplySidePanel(true)
        end
        Print("Position and scale reset.")
    elseif string.sub(msg, 1, 5) == "scale" then
        local value = tonumber(string.sub(msg, 7))
        if value and value >= 0.5 and value <= 1.5 then
            GetDB().scale = value
            if frame and not InCombatLockdown() then
                frame:SetScale(value)
            end
            Print("Scale set to " .. value .. ".")
        else
            Print("Usage: /charforever scale 0.5-1.5")
        end
    elseif msg == "version" then
        Print("Version " .. VERSION)
    else
        Print("Commands: /charforever, reputation, currency, " ..
            "sets, titles, skills, pets, default, reset, " ..
            "scale <0.5-1.5>, version")
    end
end
