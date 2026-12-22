local _, addon = ...
local green, gold, gray = "|cff73e59a", "|cffffd36a", "|cffb2bdc6"

local function label(parent, right, font)
    local text = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    local edge = right and "RIGHT" or "LEFT"
    text:SetPoint(edge, parent, edge, right and -10 or 10, 0)
    return text
end

local function row(parent, x, y, width, button)
    local frame = CreateFrame(button and "Button" or "Frame", nil, parent)
    frame:SetPoint("TOPLEFT", x, -y)
    frame:SetSize(width, 28)
    frame.bg = frame:CreateTexture(nil, "BACKGROUND")
    frame.bg:SetAllPoints()
    frame.bg:SetColorTexture(0.14, 0.20, 0.24, 0.65)
    frame.nameText = label(frame)
    frame.value = label(frame, true)
    if button then
        local hover = frame:CreateTexture(nil, "HIGHLIGHT")
        hover:SetAllPoints()
        hover:SetColorTexture(1, 1, 1, 0.10)
    end
    return frame
end

local function tab(parent, x, title, daily)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(128, 24)
    button:SetPoint("TOPLEFT", x, -28)
    button:SetText(title)
    button:SetScript("OnClick", function() addon.SelectDaily(daily) end)
    return button
end

local function countText(instance)
    local n = instance.count
    local color = n == #instance and green or n > 0 and gold or gray
    return color .. n .. "/" .. #instance .. "|r"
end

function addon.CreateDailyPanel(parent, history)
    local crates = tab(parent, 14, "Crate history", false)
    local daily = tab(parent, 146, "Daily Reals", true)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetAllPoints(history)
    panel:Hide()
    local summary = row(panel, 14, 30, 662)
    local left = row(panel, 14, 64, 260)
    local right = row(panel, 280, 64, 396)
    left.nameText:SetText(gold .. "Instance|r")
    left.value:SetText(gold .. "Bosses|r")
    right.value:SetText(gold .. "Real today|r")
    local buttons, rows = {}, {}
    local selected = addon.instances[1]
    local map = select(8, GetInstanceInfo())
    for i, instance in ipairs(addon.instances) do
        if instance.map == map and selected.map ~= map then selected = instance end
        local button = row(panel, 14, 92 + (i - 1) * 28, 260, true)
        button.nameText:SetText(instance.name)
        button:SetScript("OnClick", function()
            selected = instance
            addon.RefreshDaily()
        end)
        buttons[i] = button
        for j = #rows + 1, #instance do
            local line = row(panel, 280, 92 + (j - 1) * 28, 396)
            line.bg:SetColorTexture(1, 1, 1, j % 2 == 0 and 0.07 or 0.025)
            rows[j] = line
        end
    end

    function addon.RefreshDaily()
        if not panel:IsVisible() then return end
        local done, total, leftTime = addon.DailyProgress()
        summary.nameText:SetText(gold .. UnitName("player") .. "|r    " .. done .. "/" .. total .. " bosses looted today")
        summary.value:SetText(leftTime and leftTime > 0 and ("Reset in %dh %02dm"):format(
            math.floor(leftTime / 3600), math.floor(leftTime / 60) % 60) or "Waiting for reset time")
        for i, instance in ipairs(addon.instances) do
            local button = buttons[i]
            button.value:SetText(countText(instance))
            if instance == selected then
                button.bg:SetColorTexture(0.47, 0.33, 0.10, 0.75)
            else
                button.bg:SetColorTexture(1, 1, 1, i % 2 == 0 and 0.07 or 0.025)
            end
        end
        right.nameText:SetText(gold .. selected.name .. "|r    " .. countText(selected))
        for i, line in ipairs(rows) do
            local boss = selected[i]
            line:SetShown(boss ~= nil)
            if boss then
                line.nameText:SetText(boss[2] .. (boss.partner and " & " .. boss.partner or ""))
                line.value:SetText(boss.looted and green .. "Looted|r" or gray .. "Unlooted|r")
            end
        end
    end

    function addon.SelectDaily(active)
        history:SetShown(not active)
        panel:SetShown(active)
        crates:SetEnabled(active)
        daily:SetEnabled(not active)
    end
    local ticker
    panel:SetScript("OnShow", function()
        addon.RefreshDaily()
        ticker = C_Timer.NewTicker(5, addon.RefreshDaily)
    end)
    panel:SetScript("OnHide", function()
        if ticker then ticker:Cancel() end
    end)
end
