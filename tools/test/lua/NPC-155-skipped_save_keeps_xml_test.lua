-- NPC-155-skipped_save_keeps_xml_test.lua
--
-- A save that is skipped must not take npc_favor.xml out of the savegame. When the person roster or the favour
-- snapshot did not load (WAITING or FAILED), NPCSystem:saveToXMLFile returned before writing and logged that the
-- file was "left untouched". The engine writes each save into a new folder that holds only what the mods wrote in
-- that save, and that folder replaces the old one, so the file that was not written was gone after the save:
-- without StateLedger the neighbours, relationships and open favours went with it, and with StateLedger the XML
-- safety copy did. The mod now remembers the path it read the file from and, on a skipped save, copies that file
-- as it is into the folder being saved (copyFile, then fileExists to check it landed), and says in the log what
-- happened. A save that does write its own file is unchanged.
--
-- THE ENTRY-POINT BAR starts at production's own door: NPCSystem:saveToXMLFile on a server that was booted the
-- way the game boots it (NPCSystem.new, onMissionLoaded, the first-frame updater) from a file the engine would
-- have left in the old folder. A FAILED person load comes from a file written by a later version (a person
-- schema this version refuses); a WAITING favour load comes from a StateLedger that has not delivered yet. The
-- engine's folder rule is modelled directly: a save into another folder starts empty, and copyFile is the only
-- way a file reaches it. Only the engine's file calls, the XML store and the world around NPCSystem are stubbed.
-- Not covered here: the real engine and disk (the folder rule is the issue's in-game observation, not run here),
-- and multiplayer.
--!load: src/utils/NPCFarmIdentity.lua, src/utils/NPCReleaseGate.lua, src/settings/NPCSettings.lua, src/scripts/NPCPersonRoster.lua, src/scripts/NPCRelationshipManager.lua, src/scripts/NPCFavorSystem.lua, src/scripts/NPCFavorLoan.lua, src/scripts/NPCFavorRecovery.lua, src/scripts/NPCCompanionContribution.lua, src/events/NPCFavorFlashEvent.lua, src/scripts/NPCFavorFlash.lua, src/scripts/NPCFieldWork.lua, src/scripts/NPCAI.lua, src/scripts/ContractorModBridge.lua, src/scripts/NPCInteractionUI.lua, src/events/NPCStateSyncEvent.lua, src/events/NPCInteractionEvent.lua, src/events/NPCFavorRecoveryEvents.lua, src/events/NPCPersonDialogEvents.lua, src/integrations/NPCStateLedgerBridge.lua, src/integrations/NPCNetworkSyncBridge.lua, src/NPCSystem.lua, src/scripts/NPCPersonDialog.lua, src/gui/NPCDialog.lua, src/gui/NPCListDialog.lua, src/gui/NPCAdminEditDialog.lua, src/gui/NPCFavorManagementDialog.lua, src/scripts/NPCFavorHUD.lua, src/settings/NPCFavorGUI.lua

TimeHelper = { getGameTimeMs = function() return (g_currentMission and g_currentMission.time) or 0 end }
VectorHelper = VectorHelper or { distance2D = function(x1, z1, x2, z2) local dx, dz = x1 - x2, z1 - z2 return math.sqrt(dx * dx + dz * dz) end }
FarmManager = { SPECTATOR_FARM_ID = 0, SINGLEPLAYER_FARM_ID = 1, MAX_FARM_ID = 8, GUIDED_TOUR_FARM_ID = 14, INVALID_FARM_ID = 15 }
local LIVE_FARMS = {
    [1] = { farmId = 1, name = "Farm 1", money = 100000 },
    [2] = { farmId = 2, name = "Farm 2", money = 100000 },
    [3] = { farmId = 3, name = "Farm 3", money = 0 },
}
g_farmManager = {
    getFarmById = function(_, id) return LIVE_FARMS[id] end,
    getFarms = function(_) local l = {} for _, f in pairs(LIVE_FARMS) do l[#l + 1] = f end table.sort(l, function(a, b) return a.farmId < b.farmId end) return l end,
}
g_modManager = { getModByName = function() return nil end }
addConsoleCommand = function() end
g_i18n = { getText = function(_, key) return key end, hasText = function() return false end }
NPCTeleport = { teleportToNPC = function(_, npc) NPCTeleport.last = npc.id return true, "teleported to " .. npc.id end }

-- Nodes: world positions by node id.
local NODES = {}
function getWorldTranslation(node)
    local p = NODES[node]
    if p == nil then return 0, 0, 0 end
    return p.x, p.y, p.z
end
function getTerrainHeightAtWorldPos(_, x, _y, z) return 5 end

-- Subsystems NPCSystem.new instantiates that are not under test here. The
-- HUD class stays real (its work-page reader is under test); only the
-- constructor the boot calls is replaced.
NPCEntity = { new = function(sys)
    return {
        npcSystem = sys, npcEntities = {}, created = {}, removed = {},
        initialize = function() end,
        createNPCEntity = function(self, npc) self.npcEntities[npc.id] = { npcId = npc.id } self.created[#self.created + 1] = npc.id return true end,
        removeNPCEntity = function(self, npc) if self.npcEntities[npc.id] then self.npcEntities[npc.id] = nil self.removed[#self.removed + 1] = npc.id end end,
        updateNPCEntity = function() end,
        drawMapLabels = function() end,
    }
end }
NPCScheduler = { new = function()
    return { getCurrentHour = function() return 12 end, getCurrentMinute = function() return 0 end,
        getCurrentDay = function() return 1 end, getWeatherFactor = function() return 1 end,
        update = function() end, scheduledNPCInteractions = {} }
end }
-- The interaction UI's topic chooser is the real one (the module is loaded); only the
-- constructor the boot calls is replaced, and it hands the real chooser to the object.
local realTopicKey, realTopic = NPCInteractionUI.getRandomConversationTopicKey, NPCInteractionUI.getRandomConversationTopic
NPCInteractionUI.new = function(sys) return { npcSystem = sys, update = function() end, delete = function() end, updateFavorList = function() end,
    getRandomConversationTopicKey = realTopicKey, getRandomConversationTopic = realTopic } end
NPCFavorHUD.new = function(sys) return { npcSystem = sys, loadFromSettings = function() end, flashFavor = function() end, update = function() end, delete = function() end } end
NPCSettingsIntegration = { new = function() return { initialize = function() end } end }
NPCSettingsPanel = { new = function() return { initialize = function() end, update = function() end, delete = function() end } end }

-- In-memory XML file store.
local DISK = {}
local function xmlMock(store)
    local m = { store = store }
    m.setInt = function(_, k, v) store[k] = v end
    m.setFloat = function(_, k, v) store[k] = v end
    m.setString = function(_, k, v) store[k] = v end
    m.setBool = function(_, k, v) store[k] = v end
    local function get(_, k, default) if store[k] ~= nil then return store[k] end return default end
    m.getInt, m.getFloat, m.getString, m.getBool = get, get, get, get
    m.hasProperty = function(_, k) return store[k] ~= nil end
    m.iterate = function(_, prefix, fn)
        local i = 0
        while true do
            local key = prefix .. "(" .. i .. ")"
            local found = false
            for k in pairs(store) do
                if k:sub(1, #key + 1) == key .. "#" or k:sub(1, #key + 1) == key .. "." then found = true break end
            end
            if not found then return end
            fn(i, key)
            i = i + 1
        end
    end
    m.delete = function() end
    m.save = function(self) DISK[self.path] = self.store end
    return m
end
XMLFile = {
    create = function(_, path, _root) local m = xmlMock({}) m.path = path return m end,
    loadIfExists = function(_, path, _root)
        local store = DISK[path]
        if store == nil then return nil end
        local copy = {}
        for k, v in pairs(store) do copy[k] = v end
        local m = xmlMock(copy) m.path = path
        return m
    end,
}

-- Placeables: a house is a table with a root node, a unique id and an owner.
local NODE_SEQ = 100
local function house(uid, x, z, ownerFarmId)
    NODE_SEQ = NODE_SEQ + 1
    NODES[NODE_SEQ] = { x = x, y = 5, z = z }
    return { rootNode = NODE_SEQ, typeName = "farmhouse", spec_farmhouse = {}, ownerFarmId = ownerFarmId or 0,
        getName = function() return "House " .. uid end, getUniqueId = function() return uid end }
end
local function town(n)
    local list = {}
    for i = 1, n do list[i] = house("house_" .. i, i * 100, i * 100, 0) end
    return list
end

-- Connections, users, players and farms of the remote world.
local USERS, CONN_FARM, PLAYERS = {}, {}, {}
local MONEY = {}          -- addMoney ledger by farm
local BROADCASTS = 0
local function newConnection(name, userId, farmId)
    local c = { name = name, sent = {} }
    c.sendEvent = function(self, ev) self.sent[#self.sent + 1] = ev end
    USERS[c] = { getId = function() return userId end, getIsMasterUser = function() return false end }
    CONN_FARM[c] = farmId
    return c
end
local function standAt(conn, x, z)
    PLAYERS[conn] = { getPosition = function() return x, 5, z end }
end
local HOST = { x = 0, z = 0 }
local function hostAt(x, z) HOST.x, HOST.z = x, z end
local function localPlayer() return { getPosition = function() return HOST.x, 5, HOST.z end } end

local function newMission(opts)
    local m = {
        time = 1000, environment = { currentDay = 1, daysPerPeriod = 1 },
        missionInfo = { savegameDirectory = opts.dir or "sg" },
        isMissionStarted = true, terrainRootNode = 1, terrainSize = 2048,
        placeableSystem = { placeables = opts.placeables or {} },
        updateables = {},
        addUpdateable = function(self, u) self.updateables[#self.updateables + 1] = u end,
        addIngameNotification = function() end,
        getIsServer = function() return g_server ~= nil end,
        userManager = { getUserByConnection = function(_, conn) return USERS[conn] end },
        playerSystem = { players = PLAYERS, getPlayerByConnection = function(_, conn) return PLAYERS[conn] end },
        addMoney = function(_, amount, farmId) MONEY[farmId] = (MONEY[farmId] or 0) + amount if LIVE_FARMS[farmId] then LIVE_FARMS[farmId].money = LIVE_FARMS[farmId].money + amount end end,
    }
    m.localFarmId = opts.localFarmId or 1
    m.getFarmId = function(self, conn)
        if conn == nil then return self.localFarmId end
        return CONN_FARM[conn]
    end
    return m
end
local function serverObject() return { broadcastEvent = function() BROADCASTS = BROADCASTS + 1 end } end

-- Boot through production's own entry point (NPCSystem.new, onMissionLoaded,
-- the captured first-frame updater). Returns the system and its mission.
local function boot(opts)
    opts = opts or {}
    g_server = (opts.server ~= false) and serverObject() or nil
    g_client = nil
    g_localPlayer = nil
    g_currentMission = newMission(opts)
    NPCStateLedgerBridge.active, NPCStateLedgerBridge.delivered, NPCStateLedgerBridge.pendingState = false, false, nil
    local sys = NPCSystem.new(g_currentMission, "mod/", "FS25_NPCFavor")
    g_NPCSystem = sys
    if opts.ledger then
        g_currentMission.stateLedger = opts.ledger
        NPCStateLedgerBridge.register()
    end
    sys:onMissionLoaded()
    sys.settings.maxNPCs = opts.maxNPCs or 3
    sys.settings.npcDriveVehicles = false
    sys.settings.enableFavors = false
    sys.settings.showNotifications = false
    sys.settings.debugMode = false
    sys._initResult = g_currentMission.updateables[1]:update(16)
    return sys, g_currentMission
end

-- Stub ledger: stores hooks, delivers its block on parse (or when told to).
local function newLedger(block, hold)
    local L = { modules = {}, block = block, hasParsed = false, hold = hold == true }
    function L:registerModule(name, hooks) self.modules[name] = hooks if self.hasParsed then hooks.deserialize(self.block) end return true end
    function L:parseFile() if self.hasParsed or self.hold then return end self:deliver() end
    function L:deliver() self.hasParsed = true for _, h in pairs(self.modules) do h.deserialize(self.block) end end
    return L
end

-- =========================================================
-- The engine's file calls, as the bar needs them
-- =========================================================
-- The engine writes each save into a new folder and keeps only what was written there. The bar models that
-- directly: a "folder" is a path prefix in DISK, a save into another folder starts empty, and copyFile is the
-- only way a file gets from one folder into the next. Every call is recorded.
local COPIES = {}
fileExists = function(path) return DISK[path] ~= nil end
copyFile = function(source, target, overwrite)
    COPIES[#COPIES + 1] = source .. ">" .. target
    local s = DISK[source]
    if s == nil then return end
    if DISK[target] ~= nil and overwrite ~= true then return end
    local c = {}
    for k, v in pairs(s) do c[k] = v end
    DISK[target] = c
end

local function group(name, fn)
    local ok, err = pcall(fn)
    if not ok then T.ok(name .. " [group crashed]", false, tostring(err)) end
end
local function sameFile(a, b)
    if a == nil or b == nil then return false end
    for k, v in pairs(a) do if b[k] ~= v then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end
local function snapshot(file)
    local c = {}
    for k, v in pairs(file) do c[k] = v end
    return c
end
local function fileAt(dir) return DISK[dir .. "/npc_favor.xml"] end
local ROOT = "npcFavor"

--- A server booted from the folder `dir` (through NPCSystem.new, onMissionLoaded and the first frame), with an
--- optional ledger that has not delivered yet.
local function bootFrom(dir, late)
    local ledger = nil
    if late then ledger = newLedger({}, true) end
    return boot({ placeables = town(4), maxNPCs = 3, dir = dir, ledger = ledger })
end

--- The first save of a healthy world into `dir`: the file the later saves are about.
local function seed(dir)
    local sys = bootFrom(dir, false)
    sys:saveToXMLFile(g_currentMission.missionInfo)
    return fileAt(dir)
end

--- A save into the folder `dir` (a new one, as the engine makes it), with the log lines and the two player
--- notices recorded. Never raises: a raise here is the thing under test.
local function saveInto(sys, dir)
    local told = { person = 0, favor = 0 }
    sys.notifyPersonLoadFailed = function() told.person = told.person + 1 end
    sys.notifyFavorLoadFailed = function() told.favor = told.favor + 1 end
    local lines, realPrint = {}, print
    print = function(s) lines[#lines + 1] = tostring(s) end
    local ok, err = pcall(function() sys:saveToXMLFile({ savegameDirectory = dir }) end)
    print = realPrint
    local skipped = ""
    for _, l in ipairs(lines) do if l:find("Save skipped", 1, true) then skipped = l end end
    return { ok = ok, err = err, told = told, skippedLine = skipped }
end

-- =========================================================
-- S: a person load that FAILED (a file written by a newer version)
-- =========================================================
group("S", function()
    local before = snapshot(seed("old"))
    T.ok("S0 [world] a healthy save wrote npc_favor.xml with the schema and the people", before[ROOT .. "#version"] ~= nil and before[ROOT .. "#personSchema"] ~= nil)
    -- a file written by a later version of the mod: this one refuses its person schema
    fileAt("old")[ROOT .. "#personSchema"] = 99
    before = snapshot(fileAt("old"))
    local re = bootFrom("old", false)
    T.eq("S1 the reload from that file FAILED its person load", re.people:getLoadState(), "FAILED")

    COPIES = {}
    local r = saveInto(re, "new")
    T.ok("S2 the save does not raise", r.ok, tostring(r.err))
    T.ok("S3 the file is in the new folder, byte for byte what was read", sameFile(fileAt("new"), before))
    T.ok("S4 the old folder still has it (copied, not moved)", sameFile(fileAt("old"), before))
    T.eq("S5 the log line says it was carried into this save", r.skippedLine:find("was carried into this save unchanged", 1, true) ~= nil, true)
    T.eq("S6 the player is told once that nothing is being saved", r.told.person .. "/" .. r.told.favor, "1/0")
    T.eq("S7 one copy was made, from the folder it was read from", table.concat(COPIES, ","), "old/npc_favor.xml>new/npc_favor.xml")

    -- the next save, into yet another folder, still has the original to copy from
    local r2 = saveInto(re, "new2")
    T.ok("S8 a second skipped save carries it too", r2.ok and sameFile(fileAt("new2"), before))

    -- a save into the folder the file was read from: nothing to copy, and nothing is truncated
    COPIES = {}
    local r3 = saveInto(re, "old")
    T.eq("S9 a skipped save into the same folder copies nothing", #COPIES, 0)
    T.ok("S9 and leaves the file as it was", r3.ok and sameFile(fileAt("old"), before))
    T.eq("S9 and says it is already there", r3.skippedLine:find("is already in this save", 1, true) ~= nil, true)

    -- a later call to the load door (the updater can make one after a save) with another folder: the path it
    -- was read from is the first one, not the latest
    re:runPersonLoad({ savegameDirectory = "elsewhere" })
    COPIES = {}
    local r4 = saveInto(re, "new3")
    T.eq("S10 a later load call with another folder does not change where the file is carried from", table.concat(COPIES, ","), "old/npc_favor.xml>new3/npc_favor.xml")
    T.ok("S10 and the file arrived", r4.ok and sameFile(fileAt("new3"), before))

    -- a stale file already in the save folder is replaced by the one that was read
    DISK["new4/npc_favor.xml"] = { stale = true }
    local r5 = saveInto(re, "new4")
    T.ok("S11 a stale npc_favor.xml already in the save folder is overwritten", r5.ok and sameFile(fileAt("new4"), before))
end)

-- =========================================================
-- W: a favour load that is still WAITING (the ledger has not delivered)
-- =========================================================
group("W", function()
    local before = snapshot(seed("wait_old"))
    local re = bootFrom("wait_old", true)
    T.eq("W1 with a ledger that has not delivered, the person and favour loads are both WAITING", re.people:getLoadState() .. "/" .. re.favorSystem:getFavorLoadState(), "WAITING/WAITING")
    COPIES = {}
    local r = saveInto(re, "wait_new")
    T.ok("W2 the save does not raise", r.ok, tostring(r.err))
    T.ok("W3 the file is carried into the new folder", sameFile(fileAt("wait_new"), before))
    T.eq("W4 the player is told once that the neighbours did not load (the person check comes first)", r.told.person .. "/" .. r.told.favor, "1/0")
    T.eq("W5 the log line names the person state and the carry", (r.skippedLine:find("person load state is WAITING", 1, true) ~= nil) and (r.skippedLine:find("was carried into this save unchanged", 1, true) ~= nil), true)
end)

-- =========================================================
-- F: the favour check on its own (the people loaded, the favours did not)
-- =========================================================
group("F", function()
    local before = snapshot(seed("fav_old"))
    local re = bootFrom("fav_old", false)
    T.eq("F1 [world] a healthy reload is READY", re.people:getLoadState() .. "/" .. re.favorSystem:getFavorLoadState(), "READY/READY")
    re.favorSystem._favorLoadState = NPCFavorRecovery.LOAD_WAITING
    COPIES = {}
    local r = saveInto(re, "fav_new")
    T.ok("F2 with the favours still WAITING the save does not raise and carries the file", r.ok and sameFile(fileAt("fav_new"), before), tostring(r.err))
    T.eq("F3 the player is told about the favours, once", r.told.person .. "/" .. r.told.favor, "0/1")
    T.eq("F4 the log line names the favour state and the carry", (r.skippedLine:find("favor load state is WAITING", 1, true) ~= nil) and (r.skippedLine:find("was carried into this save unchanged", 1, true) ~= nil), true)
    T.eq("F5 one copy was made", #COPIES, 1)
end)

-- =========================================================
-- C: the controls, a load that is READY writes its own file
-- =========================================================
group("C", function()
    local before = snapshot(seed("ready_old"))
    local re = bootFrom("ready_old", false)
    T.eq("C1 a healthy reload is READY", re.people:getLoadState() .. "/" .. re.favorSystem:getFavorLoadState(), "READY/READY")
    COPIES = {}
    local r = saveInto(re, "ready_new")
    T.ok("C2 the save writes the file itself", r.ok and fileAt("ready_new") ~= nil)
    T.eq("C3 and copies nothing", #COPIES, 0)
    T.eq("C4 and logs no skipped save", r.skippedLine, "")
    T.ok("C5 the file it wrote is its own, not the one it read", fileAt("ready_new") ~= before and fileAt("ready_new")[ROOT .. "#version"] ~= nil)
end)

-- =========================================================
-- N: nothing to carry over, and the engine failing the copy
-- =========================================================
group("N", function()
    -- a new game: nothing was ever saved, and the favour load is waiting
    local re = bootFrom("nothing_here", true)
    COPIES = {}
    local r = saveInto(re, "nothing_new")
    T.ok("N1 a skipped save with no file to keep does not raise", r.ok, tostring(r.err))
    T.eq("N2 it makes no copy and creates no file", #COPIES .. "/" .. tostring(fileAt("nothing_new")), "0/nil")
    T.eq("N3 and says there was nothing to carry over", r.skippedLine:find("so there is nothing to carry over", 1, true) ~= nil, true)

    -- an engine without copyFile
    seed("nocopy_old")
    local re2 = bootFrom("nocopy_old", true)
    local realCopy = copyFile
    copyFile = nil
    local r2 = saveInto(re2, "nocopy_new")
    copyFile = realCopy
    T.ok("N4 with no copyFile the save does not raise and the player is still told", r2.ok and r2.told.person == 1, tostring(r2.err))
    T.eq("N5 it says the copy could not be made", r2.skippedLine:find("could not be carried over", 1, true) ~= nil and fileAt("nocopy_new") == nil, true)

    -- a copyFile that raises
    seed("raise_old")
    local re3 = bootFrom("raise_old", true)
    copyFile = function() error("disk full") end
    local r3 = saveInto(re3, "raise_new")
    copyFile = realCopy
    T.ok("N6 a copy that raises does not raise out of the save, and the player is still told", r3.ok and r3.told.person == 1, tostring(r3.err))
    T.eq("N7 it says why", r3.skippedLine:find("could not be carried over (", 1, true) ~= nil and r3.skippedLine:find("disk full", 1, true) ~= nil, true)

    -- a copyFile that reports nothing and leaves nothing behind
    seed("lost_old")
    local re4 = bootFrom("lost_old", true)
    copyFile = function() end
    local r4 = saveInto(re4, "lost_new")
    copyFile = realCopy
    T.eq("N8 a copy that left no file in the save folder is not reported as done", r4.skippedLine:find("was carried into this save unchanged", 1, true) == nil and r4.skippedLine:find("the copy is not in the save folder", 1, true) ~= nil, true)
end)

T.summary()
