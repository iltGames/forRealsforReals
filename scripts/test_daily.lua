-- Run from the repository root with Lua 5.1.
local addon, handler = {}
local now, reset, map = 100000, 120000, 329
local slots = {}
CURRENCY_GAINED = "You receive %s."
CURRENCY_GAINED_MULTIPLE = "You receive %1$s x%2$d."
LOOT_ITEM_SELF = "You receive loot: %s."
function CreateFrame()
    return { RegisterEvent = function() end, SetScript = function(_, _, fn) handler = fn end }
end
function GetServerTime() return now end
GetTime = GetServerTime
function GetQuestResetTime() return reset - now end
function GetInstanceInfo() return nil,nil,nil,nil,nil,nil,nil,map end
function GetNumLootItems() return #slots end
function GetLootSlotLink(i) return slots[i].link end
function GetLootSlotInfo(i) return nil,nil,1,slots[i].currency end
function GetLootSourceInfo(i) return "Creature-0-0-0-0-" .. slots[i].npc .. "-123", 1 end
function strsplit(_, guid) return guid:match("(%w+)%-(%w+)%-(%w+)%-(%w+)%-(%w+)%-(%w+)") end

assert(loadfile("UndermineCrateValue/Daily.lua"))("UndermineCrateValue", addon)
local function fire(...) handler(nil, ...) end
local function check(n, id)
    local done, total = addon.DailyProgress()
    assert(total == 82 and done == n, ("expected %d, got %d/%d"):format(n, done, total))
    if id then assert(UndermineCrateValueDailyDB[id] == now) end
end
local real = "|Hcurrency:3469|h[Real]|h"
local item = "|Hitem:226404:0|h[Real]|h"
slots = {{npc=10439, link="|Hitem:5|h"}, {npc=10440, currency=3469}}
fire("BOSS_KILL", 483)
fire("LOOT_READY")
fire("CHAT_MSG_CURRENCY", "Someone receives " .. real .. ".")
fire("CURRENCY_DISPLAY_UPDATE", 3469, 4, -5)
check(0)
fire("CHAT_MSG_CURRENCY", "You receive " .. real .. " x2.")
fire("CURRENCY_DISPLAY_UPDATE", 3469, 6, 2)
check(1, 484)

slots = {{npc=10439, link=item}}
fire("LOOT_OPENED")
fire("CHAT_MSG_LOOT", "You receive loot: " .. item .. ".")
check(2, 483)
fire("ENCOUNTER_END", 481, "", 1, 5, 0)
fire("CHAT_MSG_CURRENCY", "You receive " .. real .. ".")
check(2)
fire("ENCOUNTER_END", 481, "", 1, 5, 1)
now = now + 899
fire("CHAT_MSG_CURRENCY", "You receive " .. real .. ".")
check(3, 481)
fire("BOSS_KILL", 482)
now = now + 901
fire("CURRENCY_DISPLAY_UPDATE", 3469, 7, 1)
check(3)
fire("BOSS_KILL", 482)
fire("PLAYER_ENTERING_WORLD")
fire("CURRENCY_DISPLAY_UPDATE", 3469, 8, 1)
check(3)
slots = {{npc=10435, currency=3469}, {npc=10438, currency=3469}}
fire("LOOT_READY")
fire("CURRENCY_DISPLAY_UPDATE", 3469, 10, 2)
check(3)
now, reset = reset + 1, reset + 86400
check(0)
ForeverDungeonJournalCharacterDB = {realLoot={["Sunken Temple"]={["Dreamscythe & Weaver"]=now}}}
check(1, 3588)
ForeverDungeonJournalCharacterDB = nil
check(1)
UndermineCrateValueDailyDB = {}
-- Mini raptors each have their own daily reward, including encounter-only gains.
map = 3001
for i, id in ipairs({3503, 3597, 3505, 3600}) do
    fire("BOSS_KILL", id)
    fire("CHAT_MSG_CURRENCY", "You receive " .. real .. ".")
    check(i, id)
end
for _, instance in ipairs(addon.instances) do
    if instance.map == map then assert(instance.count == 4 and #instance == 10) end
end
UndermineCrateValueDailyDB = {}
local n = 0
for _, instance in ipairs(addon.instances) do
    map = instance.map
    for _, boss in ipairs(instance) do
        slots = {{npc=boss[3], currency=3469}}
        fire("LOOT_READY")
        fire("LOOT_OPENED")
        fire("CURRENCY_DISPLAY_UPDATE", 3469, 10, 1)
        n = n + 1
        check(n, boss[1])
    end
end
print("Daily pickup tests passed")
