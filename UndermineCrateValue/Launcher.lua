local _, addon = ...
local iconPath = "Interface\\Icons\\INV_Crate_03"
local defaultAngle = math.rad(205)

function addon.CreateLauncher(settings, toggleDashboard)
    if AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon then
        AddonCompartmentFrame:RegisterAddon({
            text = addon.title,
            icon = iconPath,
            notCheckable = true,
            func = toggleDashboard,
        })
    end
    if not Minimap then
        return
    end

    local button = CreateFrame("Button", "UndermineCrateValueMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:RegisterForClicks("LeftButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER")
    icon:SetTexture(iconPath)
    icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    local function placeButton()
        local angle = settings.minimapAngle or defaultAngle
        button:ClearAllPoints()
        button:SetPoint("CENTER", Minimap, "CENTER",
            math.cos(angle) * (Minimap:GetWidth() / 2 + 10),
            math.sin(angle) * (Minimap:GetHeight() / 2 + 10))
    end

    local function followCursor()
        local centerX, centerY = Minimap:GetCenter()
        if centerX then
            local x, y = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            settings.minimapAngle = math.atan2(y / scale - centerY, x / scale - centerX)
            placeButton()
        end
    end

    button:SetScript("OnClick", toggleDashboard)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(addon.title)
        GameTooltip:AddLine("Click to open. Drag to move.", 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    button:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:SetScript("OnUpdate", followCursor)
    end)
    local function stopDragging(self)
        self:SetScript("OnUpdate", nil)
    end
    button:SetScript("OnDragStop", stopDragging)
    button:SetScript("OnHide", stopDragging)
    placeButton()
end
