local _, addon = ...

-- One row per reward, even for paired bosses and multi-Real drops.
-- Each boss has an encounter ID, display name and possible corpse IDs.
local instances = {
    { name = "Blackmaw Hold", map = 2974,
        {3315, "Withermaw", 247195},
        {3316, "Impaan the Imprisoner", 247206},
        {3322, "Bonesnout the Unbroken", 247198},
        {3323, "Blackmaw Behemoth", 247207},
        {3327, "Elder Shaman Bloodmane", 247209},
        {3334, "Varrox Bleakhoof", 247234},
        {3336, "Unbound Spirit", 247231},
    },
    { name = "Blackrock Depths", map = 230,
        {235, "Bael'Gar", 9016},
        {232, "Lord Incendius", 9017},
        {234, "Fineous Darkvire", 9056},
        {236, "General Angerforge", 9033},
        {237, "Golem Lord Argelmach", 8983},
        {238, "Hurley Blackbreath", 9537},
        {239, "Phalanx", 9502},
        {242, "Ambassador Flamelash", 9156},
        {244, "Magmus", 9938},
        {2790, "Emperor Dagran Thaurissan", 9019},
    },
    { name = "Lower Blackrock Spire", map = 229,
        {267, "Highlord Omokk", 9196},
        {268, "Shadow Hunter Vosh'gajin", 9236},
        {269, "War Master Voone", 9237},
        {270, "Mother Smolderweb", 10596},
        {271, "Urok Doomhowl", 10584},
        {274, "Halycon", 10220},
        {273, "Gizrul the Slavener", 10268},
        {275, "Overlord Wyrmthalak", 9568},
    },
    { name = "Upper Blackrock Spire", map = 229,
        {3062, "Pyroguard Emberseer", 9816},
        {3063, "Warchief Rend Blackhand", 10429},
        {3068, "The Beast", 10430},
        {3069, "General Drakkisath", 10363},
    },
    { name = "Dire Maul: East", map = 429,
        {343, "Zevrim Thornhoof", 11490},
        {344, "Hydrospawn", 13280},
        {345, "Lethtendris", 14327},
        {346, "Alzzin the Wildshaper", 11492},
    },
    { name = "Dire Maul: West", map = 429,
        {350, "Tendris Warpwood", 11489},
        {347, "Illyanna Ravenoak", 11488},
        {348, "Magister Kalendris", 11487},
        {349, "Immol'thar", 11496},
        {361, "Prince Tortheldrin", 11486},
    },
    { name = "Dire Maul: North", map = 429,
        {368, "King Gordok", 11501},
    },
    { name = "Scholomance", map = 289,
        {2805, "Kirtonos the Herald", 10506},
        {2804, "Jandice Barov", 10503},
        {2811, "Rattlegore", 11622},
        {2809, "Marduk Blackpool", 10433},
        {2813, "Vectus", 10432},
        {2810, "Ras Frostwhisper", 10508},
        {2803, "Instructor Malicia", 10505},
        {2802, "Doctor Theolen Krastinov", 11261},
        {2808, "Lorekeeper Polkelt", 10901},
        {2812, "The Ravenian", 10507},
        {2807, "Lord Alexei Barov", 10504},
        {2806, "Lady Illucia Barov", 10502},
        {2801, "Darkmaster Gandling", 1853},
    },
    { name = "Stratholme: Living", map = 329,
        {2797, "Ezra Grimm", 11058},
        {472, "The Unforgiven", 10516},
        {2798, "Postmaster Malown", 11143},
        {474, "Timmy the Cruel", 10808},
        {476, "Malor the Zealous", 11032},
        {475, "Cannon Master Willey", 10997},
        {477, "Archivist Galford", 10811},
        {478, "Balnazzar", 10812},
    },
    { name = "Stratholme: Undead", map = 329,
        {480, "Nerub'enkan", 10437},
        {479, "Baroness Anastari", 10436},
        {481, "Maleki the Pallid", 10438},
        {482, "Magistrate Barthilas", 10435},
        {483, "Ramstein the Gorger", 10439},
        {484, "Baron Rivendare", 10440},
    },
    { name = "Sunken Temple", map = 109,
        {3582, "Atal'alarion", 8580, 218624},
        {3589, "Jammal'an the Prophet", 5710, 5711, 218721, partner = "Ogom the Wretched"},
        {3588, "Dreamscythe", 5721, 5720, 220833, partner = "Weaver"},
        {3586, "Morphaz", 5719, 5722, 221942, partner = "Hazzas"},
        {3583, "Avatar of Hakkar", 8443, 221394},
        {3584, "Shade of Eranikus", 5709, 218571},
    },
    { name = "Shaper's Terrace", map = 3001,
        {3503, "Cinder", 261974},
        {3597, "Snowtalon", 262297},
        {3505, "Bolt", 262081},
        {3600, "Vitrix", 272561},
        {3498, "Titanosaur", 253201},
        {3499, "Izha'Rel and Tor'Rel", 261811, 253218},
        {3501, "Venomridge", 261813},
        {3500, "Thunderhoof", 261812},
        {3507, "Direhorn Matriarch", 262127},
        {3502, "Nanaya", 261809},
    },
}
addon.instances = instances

local byNPC, byEncounter = {}, {}
for _, instance in ipairs(instances) do
    for _, boss in ipairs(instance) do
        boss.map = instance.map
        byEncounter[boss[1]] = boss
        for i = 3, #boss do byNPC[boss[i]] = boss end
    end
end
-- Alternate encounter IDs used by the journal for the same bosses.
for alternate, id in pairs({
    [245] = 2790, [276] = 3062, [278] = 3063, [279] = 3068, [280] = 3069,
    [486] = 3588, [487] = 3588, [488] = 3589, [490] = 3586, [491] = 3586,
    [492] = 3583, [493] = 3584, [3587] = 3588,
}) do
    byEncounter[alternate] = byEncounter[id]
end

local function daily()
    local now = GetServerTime()
    local left = C_DateAndTime and C_DateAndTime.GetSecondsUntilDailyReset
        and C_DateAndTime.GetSecondsUntilDailyReset()
    if not left or left <= 0 then left = GetQuestResetTime and GetQuestResetTime() end
    local db = UndermineCrateValueDailyDB or {}
    UndermineCrateValueDailyDB = db
    if left and left > 0 then
        db.reset = now + left
    elseif db.reset and db.reset <= now then
        db.reset = nil
    end
    return db, db.reset and db.reset - 86400, now
end

function addon.DailyProgress()
    local db, start, now = daily()
    local journal = ForeverDungeonJournalCharacterDB and ForeverDungeonJournalCharacterDB.realLoot
    local done, total = 0, 0
    for _, instance in ipairs(instances) do
        local log = journal and journal[instance.name] or {}
        instance.count = 0
        for _, boss in ipairs(instance) do
            local id = boss[1]
            local stamp = math.max(db[id] or 0, tonumber(log[boss[2]]) or 0)
            if boss.partner then
                stamp = math.max(stamp, tonumber(log[boss.partner]) or 0,
                    tonumber(log[boss[2] .. " & " .. boss.partner]) or 0)
            end
            boss.looted = start and stamp >= start and stamp <= now
            if boss.looted then
                db[id] = stamp
                instance.count = instance.count + 1
            end
        end
        done, total = done + instance.count, total + #instance
    end
    return done, total, db.reset and db.reset - now
end

-- Match the client's localized personal messages, including numbered placeholders.
local personal = {}
for _, key in ipairs({
    "LOOT_ITEM_SELF", "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_PUSHED_SELF",
    "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "CURRENCY_GAINED", "CURRENCY_GAINED_MULTIPLE",
    "CURRENCY_GAINED_MULTIPLE_BONUS",
}) do
    local format = _G[key]
    if format and format ~= "" then
        local pattern = format:gsub("%%%d+%$", "%%"):gsub("%%s", "\1"):gsub("%%d", "\2")
        pattern = pattern:gsub("(%p)", "%%%1"):gsub("\1", ".+"):gsub("\2", "%%d+")
        personal[#personal + 1] = "^" .. pattern
    end
end

local function readable(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end

local function realLink(text)
    return type(text) == "string" and (text:find("currency:3469[:|]") or text:find("item:226404[:|]"))
end

local function personalReal(text)
    if not realLink(text) then return false end
    for _, pattern in ipairs(personal) do
        if text:find(pattern) then return true end
    end
    return false
end

-- Only inspect sources of the Real itself. Other slots may be from nearby corpses.
local function lootSource(map)
    if not GetLootSourceInfo then return end
    local found
    for slot = 1, GetNumLootItems() do
        local _, _, _, currency = GetLootSlotInfo(slot)
        if readable(currency) == 3469 or realLink(readable(GetLootSlotLink(slot))) then
            local sources = {GetLootSourceInfo(slot)}
            for i = 1, #sources, 2 do
                local guid = readable(sources[i])
                local npc = guid and select(6, strsplit("-", guid))
                local boss = byNPC[tonumber(npc)]
                if boss and boss.map == map then
                    -- Never guess between two distinct Real sources.
                    if found and found ~= boss then return false end
                    found = boss
                end
            end
        end
    end
    return found
end

local source, seenAt, encounter, killedAt
local function recordGain()
    local boss
    if source ~= nil and GetTime() - seenAt <= 120 then
        boss = source
    elseif encounter and GetTime() - killedAt <= 900 then
        boss = encounter
    end
    source, encounter = nil, nil
    if boss and boss.map == select(8, GetInstanceInfo()) then
        local db, _, now = daily()
        db[boss[1]] = now
        if addon.RefreshDaily then addon.RefreshDaily() end
    end
end

local events = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_ENTERING_WORLD", "ENCOUNTER_END", "BOSS_KILL", "LOOT_READY",
        "LOOT_OPENED", "CURRENCY_DISPLAY_UPDATE", "CHAT_MSG_CURRENCY", "CHAT_MSG_LOOT"}) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event, id, _, delta, _, success)
    if event == "PLAYER_ENTERING_WORLD" then
        source, encounter = nil, nil
    elseif event == "ENCOUNTER_END" or event == "BOSS_KILL" then
        local boss = byEncounter[tonumber(readable(id))]
        if boss and (event == "BOSS_KILL" or readable(success) == 1 or readable(success) == true) then
            if source ~= boss then source = nil end
            encounter, killedAt = boss, GetTime()
        end
    elseif event == "LOOT_READY" or event == "LOOT_OPENED" then
        if event == "LOOT_READY" then source = nil end
        local boss = lootSource(select(8, GetInstanceInfo()))
        if boss ~= nil then source, seenAt = boss, GetTime() end
    elseif event == "CURRENCY_DISPLAY_UPDATE" then
        if readable(id) == 3469 and readable(delta) and delta > 0 then recordGain() end
    elseif personalReal(readable(id)) then
        recordGain()
    end
end)
