-- NPC-E6 (favour limits): Max Active Favors and Allow Multiple Favors are enforced where a favour is accepted, on the host.
--!load: src/utils/NPCFarmIdentity.lua, src/settings/NPCSettings.lua, src/scripts/NPCPersonRoster.lua, src/scripts/NPCRelationshipManager.lua, src/scripts/NPCFavorSystem.lua, src/scripts/NPCFavorLoan.lua, src/scripts/NPCFavorRecovery.lua, src/events/NPCFavorFlashEvent.lua, src/scripts/NPCFavorFlash.lua, src/scripts/NPCFieldWork.lua, src/scripts/NPCAI.lua, src/scripts/ContractorModBridge.lua, src/scripts/NPCInteractionUI.lua, src/events/NPCStateSyncEvent.lua, src/events/NPCInteractionEvent.lua, src/events/NPCPersonDialogEvents.lua, src/integrations/NPCStateLedgerBridge.lua, src/integrations/NPCNetworkSyncBridge.lua, src/NPCSystem.lua, src/scripts/NPCPersonDialog.lua, src/gui/NPCDialog.lua, src/gui/NPCListDialog.lua, src/gui/NPCAdminEditDialog.lua, src/gui/NPCFavorManagementDialog.lua, src/scripts/NPCFavorHUD.lua, src/settings/NPCFavorGUI.lua
--
--!text: translations/lang_en.xml, src/gui/NPCFavorManagementDialog.lua
-- Favour pop-ups reach the players they belong to, not only the host's own screen.
-- THE ENTRY-POINT BAR. A favour is offered through the client's OFFER_HELP and accepted through the
-- client's accept event, both arriving on a real connection (writeStream, readStream and run with the
-- connection). Its pop-ups are then raised only by the host's own sim: NPCSystem:update, the call
-- production makes each frame, for steps, completion and expiry, and the random generator for a public
-- offer. The server is a dedicated one (g_server set, no local player) unless a row sets up a listen
-- host. Each connected player is a Player object in the engine's player list with a farm and a
-- connection, so what a player is sent is read off its connection; a pure client receives an event
-- through its own readStream and run, and its screen is a recording HUD. Nothing hand-calls a pop-up,
-- a send or a screen.
--
-- What this proves: who is sent which pop-up, in what words and colour a receiving screen shows it, that
-- a host's own screen follows the same audience, and the wire. What it does not: the real HUD drawing,
-- the engine's own connection and event dispatch, or a game with real players (the TESTING.md row).

--
-- THE ENTRY-POINT BAR. A person is offered help through the client's OFFER_HELP and the favour is accepted
-- through the client's accept event, both arriving on a real connection (writeStream, readStream and run
-- with the connection) at a dedicated server. A farm's accepted favours are counted by the host from its own
-- list. Nothing hand-fills a favour list or calls the limit helper.
--
-- What this proves: the host refuses an acceptance once the farm holds Max Active Favors accepted favours,
-- or one when Allow Multiple Favors is off, counts per farm, and keeps accepting below the limit. What it
-- does not: the settings screens, or the dialog's own wording of the refusal (the TESTING.md row).

-- =========================================================
-- World
-- =========================================================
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
local HUD_TEXT = { npc_hud_new_favor = "New: %s needs help!", npc_hud_completed = "Done: %s", npc_hud_step_done = "Step %d done: %s",
    npc_hud_failed = "Failed: %s", npc_hud_cancelled = "Cancelled: %s", npc_hud_perfect = "Perfect! %s bonus!" }
g_i18n = { getText = function(_, key) return HUD_TEXT[key] or key end, hasText = function(_, key) return HUD_TEXT[key] ~= nil end }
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
FLASH = {}
NPCFavorHUD.new = function(sys) return { npcSystem = sys, loadFromSettings = function() end,
    flashFavor = function(self, msg, color) FLASH[#FLASH + 1] = { side = self.npcSystem.isServer and "server" or "client", msg = msg, color = color } end,
    update = function() end, delete = function() end } end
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
local USERS, CONN_FARM, PLAYERS, PLAYER_OF = {}, {}, {}, {}
local MONEY = {}          -- addMoney ledger by farm
local BROADCASTS = 0
local function newConnection(name, userId, farmId)
    local c = { name = name, sent = {}, flashes = {} }
    -- Pop-up events are kept apart from replies, so a request still counts exactly its own answer.
    c.sendEvent = function(self, ev)
        if ev.className == "NPCFavorFlashEvent" then self.flashes[#self.flashes + 1] = ev else self.sent[#self.sent + 1] = ev end
    end
    USERS[c] = { getId = function() return userId end, getIsMasterUser = function() return false end }
    CONN_FARM[c] = farmId
    return c
end
-- The engine's own list (PlayerSystem.players is an array) of Player objects: each
-- answers getFarmId and getPosition, the two reads the server's step check makes.
local function standAt(conn, x, z)
    local p = PLAYER_OF[conn]
    if p == nil then
        p = { connection = conn, farm = CONN_FARM[conn] }
        p.getFarmId = function(self) return self.farm end
        p.getPosition = function(self) return self.x, 5, self.z end
        PLAYER_OF[conn] = p
        PLAYERS[#PLAYERS + 1] = p
    end
    p.x, p.z = x, z
    return p
end
local function clearPlayers()
    for i = #PLAYERS, 1, -1 do PLAYERS[i] = nil end
    PLAYER_OF = {}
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
        playerSystem = { players = PLAYERS, getPlayerByConnection = function(_, conn) return PLAYER_OF[conn] end },
        addMoney = function(_, amount, farmId) MONEY[farmId] = (MONEY[farmId] or 0) + amount if LIVE_FARMS[farmId] then LIVE_FARMS[farmId].money = LIVE_FARMS[farmId].money + amount end end,
    }
    m.localFarmId = opts.localFarmId or 1
    m.getFarmId = function(self, conn)
        if conn == nil then
            -- A server without a local player has no farm of its own (FSBaseMission.lua:1067-1085).
            if g_server ~= nil and g_localPlayer == nil then return nil end
            return self.localFarmId
        end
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

-- Two processes: the globals of one side at a time.
local SIDE = {}
local function useServer()
    g_server, g_client = SIDE.server.g_server, nil
    g_NPCSystem, g_currentMission = SIDE.server.sys, SIDE.server.mission
    g_localPlayer = SIDE.server.localPlayer
end
local OUTBOX = {}
local function useClient()
    g_server = nil
    g_client = { getServerConnection = function() return { sendEvent = function(_, ev) OUTBOX[#OUTBOX + 1] = ev end } end }
    g_NPCSystem, g_currentMission = SIDE.client.sys, SIDE.client.mission
    g_localPlayer = nil
end
local function advance(ms)
    if SIDE.server then SIDE.server.mission.time = SIDE.server.mission.time + ms end
    if SIDE.client then SIDE.client.mission.time = SIDE.client.mission.time + ms end
end

-- The typed stream: a received event is what readStream makes of it.
local FAULTS = 0
local function roundTrip(ev, connection)
    local s = _sfMockStream()
    ev:writeStream(s, nil)
    local rx = _G[ev.className].emptyNew()
    rx:readStream(s, connection)
    if s.typeErrors ~= 0 or s.underflows ~= 0 or (s.r - 1) ~= #s.q then FAULTS = FAULTS + 1 end
    return rx
end
-- The wire view of a reply without dispatching it anywhere.
local function decode(ev)
    local ss, sn, sc = g_server, g_NPCSystem, g_client
    g_server, g_NPCSystem, g_client = nil, nil, nil
    local rx = roundTrip(ev, nil)
    g_server, g_NPCSystem, g_client = ss, sn, sc
    return rx.reply
end
-- A remote request arriving at the server on `conn`: the decoded reply (or nil) and how many events went back.
local function request(conn, op, personId, requestId, cursor)
    useServer()
    local before = #conn.sent
    roundTrip(NPCPersonDialogRequestEvent.new({ requestId = requestId, op = op, personId = personId, cursor = cursor or "" }), conn)
    local n = #conn.sent - before
    return n == 1 and decode(conn.sent[#conn.sent]) or nil, n
end
local function workAction(conn, actionType, npcId, farmId, data, value)
    useServer()
    local before = #conn.sent
    roundTrip(NPCInteractionEvent.new(actionType, npcId, farmId, value or 0, data), conn)
    local n = #conn.sent - before
    return n == 1 and decode(conn.sent[#conn.sent]) or nil, n
end
local function sel(requestId, row) return requestId .. "|" .. row.token .. "|" .. row.recordRevision end
-- The client's queued requests reach the server on `conn`; its replies come back.
local function exchange(conn)
    local requests = OUTBOX
    OUTBOX = {}
    local replies = {}
    useServer()
    for _, ev in ipairs(requests) do
        local before = #conn.sent
        roundTrip(ev, conn)
        for i = before + 1, #conn.sent do replies[#replies + 1] = conn.sent[i] end
    end
    useClient()
    for _, ev in ipairs(replies) do roundTrip(ev, nil) end
    return #requests, #replies
end

-- Deterministic dice: no-argument rolls pop from the queue (then 0); ranged rolls return their floor.
local origRandom = math.random
local function dice(values)
    local i = 0
    math.random = function(a, b)
        if a == nil then i = i + 1 return values[i] or 0 end
        if b == nil then return 1 end
        return a
    end
end
local function realDice() math.random = origRandom end
-- The selection roll that lands on one favour type for this person and acting farm.
local function rollFor(fav, npc, typeId, farmId)
    local total, before, width = 0, nil, nil
    local cb = NPCFavorSystem.PERSONALITY_CATEGORY_WEIGHTS[npc.personality] or {}
    local rb = NPCFavorSystem.ROLE_CATEGORY_WEIGHTS[npc.role] or {}
    for _, ft in ipairs(fav.favorTypes) do
        if fav:checkFavorRequirements(npc, ft, farmId) then
            local w = 10 - ft.difficulty
            if cb[ft.category] then w = w * cb[ft.category] end
            if rb[ft.category] then w = w * rb[ft.category] end
            w = math.max(0.1, w)
            if ft.id == typeId then before, width = total, w end
            total = total + w
        end
    end
    if before == nil then return nil end
    return (before + width * 0.5) / total
end

local R = NPCPersonDialog
local IE = NPCInteractionEvent

-- =========================================================
-- Rows
-- =========================================================
local KIND = NPCFavorFlashEvent.KIND
local function near(loc, dx, dz) return loc.x + (dx or 0), loc.z + (dz or 0) end
local function tick(server) useServer() server:update(16) end

-- What a connection was sent, one entry per pop-up: kind:step:text.
local function got(conn)
    local t = {}
    for i, ev in ipairs(conn.flashes) do t[i] = ev.kind .. ":" .. ev.n .. ":" .. ev.text end
    return table.concat(t, "|")
end
local function count(conn, kind)
    local n = 0
    for _, ev in ipairs(conn.flashes) do if ev.kind == kind then n = n + 1 end end
    return n
end
-- The pop-ups a side's own screen showed, in order.
local function lastOf(conn, kind)
    for i = #conn.flashes, 1, -1 do if conn.flashes[i].kind == kind then return conn.flashes[i] end end
end
-- The pop-ups a side's own screen showed, in order.
local function screen(side)
    local t = {}
    for _, f in ipairs(FLASH) do if f.side == side then t[#t + 1] = f.msg end end
    return table.concat(t, "|")
end

local function rowOf(favor) return { token = tostring(favor.recoveryToken), recordRevision = favor.recordRevision or 0 } end
local REQ = 0
local function rid() REQ = REQ + 1 return tostring(REQ) end
-- One favour for a person, offered and accepted by a connection through the client's own events.
-- Returns the favour and the decoded reply of the accept.
local function acceptFor(conn, personId, farmId)
    useServer()
    local server = SIDE.server.sys
    local npc = server:getNPCById(personId)
    local fs = server.favorSystem
    standAt(conn, npc.position.x, npc.position.z)
    npc.relationship = 45
    local before = #fs.activeFavors
    dice({ 0.99, rollFor(fs, npc, "help_harvest", farmId) })
    request(conn, R.OP_OFFER_HELP, personId, rid())
    realDice()
    local favor = fs.activeFavors[before + 1]
    if favor == nil then return nil, nil end
    local accepted = workAction(conn, IE.ACTION_FAVOR_ACCEPT, personId, farmId, sel(rid(), rowOf(favor)))
    return favor, accepted
end
local function rowOf(favor) return { token = tostring(favor.recoveryToken), recordRevision = favor.recordRevision or 0 } end

local function limitWorld(dir, persons)
    clearPlayers()
    local placeables = town(persons + 1)
    local server, sm = boot({ placeables = placeables, maxNPCs = persons, dir = dir })
    SIDE.server = { sys = server, mission = sm, g_server = g_server, localPlayer = nil }
    local client, cm = boot({ placeables = placeables, maxNPCs = persons, dir = dir, server = false, localFarmId = 1 })
    SIDE.client = { sys = client, mission = cm }
    useServer()
    for _, npc in ipairs(server.activeNPCs) do npc.personality = "friendly" npc.relationship = 30 end
    local A = newConnection("A", 11, 1)
    local C = newConnection("C", 13, 2)
    standAt(A, 5000, 5000)
    standAt(C, 5000, 5000)
    return server, A, C
end
-- What the farm holds, counted from the host's own list (the test does not use the limit's helper).
local function held(server, farmId)
    local n = 0
    for _, f in ipairs(server.favorSystem.activeFavors) do
        if (f.status == "active" or f.status == "in_progress") and f.ownerFarmId == farmId then n = n + 1 end
    end
    return n
end
local function status(favor) return favor and favor.status or "none" end
local LIMIT = "npc_dialog_refused_limit"

-- L: Max Active Favors
do
    local server, A, C = limitWorld("l1", 4)
    server.settings.maxActiveFavors = 2
    server.settings.allowMultipleFavors = true
    local f1, r1 = acceptFor(A, 1, 1)
    local f2, r2 = acceptFor(A, 2, 1)
    T.eq("L1 the first accept is taken", r1.result .. "/" .. status(f1), R.RESULT_ACCEPTED .. "/active")
    T.eq("L2 the second accept (at the limit of 2) is taken", r2.result .. "/" .. status(f2), R.RESULT_ACCEPTED .. "/active")
    local f3, r3 = acceptFor(A, 3, 1)
    T.eq("L3 NAMED: a third accept by the same farm is refused by the host with the limit reason",
        r3.result .. "/" .. r3.messageKey, R.RESULT_REFUSED .. "/" .. LIMIT)
    T.eq("L4 the refused offer stays pending and unowned", status(f3) .. "/" .. tostring(f3.ownerFarmId), "pending/nil")
    T.eq("L5 the farm still holds exactly two", held(server, 1), 2)
    local f4, r4 = acceptFor(C, 4, 2)
    T.eq("L6 another farm counts for itself and accepts", r4.result .. "/" .. status(f4), R.RESULT_ACCEPTED .. "/active")
    T.eq("L7 farm 1's refusal did not count farm 2's favour", held(server, 1) .. "/" .. held(server, 2), "2/1")
    -- A favour that ends frees a place.
    server.favorSystem:failFavor(f1.id, "time_expired")
    T.eq("L8 a favour that failed no longer counts", held(server, 1), 1)
    local again = workAction(A, IE.ACTION_FAVOR_ACCEPT, 3, 1, sel(rid(), rowOf(f3)))
    T.eq("L9 the pending offer is accepted once a place is free", again.result .. "/" .. status(f3), R.RESULT_ACCEPTED .. "/active")
    T.eq("L10 no stream fault", FAULTS, 0)
end

-- M: Allow Multiple Favors off = one at a time
do
    local server, A, C = limitWorld("m1", 3)
    server.settings.allowMultipleFavors = false
    server.settings.maxActiveFavors = 5
    local f1, r1 = acceptFor(A, 1, 1)
    T.eq("M1 with multiple favours off the first is taken", r1.result .. "/" .. status(f1), R.RESULT_ACCEPTED .. "/active")
    local f2, r2 = acceptFor(A, 2, 1)
    T.eq("M2 the second is refused with the limit reason", r2.result .. "/" .. r2.messageKey .. "/" .. status(f2), R.RESULT_REFUSED .. "/" .. LIMIT .. "/pending")
    local f3, r3 = acceptFor(C, 3, 2)
    T.eq("M3 another farm may still take its one", r3.result .. "/" .. status(f3), R.RESULT_ACCEPTED .. "/active")
    -- Max 1 with multiple on is the same limit.
    server.settings.allowMultipleFavors = true
    server.settings.maxActiveFavors = 1
    local again = workAction(A, IE.ACTION_FAVOR_ACCEPT, 2, 1, sel(rid(), rowOf(f2)))
    T.eq("M4 maxActiveFavors 1 limits to one as well", again.messageKey, LIMIT)
    server.settings.maxActiveFavors = 2
    local ok = workAction(A, IE.ACTION_FAVOR_ACCEPT, 2, 1, sel(rid(), rowOf(f2)))
    T.eq("M5 raising the limit at once lets the same offer through", ok.result .. "/" .. status(f2), R.RESULT_ACCEPTED .. "/active")
end

-- D: the shipped defaults and old saves
do
    local server, A = limitWorld("d1", 8)
    T.eq("D1 the shipped defaults are multiple on, maximum 20 (the setting's top, so play is unchanged)", tostring(server.settings.allowMultipleFavors) .. "/" .. tostring(server.settings.maxActiveFavors), "true/20")
    for i = 1, 7 do
        local f, r = acceptFor(A, i, 1)
        T.eq("D" .. (1 + i) .. " default settings accept favour " .. i, r.result .. "/" .. status(f), R.RESULT_ACCEPTED .. "/active")
    end
    T.eq("D8 all seven accepted under the defaults", held(server, 1), 7)
    -- A player who lowers the setting gets the limit from then on.
    server.settings.maxActiveFavors = 5
    local f8, r8 = acceptFor(A, 8, 1)
    T.eq("D8b lowering the setting to 5 refuses the next accept of a farm holding 7", r8.messageKey .. "/" .. status(f8), LIMIT .. "/pending")
end
do
    local server, A = limitWorld("d2", 9)
    server.settings.allowMultipleFavors = nil
    server.settings.maxActiveFavors = nil
    for i = 1, 6 do
        local f, r = acceptFor(A, i, 1)
        T.eq("D9." .. i .. " settings absent (an old save): no limit, favour " .. i .. " accepted", r.result .. "/" .. status(f), R.RESULT_ACCEPTED .. "/active")
    end
    server.settings.maxActiveFavors = "x"
    local f7, r7 = acceptFor(A, 7, 1)
    T.eq("D10 a non-numeric setting imposes no limit", r7.result .. "/" .. status(f7), R.RESULT_ACCEPTED .. "/active")
    server.settings.maxActiveFavors = 0
    local f8, r8 = acceptFor(A, 8, 1)
    T.eq("D11 a zero setting imposes no limit of its own (the setting clamps to 1 to 20)", r8.result .. "/" .. status(f8), R.RESULT_ACCEPTED .. "/active")
end

-- P: only accepted work counts (the contract hasActiveFavorOfType already states)
do
    local server, A = limitWorld("p1", 3)
    server.settings.maxActiveFavors = 1
    local f1 = acceptFor(A, 1, 1)
    f1.status = "paused_recovery"
    local f2, r2 = acceptFor(A, 2, 1)
    T.eq("P1 a favour held in recovery does not count against the limit", r2.result .. "/" .. status(f2), R.RESULT_ACCEPTED .. "/active")
    f1.status = "in_progress"
    local f3, r3 = acceptFor(A, 3, 1)
    T.eq("P2 an in-progress favour counts", r3.messageKey .. "/" .. status(f3), LIMIT .. "/pending")
end

-- C: the companion accept shares the limit (the companion bridge itself is covered by the NPC-204 bars)
do
    local server, A = limitWorld("c1", 3)
    server.settings.maxActiveFavors = 1
    local f1 = acceptFor(A, 1, 1)
    local person = server:getNPCById(2)
    local fav = server.favorSystem
    local rec = { id = 900, npcId = 2, recordRevision = 1, recoveryToken = "tok" }
    local calls = 0
    server._selectedWorkRecord = function() return rec end
    fav.acceptContributedFavor = function() calls = calls + 1 return true, "accepted" end
    local ok, key = server:serverAcceptContributedFavor(person, 1, { token = "tok", recordRevision = 1 })
    T.eq("C1 the companion accept is refused at the limit and never reaches the bridge", tostring(ok) .. "/" .. tostring(key) .. "/" .. calls, "false/" .. LIMIT .. "/0")
    local ok2 = server:serverAcceptContributedFavor(person, 2, { token = "tok", recordRevision = 1 })
    T.eq("C2 another farm is not limited by farm 1's favour", tostring(ok2) .. "/" .. calls, "true/1")
end
