local _, addon = ...

local rowsPerPage = 10
local rowHeight, listWidth = 24, 638
local window, session, lifetime, realsPerCrate
local page = 1
local expandedEntry
local columns = {
    { label = "Opened", x = 29, width = 110, align = "LEFT" },
    { label = "Character", x = 142, width = 190, align = "LEFT" },
    { label = "Estimated AH value", x = 344, width = 114, align = "RIGHT" },
    { label = "Gold per Real", x = 472, width = 96, align = "RIGHT" },
    { label = "Unpriced", x = 580, width = 54, align = "RIGHT" },
}

local function makeCells(parent, font)
    local cells = {}
    for index, column in ipairs(columns) do
        local cell = parent:CreateFontString(nil, "OVERLAY", font)
        cell:SetPoint("LEFT", parent, "LEFT", column.x, 0)
        cell:SetWidth(column.width)
        cell:SetJustifyH(column.align)
        cell:SetWordWrap(false)
        cells[index] = cell
    end
    return cells
end

local function renderSummary(card, totals)
    local details = ("%d %s"):format(totals.crates, totals.crates == 1 and "crate" or "crates")
    if totals.unpriced > 0 then
        details = details .. ("   /   %d unpriced"):format(totals.unpriced)
    end
    card.count:SetText(details)

    local hasPrice = totals.crates > 0 and (totals.copper > 0 or totals.unpriced == 0)
    local value = hasPrice and addon.FormatMoney(totals.copper) or (totals.crates > 0 and "Unavailable" or "-")
    local rate = hasPrice and addon.FormatMoney(totals.copper / (totals.crates * realsPerCrate)) or "-"
    card.valueLabel:SetText(totals.unpriced > 0 and totals.copper > 0 and "Known AH value" or "Estimated AH value")
    card.value:SetText(value)
    card.rate:SetText(rate)
end

local function renderDrops(row, drops)
    local details = window.details
    local count = drops and #drops or 0
    local lineCount = math.max(1, count)
    for index = 1, lineCount do
        local line = details.lines[index]
        if not line then
            line = details:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            line:SetPoint("TOPLEFT", details, "TOPLEFT", 29, -4 - (index - 1) * 20)
            line:SetSize(listWidth - 37, 20)
            line:SetJustifyH("LEFT")
            line:SetWordWrap(false)
            details.lines[index] = line
        end
        local drop = drops and drops[index]
        local text = "Loot details were not recorded for this crate."
        if drop then
            text = drop.name
            if drop.icon then
                text = ("|T%s:14:14|t %s"):format(tostring(drop.icon), text)
            end
            if drop.quantity then
                text = text .. (" x%d"):format(drop.quantity)
            end
        end
        line:SetText(text)
        line:Show()
    end
    for index = lineCount + 1, #details.lines do
        details.lines[index]:Hide()
    end
    details:ClearAllPoints()
    details:SetPoint("TOPLEFT", row, "BOTTOMLEFT")
    local height = 8 + lineCount * 20
    details:SetHeight(height)
    details:Show()
    return height
end

local function render(revealDrops)
    renderSummary(window.session, session)
    renderSummary(window.lifetime, lifetime)

    local history = lifetime.history
    local count = #history
    local earlierCrates = lifetime.crates - count
    local pageCount = math.max(1, math.ceil(count / rowsPerPage))
    page = math.max(1, math.min(page, pageCount))
    local firstIndex = count - (page - 1) * rowsPerPage

    local status = ("%d saved %s"):format(count, count == 1 and "crate" or "crates")
    if earlierCrates > 0 then
        status = status .. (". %d earlier %s included in all-time totals."):format(
            earlierCrates, earlierCrates == 1 and "crate is" or "crates are"
        )
    end
    window.status:SetText(status)
    window.pageText:SetText(("Page %d of %d"):format(page, pageCount))
    window.newer:SetEnabled(page > 1)
    window.older:SetEnabled(page < pageCount)
    if count == 0 then
        window.empty:Show()
    else
        window.empty:Hide()
    end

    local scrollOffset = window.scroll:GetVerticalScroll()
    local offset, expandedTop, expandedBottom = 0
    window.details:Hide()
    for index, row in ipairs(window.rows) do
        local entry = history[firstIndex - index + 1]
        row.entry = entry
        if entry then
            local hasPrice = entry.copper > 0 or entry.unpriced == 0
            local expanded = entry == expandedEntry
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", window.content, "TOPLEFT", 0, -offset)
            row.toggle:SetText(expanded and "−" or "+")
            row.cells[1]:SetText(date("%Y-%m-%d %H:%M", entry.openedAt))
            row.cells[2]:SetText(entry.character)
            row.cells[3]:SetText(hasPrice and addon.FormatMoney(entry.copper) or "Unavailable")
            row.cells[4]:SetText(hasPrice and addon.FormatMoney(entry.copper / entry.reals) or "-")
            row.cells[5]:SetText(entry.unpriced > 0 and tostring(entry.unpriced) or "-")
            row:Show()
            if expanded then
                expandedTop = offset
                offset = offset + renderDrops(row, entry.drops)
                expandedBottom = offset + rowHeight
            end
            offset = offset + rowHeight
        else
            row:Hide()
        end
    end
    window.content:SetHeight(math.max(1, offset))
    window.scroll:UpdateScrollChildRect()
    if revealDrops and expandedBottom then
        scrollOffset = math.min(expandedTop, math.max(scrollOffset, expandedBottom - window.scroll:GetHeight()))
    end
    window.scroll:SetVerticalScroll(math.min(scrollOffset, window.scroll:GetVerticalScrollRange()))
end

local function makeSummary(title, x)
    local card = CreateFrame("Frame", nil, window)
    card:SetSize(325, 88)
    card:SetPoint("TOPLEFT", window, "TOPLEFT", x, -30)
    local background = card:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.14, 0.20, 0.24, 0.65)

    local heading = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    heading:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -9)
    heading:SetText(title)
    card.count = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    card.count:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -29)

    card.valueLabel = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    card.valueLabel:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -49)
    card.value = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    card.value:SetPoint("TOPRIGHT", card, "TOPRIGHT", -10, -48)

    local rateLabel = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    rateLabel:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -68)
    rateLabel:SetText("Average gold per Real")
    card.rate = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    card.rate:SetPoint("TOPRIGHT", card, "TOPRIGHT", -10, -67)
    return card
end

local function makePageButton(label, x, step)
    local button = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    button:SetSize(78, 24)
    button:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", x, 15)
    button:SetText(label)
    button:SetScript("OnClick", function()
        page = page + step
        expandedEntry = nil
        window.scroll:SetVerticalScroll(0)
        render()
    end)
    return button
end

local dashboard
local function createWindow()
    dashboard = CreateFrame("Frame", "UndermineCrateValueHistoryFrame", UIParent, "BasicFrameTemplateWithInset")
    dashboard:Hide()
    dashboard:SetSize(690, 499)
    dashboard:SetPoint("CENTER", UIParent, "CENTER")
    dashboard:SetFrameStrata("DIALOG")
    dashboard:SetClampedToScreen(true)
    dashboard:SetMovable(true)
    dashboard:EnableMouse(true)
    dashboard:RegisterForDrag("LeftButton")
    dashboard:SetScript("OnDragStart", dashboard.StartMoving)
    dashboard:SetScript("OnDragStop", dashboard.StopMovingOrSizing)
    dashboard.TitleText:SetText(addon.title)
    table.insert(UISpecialFrames, dashboard:GetName())

    local confirm = CreateFrame("CheckButton", nil, dashboard, "UICheckButtonTemplate")
    confirm:SetSize(26, 26)
    confirm:SetPoint("TOPLEFT", dashboard, "TOPLEFT", 414, -27)
    local label = confirm:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", confirm, "RIGHT", 2, 0)
    label:SetText("Auto-confirm crate purchases")
    confirm:SetChecked(UndermineCrateValueDB.autoConfirmCrates == true)
    confirm:SetScript("OnClick", function(self)
        UndermineCrateValueDB.autoConfirmCrates = self:GetChecked() == true
    end)
    confirm:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Auto-confirm crate purchases")
        GameTooltip:AddLine("Skip confirmation when you buy Damaged Undermine Supply Crates, including stacks. Applies to all characters.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    confirm:SetScript("OnLeave", function() GameTooltip:Hide() end)

    window = CreateFrame("Frame", nil, dashboard)
    window:SetPoint("TOPLEFT", 0, -30)
    window:SetPoint("BOTTOMRIGHT")
    addon.CreateDailyPanel(dashboard, window)

    window.session = makeSummary("This session", 14)
    window.lifetime = makeSummary("All time", 351)

    window.status = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    window.status:SetPoint("TOPLEFT", window, "TOPLEFT", 22, -127)

    local header = CreateFrame("Frame", nil, window)
    header:SetSize(listWidth, 22)
    header:SetPoint("TOPLEFT", window, "TOPLEFT", 14, -146)
    local headings = makeCells(header, "GameFontNormalSmall")
    for index, column in ipairs(columns) do
        headings[index]:SetText(column.label)
    end

    local scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", header, "BOTTOMLEFT")
    scroll:SetSize(listWidth, rowsPerPage * rowHeight)
    window.scroll = scroll

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(listWidth, 1)
    scroll:SetScrollChild(content)
    window.content = content

    local details = CreateFrame("Frame", nil, content)
    details:SetWidth(listWidth)
    details.lines = {}
    local detailBackground = details:CreateTexture(nil, "BACKGROUND")
    detailBackground:SetAllPoints()
    detailBackground:SetColorTexture(0.14, 0.20, 0.24, 0.45)
    window.details = details

    window.rows = {}
    for index = 1, rowsPerPage do
        local row = CreateFrame("Button", nil, content)
        row:SetSize(listWidth, rowHeight)
        local background = row:CreateTexture(nil, "BACKGROUND")
        background:SetAllPoints()
        background:SetColorTexture(1, 1, 1, index % 2 == 0 and 0.07 or 0.025)
        local highlight = row:CreateTexture(nil, "HIGHLIGHT")
        highlight:SetAllPoints()
        highlight:SetColorTexture(1, 1, 1, 0.10)
        row.toggle = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        row.toggle:SetPoint("LEFT", row, "LEFT", 8, 0)
        row.cells = makeCells(row, "GameFontHighlight")
        row:SetScript("OnClick", function(self)
            if expandedEntry == self.entry then
                expandedEntry = nil
            else
                expandedEntry = self.entry
            end
            render(true)
        end)
        window.rows[index] = row
    end

    window.empty = window:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    window.empty:SetPoint("CENTER", window, "CENTER", 0, -54)
    window.empty:SetText("No crates recorded yet")
    window.pageText = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    window.pageText:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 22, 22)
    window.newer = makePageButton("Newer", -98, -1)
    window.older = makePageButton("Older", -16, 1)
end

function addon.ToggleDashboard(sessionTotals, lifetimeTotals, crateCost, daily)
    if not window then
        createWindow()
    elseif dashboard:IsShown() and not daily then
        dashboard:Hide()
        return
    end
    session, lifetime, realsPerCrate = sessionTotals, lifetimeTotals, crateCost
    page = 1
    expandedEntry = nil
    window.scroll:SetVerticalScroll(0)
    render()
    addon.SelectDaily(daily)
    dashboard:Show()
end

function addon.RefreshDashboard()
    if dashboard and dashboard:IsShown() then
        render()
    end
end
