-- NPC-154-delete_vehicle_npc_only_test.lua
--
-- The console command npcDeleteVehicle is the cleanup tool for stranded NPC tractors and implements, but it
-- deleted the nearest vehicle combination of ANY owner within its radius (default 30 m, up to 200 m): on a
-- listen server the host could delete another farm's vehicles, and in single player a mistyped radius deleted
-- the player's own, with no refund and no way back. It now considers only combinations the mod spawned: the root
-- and every part must carry isNPCVehicle, the tag every NPC spawn site sets. A player's implement hitched to a
-- stranded NPC tractor makes the combination not the mod's, so it is left alone. The radius rules, the rule that
-- the vehicle the player sits in is never deleted, and the host-only rule are unchanged.
--
-- THE ENTRY-POINT BAR starts at the console's own door, NPCFavorGUI:npcDeleteVehicle, on a server booted the way
-- the game boots it (NPCSystem.new, onMissionLoaded, the first-frame updater), with vehicles in the world's vehicle
-- list, placed by world position, as combinations the way the engine lists them (the root among childVehicles).
-- Only the engine calls and the player's position (set by hand: there is no player in the bench) are stubbed.
-- Not covered: the real vehicle objects and a multiplayer session.
--!load: src/utils/NPCFarmIdentity.lua, src/utils/NPCReleaseGate.lua, src/settings/NPCSettings.lua, src/scripts/NPCPersonRoster.lua, src/scripts/NPCRelationshipManager.lua, src/scripts/NPCFavorSystem.lua, src/scripts/NPCFavorLoan.lua, src/scripts/NPCFavorRecovery.lua, src/scripts/NPCCompanionContribution.lua, src/events/NPCFavorFlashEvent.lua, src/scripts/NPCFavorFlash.lua, src/scripts/NPCFieldWork.lua, src/scripts/NPCAI.lua, src/scripts/ContractorModBridge.lua, src/scripts/NPCInteractionUI.lua, src/events/NPCStateSyncEvent.lua, src/events/NPCInteractionEvent.lua, src/events/NPCFavorRecoveryEvents.lua, src/events/NPCPersonDialogEvents.lua, src/integrations/NPCStateLedgerBridge.lua, src/integrations/NPCNetworkSyncBridge.lua, src/NPCSystem.lua, src/scripts/NPCPersonDialog.lua, src/gui/NPCDialog.lua, src/gui/NPCListDialog.lua, src/gui/NPCAdminEditDialog.lua, src/gui/NPCFavorManagementDialog.lua, src/scripts/NPCFavorHUD.lua, src/settings/NPCFavorGUI.lua, src/settings/NPCFavorGUI.lua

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
-- Vehicles and the console
-- =========================================================
local function group(name, fn)
    local ok, err = pcall(fn)
    if not ok then T.ok(name .. " [group crashed]", false, tostring(err)) end
end

local V_SEQ = 400
--- A vehicle at (x, z) from the player. `npc` is the tag every NPC spawn site sets (isNPCVehicle).
local function vehicle(name, x, z, npc)
    V_SEQ = V_SEQ + 1
    NODES[V_SEQ] = { x = x, y = 0, z = z }
    local v = { name = name, rootNode = V_SEQ, isNPCVehicle = (npc == true) or nil, deleted = false }
    v.getName = function(self) return self.name end
    v.delete = function(self) self.deleted = true end
    return v
end
--- A combination: the root and what is attached to it (the engine lists the root among childVehicles).
local function combo(root, ...)
    root.rootVehicle = root
    root.childVehicles = { root }
    for _, part in ipairs({ ... }) do
        part.rootVehicle = root
        root.childVehicles[#root.childVehicles + 1] = part
    end
    return root
end
local function alone(v) v.rootVehicle = v v.childVehicles = { v } return v end

--- A server booted the way the game boots it, with these vehicles in the world and the player at (0, 0).
local function world(vehicles)
    local sys = boot({ placeables = town(4), maxNPCs = 3, dir = "dv" })
    g_currentMission.vehicleSystem = { vehicles = vehicles }
    g_currentMission.controlledVehicle = nil
    g_localPlayer = nil
    sys.updatePlayerPosition = function() end
    sys.playerPositionValid = true
    sys.playerPosition = { x = 0, z = 0 }
    return sys
end
--- The console command through its real door: the registered handler on NPCFavorGUI.
local function console(radius) return NPCFavorGUI.npcDeleteVehicle({}, radius) end
local function deletedNames(vehicles)
    local out = {}
    for _, v in ipairs(vehicles) do if v.deleted then out[#out + 1] = v.name end end
    table.sort(out)
    return table.concat(out, ",")
end
local function startsWith(s, p) return type(s) == "string" and s:sub(1, #p) == p end

-- =========================================================
-- A: the mod's own combination is deleted, a nearer vehicle of anyone else is not
-- =========================================================
group("A", function()
    local mine   = alone(vehicle("player tractor", 5, 0, false))
    local npcT   = vehicle("npc tractor", 20, 0, true)
    local npcI   = vehicle("npc plough", 21, 0, true)
    combo(npcT, npcI)
    local vs = { mine, npcT, npcI }
    world(vs)
    local ans = console()
    T.eq("A1 the NPC combination is deleted, both parts", deletedNames(vs), "npc plough,npc tractor")
    T.eq("A2 the player's own tractor, nearer, is not deleted", tostring(mine.deleted), "false")
    T.ok("A3 and the answer says what was deleted", startsWith(ans, "Deleted 'npc tractor' (2 parts)"), tostring(ans))
end)

-- =========================================================
-- B: only other people's vehicles around: nothing is deleted
-- =========================================================
group("B", function()
    local mine  = alone(vehicle("player tractor", 5, 0, false))
    local other = alone(vehicle("other farm trailer", 12, 0, false))
    local bare  = vehicle("bare vehicle", 3, 0, false)   -- no combination table at all
    local vs = { mine, other, bare }
    world(vs)
    local ans = console()
    T.eq("B1 no vehicle of the mod is near: nothing is deleted", deletedNames(vs), "")
    T.eq("B2 and the answer says so", ans, "No NPC vehicle found within 30m of you")
    ans = console("200")
    T.eq("B3 a wide radius does not change that", deletedNames(vs) .. "/" .. ans, "/No NPC vehicle found within 200m of you")
end)

-- =========================================================
-- C: a combination with a part that is not the mod's is left alone
-- =========================================================
group("C", function()
    local npcT   = vehicle("npc tractor", 10, 0, true)
    local theirs = vehicle("player implement", 11, 0, false)
    combo(npcT, theirs)
    local vs = { npcT, theirs }
    world(vs)
    local ans = console()
    T.eq("C1 an NPC tractor with a player's implement hitched is not deleted, nor is the implement", deletedNames(vs), "")
    T.eq("C2 and the answer says no NPC vehicle was found", ans, "No NPC vehicle found within 30m of you")
    -- the same tractor with only the mod's own implement on it is deleted
    local npcI = vehicle("npc plough", 12, 0, true)
    combo(npcT, npcI)
    local vs2 = { npcT, npcI }
    world(vs2)
    console()
    T.eq("C3 [control] with the mod's own implement it is deleted whole", deletedNames(vs2), "npc plough,npc tractor")
end)

-- =========================================================
-- D: the nearest NPC combination, and the radius rules
-- =========================================================
group("D", function()
    local near = alone(vehicle("near npc car", 10, 0, true))
    local far  = alone(vehicle("far npc car", 20, 0, true))
    local vs = { near, far }
    world(vs)
    console()
    T.eq("D1 of two NPC vehicles only the nearer is deleted", deletedNames(vs), "near npc car")
    local bareNpc = vehicle("bare npc vehicle", 6, 0, true)   -- tagged, no combination table
    local vsBare = { bareNpc }
    world(vsBare)
    console()
    T.eq("D1b a tagged vehicle with no combination table is deleted alone", deletedNames(vsBare), "bare npc vehicle")

    local at150 = alone(vehicle("npc car at 150", 150, 0, true))
    local v150 = { at150 }
    world(v150)
    local ans = console()
    T.eq("D2 the default radius is 30 m: a vehicle at 150 m is not touched", deletedNames(v150) .. "/" .. ans, "/No NPC vehicle found within 30m of you")
    console("200")
    T.eq("D3 a radius of 200 reaches it", deletedNames(v150), "npc car at 150")

    local at250 = alone(vehicle("npc car at 250", 250, 0, true))
    local v250 = { at250 }
    world(v250)
    ans = console("500")
    T.eq("D4 a radius over 200 is clamped to 200: a vehicle at 250 m is not touched", deletedNames(v250) .. "/" .. ans, "/No NPC vehicle found within 200m of you")
end)

-- =========================================================
-- E: the vehicle the player is in, other guards, and the references
-- =========================================================
group("E", function()
    local riding = alone(vehicle("npc tractor the player rides", 2, 0, true))
    local vs = { riding }
    world(vs)
    g_currentMission.controlledVehicle = riding
    local ans = console()
    T.eq("E1 the vehicle the player is in is never deleted, even when it is the mod's", deletedNames(vs) .. "/" .. ans, "/No NPC vehicle found within 30m of you")

    local npcT = alone(vehicle("npc tractor", 8, 0, true))
    local vs2 = { npcT }
    local sys = world(vs2)
    sys.activeNPCs = sys.activeNPCs or {}
    local npc = sys.activeNPCs[1] or {}
    sys.activeNPCs[1] = npc
    npc.realTractor = npcT
    console()
    T.eq("E2 the NPC that drove the deleted tractor no longer points at it", tostring(npc.realTractor), "nil")

    local npcC = alone(vehicle("npc car", 8, 0, true))
    local vs3 = { npcC }
    world(vs3)
    g_currentMission.getIsServer = function() return false end
    ans = console()
    T.eq("E3 on a client the command refuses and deletes nothing", deletedNames(vs3) .. "/" .. ans, "/npcDeleteVehicle only works on the host / single player")
end)

T.summary()
