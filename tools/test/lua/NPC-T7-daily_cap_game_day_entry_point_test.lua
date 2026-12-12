-- NPC-T7: the daily caps (one daily interaction, the daily gift cap) follow the GAME day.
--!load: src/utils/TimeHelper.lua, src/scripts/NPCRelationshipManager.lua
-- The caps used floor(g_currentMission.time / 86400000). g_currentMission.time is session-runtime
-- milliseconds, so a "day" was 24 real hours of play: the caps never reset in a normal session.
-- THE ENTRY-POINT BAR. Gifts go through giveGiftToNPC (what NPCSystem:serverGiveGift calls) and the
-- daily interaction through updateRelationship(..., "daily_interaction") (what the person dialog calls).
-- The game day is advanced on the mock environment, the way the engine does it. Nothing calls the day
-- helper or a tracker directly; the trackers are only read back to show nothing leaks.
-- What this proves: the cap resets when the game day changes and holds inside one game day however much
-- runtime passes. What it does not: the engine's own day roll-over (the TESTING.md row).

local function newWorld(day)
    g_currentMission = { time = 5000, environment = { currentDay = day or 1 } }
    local npc = { id = "n1", name = "Ann", relationship = 40, personality = "friendly",
        position = { x = 0, y = 0, z = 0 }, isActive = true }
    local sys = { activeNPCs = { npc }, settings = { debugMode = false, showNotifications = false } }
    local rm = NPCRelationshipManager.new(sys)
    sys.relationshipManager = rm
    return rm, npc
end

local function gifts(rm, n)
    local ok = 0
    for _ = 1, n do if rm:giveGiftToNPC("n1", "food", 0) then ok = ok + 1 end end
    return ok
end

-- 1. Gifts: the cap is reached inside a game day and runtime passing does not reset it.
do
    local rm = newWorld(3)
    local first = gifts(rm, 10)
    T.ok("gift cap reached on day 3", first >= 1 and first < 10, "accepted " .. first)
    g_currentMission.time = g_currentMission.time + 90 * 86400000   -- 90 days of session runtime
    T.eq("runtime alone does not reset the gift cap", gifts(rm, 3), 0)
    g_currentMission.environment.currentDay = 4
    T.eq("a new game day resets the gift cap", gifts(rm, 10), first)
    g_currentMission.environment.currentDay = 4
    T.eq("same game day again is still capped", gifts(rm, 3), 0)
end

-- 2. Daily interaction: one per game day.
do
    local rm = newWorld(10)
    T.eq("first daily interaction applies", rm:updateRelationship("n1", 1, "daily_interaction"), true)
    T.eq("second the same day is refused", rm:updateRelationship("n1", 1, "daily_interaction"), false)
    g_currentMission.time = g_currentMission.time + 3 * 86400000
    T.eq("runtime alone does not reset the interaction cap", rm:updateRelationship("n1", 1, "daily_interaction"), false)
    g_currentMission.environment.currentDay = 11
    T.eq("next game day applies again", rm:updateRelationship("n1", 1, "daily_interaction"), true)
    T.eq("and is capped again", rm:updateRelationship("n1", 1, "daily_interaction"), false)
end

-- 3. Edges.
do
    -- day going backwards (a load of an older day with trackers kept in memory): a different day resets, no error.
    local rm = newWorld(20)
    local a = gifts(rm, 10)
    g_currentMission.environment.currentDay = 15
    T.eq("a day that moved backwards is a different day (no error, fresh cap)", gifts(rm, 10), a)
    -- no environment: the day is the constant 1, the cap holds and nothing errors.
    local rm2 = newWorld(1)
    g_currentMission.environment = nil
    local b = gifts(rm2, 10)
    T.ok("no environment: no error, cap holds", b >= 1 and b < 10, "accepted " .. b)
    g_currentMission.time = g_currentMission.time + 5 * 86400000
    T.eq("no environment: runtime does not reset", gifts(rm2, 3), 0)
    -- environment without currentDay.
    local rm3 = newWorld(1)
    g_currentMission.environment = {}
    local c = gifts(rm3, 10)
    T.ok("environment without a day: no error, cap holds", c >= 1 and c < 10, "accepted " .. c)
    -- a fresh manager (a load) starts with open caps.
    local rm4 = newWorld(7)
    T.ok("a fresh manager accepts a gift", gifts(rm4, 1) == 1)
    -- an interaction cap and a gift cap are separate.
    local rm5 = newWorld(2)
    rm5:updateRelationship("n1", 1, "daily_interaction")
    T.eq("a daily interaction does not use the gift cap", gifts(rm5, 1), 1)
    -- other NPCs keep their own caps.
    local rm6, npc = newWorld(2)
    rm6.npcSystem.activeNPCs[2] = { id = "n2", name = "Bob", relationship = 40, personality = "friendly",
        position = { x = 0, y = 0, z = 0 }, isActive = true }
    gifts(rm6, 10)
    T.eq("another NPC is not capped by the first", rm6:giveGiftToNPC("n2", "food", 0), true)
end
