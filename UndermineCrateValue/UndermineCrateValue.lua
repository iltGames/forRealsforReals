local addonName, addon = ...
addon.title = "forRealsforReals"

local crateIDs = { [272151] = true, [293714] = true }
local realsPerCrate = 5
local session = { crates = 0, copper = 0, unpriced = 0 }
local crateStacks = {}
local lifetime, reportedCrates
local lastUse, pendingLoot, reportedWindow
local chatCoinFormats = {
    g = "|cffffd100%s|r |TInterface\\MoneyFrame\\UI-GoldIcon:12:12|t",
    s = "|cffc7c7cf%s|r |TInterface\\MoneyFrame\\UI-SilverIcon:12:12|t",
    c = "|cffeda55f%s|r |TInterface\\MoneyFrame\\UI-CopperIcon:12:12|t",
}

local function printChat(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cff40c7eb" .. addon.title .. "|r " .. message)
end

local function formatCoin(amount, unit, pad, chat)
    local text = pad and ("%02d"):format(amount) or tostring(amount)
    return chat and chatCoinFormats[unit]:format(text) or text .. unit
end

function addon.FormatMoney(copper, chat)
    copper = math.floor(copper + 0.5)
    local gold, silver, coins = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local copperText = formatCoin(coins, "c", gold > 0 or silver > 0, chat)
    if gold > 0 then
        return formatCoin(gold, "g", false, chat) .. " " .. formatCoin(silver, "s", true, chat) .. " " .. copperText
    elseif silver > 0 then
        return formatCoin(silver, "s", false, chat) .. " " .. copperText
    end
    return copperText
end
local money = addon.FormatMoney

local function crateInSlot(bag, slot)
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if info and crateIDs[info.itemID] then
        local guid = C_Item.GetItemGUID(ItemLocation:CreateFromBagAndSlot(bag, slot))
        return guid, info.stackCount
    end
end

local function scanBags()
    local stacks = {}
    for bag = 0, NUM_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local guid, count = crateInSlot(bag, slot)
            if guid then
                stacks[guid] = count
            end
        end
    end
    return stacks
end

local function refreshBags()
    crateStacks = scanBags()
    -- Keep partially looted crates marked until the corresponding stack shrinks.
    for guid, reportedCount in pairs(reportedCrates) do
        local count = crateStacks[guid]
        reportedCrates[guid] = count and count >= reportedCount and count or nil
    end
end

local function rememberBagUse(bag, slot)
    local guid, count = crateInSlot(bag, slot)
    lastUse = nil
    if guid then
        crateStacks[guid] = count
        lastUse = { guid = guid, expires = GetTime() + 5 }
    end
end

local function readLoot()
    local itemCount = GetNumLootItems()
    if itemCount == 0 then
        return
    end

    local guid, hasOtherItemSource
    if GetLootSourceInfo then
        for slot = 1, itemCount do
            local sources = { GetLootSourceInfo(slot) }
            for index = 1, #sources, 2 do
                local source = sources[index]
                if crateStacks[source] then
                    guid = source
                    break
                elseif type(source) == "string" and source:match("^Item%-") then
                    hasOtherItemSource = true
                end
            end
            if guid then
                break
            end
        end
    end

    local confirmed = guid ~= nil
    if not guid and not hasOtherItemSource and lastUse and lastUse.expires >= GetTime() then
        guid = lastUse.guid
    end
    if not guid then
        return
    end

    local prices = Auctionator and Auctionator.API and Auctionator.API.v1
    local priceByLink = prices and prices.GetAuctionPriceByItemLink
    local copper, unpriced = 0, 0
    local drops = {}
    local slotTypes = Enum.LootSlotType
    for slot = 1, itemCount do
        local slotType = GetLootSlotType(slot)
        if slotType == slotTypes.Item or slotType == slotTypes.Currency or slotType == slotTypes.Money then
            local icon, name, quantity = GetLootSlotInfo(slot)
            if slotType == slotTypes.Money then
                name = name and name:gsub("%s+", " ")
                quantity = nil
            else
                name = name or "Unknown loot"
                quantity = quantity and quantity > 0 and quantity or 1
            end
            if name and name ~= "" then
                drops[#drops + 1] = { name = name, quantity = quantity, icon = icon }
            end
            if slotType == slotTypes.Item then
                local link = GetLootSlotLink(slot)
                local price = link and priceByLink and priceByLink(addonName, link)
                if type(price) == "number" and price > 0 and price < math.huge then
                    copper = copper + price * quantity
                else
                    unpriced = unpriced + quantity
                end
            end
        end
    end
    if copper > 0 or unpriced > 0 then
        return { guid = guid, confirmed = confirmed, copper = copper, unpriced = unpriced, drops = drops }
    end
end

local function valueText(copper, reals, unpriced)
    local missing = unpriced > 0 and (" | %d unpriced"):format(unpriced) or ""
    if copper == 0 and unpriced > 0 then
        return "Auction value unavailable" .. missing
    end
    local label = unpriced > 0 and "Known AH value " or "Estimated AH value "
    return label .. money(copper, true) .. " | " .. money(copper / reals, true) .. " per Real" .. missing
end

local function reportLoot(loot)
    reportedWindow = true
    local count = crateStacks[loot.guid]
    if reportedCrates[loot.guid] then
        -- An immediate next click can beat BAG_UPDATE_DELAYED when opening a stack.
        local currentCount = scanBags()[loot.guid]
        if not currentCount or currentCount >= reportedCrates[loot.guid] then
            return
        end
        count = currentCount
        crateStacks[loot.guid] = currentCount
    end
    reportedCrates[loot.guid] = count

    for _, totals in ipairs({ session, lifetime }) do
        totals.crates = totals.crates + 1
        totals.copper = totals.copper + loot.copper
        totals.unpriced = totals.unpriced + loot.unpriced
    end
    local name, realm = UnitFullName("player")
    if not realm or realm == "" then
        realm = GetRealmName()
    end
    lifetime.history[#lifetime.history + 1] = {
        openedAt = GetServerTime(),
        character = name .. " - " .. realm,
        copper = loot.copper,
        reals = realsPerCrate,
        unpriced = loot.unpriced,
        drops = loot.drops,
    }
    printChat("Damaged Undermine Supply Crate | " .. valueText(loot.copper, realsPerCrate, loot.unpriced))
    addon.RefreshDashboard()
end

local function toggleDashboard(message)
    addon.ToggleDashboard(session, lifetime, realsPerCrate, message == "daily")
end

SLASH_FORREALSFORREALS1 = "/frfr"
SlashCmdList.FORREALSFORREALS = toggleDashboard

-- Accept only the visible confirmation for the exact merchant selection.
-- Let Blizzard handle the purchase and the quantity the player chose.
local function confirmCratePurchase(which, _, _, data)
    if not lifetime or not lifetime.autoConfirmCrates then return end
    if which ~= "CONFIRM_PURCHASE_TOKEN_ITEM" and which ~= "CONFIRM_PURCHASE_NONREFUNDABLE_ITEM" then
        return
    end
    if not MerchantFrame or not MerchantFrame:IsShown() or type(data) ~= "table"
        or type(data.index) ~= "number" or data.index ~= MerchantFrame.itemIndex
        or type(data.count) ~= "number" or data.count <= 0 then
        return
    end
    -- A normal click leaves MerchantFrame.count nil, but the popup includes one crate.
    if data.count ~= (MerchantFrame.count or 1) then return end
    local itemID = GetMerchantItemID(data.index)
    if not crateIDs[itemID] then return end
    if data.link and tonumber(data.link:match("item:(%d+)")) ~= itemID then return end

    local dialog = StaticPopup_FindVisible(which)
    if dialog and dialog.data == data and dialog:IsShown() then
        StaticPopup_OnClick(dialog, 1)
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, first, second)
    if event == "ADDON_LOADED" and first == addonName then
        UndermineCrateValueDB = UndermineCrateValueDB or { crates = 0, copper = 0, unpriced = 0 }
        UndermineCrateValueCharacterDB = UndermineCrateValueCharacterDB or {}
        lifetime = UndermineCrateValueDB
        lifetime.history = lifetime.history or {}
        reportedCrates = UndermineCrateValueCharacterDB
        self:UnregisterEvent("ADDON_LOADED")
        self:RegisterEvent("PLAYER_LOGIN")
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:RegisterEvent("BAG_UPDATE_DELAYED")
        self:RegisterEvent("LOOT_READY")
        self:RegisterEvent("LOOT_OPENED")
        self:RegisterEvent("LOOT_CLOSED")
        hooksecurefunc(C_Container, "UseContainerItem", rememberBagUse)
    elseif event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        addon.CreateLauncher(lifetime, toggleDashboard)
        hooksecurefunc("StaticPopup_Show", confirmCratePurchase)
    elseif event == "PLAYER_ENTERING_WORLD" or event == "BAG_UPDATE_DELAYED" then
        refreshBags()
    elseif event == "LOOT_READY" and not reportedWindow then
        local loot = readLoot()
        if loot and loot.confirmed then
            reportLoot(loot)
        elseif loot and not pendingLoot then
            pendingLoot = loot
        end
    elseif event == "LOOT_OPENED" then
        if not reportedWindow then
            local loot = pendingLoot or readLoot()
            if loot and (loot.confirmed or second == true or second == 1) then
                reportLoot(loot)
            end
        end
        lastUse, pendingLoot = nil, nil
    elseif event == "LOOT_CLOSED" then
        lastUse, pendingLoot, reportedWindow = nil, nil, nil
    end
end)
