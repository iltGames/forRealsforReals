local _, addon = ...

local rowsPerPage = 10
local window, session, lifetime, realsPerCrate
local page = 1
local columns = {
    { label = "Opened", x = 8, width = 124, align = "LEFT" },
    { label = "Character", x = 142, width = 190, align = "LEFT" },
    { label = "Estimated AH value", x = 344, width = 114, align = "RIGHT" },
    { label = "Gold per Real", x = 472, width = 96, align = "RIGHT" },
    { label = "Unpriced", x = 580, width = 70, align = "RIGHT" },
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

local function render()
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

    for index, row in ipairs(window.rows) do
        local entry = history[firstIndex - index + 1]
        if entry then
            local hasPrice = entry.copper > 0 or entry.unpriced == 0
            row.cells[1]:SetText(date("%Y-%m-%d %H:%M", entry.openedAt))
            row.cells[2]:SetText(entry.character)
            row.cells[3]:SetText(hasPrice and addon.FormatMoney(entry.copper) or "Unavailable")
            row.cells[4]:SetText(hasPrice and addon.FormatMoney(entry.copper / entry.reals) or "-")
            row.cells[5]:SetText(entry.unpriced > 0 and tostring(entry.unpriced) or "-")
            row:Show()
        else
            row:Hide()
        end
    end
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
        render()
    end)
    return button
end

local function createWindow()
    window = CreateFrame("Frame", "UndermineCrateValueHistoryFrame", UIParent, "BasicFrameTemplateWithInset")
    window:Hide()
    window:SetSize(690, 469)
    window:SetPoint("CENTER", UIParent, "CENTER")
    window:SetFrameStrata("DIALOG")
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)
    window.TitleText:SetText(addon.title)
    table.insert(UISpecialFrames, window:GetName())

    window.session = makeSummary("This session", 14)
    window.lifetime = makeSummary("All time", 351)

    window.status = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    window.status:SetPoint("TOPLEFT", window, "TOPLEFT", 22, -127)

    local header = CreateFrame("Frame", nil, window)
    header:SetSize(662, 22)
    header:SetPoint("TOPLEFT", window, "TOPLEFT", 14, -146)
    local headings = makeCells(header, "GameFontNormalSmall")
    for index, column in ipairs(columns) do
        headings[index]:SetText(column.label)
    end

    window.rows = {}
    for index = 1, rowsPerPage do
        local row = CreateFrame("Frame", nil, window)
        row:SetSize(662, 24)
        row:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -(index - 1) * 24)
        local background = row:CreateTexture(nil, "BACKGROUND")
        background:SetAllPoints()
        background:SetColorTexture(1, 1, 1, index % 2 == 0 and 0.07 or 0.025)
        row.cells = makeCells(row, "GameFontHighlight")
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

function addon.ToggleDashboard(sessionTotals, lifetimeTotals, crateCost)
    if not window then
        createWindow()
    elseif window:IsShown() then
        window:Hide()
        return
    end
    session, lifetime, realsPerCrate = sessionTotals, lifetimeTotals, crateCost
    page = 1
    render()
    window:Show()
end

function addon.RefreshDashboard()
    if window and window:IsShown() then
        render()
    end
end
