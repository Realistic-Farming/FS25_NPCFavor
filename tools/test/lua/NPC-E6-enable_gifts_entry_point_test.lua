-- NPC-E6 (enableGifts): the Enable Gifts setting is read by the server's gift path.
--!load: src/utils/TimeHelper.lua, src/scripts/NPCRelationshipManager.lua, src/NPCSystem.lua
-- THE ENTRY-POINT BAR. A gift reaches the host through NPCSystem:serverGiveGift (what the interaction
-- event calls for ACTION_GIFT), which checks the farm balance, calls the relationship manager's
-- giveGiftToNPC and charges the farm only after it returns true. The system object is a real
-- NPCSystem instance's method table over a recording mission (money is read back from addMoney).
-- What this proves: with Enable Gifts off a gift is refused, changes no trust, no tracker and no money;
-- on (and with the setting missing, as in an old save) it works as before. What it does not: the
-- Settings Hub / F5 click itself or the settings sync to a remote client (not part of this change).

MoneyType = MoneyType or { OTHER = 3 }
local MONEY = {}
local function world(enableGifts)
    MONEY = {}
    g_currentMission = { time = 5000, environment = { currentDay = 3 },
        addMoney = function(_, amount, farmId, mt) MONEY[#MONEY + 1] = { amount, farmId } end }
    g_farmManager = { getFarmById = function(_, id) return { farmId = id, money = 100000 } end }
    local npc = { id = "n1", name = "Ann", relationship = 40, personality = "friendly",
        position = { x = 0, y = 0, z = 0 }, isActive = true }
    local sys = setmetatable({ activeNPCs = { npc }, settings = { debugMode = false, showNotifications = false, enableGifts = enableGifts },
        syncDirty = false }, { __index = NPCSystem })
    sys.isPersonActionable = function() return true end
    sys.relationshipManager = NPCRelationshipManager.new(sys)
    return sys, npc
end
local function spent() local t = 0 for _, m in ipairs(MONEY) do t = t + m[1] end return t end

do -- on: the gift is taken and charged (today's behaviour)
    local sys, npc = world(true)
    T.eq("G1 enabled: a money gift is accepted", sys:serverGiveGift(npc, 1, 500, "money"), true)
    T.eq("G2 enabled: the farm is charged once", spent(), -500)
    T.ok("G3 enabled: trust moved", npc.relationship > 40, tostring(npc.relationship))
    T.eq("G4 enabled: the state is marked for sync", sys.syncDirty, true)
end
do -- missing setting (an old save): on
    local sys, npc = world(nil)
    T.eq("G5 setting absent: the gift is accepted", sys:serverGiveGift(npc, 1, 500, "money"), true)
end
do -- off: refused, nothing changes
    local sys, npc = world(false)
    T.eq("G6 disabled: a money gift is refused", sys:serverGiveGift(npc, 1, 500, "money"), false)
    T.eq("G7 disabled: nothing is charged", #MONEY, 0)
    T.eq("G8 disabled: trust is unchanged", npc.relationship, 40)
    T.eq("G9 disabled: no sync is requested", sys.syncDirty, false)
    T.eq("G10 disabled: the gift tracker is untouched", next(sys.relationshipManager.giftTracker), nil)
    T.eq("G11 disabled: the history is untouched", next(sys.relationshipManager.relationshipHistory), nil)
    T.eq("G12 disabled: a non-money gift is refused too", sys:serverGiveGift(npc, 1, 0, "food"), false)
    T.eq("G13 disabled: trust is still unchanged", npc.relationship, 40)
    T.eq("G14 disabled: the manager entry refuses as well", sys.relationshipManager:giveGiftToNPC("n1", "food", 0), false)
    -- turning it back on takes effect at once, with the caps still open.
    sys.settings.enableGifts = true
    T.eq("G15 switched on again: the gift is accepted", sys:serverGiveGift(npc, 1, 500, "money"), true)
    T.eq("G16 switched on again: charged once", spent(), -500)
end
do -- other trust inputs are not touched by this setting
    local sys, npc = world(false)
    T.eq("G17 disabled: a daily interaction still applies", sys.relationshipManager:updateRelationship("n1", 1, "daily_interaction"), true)
end
