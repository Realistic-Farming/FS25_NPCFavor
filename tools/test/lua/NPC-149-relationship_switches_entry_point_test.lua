-- NPC-149 (settings half): "Enable Relationship System" off is fully inert, "Relationship Decay" does what it says.
--!load: src/utils/TimeHelper.lua, src/settings/NPCSettings.lua, src/events/NPCSettingsSyncEvent.lua, src/scripts/NPCRelationshipManager.lua
-- Decided in the comment on #149 on 2026-12-15. THE ENTRY-POINT BAR: trust changes through updateRelationship (favours, the
-- daily talk), giveGiftToNPC (the gift dialog), the neighbour's own gift (checkNPCGiftGiving) and the housekeeping that
-- decays trust (cleanupExpiredData, run by update); the saved switches through NPCSettings:load with a mocked settings
-- file. What this proves: with the system off no path moves trust; with decay off only decay stops; a saved "decay off"
-- from a build before 1.2.5 (when the switch did nothing) resets to on once, a file at 1.2.5 keeps its value.
-- What it does not: the settings panel buttons and the multiplayer sync of the two values.

local DAY = 24 * 60 * 60 * 1000

local function world(settings)
    g_currentMission = { time = 5 * DAY + 1000.0, environment = { currentDay = 10 } }
    local npc = { id = "n1", name = "Ann", relationship = 80, personality = "friendly", isActive = true,
        position = { x = 0, y = 0, z = 0 }, lastGreetingTime = 0 }
    local sys = { activeNPCs = { npc }, settings = settings, getCurrentGameTime = function() return 0 end }
    local rm = NPCRelationshipManager.new(sys)
    sys.relationshipManager = rm
    rm.npcRelationships = { ["a:b"] = { value = 90, lastInteraction = 0 }, ["c:d"] = { value = 10, lastInteraction = 0 } }
    return rm, npc, sys
end

-- 1. System on, decay on (the defaults): trust moves, decay runs.
do
    local rm, npc = world({ enableRelationshipSystem = true, relationshipDecay = true })
    T.eq("149 S1: a gain applies with the system on", rm:updateRelationship("n1", 3, "daily_interaction"), true)
    T.ok("149 S2: trust rose", npc.relationship > 80, tostring(npc.relationship))
    local before = npc.relationship
    rm:cleanupExpiredData()
    T.ok("149 S3: decay lowers trust of a neighbour not seen for days", npc.relationship < before, tostring(npc.relationship))
    T.ok("149 S4: decay moves a neighbour pair toward 50", rm.npcRelationships["a:b"].value < 90 and rm.npcRelationships["c:d"].value > 10, "")
end

-- 2. System off: nothing moves, whatever the decay switch says.
for _, decay in ipairs({ true, false }) do
    local rm, npc = world({ enableRelationshipSystem = false, relationshipDecay = decay })
    local tag = "149 S5 (decay=" .. tostring(decay) .. "): "
    T.eq(tag .. "a gain is refused", rm:updateRelationship("n1", 3, "daily_interaction"), false)
    T.eq(tag .. "a loss is refused", rm:updateRelationship("n1", -5, "favor_failed"), false)
    T.eq(tag .. "a gift is refused (and so not charged)", rm:giveGiftToNPC("n1", "food", 0), false)
    npc.relationship = 80
    rm:cleanupExpiredData()
    T.eq(tag .. "no decay of player trust", npc.relationship, 80)
    T.eq(tag .. "no decay of a neighbour pair (high)", rm.npcRelationships["a:b"].value, 90)
    T.eq(tag .. "no decay of a neighbour pair (low)", rm.npcRelationships["c:d"].value, 10)
    local other = { id = "n2", name = "Bob", relationship = 50, personality = "friendly", isActive = true, position = { x = 0, y = 0, z = 0 } }
    rm:updateNPCNPCRelationship(npc, other, "work")
    T.eq(tag .. "a chat between two neighbours does not move their tie", rm.npcRelationships["a:b"].value + rm.npcRelationships["c:d"].value, 100)
    T.eq(tag .. "and creates no new tie", rm.npcRelationships["n1:n2"] == nil and rm.npcRelationships["n2:n1"] == nil, true)
    local oldRandom = math.random; math.random = function(a) return a or 0 end   -- the 5 percent chance always hits
    rm._giftCheckDay = 0
    rm:checkNPCGiftGiving()
    math.random = oldRandom
    T.eq(tag .. "the neighbour's own gift does not raise trust", npc.relationship, 80)
end

-- 3. System on, decay off: gains and losses still apply, decay stops.
do
    local rm, npc = world({ enableRelationshipSystem = true, relationshipDecay = false })
    T.eq("149 S6: a gain applies", rm:updateRelationship("n1", 3, "daily_interaction"), true)
    local v = npc.relationship
    rm:cleanupExpiredData()
    T.eq("149 S7: no decay of player trust", npc.relationship, v)
    T.eq("149 S8: no decay of a neighbour pair", rm.npcRelationships["a:b"].value, 90)
end

-- 4. A missing setting counts as on (a world with no settings table keys).
do
    local rm, npc = world({})
    T.eq("149 S9: no settings keys: gains apply", rm:updateRelationship("n1", 3, "daily_interaction"), true)
end

-- 5. The saved switches through NPCSettings:load.
local function loadWith(values, schema)
    Utils = Utils or { containsValue = function(t, v) for _, x in ipairs(t) do if x == v then return true end end return false end }
    XMLFile = {
        loadIfExists = function()
            return {
                getString = function(_, path, default) if path == "NPCSettings#schemaVersion" then return schema end return default end,
                getBool = function(_, path, default)
                    local k = path:gsub("^NPCSettings%.", "")
                    if values[k] ~= nil then return values[k] end
                    return default
                end,
                getInt = function(_, _, d) return d end, getFloat = function(_, _, d) return d end,
                delete = function() end,
            }
        end,
    }
    local s = NPCSettings.new()
    s.getSavegameXmlPath = function() return "x.xml" end
    s:load()
    return s
end
do
    local fresh = NPCSettings.new()
    T.eq("149 S10: Relationship Decay defaults to on", fresh.relationshipDecay, true)
    T.eq("149 S11: Enable Relationship System defaults to on", fresh.enableRelationshipSystem, true)
    T.eq("149 S12: an old file (1.2.4) with decay saved off resets to on", loadWith({ relationshipDecay = false }, "1.2.4").relationshipDecay, true)
    T.eq("149 S13: a file with no version resets to on", loadWith({ relationshipDecay = false }, "0.0.0").relationshipDecay, true)
    T.eq("149 S14: a file at the current version keeps a chosen off", loadWith({ relationshipDecay = false }, "1.2.5").relationshipDecay, false)
    T.eq("149 S15: a newer file keeps a chosen off", loadWith({ relationshipDecay = false }, "1.10.0").relationshipDecay, false)
    T.eq("149 S16: the system switch is not reset by the migration", loadWith({ enableRelationshipSystem = false }, "1.2.4").enableRelationshipSystem, false)
    T.eq("149 S17: 1.2.10 is after 1.2.5 (numeric compare)", NPCSettings.schemaIsBefore("1.2.10", "1.2.5"), false)
    -- the file written now says 1.2.5, so the next load does not reset a chosen off again
    local written
    XMLFile = { create = function() return setmetatable({}, { __index = function(_, k)
        if k == "setString" then return function(_, path, v) if path == "NPCSettings#schemaVersion" then written = v end end end
        return function() end
    end }) end }
    NPCSettings.new():saveToXMLFile({ savegameDirectory = "d" })
    T.eq("149 S18: the settings file is written with schema 1.2.5", written, "1.2.5")
end

-- 6. Multiplayer: the two switches travel in the single event and in the join snapshot (before this they stopped at the server).
do
    local function sysWith(settings) g_NPCSystem = { settings = settings }; g_server = nil end
    sysWith({ enableRelationshipSystem = true, relationshipDecay = true })
    NPCSettingsSyncEvent.newSingle("enableRelationshipSystem", false):applySettings()
    T.eq("149 S19: a single event turns the system switch off", g_NPCSystem.settings.enableRelationshipSystem, false)
    NPCSettingsSyncEvent.newSingle("relationshipDecay", false):applySettings()
    T.eq("149 S20: a single event turns the decay switch off", g_NPCSystem.settings.relationshipDecay, false)
    NPCSettingsSyncEvent.newSingle("relationshipDecay", true):applySettings()
    T.eq("149 S21: and back on", g_NPCSystem.settings.relationshipDecay, true)
    -- the join snapshot through the wire (a queue stands in for the stream)
    local q = {}
    streamWriteUInt8 = function(_, v) q[#q + 1] = v end
    streamWriteBool = function(_, v) q[#q + 1] = v end
    streamWriteInt32 = function(_, v) q[#q + 1] = v end
    streamWriteString = function(_, v) q[#q + 1] = v end
    local i = 0
    local function nxt() i = i + 1; return q[i] end
    streamReadUInt8 = nxt; streamReadBool = nxt; streamReadInt32 = nxt; streamReadString = nxt
    sysWith({ enabled = true, maxNPCs = 5, showNames = true, showNotifications = true, enableFavors = true, debugMode = false,
        enableRelationshipSystem = false, relationshipDecay = false })
    local bulk = { enabled = true, maxNPCs = 5, showNames = true, showNotifications = true, enableFavors = true, debugMode = false,
        enableRelationshipSystem = false, relationshipDecay = false }
    NPCSettingsSyncEvent.newBulk(bulk):writeStream(1, nil)
    sysWith({ enableRelationshipSystem = true, relationshipDecay = true })   -- the joining client still has the defaults
    local ev = NPCSettingsSyncEvent.emptyNew()
    ev:readStream(1, nil)
    T.eq("149 S22: the join snapshot carries the system switch", g_NPCSystem.settings.enableRelationshipSystem, false)
    T.eq("149 S23: the join snapshot carries the decay switch", g_NPCSystem.settings.relationshipDecay, false)
    T.eq("149 S24: the other snapshot fields still arrive", g_NPCSystem.settings.maxNPCs, 5)
    -- what the server sends to a joining client
    sysWith({ enabled = true, maxNPCs = 5, showNames = true, showNotifications = true, enableFavors = true, debugMode = false,
        enableRelationshipSystem = false, relationshipDecay = false })
    g_server = {}
    local sent
    NPCSettingsSyncEvent.sendAllToConnection({ sendEvent = function(_, e) sent = e end })
    g_server = nil
    T.eq("149 S25: the server's join snapshot holds both switches", sent and sent.bulkSettings
        and tostring(sent.bulkSettings.enableRelationshipSystem) .. "/" .. tostring(sent.bulkSettings.relationshipDecay), "false/false")
end
