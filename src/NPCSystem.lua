-- =========================================================
-- TODO / FUTURE VISION
-- =========================================================
-- IMPLEMENTED FEATURES (v0.1):
-- [x] Building-based NPC spawning (non-player placeables)
-- [x] Multiplayer sync via NPCStateSyncEvent (5-second intervals)
-- [x] Console commands (npcStatus, npcList, npcSpawn, npcReset)
-- [x] Field assignment via g_fieldManager (nearest field detection)
-- [x] Player position detection (4 fallback methods: g_localPlayer, mission.player, controlledVehicle, camera)
-- [x] Subsystem architecture (Entity, AI, Scheduler, Relationship, Favor, InteractionUI, Settings, GUI)
-- [x] NPC data structure (personality, age, home position, assigned field, vehicles, relationship)
-- [x] Basic AI state machine (idle, traveling, working)
-- [x] Proximity detection and interaction flags
-- [x] Relationship tracking (0-100 scale)
-- [x] Favor cooldown system
-- [x] Sequential name/personality assignment (prevents duplicates)
-- [x] Delayed initialization (waits for mission start + terrain)
-- [x] Settings integration (enabled, maxNPCs, debugMode, showNotifications, showNames, enableFavors)
--
-- PERSISTENCE & SAVE SYSTEM:
-- [x] NPC persistence across save/load (saveToXMLFile/loadFromXMLFile)
-- [x] Save NPC state to savegame XML (positions, relationships, active favors, personality modifiers)
-- [x] Load NPC state from savegame XML (RSF-F357: saved people restored by durable number before any town is created)
-- [x] Preserve favor progress across sessions (via NPCFavorSystem:restoreFavor)
-- [x] Preserve relationship levels across sessions
-- [ ] Auto-save NPC data every 30 seconds (currently only saves on manual save)
-- [ ] Migration system for savegame format changes
--
-- SPAWNING & POPULATION DYNAMICS:
-- [x] NPC spawning at specific building types (shops, gas stations, production points)
-- [x] Role-based spawning (shopkeeper at shop, mechanic at garage, farmer at farm)
-- [ ] Dynamic NPC population (new NPCs arrive over time, some leave/move away)
-- [ ] NPC lifecycle (birth/arrival, aging, retirement, death/departure)
-- [ ] Population density settings (rural vs urban areas)
-- [ ] Random events (new family moves to town, NPC relocates)
-- [ ] NPC migration between farms/towns
--
-- ECONOMY & OWNERSHIP:
-- [x] NPC farm ownership (farmland assignment, farm naming, field assignment)
-- [ ] NPC economy (NPCs buy/sell at shops, own property, earn/spend money)
-- [ ] NPC-owned vehicles (visible in world, can be borrowed/rented)
-- [ ] NPC-owned fields (compete with player for harvest/sales)
-- [ ] NPC bank accounts (track wealth, debt, credit)
-- [ ] NPC shopping behavior (buy equipment, upgrades, consumables)
-- [ ] NPC loans (borrow from player or bank)
-- [ ] NPC property ownership (houses, barns, land)
--
-- EMPLOYMENT & HIRING:
-- [ ] Player can hire NPCs as farmhands (permanent workers)
-- [ ] NPC wage system (hourly/daily pay, bonuses)
-- [ ] NPC skill levels (improve over time with experience)
-- [ ] NPC work schedules (shifts, breaks, overtime)
-- [ ] NPC task assignment (plow field, harvest, delivery)
-- [ ] NPC performance tracking (efficiency, quality, reliability)
-- [ ] NPC can quit if mistreated (low pay, overwork, bad relationship)
-- [ ] NPC can be fired (severance pay, reputation impact)
--
-- QUESTS & STORY:
-- [ ] NPC quest chains (multi-step favor sequences with story)
-- [ ] Quest prerequisites (relationship level, completed favors, items)
-- [ ] Quest rewards (money, items, relationship boost, unlocks)
-- [ ] Quest branching (player choices affect outcomes)
-- [ ] Quest failures (time limits, wrong choices, consequences)
-- [ ] Story arcs (seasonal events, character development, community goals)
-- [ ] Reputation system (town-wide opinion affects all NPCs)
--
-- CONFIGURATION & MODDING:
-- [ ] Settings UI integration (in-game settings page for NPC mod)
-- [ ] XML-based NPC definitions (load names, personalities, models from config)
-- [ ] Custom NPC templates (modders can add new NPC types)
-- [ ] Localization support (translate NPC names, dialog, quests)
-- [ ] NPC model customization (clothing, appearance, accessories)
-- [x] Building type definitions (categorize placeables for role assignment)
-- [ ] Economy config (price multipliers, wage rates, loan terms)
--
-- ADVANCED AI & BEHAVIOR:
-- [ ] NPC daily schedules (wake, work, lunch, socialize, sleep)
-- [ ] NPC social interactions (talk to each other, form friendships/rivalries)
-- [ ] NPC vehicle usage (drive tractors, trucks, cars)
-- [ ] NPC pathfinding improvements (avoid obstacles, use roads)
-- [ ] NPC animations (wave, work, talk, eat, sleep)
-- [ ] NPC needs (hunger, fatigue, happiness)
-- [ ] NPC hobbies (fishing, sports, gardening)
-- [ ] Weather response (seek shelter in rain, wear coat in winter)
--
-- VISUAL & UI ENHANCEMENTS:
-- [ ] NPC 3D models (actual characters, not placeholders)
-- [ ] Map icons for NPC locations (color-coded by relationship)
-- [ ] NPC info panel (click NPC to see stats, history, active quests)
-- [ ] Relationship progression UI (visual meter, milestones)
-- [ ] Favor board UI (see all available favors in town)
-- [ ] NPC speech bubbles (thoughts, greetings, status updates)
-- [ ] Photo mode (take pictures with NPCs, share on social wall)
--
-- MULTIPLAYER ENHANCEMENTS:
-- [ ] Per-player NPC relationships (each player has own relationship values)
-- [ ] Co-op favor completion (multiple players work together on favor)
-- [ ] Competitive favors (race to complete, best reward to winner)
-- [ ] NPC chat messages (NPCs comment in multiplayer chat)
-- [ ] Admin controls (host can spawn/remove/configure NPCs)
--
-- PERFORMANCE & OPTIMIZATION:
-- [ ] NPC LOD system (reduce updates for distant NPCs)
-- [ ] Spatial partitioning (only update NPCs in active cells)
-- [ ] Async pathfinding (don't block main thread)
-- [ ] Entity pooling (reuse NPC objects instead of destroy/create)
-- [ ] Network optimization (delta sync, compression)
-- [ ] Profiling tools (measure NPC system performance impact)
--
-- INTEGRATION WITH OTHER MODS:
-- [ ] Courseplay integration (NPCs can use Courseplay for fieldwork)
-- [ ] AutoDrive integration (NPCs use AutoDrive routes)
-- [ ] Seasons integration (NPC behavior changes with seasons)
-- [ ] Economy mods integration (sync prices, market data)
-- [ ] Placeable mods integration (recognize custom building types)
--
-- DEBUGGING & DEVELOPER TOOLS:
-- [ ] NPC debug overlay (show AI state, path, target in 3D)
-- [ ] NPC spawn editor (place NPCs in editor, save to config)
-- [ ] AI behavior debugger (visualize state machine transitions)
-- [ ] Performance profiler (track update times, memory usage)
-- [ ] Network debugger (monitor sync events, bandwidth)
-- [ ] Savegame inspector (view/edit NPC data in savegame)
--
-- =========================================================
-- FS25 NPC Favor Mod - Main NPC System (Coordinator)
-- =========================================================
-- Central hub that owns and coordinates all NPC subsystems:
--   - NPCEntity          (3D models, map icons, visibility)
--   - NPCAI              (state machine, pathfinding, decisions)
--   - NPCScheduler       (daily routines, timed events, seasons)
--   - NPCRelationshipManager (friendship levels, gifts, decay)
--   - NPCFavorSystem     (favor generation, tracking, completion)
--   - NPCInteractionUI   (world-space HUD, dialog helpers)
--   - NPCSettingsIntegration (user settings bridge)
--   - NPCFavorGUI        (dialog XML loader)
--
-- Lifecycle: new() → onMissionLoaded() → [delayed init] → initializeNPCs()
--            → update() each frame → delete() on shutdown
--
-- Multiplayer: Server runs full simulation + periodic sync via
--   NPCStateSyncEvent. Clients receive state and render only.
--
-- Time convention: FS25 passes dt in milliseconds. NPCSystem:update()
--   converts to seconds (dt = dt / 1000) before passing to subsystems.
-- =========================================================

NPCSystem = NPCSystem or {}
NPCSystem_mt = Class(NPCSystem)

-- RSF-F357: the saved-neighbour identity contract this host offers companions.
NPCSystem.savedNeighbourIdentityVersion = 1

--- Create a new NPCSystem coordinator.
-- @param mission       g_currentMission reference
-- @param modDirectory  Mod directory path (with trailing slash)
-- @param modName       Mod name string
-- @return NPCSystem instance
function NPCSystem.new(mission, modDirectory, modName)
    print("[NPCSystem] Creating new NPCSystem instance")
    local self = setmetatable({}, NPCSystem_mt)

    self.mission = mission
    self.modDirectory = modDirectory
    self.modName = modName

    -- Initialize subsystems FIRST with safe defaults
    print("[NPCSystem] Initializing subsystems...")
    self.settings = NPCSettings.new()

    -- RSF-F357: the host-owned people, their durable numbers and the load state.
    self.people = NPCPersonRoster.new(self)

    -- NPC name/personality lists with index counter for unique assignment
    self.npcNameIndex = 0
    self.npcPersonalityIndex = 0

    -- Gender-separated name pools for proper name-sex alignment
    self.maleNames = {
        "Old MacDonald", "Farmer Joe", "Young Peter", "Hans Bauer",
        "Wilhelm Braun", "Thomas Meier", "Gunther Schulz", "Erik Larsson",
        "Klaus Fischer", "Fritz Weber", "Otto Hartmann", "Karl Richter"
    }
    self.femaleNames = {
        "Mrs. Henderson", "Anna Schmidt", "Maria Stein", "Greta Hoffmann",
        "Elsa Becker", "Helga Wagner", "Ingrid Muller", "Liesel Baumann",
        "Clara Vogt", "Rosa Schreiber", "Martha Gruber", "Frieda Koch"
    }
    self.maleNameIndex = 0
    self.femaleNameIndex = 0

    -- RSF-F357: a name held by any retained person (live or waiting) is skipped,
    -- the other pool is tried when one is exhausted, and nil is returned when
    -- both are, so a new town fill never creates a namesake of a saved person.
    -- It does not rename or merge two genuine saved people who share a name.
    local function nextUnretainedName(pool, indexField)
        for _ = 1, #pool do
            self[indexField] = self[indexField] + 1
            local name = pool[((self[indexField] - 1) % #pool) + 1]
            if not (self.people ~= nil and self.people:isNameRetained(name)) then
                return name
            end
        end
        return nil
    end
    self.config = {
        getNPCName = function(isFemale)
            local first, second = self.maleNames, self.femaleNames
            local firstIndex, secondIndex = "maleNameIndex", "femaleNameIndex"
            if isFemale then
                first, second = self.femaleNames, self.maleNames
                firstIndex, secondIndex = "femaleNameIndex", "maleNameIndex"
            end
            return nextUnretainedName(first, firstIndex) or nextUnretainedName(second, secondIndex)
        end,
        getRandomNPCName = function(isFemale)
            return self.config.getNPCName(isFemale)
        end,
        getRandomPersonality = function()
            local personalities = {"hardworking", "lazy", "social", "generous", "grumpy"}
            self.npcPersonalityIndex = self.npcPersonalityIndex + 1
            return personalities[((self.npcPersonalityIndex - 1) % #personalities) + 1]
        end,
        getRandomNPCModel = function()
            return "farmer"
        end,
        getRandomClothing = function()
            return {"farmer"}
        end,
        getRandomVehicleType = function()
            return "tractor"
        end,
        getRandomVehicleColor = function()
            return {r = 1.0, g = 0.2, b = 0.2, name = "red"}
        end
    }
    
    -- Core subsystems - instantiate the REAL classes
    self.entityManager = NPCEntity.new(self)
    self.aiSystem = NPCAI.new(self)
    self.scheduler = NPCScheduler.new(self)
    self.relationshipManager = NPCRelationshipManager.new(self)
    self.favorSystem = NPCFavorSystem.new(self)
    self.interactionUI = NPCInteractionUI.new(self)
    self.favorHUD = NPCFavorHUD.new(self)
    self.settingsIntegration = NPCSettingsIntegration.new(self)
    self.settingsPanel = NPCSettingsPanel.new(self.settings)

    self.fieldWork = NPCFieldWork.new()
    self.gui = NPCFavorGUI.new(self)
    self.contractorBridge = ContractorModBridge.new(self)

    self.dailyEvents = {}
    self.scheduledNPCInteractions = {}
    self.lastScheduleUpdate = 0
    self.scheduleUpdateInterval = 1000
    self.eventIdCounter = 1
    
    -- Multiplayer
    self.isServer = (g_server ~= nil)
    self.syncTimer = 0
    self.SYNC_INTERVAL = 5  -- seconds (dt is converted to seconds)
    self.syncDirty = false

    -- State
    self.isInitialized = false
    self.initializing = false
    self.delayedInitAttempts = 0
    self.initTimer = nil
    self.activeNPCs = {}
    self.npcCount = 0
    self.lastUpdateTime = 0
    self.updateCounter = 0
    self.playerPosition = {x = 0, y = 0, z = 0}
    self.playerPositionValid = false
    self.nearbyNPCs = {}
    self.lastSaveTime = 0
    self.saveInterval = 30000
    self.savedNPCData = nil

    -- Town reputation (0-100 scale, average of all NPC relationships weighted by interaction frequency)
    self.townReputation = 50

    -- Proximity respawning: relocate HOMELESS NPCs near the player
    -- NPCs with assigned homes stay at their homes — only unassigned NPCs get relocated
    self.relocateTimer = 0
    self.RELOCATE_INTERVAL = 30  -- seconds between relocation checks (less aggressive)
    self.RELOCATE_MAX_DISTANCE = 500  -- only truly lost NPCs get relocated
    self.RELOCATE_MIN_SPAWN = 60     -- minimum spawn distance from player
    self.RELOCATE_MAX_SPAWN = 200    -- maximum spawn distance from player

    print("[NPCSystem] NPCSystem instance created successfully")
    return self
end

function NPCSystem:onMissionLoaded()
    -- Prevent multiple init attempts
    if self.isInitialized then
        return
    end
    
    if self.initializing then
        return
    end
    
    if self.settingsIntegration and self.settingsIntegration.initialize then
        self.settingsIntegration:initialize()
    end
    if self.settingsPanel then
        self.settingsPanel:initialize()
    end

    -- Load saved settings from disk
    pcall(function() self.settings:load() end)

    -- Apply saved HUD position/scale
    if self.favorHUD then
        self.favorHUD:loadFromSettings(self.settings)
    end

    self.initializing = true
    
    if self.settings.debugMode then
        print("[NPC Favor] Starting mission-loaded initialization...")
    end
    
    -- Create a one-time init updater with proper return logic
    local initUpdater = {
        initDone = false,
        update = function(_, dt)
            -- If already done, return true to remove updater
            if self.initDone then
                return true
            end
            
            -- Check mission state
            if not g_currentMission or not g_currentMission.isMissionStarted then
                return false -- Keep trying
            end
            
            if not g_currentMission.terrainRootNode then
                return false -- Keep trying
            end
            
            -- All checks passed, initialize ONCE
            if not self.initDone then
                self.initDone = true
                
                if self.settings.debugMode then
                    print("[NPC Favor] All checks passed, initializing NPCs...")
                end
                
                -- RSF-F357: restore the saved people BEFORE creating a town. The
                -- server selects one saved source once (a registered StateLedger
                -- that has not delivered keeps the people WAITING; a delivered
                -- block owns the load; a nil block or no ledger permits the own
                -- XML), reserves and stages it, fills town places with retained
                -- people first, then exposes person READY. The contractor
                -- presences and the favour restore follow READY (see
                -- _onPersonReady). A pure client never selects, mints or spawns:
                -- it starts WAITING and becomes READY only from a complete,
                -- validated server snapshot.
                local missionInfo = nil
                if g_currentMission and g_currentMission.missionInfo then
                    missionInfo = g_currentMission.missionInfo
                elseif g_currentMission and g_currentMission.savegameDirectory then
                    missionInfo = { savegameDirectory = g_currentMission.savegameDirectory }
                end
                if self.isServer then
                    self:runPersonLoad(missionInfo)
                else
                    self:bootstrapClient()
                end

                -- BUILD 15:39 (PB-14). This used to be a red blinking warning
                -- that advertised the `npcHelp` developer console command. Two
                -- things wrong with that: the blinking warning is the alarm
                -- channel, not the "a mod finished loading" channel, and a
                -- console command is not player language. It also competed with
                -- the Soil changelog for the same first-load attention because
                -- every mod was shouting at the HUD directly.
                --
                -- It now goes through MasterHUD's shared notice queue, which
                -- paces and folds the whole suite's first-load lines. When
                -- MasterHUD is absent NPC Favor still ships standalone, so it
                -- falls back to the game's own non-blocking notification list -
                -- never back to the blinking warning.
                if self.settings.showNotifications then
                    local ver  = (g_NPCFavorMod and g_NPCFavorMod.version) or "?"
                    local text = string.format(
                        g_i18n:hasText("npc_notice_loaded")
                            and g_i18n:getText("npc_notice_loaded")
                            or "NPC Favor v%s ready. Your neighbours are settling in.",
                        ver)

                    local hud = (g_currentMission and g_currentMission.masterHUD) or g_masterHUD
                    local posted = false
                    if hud ~= nil and type(hud.postNotice) == "function" then
                        local ok, r = pcall(hud.postNotice, hud, {
                            topic = "npcfavor_loaded",
                            text  = text,
                        })
                        posted = ok and r == true
                    end

                    if not posted and g_currentMission ~= nil
                        and g_currentMission.addIngameNotification ~= nil then
                        local typ = (FSBaseMission and FSBaseMission.INGAME_NOTIFICATION_INFO) or 1
                        pcall(function()
                            g_currentMission:addIngameNotification(typ, text)
                        end)
                    end
                end
                
                -- Detect companion mods — must run after mission is fully started
                self:detectOptionalMods()

                self.isInitialized = true
                self.initializing = false

                -- Watch for the game ending an NPC's AI field-work job (field
                -- finished, blocked, vehicle deleted) so we release the NPC and
                -- free its job slot instead of leaking it. Subscribe once.
                if not self._aiJobMsgSubscribed and g_messageCenter and MessageType and MessageType.AI_JOB_STOPPED then
                    g_messageCenter:subscribe(MessageType.AI_JOB_STOPPED, self.onAIJobStopped, self)
                    self._aiJobMsgSubscribed = true
                end

                -- RSF-F148: farm lifecycle. Established on the mod's own server
                -- test (self.isServer), not copied from the unguarded shape above,
                -- because FARM_CREATED also fires on clients for every farm that
                -- replicates at join.
                if self.isServer and not self._farmMsgSubscribed and g_messageCenter and MessageType
                    and MessageType.FARM_DELETED and MessageType.FARM_CREATED then
                    g_messageCenter:subscribe(MessageType.FARM_DELETED, self.onFarmDeletedMessage, self)
                    g_messageCenter:subscribe(MessageType.FARM_CREATED, self.onFarmCreatedMessage, self)
                    if MessageType.USER_REMOVED then
                        g_messageCenter:subscribe(MessageType.USER_REMOVED, self.onUserRemovedMessage, self)
                    end
                    self._farmMsgSubscribed = true
                end

                print("[NPC Favor] Initialized with " .. tostring(self.npcCount) .. " NPCs")
                
                return true -- Remove updater
            end
            
            return false
        end
    }
    
    -- Add the updater
    if self.mission and self.mission.addUpdateable then
        self.mission:addUpdateable(initUpdater)
    else
        print("[NPC Favor] ERROR: Cannot add updateable")
        self.initializing = false
    end
end

--- Classify all placeables in the world into building categories.
-- Each placeable is inspected for spec_ fields that indicate its type.
-- Results stored in self.classifiedBuildings keyed by category name.
-- Called once during initializeNPCs() before NPC creation.
function NPCSystem:classifyBuildings()
    self.classifiedBuildings = {
        residential  = {},
        farm_storage = {},
        animal       = {},
        production   = {},
        shop         = {},
        workshop     = {},
        greenhouse   = {},
        utility      = {},
        other        = {}
    }

    if not g_currentMission or not g_currentMission.placeableSystem then
        if self.settings.debugMode then
            print("[NPC Favor] classifyBuildings: no placeableSystem available")
        end
        return
    end

    local placeables = g_currentMission.placeableSystem.placeables
    if not placeables and g_currentMission.placeableSystem.getPlaceables then
        placeables = g_currentMission.placeableSystem:getPlaceables()
    end

    for _, placeable in pairs(placeables or {}) do
        -- Skip deleted/invalid placeables
        if placeable.markedForDeletion or placeable.isDeleted then
            -- skip
        else
            -- Skip fences and trivial objects
            local typeName = placeable.typeName or ""
            if typeName ~= "newFence" and typeName ~= "fence" then
                -- Determine category from spec fields
                local category = "other"

                if placeable.spec_farmhouse ~= nil then
                    category = "residential"
                elseif placeable.spec_silo ~= nil or placeable.spec_bunkerSilo ~= nil then
                    category = "farm_storage"
                elseif placeable.spec_husbandry ~= nil or placeable.spec_husbandryAnimals ~= nil then
                    category = "animal"
                elseif placeable.spec_productionPoint ~= nil or placeable.spec_factory ~= nil then
                    category = "production"
                elseif placeable.spec_sellingStation ~= nil or placeable.spec_buyingStation ~= nil then
                    category = "shop"
                elseif placeable.spec_workshop ~= nil or placeable.spec_washingStation ~= nil then
                    category = "workshop"
                elseif placeable.spec_greenhouse ~= nil or placeable.spec_beehive ~= nil then
                    category = "greenhouse"
                elseif placeable.spec_weatherStation ~= nil or placeable.spec_windTurbine ~= nil then
                    category = "utility"
                end

                -- Get world position via pcall
                local x, y, z = 0, 0, 0
                if placeable.rootNode then
                    local ok, wx, wy, wz = pcall(getWorldTranslation, placeable.rootNode)
                    if ok and wx then
                        x, y, z = wx, wy, wz
                    end
                end

                -- Get building name safely
                local buildingName = "Building"
                if placeable.getName then
                    local ok, n = pcall(placeable.getName, placeable)
                    if ok and n then
                        buildingName = n
                    end
                end

                -- Estimate building footprint radius for avoidance
                local radius = self:estimateBuildingRadius(placeable, category)

                local entry = {
                    placeable   = placeable,
                    x           = x,
                    y           = y,
                    z           = z,
                    name        = buildingName,
                    ownerFarmId = placeable.ownerFarmId or 0,
                    category    = category,
                    radius      = radius
                }

                table.insert(self.classifiedBuildings[category], entry)
            end
        end
    end

    -- Debug: log counts per category
    if self.settings.debugMode then
        local total = 0
        for cat, entries in pairs(self.classifiedBuildings) do
            local count = #entries
            total = total + count
            if count > 0 then
                print(string.format("[NPC Favor] classifyBuildings: %s = %d", cat, count))
            end
        end
        print(string.format("[NPC Favor] classifyBuildings: %d buildings classified total", total))
    end
end

--- Estimate the footprint radius of a placeable building.
-- Tries to measure from the i3d node hierarchy first; falls back to
-- category-based defaults.
-- @param placeable  FS25 placeable object
-- @param category   Building category string from classifyBuildings
-- @return number    Estimated radius in metres
function NPCSystem:estimateBuildingRadius(placeable, category)
    -- Category-based defaults (conservative — slightly smaller than real footprint
    -- so NPCs don't get pushed too far from small decorative placeables)
    local defaults = {
        residential  = 7,
        farm_storage = 9,
        animal       = 11,
        production   = 10,
        shop         = 7,
        workshop     = 8,
        greenhouse   = 5,
        utility      = 3,
        other        = 5
    }

    -- Try to measure from child node extents for a more accurate size
    local measured = nil
    if placeable.rootNode then
        local ok, result = pcall(function()
            local rootX, _, rootZ = getWorldTranslation(placeable.rootNode)
            local maxDist = 0
            local numChildren = getNumOfChildren(placeable.rootNode)
            for i = 0, math.min(numChildren - 1, 20) do  -- cap at 20 children
                local child = getChildAt(placeable.rootNode, i)
                if child and child ~= 0 then
                    local cx, _, cz = getWorldTranslation(child)
                    local dx = cx - rootX
                    local dz = cz - rootZ
                    local dist = math.sqrt(dx * dx + dz * dz)
                    if dist > maxDist then
                        maxDist = dist
                    end
                end
            end
            -- If children extend beyond 3m, use that as a better estimate
            if maxDist > 3 then
                return maxDist + 2  -- add 2m margin for walls
            end
            return nil
        end)
        if ok and result then
            measured = result
        end
    end

    return measured or defaults[category] or 5
end

--- Check if a world position is inside any classified building.
-- Skips the building passed as excludePlaceable (NPC's home).
-- @param x                 World X position
-- @param z                 World Z position
-- @param excludePlaceable  Placeable object to skip (NPC's home building), or nil
-- @return boolean          true if inside a building
-- @return table|nil        The building entry the position is inside, or nil
function NPCSystem:isPositionInsideBuilding(x, z, excludePlaceable)
    if not self.classifiedBuildings then return false, nil end

    for _, entries in pairs(self.classifiedBuildings) do
        for _, entry in ipairs(entries) do
            if entry.placeable ~= excludePlaceable then
                local dx = x - entry.x
                local dz = z - entry.z
                local dist = math.sqrt(dx * dx + dz * dz)
                if dist < entry.radius then
                    return true, entry
                end
            end
        end
    end
    return false, nil
end

--- Given a position that may be inside a building, push it outward to safety.
-- Returns the original position if it's already outside all buildings.
-- @param x                 World X position
-- @param z                 World Z position
-- @param excludePlaceable  Placeable to skip (NPC's home building), or nil
-- @return number, number   Safe X, Z coordinates
function NPCSystem:getSafePosition(x, z, excludePlaceable)
    local inside, building = self:isPositionInsideBuilding(x, z, excludePlaceable)
    if not inside then
        return x, z
    end

    -- Push position outward from building center to just beyond its radius
    local dx = x - building.x
    local dz = z - building.z
    local dist = math.sqrt(dx * dx + dz * dz)

    if dist < 0.5 then
        -- Dead center — pick a random direction
        local angle = math.random() * math.pi * 2
        dx = math.cos(angle)
        dz = math.sin(angle)
        dist = 1
    end

    local safeRadius = building.radius + 2  -- 2m outside the building edge
    local safeX = building.x + (dx / dist) * safeRadius
    local safeZ = building.z + (dz / dist) * safeRadius

    return safeX, safeZ
end

--- Get a position near a building that is guaranteed to be outside it.
-- Used when choosing walking destinations near buildings.
-- @param buildingX   Building center X
-- @param buildingZ   Building center Z
-- @param building    Building entry table (with .radius, .placeable)
-- @param excludePlaceable  Placeable to skip for overlap check (NPC's home)
-- @return number, number   Safe X, Z at the building's exterior
function NPCSystem:getExteriorPositionNear(buildingX, buildingZ, building, excludePlaceable)
    local angle = math.random() * math.pi * 2
    local offset = (building.radius or 5) + 2 + math.random() * 3  -- radius + 2-5m
    local x = buildingX + math.cos(angle) * offset
    local z = buildingZ + math.sin(angle) * offset

    -- Double-check we didn't land inside another building
    x, z = self:getSafePosition(x, z, excludePlaceable)
    return x, z
end


function NPCSystem:initializeNPCs()
    -- RSF-F357: this is the server town fill, run once the selected saved
    -- population is committed (see applySelectedSnapshot). It creates no person
    -- of its own accord: retained people return to their places first, in
    -- ascending-number order, and newcomers only fill what is still empty
    -- under the host count. A pure client never reaches it.
    if not self.isServer then
        return
    end

    -- Classify all world buildings before placing anyone
    self:classifyBuildings()

    -- Initialize the event scheduler for dynamic emergent events
    self:initEventScheduler()

    -- The live set is rebuilt from the roster; nothing survives from before.
    self:clearAllNPCs()

    self:applyLiveCount()

    print(string.format("NPC Favor: %d neighbours live, %d waiting (%d retained)",
        self.npcCount, self.people:count() - self.npcCount, self.people:count()))

    -- Assign farmlands and fields to farmer NPCs (after all NPCs are placed)
    self:assignFarmlands()

    -- Phase B: Spawn real NPC vehicles. Player entry is blocked by lockNPCVehicle
    -- (removes the vehicle from the interactive list, neutralizes getDistanceToNode
    -- and interact, and re-locks after async finalization). Gated by the
    -- npcDriveVehicles setting and npcVehicleMode inside initializeNPCVehicles.
    self:initializeNPCVehicles()
end

--- The native unique id of a placeable, or nil. A house identity only.
function NPCSystem:placeableUniqueId(placeable)
    if type(placeable) ~= "table" or type(placeable.getUniqueId) ~= "function" then return nil end
    local ok, uid = pcall(placeable.getUniqueId, placeable)
    if ok and type(uid) == "string" and uid ~= "" then return uid end
    return nil
end

--- RSF-F357: resolve a retained person's saved house against the current
--- eligible buildings. Keeps the saved home spot when the house is still there;
--- otherwise hands out the next unused spawn place; otherwise she waits for a
--- home. Never used to choose a person.
--- @return location table or nil
function NPCSystem:resolvePersonHome(person, freeLocations)
    if person.homeUniqueId ~= nil and self.classifiedBuildings ~= nil then
        local playerFarmId = 1
        if g_currentMission and g_currentMission.getFarmId then
            playerFarmId = g_currentMission:getFarmId()
        end
        for _, entries in pairs(self.classifiedBuildings) do
            for _, entry in ipairs(entries) do
                if entry.ownerFarmId ~= playerFarmId
                    and self:placeableUniqueId(entry.placeable) == person.homeUniqueId then
                    local home = person.homePosition or { x = entry.x, y = entry.y, z = entry.z }
                    return {
                        x = home.x, y = home.y, z = home.z,
                        building = entry, buildingName = entry.name,
                        ownerFarmId = entry.ownerFarmId or 0,
                        isPredefined = true,
                        isResidential = entry.category == "residential",
                        category = entry.category or "other",
                        keptHome = true,
                    }
                end
            end
        end
    end
    if person.homeUniqueId == nil and person.homePosition ~= nil
        and NPCPersonRoster.isFiniteNumber(person.homePosition.x) and NPCPersonRoster.isFiniteNumber(person.homePosition.z) then
        -- No house was recorded (a save from before this repair, or a spot with
        -- no placeable behind it): the saved spot is kept as it always was.
        -- Only a recorded house that no longer resolves is re-placed.
        local home = person.homePosition
        return {
            x = home.x, y = home.y or 0, z = home.z,
            building = nil, buildingName = person.homeBuildingName or "",
            ownerFarmId = person.ownerFarmId or 0,
            isPredefined = true, isResidential = false, category = "other",
            keptHome = true,
        }
    end
    if freeLocations ~= nil and #freeLocations > 0 then
        return table.remove(freeLocations, 1)
    end
    return nil
end

--- RSF-F357: the live selection. Town people above the chosen count wait in
--- ascending-number order; raising the count returns them before any newcomer
--- is created. Supported provider people wait for their companion claim and do
--- not count against the town. Waiting people have no body, AI work or offers.
function NPCSystem:applyLiveCount()
    local people = self.people
    local cap = tonumber(self.settings.maxNPCs) or 0
    local liveCount = 0

    local candidates = {}
    for _, person in ipairs(people.roster) do
        if person.origin == NPCPersonRoster.ORIGIN_CONSULTANT or person.origin == NPCPersonRoster.ORIGIN_PROVIDER then
            if not person.live then
                self:setPersonLive(person, false, NPCPersonRoster.REASON_WAITING_COMPANION)
            else
                self:setPersonLive(person, true)
            end
        elseif person.townCandidate then
            candidates[#candidates + 1] = person
        else
            self:setPersonLive(person, false, NPCPersonRoster.REASON_KEPT_LEGACY)
        end
    end
    table.sort(candidates, function(a, b) return a.id < b.id end)

    local freeLocations = self:findNPCSpawnLocations()
    -- Places already held by retained people are not handed out twice.
    local heldSpots = {}
    for _, person in ipairs(candidates) do
        if person.homeUniqueId ~= nil then
            heldSpots[person.homeUniqueId] = true
        elseif person.homePosition ~= nil and self.classifiedBuildings ~= nil then
            -- A kept spot with no recorded house (a pre-F357 row) holds the
            -- building it stands at, so a newcomer is not placed in it.
            local hx, hz = person.homePosition.x, person.homePosition.z
            if NPCPersonRoster.isFiniteNumber(hx) and NPCPersonRoster.isFiniteNumber(hz) then
                for _, entries in pairs(self.classifiedBuildings) do
                    for _, entry in ipairs(entries) do
                        local dx, dz = entry.x - hx, entry.z - hz
                        if dx * dx + dz * dz <= 15 * 15 then
                            local uid = self:placeableUniqueId(entry.placeable)
                            if uid ~= nil then heldSpots[uid] = true end
                        end
                    end
                end
            end
        end
    end
    local unheld = {}
    for _, loc in ipairs(freeLocations) do
        local uid = loc.building and self:placeableUniqueId(loc.building.placeable) or nil
        if uid == nil or not heldSpots[uid] then unheld[#unheld + 1] = loc end
    end
    freeLocations = unheld

    for _, person in ipairs(candidates) do
        if liveCount >= cap then
            self:setPersonLive(person, false, NPCPersonRoster.REASON_WAITING_COUNT)
        else
            local location = self:resolvePersonHome(person, freeLocations)
            if location == nil then
                self:setPersonLive(person, false, NPCPersonRoster.REASON_WAITING_HOME)
            else
                self:assignPersonPlaces(person, location, true)
                self:setPersonLive(person, true)
                liveCount = liveCount + 1
            end
        end
    end

    -- Newcomers fill only what is still empty under the count.
    while liveCount < cap and #freeLocations > 0 do
        local location = table.remove(freeLocations, 1)
        local npc = self:createPersonAtLocation(location, NPCPersonRoster.ORIGIN_TOWN)
        if npc == nil then
            break
        end
        liveCount = liveCount + 1
        if liveCount <= 3 then
            print(string.format("NPC %d created: %s", npc.id, npc.name))
        end
    end
end

--- RSF-F357: create a durable person through the one host path: the allocator
--- issues the number, the retained roster owns the row, and the person is live
--- with a body. Returns nil (with a reason) when the allocator or the name pool
--- refuses; a place is then left empty rather than filled with a namesake.
function NPCSystem:createPersonAtLocation(location, origin)
    local npc, why = self:createNPCAtLocation(location)
    if npc == nil then
        return nil, why
    end
    npc.origin = origin or NPCPersonRoster.ORIGIN_TOWN
    npc.townCandidate = (npc.origin == NPCPersonRoster.ORIGIN_TOWN)
    self:initializeNPCData(npc, location, npc.id)
    self.people:addPerson(npc)
    self:setPersonLive(npc, true)
    return npc
end

--- RSF-F357: the live/waiting transition. Going live adds the person to the
--- activeNPCs compatibility view and gives her a body. Going waiting releases
--- her own field reservation, ends her work and vehicles, removes her body,
--- drops her from activeNPCs and pauses her durable accepted work; she stays in
--- the roster with her reason. Never used for a presence.
function NPCSystem:setPersonLive(person, live, reason)
    if type(person) ~= "table" or person.personKind ~= NPCPersonRoster.PERSON_DURABLE then return false end
    local wasLive = person.live == true
    if live then
        person.live = true
        person.waitingReason = nil
        person.isActive = true
        local present = false
        for _, npc in ipairs(self.activeNPCs) do
            if npc == person then present = true break end
        end
        if not present then
            table.insert(self.activeNPCs, person)
            self.npcCount = self.npcCount + 1
        end
        if self.entityManager ~= nil and self.entityManager.createNPCEntity ~= nil
            and person.position ~= nil and not (self.entityManager.npcEntities and self.entityManager.npcEntities[person.id]) then
            pcall(self.entityManager.createNPCEntity, self.entityManager, person)
        end
    else
        if wasLive then
            -- Release her own reservation first, then end her work and vehicles.
            if self.fieldWork ~= nil and person._fieldWorkFieldId ~= nil then
                pcall(self.fieldWork.releaseWorker, self.fieldWork, person._fieldWorkFieldId, person.id)
                person._fieldWorkFieldId = nil
            end
            person.fieldWorkPath, person.fieldWorkWaypoints, person.fieldWorkIndex, person.fieldWorkSlot = nil, nil, nil, nil
            pcall(function() self:stopNPCFieldWork(person) end)
            if person.realTractor then pcall(function() self:removeNPCTractor(person) end) end
            if person.realCar then pcall(function() self:removeNPCCar(person) end) end
            if self.entityManager ~= nil and self.entityManager.removeNPCEntity ~= nil then
                pcall(self.entityManager.removeNPCEntity, self.entityManager, person)
            end
            for i, npc in ipairs(self.activeNPCs) do
                if npc == person then
                    table.remove(self.activeNPCs, i)
                    self.npcCount = self.npcCount - 1
                    break
                end
            end
            if self.favorSystem ~= nil and self.favorSystem.pauseWorkForPerson ~= nil then
                pcall(self.favorSystem.pauseWorkForPerson, self.favorSystem, person.id)
            end
        end
        person.live = false
        person.waitingReason = reason or NPCPersonRoster.REASON_WAITING_COUNT
    end
    if self.people ~= nil then self.people:touch() end
    return true
end

--- RSF-F357: the one host-owned actionability predicate for the shared
--- mutation, AI and event boundaries: host enabled, person READY, a unique
--- validated retained durable person (the roster's own table, by number), live,
--- and never a presence. F148's separate work and owner guards still apply.
function NPCSystem:isPersonActionable(npc)
    if type(npc) ~= "table" then return false end
    if self.settings == nil or not self.settings.enabled then return false end
    local people = self.people
    if people == nil or not people:isReady() then return false end
    if npc.personKind ~= NPCPersonRoster.PERSON_DURABLE then return false end
    if not NPCPersonRoster.validId(npc.id) then return false end
    if self.isServer then
        if people:getPerson(npc.id) ~= npc then return false end
    else
        -- A client acts only on a CURRENT snapshot: while a newer one is
        -- incomplete, what is displayed is last-confirmed, not a target.
        if people:getClientSnapshotState() ~= NPCPersonRoster.SNAPSHOT_CURRENT then return false end
        if people.clientById[npc.id] == nil or people.clientById[npc.id].kind ~= NPCPersonRoster.KIND_LIVE then
            return false
        end
    end
    if not npc.live or npc.isActive == false then return false end
    return true
end

--- RSF-F357: the persistence/recovery owner's retained-person lookup, live or
--- waiting, by number only. nil plus "unproven" for a number two saved rows
--- carried; nil plus "absent" when no retained person has it.
function NPCSystem:resolveRetainedPerson(id)
    if self.people == nil then return nil, "absent" end
    return self.people:getPerson(id)
end

--- RSF-F357: a controlled teardown of the town. Releases every transient
--- reservation and scheduled person reference, clears the relationship
--- manager's session maps, removes bodies and empties the live view. The
--- high-water mark is kept for a reset (never lowered for the same saved
--- population) and dropped only when the mission ends.
function NPCSystem:teardownTown(keepHighWater)
    if self.fieldWork ~= nil then self.fieldWork.activeWorkers = {} end
    if self.scheduledNPCInteractions ~= nil then self.scheduledNPCInteractions = {} end
    if self.scheduler ~= nil and self.scheduler.scheduledNPCInteractions ~= nil then
        self.scheduler.scheduledNPCInteractions = {}
    end
    local rm = self.relationshipManager
    if rm ~= nil then
        rm.npcMoods = {}
        rm.grudges = {}
        rm.relationshipHistory = {}
        rm.dailyInteractionTracker = {}
        rm.giftTracker = {}
        rm.npcRelationships = {}
    end
    pcall(function() self:restoreAllOwnershipFlips() end)
    -- Durable accepted work pauses as neighbour_unavailable before its person
    -- leaves the town: work of a person who comes back is resumable by its
    -- owner, work of one who does not stays paused. It is never left active
    -- against nobody, to expire as failed.
    if self.favorSystem ~= nil and self.favorSystem.pauseWorkForPerson ~= nil then
        for _, npc in ipairs(self.activeNPCs) do
            if npc.personKind == NPCPersonRoster.PERSON_DURABLE then
                pcall(self.favorSystem.pauseWorkForPerson, self.favorSystem, npc.id)
            end
        end
    end
    self:clearAllNPCs()
    if self.contractorBridge ~= nil and self.contractorBridge.delete ~= nil then
        self.contractorBridge:delete()
    end
    if self.people ~= nil then
        if keepHighWater then
            self.people:reset(true)
        else
            self.people:teardownMission()
        end
    end
end

--- Set up an NPC's home position, field assignment, vehicles, AI state, and entity.
-- @param npc       NPC data table (from createNPCAtLocation)
-- @param location  Spawn location table {x, y, z, building, buildingName}
-- @param npcId     Sequential NPC index
function NPCSystem:initializeNPCData(npc, location, npcId)
    self:assignPersonPlaces(npc, location, false)

    -- Initialize relationship: random 5-35 (Hostile to Neutral range).
    -- New neighbors aren't enemies, but you haven't earned their trust yet either.
    npc.relationship = math.random(5, 35)

    -- RSF-F357: no uniqueId is minted any more. The durable number (npc.id,
    -- from the allocator) is the only identity; the old text key is migration
    -- evidence on restored rows and never a lookup key.
    npc.uniqueId = nil
end

--- RSF-F357: the places part of a person's set-up, shared by newcomers and by
--- retained people returning to the town: home spot and house (with its native
--- unique id kept as an attribute), workplace and role, nearest field, vehicles
--- and a fresh AI state. Identity and trust are not touched here.
--- @param keepRole  true for a restored person whose saved role stays
function NPCSystem:assignPersonPlaces(npc, location, keepRole)
    -- Assign properties with validation
    if location then
        npc.homePosition = {
            x = location.x or 0,
            y = location.y or 0,
            z = location.z or 0
        }
    else
        npc.homePosition = {x = 0, y = 0, z = 0}
    end

    -- Store home building reference from spawn location
    npc.homeBuilding = (location and location.building) or nil
    npc.homeBuildingName = (location and location.buildingName) or "Unknown"
    npc.ownerFarmId = (location and location.ownerFarmId) or (FarmManager.SPECTATOR_FARM_ID or 15)
    local placeable = location and location.building and location.building.placeable or nil
    npc.homeUniqueId = self:placeableUniqueId(placeable)

    -- Assign workplace and role based on nearest classified building
    if not (keepRole and npc.role ~= nil) then
        npc.role = "farmer"  -- default role
    end
    npc.workplaceBuilding = nil

    if self.classifiedBuildings and location then
        local locX = location.x or 0
        local locZ = location.z or 0
        local bestDist = math.huge
        local bestEntry = nil
        local bestCategory = nil

        -- Search all non-residential categories to find the nearest workplace
        local workCategories = {"shop", "production", "farm_storage", "animal", "workshop", "greenhouse", "utility"}
        for _, cat in ipairs(workCategories) do
            for _, entry in ipairs(self.classifiedBuildings[cat] or {}) do
                local dx = entry.x - locX
                local dz = entry.z - locZ
                local dist = math.sqrt(dx * dx + dz * dz)
                if dist < bestDist then
                    bestDist = dist
                    bestEntry = entry
                    bestCategory = cat
                end
            end
        end

        if bestEntry then
            npc.workplaceBuilding = bestEntry

            if not (keepRole and npc.role ~= nil) then
                -- Assign role based on workplace category
                if bestCategory == "shop" then
                    npc.role = "shopkeeper"
                elseif bestCategory == "production" then
                    npc.role = "worker"
                elseif bestCategory == "farm_storage" or bestCategory == "animal" then
                    npc.role = "farmhand"
                elseif bestCategory == "workshop" then
                    npc.role = "worker"
                elseif bestCategory == "greenhouse" then
                    npc.role = "farmhand"
                elseif bestCategory == "utility" then
                    npc.role = "worker"
                else
                    npc.role = "farmer"
                end
            end

            if self.settings.debugMode then
                print(string.format("[NPC Favor] NPC %s assigned role '%s' (nearest %s: %s at %.0fm)",
                    npc.name or "?", npc.role, bestCategory, bestEntry.name or "?", bestDist))
            end
        end
    end

    -- Guard against nil location for field lookup
    local locX = (location and location.x) or 0
    local locZ = (location and location.z) or 0
    npc.assignedField = self:findNearestField(locX, locZ, npc.id)
    npc.assignedVehicles = self:generateNPCVehicles(npc.id)
    
    -- Initialize AI state
    npc.aiState = "idle"
    npc.currentAction = "idle"
    npc.path = nil
end

--- Find spawn locations by enumerating non-player-owned placeables.
-- Filters out fences, deleted objects, and player-owned buildings.
-- NPCs are distributed round-robin across buildings with 3-8m offsets.
-- Falls back to terrain center if no buildings are found.
-- @return table  Array of location tables {x, y, z, building, buildingName, ...}
function NPCSystem:findNPCSpawnLocations()
    local locations = {}
    local playerFarmId = 1 -- Default player farm

    if g_currentMission and g_currentMission.getFarmId then
        playerFarmId = g_currentMission:getFarmId()
    end

    -- Prefer residential buildings from classified data, then fall back to others
    local buildings = {}

    if self.classifiedBuildings then
        -- First: add all non-player residential buildings
        for _, entry in ipairs(self.classifiedBuildings.residential or {}) do
            if entry.ownerFarmId ~= playerFarmId then
                table.insert(buildings, {
                    x = entry.x, y = entry.y, z = entry.z,
                    placeable = entry.placeable,
                    ownerFarmId = entry.ownerFarmId,
                    name = entry.name,
                    category = entry.category,
                    isResidential = true
                })
            end
        end

        if self.settings.debugMode then
            print(string.format("[NPC Favor] Found %d non-player residential buildings", #buildings))
        end

        -- If not enough residential buildings, also pull from other categories
        if #buildings < self.settings.maxNPCs then
            -- Add 'other' category buildings as secondary homes
            for _, entry in ipairs(self.classifiedBuildings.other or {}) do
                if entry.ownerFarmId ~= playerFarmId then
                    table.insert(buildings, {
                        x = entry.x, y = entry.y, z = entry.z,
                        placeable = entry.placeable,
                        ownerFarmId = entry.ownerFarmId,
                        name = entry.name,
                        category = entry.category,
                        isResidential = false
                    })
                end
            end
        end

        -- Still not enough? Pull from all remaining non-player categories
        if #buildings < self.settings.maxNPCs then
            local fallbackCategories = {"shop", "production", "workshop", "farm_storage", "animal", "greenhouse", "utility"}
            for _, cat in ipairs(fallbackCategories) do
                for _, entry in ipairs(self.classifiedBuildings[cat] or {}) do
                    if entry.ownerFarmId ~= playerFarmId then
                        table.insert(buildings, {
                            x = entry.x, y = entry.y, z = entry.z,
                            placeable = entry.placeable,
                            ownerFarmId = entry.ownerFarmId,
                            name = entry.name,
                            category = entry.category,
                            isResidential = false
                        })
                    end
                end
            end
        end
    else
        -- Fallback: classifyBuildings not yet run, iterate placeables directly
        if g_currentMission and g_currentMission.placeableSystem then
            local placeables = g_currentMission.placeableSystem.placeables
            if not placeables and g_currentMission.placeableSystem.getPlaceables then
                placeables = g_currentMission.placeableSystem:getPlaceables()
            end

            for _, placeable in pairs(placeables or {}) do
                if not placeable.markedForDeletion and not placeable.isDeleted then
                    local typeName = placeable.typeName or ""
                    if typeName ~= "newFence" and typeName ~= "fence" then
                        local isPlayerOwned = (placeable.ownerFarmId == playerFarmId)
                        if not isPlayerOwned and placeable.rootNode then
                            local ok, x, y, z = pcall(getWorldTranslation, placeable.rootNode)
                            if ok and x then
                                table.insert(buildings, {
                                    x = x, y = y, z = z,
                                    placeable = placeable,
                                    ownerFarmId = placeable.ownerFarmId or 0,
                                    name = (placeable.getName and placeable:getName()) or "Building",
                                    category = "other",
                                    isResidential = false
                                })
                            end
                        end
                    end
                end
            end
        end
    end

    if self.settings.debugMode then
        print(string.format("[NPC Favor] Found %d non-player buildings for NPC spawning", #buildings))
    end

    -- Fallback: if no buildings found, use terrain center
    if #buildings == 0 then
        local cx = (g_currentMission and g_currentMission.terrainSize or 2048) / 2
        table.insert(buildings, { x = cx, y = 0, z = cx, placeable = nil, name = "MapCenter" })
    end

    -- Assign NPCs to buildings (round-robin if more NPCs than buildings)
    local neededLocations = self.settings.maxNPCs
    for i = 1, neededLocations do
        local building = buildings[((i - 1) % #buildings) + 1]
        -- Offset each NPC slightly from the building center (3-8m)
        local angle = (i / neededLocations) * math.pi * 2
        local offset = 3 + math.random() * 5
        local spawnX = building.x + math.cos(angle) * offset
        local spawnZ = building.z + math.sin(angle) * offset

        table.insert(locations, {
            x = spawnX,
            y = 0,
            z = spawnZ,
            building = building,
            buildingName = building.name,
            ownerFarmId = building.ownerFarmId or 0,
            isPredefined = true,
            isResidential = building.isResidential or false,
            category = building.category or "other"
        })
    end

    -- Validate terrain heights
    if g_currentMission and g_currentMission.terrainRootNode then
        for _, loc in ipairs(locations) do
            local success, terrainHeight = pcall(getTerrainHeightAtWorldPos,
                g_currentMission.terrainRootNode, loc.x, 0, loc.z)
            if success and terrainHeight then
                loc.y = terrainHeight + 0.05
            end
        end
    end

    return locations
end

--- Create an NPC data table at a given location with randomized properties.
-- Personality modifiers affect movementSpeed and AI behavior weights.
-- @param location  Location table {x, y, z}
-- @return table    NPC data table, or nil on error
function NPCSystem:createNPCAtLocation(location)
    if not location then
        print("[NPC Favor] ERROR: No location provided for NPC creation")
        return nil
    end
    
    -- Determine gender: alternate male/female based on NPC count for balanced distribution
    local npcCount = #self.activeNPCs
    local isFemale = (npcCount % 2 == 0)
    -- Appearance seed: use NPC count + location hash for variety, avoid math.randomseed corruption
    local locHash = math.floor(math.abs((location and location.x or 0) * 7 + (location and location.z or 0) * 13)) % 1000
    local appearanceSeed = (npcCount * 137 + locHash) % 1000 + 1

    -- RSF-F357: the durable number comes from the allocator (checked for
    -- exhaustion before it increments) and the name from the pool that skips
    -- every retained person's name. Either refusal leaves the place empty.
    local name = self.config.getNPCName(isFemale)
    if name == nil then
        if not self.people.namesExhaustedLogged then
            self.people.namesExhaustedLogged = true
            print("[NPC Favor] No unused name is left for a new neighbour; a place stays empty")
        end
        return nil, NPCPersonRoster.REASON_NAMES_EXHAUSTED
    end
    local id, why = self.people:allocateId()
    if id == nil then
        return nil, why
    end

    local npc = {
        id = id,
        name = name,
        isFemale = isFemale,
        age = math.random(25, 65),
        personality = self.config.getRandomPersonality(),
        
        -- Position with validation
        position = {
            x = location.x or 0,
            y = location.y or 0,
            z = location.z or 0
        },
        rotation = {x = 0, y = math.random() * math.pi * 2, z = 0},
        
        -- State
        isActive = true,
        currentAction = "idle",
        currentTask = nil,
        currentVehicle = nil,
        targetPosition = nil,
        canInteract = false,
        interactionDistance = 999,
        
        -- Properties
        homePosition = location,
        assignedField = nil,
        assignedVehicles = {},
        
        -- Stats (random 5-35: mix of Hostile/Unfriendly/Neutral)
        relationship = math.random(5, 35),
        favorCooldown = 0,
        lastInteractionTime = 0,
        totalFavorsCompleted = 0,
        totalFavorsFailed = 0,
        
        -- Visual
        model = self.config.getRandomNPCModel(),
        clothing = self.config.getRandomClothing(),
        appearanceSeed = appearanceSeed,
        
        -- Visual variation
        heightScale = 0.95 + math.random() * 0.1,  -- 0.95-1.05 height variation

        -- AI
        aiState = "idle",
        path = nil,
        movementSpeed = 1.0, -- base speed, overridden by personality below
        aiPersonalityModifiers = {
            workEthic = 1.0,
            sociability = 1.0,
            generosity = 1.0,
            punctuality = 1.0
        },
        
        -- Performance
        lastUpdateTime = 0,
        updatePriority = 1,

        -- Memory: recent encounters (max 5)
        encounters = {},

        -- Greeting state
        lastGreetingTime = 0,
        greetingText = nil,
        greetingTimer = 0,

        -- Vehicle dodge state
        dodgeTimer = 0,

        -- Needs system (0 = satisfied, 100 = desperate)
        needs = {
            energy = 20,            -- rises while awake, drops while sleeping
            social = 30,            -- rises while alone, drops while socializing
            hunger = 10,            -- rises over time, drops during meal slots
            workSatisfaction = 50,  -- rises from working, drops from idle
        },
        mood = "neutral",           -- derived from needs: happy/neutral/stressed/tired

        -- 4i: Special day events
        birthdayMonth = math.random(1, 12),
        birthdayDay = math.random(1, 28),

        -- Persistence
        uniqueId = nil,
        saveData = {},
        entityId = nil,

        -- RSF-F357 identity facts (a durable person of the town, not yet live)
        personKind = NPCPersonRoster.PERSON_DURABLE,
        origin = NPCPersonRoster.ORIGIN_TOWN,
        providerToken = nil,
        homeUniqueId = nil,
        live = false,
        waitingReason = nil,
        legacy = false,
        townCandidate = true
    }
    
    -- Apply personality-based modifiers
    if npc.personality == "hardworking" then
        npc.aiPersonalityModifiers.workEthic = 1.5
        npc.aiPersonalityModifiers.punctuality = 1.3
    elseif npc.personality == "lazy" then
        npc.aiPersonalityModifiers.workEthic = 0.5
        npc.aiPersonalityModifiers.punctuality = 0.7
    elseif npc.personality == "social" then
        npc.aiPersonalityModifiers.sociability = 1.5
        npc.aiPersonalityModifiers.workEthic = 0.8
    elseif npc.personality == "generous" then
        npc.aiPersonalityModifiers.generosity = 1.5
    elseif npc.personality == "grumpy" then
        npc.aiPersonalityModifiers.sociability = 0.3
        npc.aiPersonalityModifiers.generosity = 0.5
    end
    
    -- Personality-specific movement speed ranges (observable differentiation)
    local speedRanges = {
        hardworking = {1.4, 1.6},   -- brisk, purposeful
        lazy        = {0.7, 0.85},  -- dawdling, unhurried
        social      = {1.0, 1.2},   -- normal, conversational pace
        grumpy      = {1.1, 1.3},   -- impatient, quick
        generous    = {0.9, 1.1},   -- relaxed, approachable
    }
    local range = speedRanges[npc.personality] or {0.9, 1.2}
    npc.movementSpeed = range[1] + math.random() * (range[2] - range[1])
    
    return npc
end

--- Find the nearest field to a world position using g_fieldManager.
-- The field centre is the engine's label point (posX/posZ), else the root node.
-- @param x      World X position
-- @param z      World Z position
-- @param npcId  NPC ID (for debug logging)
-- @return table  {id, center={x,y,z}, size} or nil if no fields found
--- True when this farmland belongs to a human player farm.
-- Unsolicited ambient NPC fieldwork must never target player land (Wizard eyes-on
-- 2026-08-07, George ENGINE ACK). Unowned (NO_OWNER_FARM_ID 0) and NPC-held land
-- stay eligible. Fails safe: if ownership cannot be read we return false rather
-- than silently starving every NPC of fields.
-- @param farmlandId  farmland id (field.farmlandId)
-- @return boolean    true if a player farm owns it
function NPCSystem:isPlayerOwnedFarmland(farmlandId)
    if not farmlandId or farmlandId == 0 then return false end
    if not g_farmlandManager then return false end

    local owner
    pcall(function() owner = g_farmlandManager:getFarmlandOwner(farmlandId) end)

    -- Land this mod itself borrowed for an NPC job currently reads as the player's
    -- farm. Judge those by the ORIGINAL owner we stashed, not the borrowed id, or we
    -- would abort our own legitimate job on NPC/unowned land.
    if self._ownershipFlips and self._ownershipFlips[farmlandId] ~= nil then
        owner = self._ownershipFlips[farmlandId]
    end

    if owner == nil or owner == 0 then return false end

    local localFarmId = (g_currentMission and g_currentMission.getFarmId and g_currentMission:getFarmId())
        or (FarmManager and FarmManager.SINGLEPLAYER_FARM_ID) or 1
    if owner == localFarmId then return true end

    -- [RSF-F206] hole two. This read used to be `farm.users or farm.userIds`, and
    -- native Farm carries NEITHER: it has players, userIdToPlayer, uniqueUserIdToPlayer
    -- and activeUsers (Farm.lua:186-189). Both reads were nil, so in multiplayer every
    -- farm except the local one read as not player owned and every other player's land
    -- was ambient-work eligible. On a dedicated server there is no local farm to catch
    -- it one line earlier either.
    -- Membership is also the wrong test even with the right field names: native saves
    -- prune the players list at 150 entries and 30 days offline, and a connected client
    -- rebuilds `players` from a stream carrying only activeUsers, so a real farm can
    -- legitimately present an empty list. Arissani's ruling 2026-09-14: any currently
    -- resolvable farm that is not spectator, guided tour or invalid is player land,
    -- whatever its membership. NPCFarmIdentity already owns exactly that test and the
    -- three excluded ids; no second copy is made here.
    if NPCFarmIdentity.isOrdinaryFarmId(owner) then return true end

    return false
end

--- Position variant of isPlayerOwnedFarmland, for places that only have a world
-- coordinate (e.g. the synthetic fallback field, which carries farmlandId 0 and would
-- otherwise read as unowned no matter where it was dropped).
-- @return boolean true if a player farm owns the parcel under x/z
function NPCSystem:isPlayerOwnedAtPosition(x, z)
    if not x or not z or not g_farmlandManager then return false end
    local fid
    pcall(function() fid = g_farmlandManager:getFarmlandIdAtWorldPosition(x, z) end)
    if not fid then return false end
    return self:isPlayerOwnedFarmland(fid)
end

-- =========================================================
-- [RSF-F206] Ambient land admission
-- =========================================================
-- The two helpers above KEEP their boolean signatures and their two existing callers
-- (the eviction sweep and the synthetic mint) unchanged: they are the only code in the
-- mod that already got this question right, and changing them is risk with no return.
-- Everything that has to tell "denied" from "could not ask" comes through here instead,
-- and nothing calls both for the same decision.

--- Typed admission for a world coordinate, carrying this mod's borrow stash.
-- @return string status, number|nil farmlandId
function NPCSystem:admitPosition(x, z)
    return NPCLandAdmission.classifyPosition(x, z, self._ownershipFlips)
end

--- Typed admission for a known parcel id (the assignment producer holds ids, not
--- coordinates).
-- @return string status
function NPCSystem:admitFarmlandId(farmlandId)
    -- Second return: the reason (for example "MISSION", a short-term refusal).
    return NPCLandAdmission.classifyFarmlandId(farmlandId, self._ownershipFlips)
end

--- Typed admission for an assignment RECORD, which is what every door holds.
-- A synthetic record is exempt from the parcel ORDER and is still judged by POSITION:
-- it answers ALLOW or DENY_PLAYER and nothing else, so sample-zero ground keeps working
-- and the farmer's ground is still refused exactly as the sweep refuses it. A real
-- record goes through the full order at its centre.
-- @return string status
function NPCSystem:admitFieldRecord(record)
    if type(record) ~= "table" then return NPCLandAdmission.INVALID end

    local center = record.center
    if type(center) ~= "table" then return NPCLandAdmission.INVALID end

    if NPCLandAdmission.isSyntheticRecord(record) then
        return NPCLandAdmission.classifySynthetic(center.x, center.z, self._ownershipFlips)
    end

    local status = self:admitPosition(center.x, center.z)
    return status
end

--- True when a record is currently admissible. The one test every door makes.
function NPCSystem:isFieldRecordAdmitted(record)
    return self:admitFieldRecord(record) == NPCLandAdmission.ALLOW
end

--- The record a work door is about to act on. Every door in the call graph already
--- picks its target this way; naming it once keeps admission and action on the SAME
--- record, which is what "only the actual selected target is checked and acted on"
--- requires.
function NPCSystem:_workTargetRecord(npc)
    if npc == nil then return nil end
    if npc.assignedField ~= nil then return npc.assignedField end
    if type(npc.assignedFields) == "table" then return npc.assignedFields[1] end
    return nil
end

--- Admit the record a door is about to act on.
-- @return string status, table|nil record
function NPCSystem:admitWorkTarget(npc)
    local record = self:_workTargetRecord(npc)
    if record == nil then return NPCLandAdmission.UNAVAILABLE, nil end
    return self:admitFieldRecord(record), record
end

--- Log a refusal. This repair is deliberately SILENT to the player: the four statuses
--- live here and no string in this mod means "the ground was refused". A player-facing
--- caption is registered separately as its own work.
function NPCSystem:_logLandRefusal(npc, where, status)
    if not self.settings or not self.settings.debugMode then return end
    print(string.format("[NPC Favor] %s: land refused at %s (%s)",
        (npc and npc.name) or "?", tostring(where), tostring(status)))
end

--- True while the NPC still holds ANY parcel across the three slots.
function NPCSystem:_holdsAnyParcel(npc)
    if npc.assignedFarmland ~= nil then return true end
    if type(npc.assignedFields) == "table" and #npc.assignedFields > 0 then return true end
    if type(npc.assignedField) == "table" and npc.assignedField.farmlandId ~= nil then return true end
    return false
end

--- [RSF-F206] item 7. Clear PER DENIED PARCEL, never wholesale, matching on
--- `farmlandId` and on nothing else. Position is not a match key and `fieldId` is not
--- a parcel. Records belonging to a DIFFERENT parcel the same NPC legitimately holds
--- are left exactly as they are: the producer's wrap-around deliberately allows several
--- farmlands onto one NPC, so a wholesale clear would strip ground that is still that
--- neighbour's and empty a field count the farmer can see.
--- A synthetic record carries no `farmlandId` and is therefore never matched here,
--- which is correct: it is cleared by the eviction sweep on position, not by a parcel
--- denial.
function NPCSystem:clearDeniedParcel(npc, farmlandId)
    if npc == nil or farmlandId == nil then return false end
    local cleared = false

    if type(npc.assignedField) == "table" and npc.assignedField.farmlandId == farmlandId then
        npc.assignedField = nil
        npc._fieldRetryAge = 0
        cleared = true
    end

    if type(npc.assignedFields) == "table" then
        local kept = {}
        for _, entry in ipairs(npc.assignedFields) do
            if type(entry) == "table" and entry.farmlandId == farmlandId then
                cleared = true
            else
                kept[#kept + 1] = entry
            end
        end
        if cleared then npc.assignedFields = kept end
    end

    if type(npc.assignedFarmland) == "table" and npc.assignedFarmland.farmlandId == farmlandId then
        npc.assignedFarmland = nil
        cleared = true
    end

    -- farmName goes with the LAST parcel. It is generated and never assigned nil
    -- anywhere in the mod, so without this the farmer opens the list and reads
    -- "Works at Smith Farm" beside a field count of zero.
    if cleared and not self:_holdsAnyParcel(npc) then
        npc.farmName = nil
    end

    return cleared
end

--- [RSF-F206] item 7. Ask CURRENT admission for every DISTINCT parcel this NPC holds
--- and clear per parcel on anything but ALLOW.
--- assignFarmlands runs once, nothing subscribes to the native owner-changed message,
--- and the eviction sweep clears only `assignedField`. So a parcel that classified
--- ALLOW at start of session and is bought by the farmer an hour later keeps its
--- `assignedFarmland` row and keeps driving the daily treatment. This is the smallest
--- correct close: no message subscription, no new registry, no re-run of the producer.
--- It asks about EVERY parcel because an NPC that wrapped around carries fields from a
--- parcel its `assignedFarmland` no longer names.
--- @return number  how many parcels were denied and cleared
function NPCSystem:reviewLandAdmission(npc)
    if npc == nil then return 0 end

    local seen, parcels = {}, {}
    local function note(id)
        if id ~= nil and not seen[id] then
            seen[id] = true
            parcels[#parcels + 1] = id
        end
    end

    if type(npc.assignedFarmland) == "table" then note(npc.assignedFarmland.farmlandId) end
    if type(npc.assignedFields) == "table" then
        for _, entry in ipairs(npc.assignedFields) do
            if type(entry) == "table" then note(entry.farmlandId) end
        end
    end
    if type(npc.assignedField) == "table" then note(npc.assignedField.farmlandId) end

    local denied = 0
    for _, farmlandId in ipairs(parcels) do
        local status, reason = self:admitFarmlandId(farmlandId)
        -- A contract on the parcel (MISSION) is a refusal for today only: keep the
        -- parcel assigned. The producer runs once a session and never gives a parcel
        -- back, so clearing it here would strip the neighbour's field for good.
        if status ~= NPCLandAdmission.ALLOW and reason ~= "MISSION" then
            if self:clearDeniedParcel(npc, farmlandId) then
                denied = denied + 1
            end
        end
    end

    return denied
end

--- [RSF-F206] item 7. A terminal land refusal LEAVES THE WORKING STATE and releases
--- the reservation it took. Two existing calls, in the combination the mod's own
--- recovery already uses at the work-timer break, and nothing hand-rolled.
--- stopNPCFieldWork does NOT call setState and does not clear fieldWorkPath, so an NPC
--- refused without this keeps aiState WORKING with its waypoints intact and KEEPS
--- WALKING THE ROWS on foot for the rest of the work timer (180 to 600 seconds): from
--- the tractor seat the machine vanishes and the person stays.
--- IDLE, not RESTING and not goHome, because IDLE is what every existing recovery uses
--- when work ends without the day ending, and a refused neighbour should re-decide
--- rather than be sent home.
function NPCSystem:endAttemptOnLandRefusal(npc, where, status)
    if npc == nil then return end
    self:_logLandRefusal(npc, where, status)

    local ai = self.aiSystem
    if ai == nil then return end

    -- Release first, then leave the state, matching the work-timer break's order.
    -- The helper is idempotent, so calling it on a path that already released is safe
    -- and failing to call it is not.
    if type(ai._releaseFieldWorkSlot) == "function" then
        pcall(function() ai:_releaseFieldWorkSlot(npc) end)
    end
    if type(ai.setState) == "function" and ai.STATES ~= nil then
        pcall(function() ai:setState(npc, ai.STATES.IDLE) end)
    end
end

--- The field's area in square metres from the engine's own Field: hectares
--- (Field.lua:20, set at map load :60, read through Field:getAreaHa :138, the same
--- member the engine's mission sizes read) times ten thousand; nil when the field
--- carries no finite positive area, so a consumer falls back to its own default
--- rather than to a one-metre plot.
---
--- Native Field carries NO `fieldArea` table (Field.new, :12-30: posX, posZ, areaHa,
--- polygonPoints, rootNode, angle). The old read `field.fieldArea.fieldArea` was nil
--- on every field, every field became one square metre, NPCFieldWork clamped that to
--- a 20 m square around the label point, and a tractor drew three short rows in a
--- loop that crossed itself: the figure of 8 of PLAYER-REPORTS row 93.
function NPCSystem.fieldAreaSqm(field)
    if type(field) ~= "table" then return nil end
    local ha = nil
    if type(field.getAreaHa) == "function" then
        local ok, v = pcall(field.getAreaHa, field)
        if ok then ha = v end
    end
    if ha == nil then ha = field.areaHa end
    if type(ha) ~= "number" or ha ~= ha or ha == math.huge or ha <= 0 then return nil end
    return ha * 10000
end

--- The field's polygon extent in world space (Field:getPolygonPoints, Field.lua:167;
--- world positions read as the engine reads them, MathUtil.lua:825-830): the bounding
--- box and the vertices themselves, so a work square can be clipped to the field and
--- its rows kept on it. nil when fewer than three points can be placed.
function NPCSystem.fieldExtent(field)
    if type(field) ~= "table" or type(field.getPolygonPoints) ~= "function" then return nil end
    local ok, points = pcall(field.getPolygonPoints, field)
    if not ok or type(points) ~= "table" then return nil end
    local polygon, minX, maxX, minZ, maxZ = {}, nil, nil, nil, nil
    for _, node in ipairs(points) do
        local okT, px, _, pz = pcall(getWorldTranslation, node)
        if okT and type(px) == "number" and type(pz) == "number" and px == px and pz == pz then
            polygon[#polygon + 1] = { x = px, z = pz }
            if minX == nil or px < minX then minX = px end
            if maxX == nil or px > maxX then maxX = px end
            if minZ == nil or pz < minZ then minZ = pz end
            if maxZ == nil or pz > maxZ then maxZ = pz end
        end
    end
    if #polygon < 3 then return nil end
    return { minX = minX, maxX = maxX, minZ = minZ, maxZ = maxZ, polygon = polygon }
end

function NPCSystem:findNearestField(x, z, npcId)
    if not g_fieldManager or not g_fieldManager.fields then
        return nil
    end

    local nearest = nil
    local nearestDist = math.huge

    for _, field in pairs(g_fieldManager.fields) do
        -- [RSF-F206] hole one. This gate used to be
        --     self:isPlayerOwnedFarmland(field.farmlandId)
        -- and native Field carries NO `farmlandId`: it carries `self.farmland`, a
        -- reference to the Farmland object stitched to it by FieldManager at map load.
        -- The argument was nil on every native field, the guard returned false, every
        -- field was eligible, and the record then stamped `id = field.farmlandId or 0`
        -- so the same zero satisfied every later gate too. Admission is now resolved
        -- from the field's own CENTRE through the native manager, which is the read the
        -- eviction sweep has always used and the selector never did.

        -- The field's centre: the engine's label point (Field.lua:61-63), else its
        -- root node. Native Field has no `fieldArea` table; the read of one that used
        -- to come first here was dead on every field.
        local cx, cz = nil, nil

        if field.posX and field.posZ then
            cx = field.posX
            cz = field.posZ
        elseif field.rootNode then
            local ok, fx, _, fz = pcall(getWorldTranslation, field.rootNode)
            if ok and fx then
                cx = fx
                cz = fz
            end
        end

        -- A missing centre is a REJECTION, not world origin: a record centred on 0,0
        -- is a claim about ground nobody chose.
        if cx and cz then
            local status, parcelId = self:admitPosition(cx, cz)
            if status == NPCLandAdmission.ALLOW then
                local dx = cx - x
                local dz = cz - z
                local dist = math.sqrt(dx * dx + dz * dz)
                if dist < nearestDist then
                    nearestDist = dist
                    -- [RSF-F206] item 8: `farmlandId` is the canonical parcel key every
                    -- new test uses, and `id` is RETAINED carrying the same value as a
                    -- compatibility alias so the existing work-start guards and
                    -- NPCFieldWork's reservation key keep working unchanged.
                    local recordParcel = parcelId or NPCLandAdmission.fieldParcelId(field)
                    nearest = {
                        farmlandId = recordParcel,
                        id = recordParcel,
                        center = { x = cx, y = 0, z = cz },
                        -- Square metres from the engine's hectares, nil when unknown
                        -- (consumers keep their defaults); the polygon extent so the
                        -- work square and its rows stay on the field.
                        size = NPCSystem.fieldAreaSqm(field),
                        extent = NPCSystem.fieldExtent(field),
                    }
                end
            end
        end
    end

    -- Enhance with crop/growth state info when available
    if nearest then
        nearest.cropInfo = nil
        for _, field in pairs(g_fieldManager.fields) do
            -- [RSF-F206] hole one again: resolve the field's parcel through the nested
            -- Farmland object, not the flat member native Field does not carry.
            local fid = NPCLandAdmission.fieldParcelId(field)
            if fid ~= nil and fid == nearest.farmlandId then
                local cropInfo = {}
                -- Try to read fruit type
                pcall(function()
                    if field.fruitType then
                        cropInfo.fruitType = field.fruitType
                    elseif field.currentFruit then
                        cropInfo.fruitType = field.currentFruit
                    end
                end)
                -- Try to read growth state
                pcall(function()
                    if field.growthState then
                        cropInfo.growthState = field.growthState
                    elseif field.fieldState then
                        cropInfo.growthState = field.fieldState
                    end
                end)
                if cropInfo.fruitType or cropInfo.growthState then
                    nearest.cropInfo = cropInfo
                end
                break
            end
        end
    end

    if nearest and self.settings.debugMode then
        local cropStr = ""
        if nearest.cropInfo then
            cropStr = string.format(" crop=%s growth=%s",
                tostring(nearest.cropInfo.fruitType or "?"),
                tostring(nearest.cropInfo.growthState or "?"))
        end
        print(string.format("[NPC Favor] Field #%d found for NPC %d at dist %.0fm%s",
            nearest.id, npcId or 0, nearestDist, cropStr))
    end

    return nearest
end

function NPCSystem:generateNPCVehicles(npcId)
    local vehicles = {}
    
    -- Each NPC gets 1 vehicle for now
    table.insert(vehicles, {
        type = "tractor",
        color = {r = 0.2, g = 0.6, b = 1.0},
        isAvailable = true,
        currentTask = nil,
        position = nil,
        fuelLevel = 100,
        condition = 100
    })
    
    return vehicles
end

--- Generate a farm name from an NPC's name.
-- Extracts last name and appends " Farm".
-- Special case: "Old MacDonald" -> "MacDonald Farm"
-- @param npc  NPC data table with .name field
-- @return string  Farm name (e.g., "Henderson Farm")
function NPCSystem:generateFarmName(npc)
    if not npc or not npc.name then
        return "Unknown Farm"
    end

    local name = npc.name

    -- Split name into words
    local words = {}
    for word in name:gmatch("%S+") do
        table.insert(words, word)
    end

    if #words == 0 then
        return "Unknown Farm"
    end

    -- Extract last name (last word), skipping common prefixes/titles
    local lastName = words[#words]

    -- Strip common title prefixes like "Mrs.", "Mr.", "Dr." if they are the last word
    -- (shouldn't happen, but be safe)
    local titlePrefixes = { "Mr.", "Mrs.", "Ms.", "Dr.", "Prof.", "Old", "Young", "Farmer" }
    if #words == 1 then
        -- Single word name: check if it's a title, if so use it anyway
        for _, prefix in ipairs(titlePrefixes) do
            if lastName == prefix then
                return name .. " Farm"
            end
        end
    end

    -- Store on NPC and return
    local farmName = lastName .. " Farm"
    npc.farmName = farmName
    return farmName
end

--- Assign farmlands to NPC farmers using g_farmlandManager.
-- Uses proximity-based matching: farmers get farmlands nearest their homes.
-- Also finds fields belonging to each farmland and stores them on the NPC.
-- Called after NPC creation in initializeNPCs().
function NPCSystem:assignFarmlands()
    -- Guard: need both farmland manager and field manager
    local hasFarmlandManager = false
    local farmlands = nil

    pcall(function()
        if g_farmlandManager then
            if g_farmlandManager.getFarmlands then
                farmlands = g_farmlandManager:getFarmlands()
            elseif g_farmlandManager.farmlands then
                farmlands = g_farmlandManager.farmlands
            end
            if farmlands then
                hasFarmlandManager = true
            end
        end
    end)

    if not hasFarmlandManager or not farmlands then
        if self.settings.debugMode then
            print("[NPC Favor] assignFarmlands: g_farmlandManager not available, skipping")
        end
        return
    end

    -- Collect farmer NPCs (role == "farmer" or "farmhand")
    local farmerNPCs = {}
    for _, npc in ipairs(self.activeNPCs) do
        if npc.isActive and (npc.role == "farmer" or npc.role == "farmhand") then
            table.insert(farmerNPCs, npc)
        end
    end

    if #farmerNPCs == 0 then
        if self.settings.debugMode then
            print("[NPC Favor] assignFarmlands: no farmer NPCs found, skipping")
        end
        return
    end

    -- Collect assignable farmlands (unowned or NPC-owned)
    local assignableFarmlands = {}
    for _, farmland in pairs(farmlands) do
        local farmlandId = nil
        local farmlandName = "Farmland"

        pcall(function()
            farmlandId = farmland.id or farmland.farmlandId
            if farmland.getName then
                farmlandName = farmland:getName()
            elseif farmland.name then
                farmlandName = farmland.name
            end
        end)

        if farmlandId then
            -- [RSF-F206] hole three. This used to classify off `farmland.ownerFarmId`
            -- and `farmland.isNPCOwned`, and native Farmland carries NEITHER: owner
            -- truth does not live on the instance at all, it lives in the manager's own
            -- farmlandMapping (FarmlandManager:getFarmlandOwner). Both reads were nil,
            -- the owner defaulted to zero, and EVERY native farmland classified
            -- assignable. This producer runs once and nothing rewrites its output, so a
            -- wrong classification here was permanent for the session.
            -- A parcel that does not classify ALLOW is never written into
            -- assignedFarmland or assignedFields at all.
            -- A contract on the parcel (MISSION) is a refusal for today only, so the
            -- producer (which runs once a session) still assigns the parcel.
            local admitStatus, admitReason = self:admitFarmlandId(farmlandId)
            if admitStatus == NPCLandAdmission.ALLOW or admitReason == "MISSION" then
                table.insert(assignableFarmlands, {
                    farmlandId = farmlandId,
                    name = farmlandName or ("Farmland #" .. tostring(farmlandId)),
                    farmland = farmland
                })
            end
        end
    end

    if self.settings.debugMode then
        print(string.format("[NPC Favor] assignFarmlands: %d assignable farmlands, %d farmer NPCs",
            #assignableFarmlands, #farmerNPCs))
    end

    if #assignableFarmlands == 0 then
        -- Generate farm names even without farmland assignments
        for _, npc in ipairs(farmerNPCs) do
            self:generateFarmName(npc)
        end
        return
    end

    -- Compute farmland centroids from their fields for distance matching
    local farmlandCentroids = {}
    for _, farmlandEntry in ipairs(assignableFarmlands) do
        local cx, cz, fieldCount = 0, 0, 0
        pcall(function()
            if g_fieldManager and g_fieldManager.fields then
                for _, field in pairs(g_fieldManager.fields) do
                    local fieldFarmlandId = nil
                    if field.farmland and field.farmland.id then
                        fieldFarmlandId = field.farmland.id
                    elseif field.farmlandId then
                        fieldFarmlandId = field.farmlandId
                    end
                    if fieldFarmlandId and fieldFarmlandId == farmlandEntry.farmlandId then
                        local fx, fz = nil, nil
                        if field.posX and field.posZ then
                            fx = field.posX
                            fz = field.posZ
                        elseif field.rootNode then
                            local ok2, rx, _, rz = pcall(getWorldTranslation, field.rootNode)
                            if ok2 and rx then fx = rx; fz = rz end
                        end
                        if fx and fz then
                            cx = cx + fx
                            cz = cz + fz
                            fieldCount = fieldCount + 1
                        end
                    end
                end
            end
        end)
        if fieldCount > 0 then
            farmlandCentroids[farmlandEntry.farmlandId] = { x = cx / fieldCount, z = cz / fieldCount }
        else
            -- Try farmland's own position as fallback
            local fl = farmlandEntry.farmland
            if fl and fl.posX and fl.posZ then
                farmlandCentroids[farmlandEntry.farmlandId] = { x = fl.posX, z = fl.posZ }
            end
        end
    end

    -- Proximity-based greedy nearest-first assignment:
    -- For each farmland, find the closest unassigned farmer NPC
    local assignedNPCIds = {}

    for _, farmlandEntry in ipairs(assignableFarmlands) do
        local centroid = farmlandCentroids[farmlandEntry.farmlandId]
        local bestNPC = nil
        local bestDist = math.huge

        if centroid then
            for _, npc in ipairs(farmerNPCs) do
                if not assignedNPCIds[npc.id] and npc.homePosition then
                    local dx = npc.homePosition.x - centroid.x
                    local dz = npc.homePosition.z - centroid.z
                    local dist = math.sqrt(dx * dx + dz * dz)
                    if dist < bestDist then
                        bestDist = dist
                        bestNPC = npc
                    end
                end
            end
        end

        -- If all NPCs already assigned, wrap around (allow multiple farmlands per NPC)
        if not bestNPC then
            if centroid then
                bestDist = math.huge
                for _, npc in ipairs(farmerNPCs) do
                    if npc.homePosition then
                        local dx = npc.homePosition.x - centroid.x
                        local dz = npc.homePosition.z - centroid.z
                        local dist = math.sqrt(dx * dx + dz * dz)
                        if dist < bestDist then
                            bestDist = dist
                            bestNPC = npc
                        end
                    end
                end
            else
                -- No centroid, fall back to first farmer
                bestNPC = farmerNPCs[1]
                bestDist = 0
            end
        end

        if bestNPC then
            assignedNPCIds[bestNPC.id] = true

            bestNPC.assignedFarmland = {
                farmlandId = farmlandEntry.farmlandId,
                name = farmlandEntry.name
            }
            bestNPC.homeToFieldDistance = bestDist

            -- Find fields belonging to this farmland
            bestNPC.assignedFields = bestNPC.assignedFields or {}
            pcall(function()
                if g_fieldManager and g_fieldManager.fields then
                    for _, field in pairs(g_fieldManager.fields) do
                        local fieldFarmlandId = nil
                        if field.farmland and field.farmland.id then
                            fieldFarmlandId = field.farmland.id
                        elseif field.farmlandId then
                            fieldFarmlandId = field.farmlandId
                        end

                        if fieldFarmlandId and fieldFarmlandId == farmlandEntry.farmlandId then
                            local fieldId = field.fieldId or 0
                            local fcx, fcz = nil, nil
                            if field.posX and field.posZ then
                                fcx = field.posX
                                fcz = field.posZ
                            elseif field.rootNode then
                                local ok3, fx3, _, fz3 = pcall(getWorldTranslation, field.rootNode)
                                if ok3 and fx3 then fcx = fx3; fcz = fz3 end
                            end

                            -- [RSF-F206] item 8. A missing centre is a REJECTION, not
                            -- world origin. Entries used to carry fieldId, center and
                            -- field and NO parcel key at all, so item 7's per-parcel
                            -- close had nothing to resolve a distinct set from, and
                            -- anything reading assignedFields[1] as an assignedField
                            -- (the work fallbacks, and NPCFieldWork's reservation key)
                            -- saw a nil `id` and took its slot under a different key
                            -- than a selector record on the same ground.
                            -- `fieldId` keeps its present meaning and is never a parcel.
                            if fcx and fcz then
                                table.insert(bestNPC.assignedFields, {
                                    fieldId = fieldId,
                                    farmlandId = farmlandEntry.farmlandId,
                                    id = farmlandEntry.farmlandId,
                                    center = { x = fcx, y = 0, z = fcz },
                                    field = field
                                })
                            end
                        end
                    end
                end
            end)

            -- Generate farm name for this NPC
            self:generateFarmName(bestNPC)

            -- Fallback: relocate home if field is >300m away
            if bestDist > 300 and centroid then
                self:tryRelocateNPCHome(bestNPC, centroid.x, centroid.z)
            end

            if self.settings.debugMode then
                print(string.format("[NPC Favor] Farmland '%s' (#%d) assigned to %s (%s) with %d fields (%.0fm from home)",
                    farmlandEntry.name, farmlandEntry.farmlandId,
                    bestNPC.name or "?", bestNPC.farmName or "?",
                    #bestNPC.assignedFields, bestDist))
            end
        end
    end

    -- Generate farm names for farmer NPCs that didn't get a farmland
    for _, npc in ipairs(farmerNPCs) do
        if not npc.farmName then
            self:generateFarmName(npc)
        end
    end
end

--- Try to relocate an NPC's home to a residential building closer to their field.
-- Only relocates if a residential building exists within 150m of the field centroid.
-- @param npc       NPC data table
-- @param fieldX    Field centroid X
-- @param fieldZ    Field centroid Z
function NPCSystem:tryRelocateNPCHome(npc, fieldX, fieldZ)
    if not self.classifiedBuildings or not self.classifiedBuildings.residential then
        return
    end

    local bestBuilding = nil
    local bestDist = 150  -- max search radius

    for _, entry in ipairs(self.classifiedBuildings.residential) do
        local dx = entry.x - fieldX
        local dz = entry.z - fieldZ
        local dist = math.sqrt(dx * dx + dz * dz)
        if dist < bestDist then
            bestDist = dist
            bestBuilding = entry
        end
    end

    if bestBuilding then
        local oldDist = npc.homeToFieldDistance or 0
        npc.homePosition = { x = bestBuilding.x, y = bestBuilding.y or 0, z = bestBuilding.z }
        npc.homeBuilding = bestBuilding.placeable or bestBuilding
        npc.homeUniqueId = self:placeableUniqueId(bestBuilding.placeable)
        npc.homeBuildingName = bestBuilding.name or "Relocated Home"
        npc.homeToFieldDistance = bestDist

        if self.settings.debugMode then
            print(string.format("[NPC Favor] Relocated %s's home to %s (%.0fm from field, was %.0fm)",
                npc.name or "?", bestBuilding.name or "?", bestDist, oldDist))
        end
    else
        if self.settings.debugMode then
            print(string.format("[NPC Favor] %s lives %.0fm from field — no closer home available",
                npc.name or "?", npc.homeToFieldDistance or 0))
        end
    end
end

-- =========================================================
-- Real Vehicle Spawning (Phase B1 + B2 + C)
-- =========================================================

--- Pool of base-game tractor XML paths for variety.
-- These are validated at runtime via g_storeManager; invalid entries are removed.
-- Medium-class Fendts (500/700 Vario) so they look right AND have the power to
-- pull the field-work implements in IMPLEMENT_POOL (the Vario 200 was far too
-- small under a 6-furrow plow).
NPCSystem.TRACTOR_POOL = {
    "data/vehicles/fendt/vario700/vario700.xml",
    "data/vehicles/fendt/vario500/vario500.xml",
}

--- Pool of commute vehicles (cars/pickups). Falls back to TRACTOR_POOL if empty.
-- Populated at runtime via discoverVehiclesFromStore or store-item validation.
NPCSystem.COMMUTE_VEHICLE_POOL = {}

--- Pool of base-game implement XML paths (plows/cultivators for TILL jobs).
NPCSystem.IMPLEMENT_POOL = {
    "data/vehicles/poettinger/servoT6000Plus/servoT6000Plus.xml",
    "data/vehicles/kuhn/kuhnCultimer400/kuhnCultimer400.xml",
}

--- Seeders/planters for SOW jobs (tractor-drawn). Filled with seed after attach.
NPCSystem.SEEDER_POOL = {
    "data/vehicles/amazone/citan15001C/citan15001C.xml",
    "data/vehicles/horsch/avatar1225/avatar1225.xml",
    "data/vehicles/vaderstad/nzExtreme1425/nzExtreme1425.xml",
}

--- Sprayers for TREAT jobs (tractor-drawn). Visual fluid only; the actual
--- treatment fires via B4 applyNamedFungicide on session completion.
NPCSystem.SPRAYER_POOL = {
    "data/vehicles/hardi/mega1200L/mega1200L.xml",
    "data/vehicles/amazone/ux5201Super/ux5201Super.xml",
}

--- Self-propelled combine + matching header pairs for HARVEST jobs. The combine
-- is the work vehicle (npc.realTractor); the header attaches to it. Paired by
-- brand so the header actually fits the combine.
NPCSystem.HARVEST_COMBOS = {
    { combine = "data/vehicles/claas/lexion6900/lexion6900.xml",  header = "data/vehicles/claas/convioFlex1080/convioFlex1080.xml" },
    -- chSeries (type=combineDrivable) is the REAL combine; cr980_830 was wrong here
    -- (it is itself a cutter/header, type=cutter), so we were spawning a header and
    -- trying to attach a second header to it -> attach always failed. varifeed28's
    -- own store metadata pairs it with chSeries; both couple via jointType "cutter".
    { combine = "data/vehicles/newHolland/chSeries/chSeries.xml", header = "data/vehicles/newHolland/varifeed28/varifeed28.xml" },
}

--- Max NPCs allowed to run a real game AI field-work job at once. The game AI
-- limit (maxNumHirables) is SHARED with the player's own hired helpers, so we
-- cap our usage low to always leave the player room to hire.
NPCSystem.MAX_NPC_AI_JOBS = 2

--- Max NPCs allowed to hold an on-demand field-work vehicle at once. Caps the
-- number of real tractors/combines spawned in the world for performance; extra
-- NPCs work their field on foot until a slot frees up.
NPCSystem.MAX_FIELD_VEHICLES = 4

--- Validate vehicle pools against the store manager at runtime.
-- Removes entries that aren't registered storeitems and discovers alternatives.
function NPCSystem:validateVehiclePools()
    if not g_storeManager then return end

    -- Validate tractor pool
    local validTractors = {}
    for _, path in ipairs(self.TRACTOR_POOL) do
        local ok, item = pcall(function() return g_storeManager:getItemByXMLFilename(path) end)
        if ok and item then
            table.insert(validTractors, path)
        else
            print(string.format("[NPC Favor] Tractor pool: '%s' not found in store, removing", path))
        end
    end

    -- Validate implement pool
    local validImplements = {}
    for _, path in ipairs(self.IMPLEMENT_POOL) do
        local ok, item = pcall(function() return g_storeManager:getItemByXMLFilename(path) end)
        if ok and item then
            table.insert(validImplements, path)
        else
            print(string.format("[NPC Favor] Implement pool: '%s' not found in store, removing", path))
        end
    end

    -- If pools are empty after validation, try runtime discovery
    if #validTractors == 0 then
        print("[NPC Favor] No valid tractors in pool — attempting store discovery")
        validTractors = self:discoverVehiclesFromStore("TRACTOR")
    end
    if #validImplements == 0 then
        print("[NPC Favor] No valid implements in pool — attempting store discovery")
        validImplements = self:discoverVehiclesFromStore("CULTIVATOR")
    end

    self.TRACTOR_POOL = validTractors
    self.IMPLEMENT_POOL = validImplements

    -- Validate seeder pool (SOW role)
    local validSeeders = {}
    for _, path in ipairs(self.SEEDER_POOL or {}) do
        local ok, item = pcall(function() return g_storeManager:getItemByXMLFilename(path) end)
        if ok and item then table.insert(validSeeders, path) end
    end
    self.SEEDER_POOL = validSeeders

    -- Validate sprayer pool (TREAT role)
    local validSprayers = {}
    for _, path in ipairs(self.SPRAYER_POOL or {}) do
        local ok, item = pcall(function() return g_storeManager:getItemByXMLFilename(path) end)
        if ok and item then table.insert(validSprayers, path) end
    end
    self.SPRAYER_POOL = validSprayers

    -- Validate harvest combos (HARVEST role): keep only combos whose combine AND header both exist
    local validCombos = {}
    for _, combo in ipairs(self.HARVEST_COMBOS or {}) do
        local okC, itemC = pcall(function() return g_storeManager:getItemByXMLFilename(combo.combine) end)
        local okH, itemH = pcall(function() return g_storeManager:getItemByXMLFilename(combo.header) end)
        if okC and itemC and okH and itemH then table.insert(validCombos, combo) end
    end
    self.HARVEST_COMBOS = validCombos

    -- Build commute vehicle pool: try car/pickup discovery first, fall back to tractors
    local commuteKeywords = {"car", "pickup", "sedan", "hatchback", "suv"}
    local foundCars = {}
    for _, kw in ipairs(commuteKeywords) do
        local cars = self:discoverVehiclesFromStore(kw)
        for _, path in ipairs(cars) do
            table.insert(foundCars, path)
        end
    end
    -- No tractor fallback: if no commute vehicles found, NPCs walk instead.
    -- Using tractors as commute vehicles caused map-filling since every commute
    -- spawned a real tractor that didn't get cleaned up reliably.
    self.COMMUTE_VEHICLE_POOL = foundCars

    print(string.format("[NPC Favor] Vehicle pools validated: %d tractors, %d implements, %d seeders, %d sprayers, %d harvest combos, %d commute",
        #self.TRACTOR_POOL, #self.IMPLEMENT_POOL, #self.SEEDER_POOL, #self.SPRAYER_POOL, #self.HARVEST_COMBOS, #self.COMMUTE_VEHICLE_POOL))
end

--- Discover valid vehicles from the store by category keyword.
-- @param keyword  "TRACTOR" or "CULTIVATOR"
-- @return table  Array of valid XML paths
function NPCSystem:discoverVehiclesFromStore(keyword)
    local results = {}
    pcall(function()
        local items = g_storeManager:getItems()
        if not items then return end
        for _, item in pairs(items) do
            local catName = item.categoryName or ""
            if catName:upper():find(keyword) and item.xmlFilename then
                table.insert(results, item.xmlFilename)
                if #results >= 3 then break end  -- limit to 3 per type
            end
        end
    end)
    return results
end

--- Job role for a farmer NPC: "till" (plow/cultivate), "sow" (seeder) or
-- "harvest" (combine). Assigned once from the appearance seed, weighted toward
-- tillage, and downgraded to "till" if the role's pool is empty.
-- @param npc  NPC data table
-- @return string  role
function NPCSystem:getNPCJobRole(npc)
    if npc.jobRole then return npc.jobRole end

    -- B2: pending treatment overrides field need (treat on growing crops).
    if npc._pendingTreat and self.SPRAYER_POOL and #self.SPRAYER_POOL > 0 then
        npc.jobRole = "treat"
        return "treat"
    end

    -- Field-aware: match the role to the assigned field's CURRENT need so we never
    -- park a combine on a growing crop (or on bare ground). A harvester is only
    -- assigned when the field is actually ripe; a field with a growing crop gets a
    -- tractor+plow (which won't till it - the work gate protects the crop - so the
    -- NPC just drives/inspects, far less jarring than a combine on standing peas).
    local field = npc.assignedField or (npc.assignedFields and npc.assignedFields[1])
    local need = field and self:getFieldJobType(field) or "open"

    local role
    if need == "harvest" and self.HARVEST_COMBOS and #self.HARVEST_COMBOS > 0 then
        role = "harvest"
    elseif need == "open" then
        local r = (npc.appearanceSeed or npc.id or 1) % 100
        if r >= 55 and self.SEEDER_POOL and #self.SEEDER_POOL > 0 then
            role = "sow"
        else
            role = "till"
        end
    else
        -- Growing crop: nothing to work. Give a BARE tractor (no implement) so the
        -- NPC just drives out to inspect; never a plow dragged over a standing crop.
        role = "inspect"
    end

    npc.jobRole = role
    return role
end

--- The work VEHICLE for an NPC based on their job role: a combine for harvest
-- (also records the paired header via npc._harvestComboIndex), else a tractor.
-- @param npc  NPC data table
-- @return string|nil  Vehicle XML path
function NPCSystem:getWorkVehicleFilename(npc)
    local role = self:getNPCJobRole(npc)
    if role == "harvest" and self.HARVEST_COMBOS and #self.HARVEST_COMBOS > 0 then
        local idx = ((npc.appearanceSeed or npc.id or 1) % #self.HARVEST_COMBOS) + 1
        npc._harvestComboIndex = idx
        return self.HARVEST_COMBOS[idx].combine
    end
    if not self.TRACTOR_POOL or #self.TRACTOR_POOL == 0 then return nil end
    local index = ((npc.appearanceSeed or npc.id or 1) % #self.TRACTOR_POOL) + 1
    return self.TRACTOR_POOL[index]
end

--- Backwards-compatible alias (till/sow both drive a tractor; harvest a combine).
function NPCSystem:getTractorFilename(npc)
    return self:getWorkVehicleFilename(npc)
end

--- The IMPLEMENT for an NPC based on their job role: the paired header for
-- harvest, a seeder for sow, else a plow/cultivator for till.
-- @param npc  NPC data table
-- @return string|nil  Implement XML path, or nil if unavailable
function NPCSystem:getImplementFilename(npc)
    local role = self:getNPCJobRole(npc)
    if role == "inspect" then return nil end  -- bare tractor, no implement
    if role == "harvest" then
        local combo = self.HARVEST_COMBOS and self.HARVEST_COMBOS[npc._harvestComboIndex or 1]
        return combo and combo.header
    elseif role == "treat" then
        if not self.SPRAYER_POOL or #self.SPRAYER_POOL == 0 then return nil end
        local index = (((npc.appearanceSeed or npc.id or 1) + 5) % #self.SPRAYER_POOL) + 1
        return self.SPRAYER_POOL[index]
    elseif role == "sow" then
        if not self.SEEDER_POOL or #self.SEEDER_POOL == 0 then return nil end
        local index = (((npc.appearanceSeed or npc.id or 1) + 3) % #self.SEEDER_POOL) + 1
        return self.SEEDER_POOL[index]
    end
    if not self.IMPLEMENT_POOL or #self.IMPLEMENT_POOL == 0 then return nil end
    local index = (((npc.appearanceSeed or npc.id or 1) + 7) % #self.IMPLEMENT_POOL) + 1
    return self.IMPLEMENT_POOL[index]
end

--- Fill a seeder's fill units with SEEDS so it can actually sow (best-effort).
-- @param implement  the attached seeder vehicle
function NPCSystem:fillSeederWithSeed(implement)
    if not implement or not implement.getFillUnits or not g_fillTypeManager then return end
    local seedsIndex = g_fillTypeManager:getFillTypeIndexByName("SEEDS")
    if not seedsIndex then return end
    local farmId = (implement.getOwnerFarmId and implement:getOwnerFarmId()) or 1
    local units = implement:getFillUnits()
    if not units then return end
    for i = 1, #units do
        pcall(function()
            if implement.getFillUnitSupportsFillType and implement:getFillUnitSupportsFillType(i, seedsIndex) then
                local cap = (implement.getFillUnitCapacity and implement:getFillUnitCapacity(i)) or 1000
                local tt = (ToolType and ToolType.UNDEFINED) or 0
                implement:addFillUnitFillLevel(farmId, i, cap, seedsIndex, tt)
            end
        end)
    end
end

--- Best-effort fill a sprayer with HERBICIDE for visual fluid (B2). The fluid
--- is presentation only; the treatment fires via B4 applyNamedFungicide.
function NPCSystem:fillSprayer(implement)
    if not implement or not implement.getFillUnits or not g_fillTypeManager then return end
    local herbIdx = g_fillTypeManager:getFillTypeIndexByName("HERBICIDE")
    if not herbIdx then return end
    local farmId = (implement.getOwnerFarmId and implement:getOwnerFarmId()) or 1
    local units = implement:getFillUnits()
    if not units then return end
    for i = 1, #units do
        pcall(function()
            if implement.getFillUnitSupportsFillType and implement:getFillUnitSupportsFillType(i, herbIdx) then
                local cap = (implement.getFillUnitCapacity and implement:getFillUnitCapacity(i)) or 1000
                local tt = (ToolType and ToolType.UNDEFINED) or 0
                implement:addFillUnitFillLevel(farmId, i, cap, herbIdx, tt)
            end
        end)
    end
end

--- Suppress the base-game fuel/running-cost charge on a spawned NPC vehicle.
-- Motorized auto-refuels any consumer that drops below 10% of capacity and bills
-- self:getOwnerFarmId() (Motorized.updateConsumers -> addMoney, MoneyType.PURCHASE_FUEL).
-- Our NPC vehicles are owned by the spectator farm, which rejects money changes
-- ("Can't change money of spectator farm" -> log spam every frame the engine runs).
-- Topping every consumer fill unit to capacity keeps the <10% refuel from ever firing
-- during the vehicle's short on-demand lifetime, so the charge never happens. This is
-- the NPCFavor-side guard; WorkerCosts also drops spectator-farm charges independently.
-- @param vehicle  the spawned motorized vehicle
function NPCSystem:suppressVehicleFuelCost(vehicle)
    if not vehicle then return end
    pcall(function()
        local spec = vehicle.spec_motorized
        if not spec or not spec.consumersByFillTypeName then return end
        if not vehicle.getFillUnitCapacity or not vehicle.addFillUnitFillLevel then return end
        local farmId = (vehicle.getOwnerFarmId and vehicle:getOwnerFarmId()) or 0
        local toolTypeUndef = (ToolType and ToolType.UNDEFINED) or 0
        for _, consumer in pairs(spec.consumersByFillTypeName) do
            local idx = consumer.fillUnitIndex
            if idx then
                local cap = vehicle:getFillUnitCapacity(idx)
                local cur = vehicle:getFillUnitFillLevel(idx)
                -- addFillUnitFillLevel only sets the level; it does NOT charge money,
                -- so filling a spectator-farm vehicle here is safe.
                if cap and cur and cur < cap then
                    vehicle:addFillUnitFillLevel(farmId, idx, cap - cur, consumer.fillType, toolTypeUndef)
                end
            end
        end
    end)
end

--- Spawn a real FS25 vehicle for an NPC farmer using VehicleLoadingData.
-- Gracefully falls back to nil if VehicleLoadingData API is unavailable.
-- @param npc       NPC data table (requires npc.assignedField)
-- @param callback  Optional function(vehicle) called on success/failure
function NPCSystem:spawnNPCTractor(npc, callback)
    -- Guard: API must exist
    if not VehicleLoadingData then
        if self.settings.debugMode then
            print("[NPC Favor] VehicleLoadingData not available — using prop fallback")
        end
        if callback then callback(nil) end
        return
    end

    -- Guard: need a field to position the tractor
    if not npc.assignedField and not (npc.assignedFields and #npc.assignedFields > 0) then
        if callback then callback(nil) end
        return
    end

    -- Get field edge position for tractor placement
    local field = npc.assignedField or (npc.assignedFields and npc.assignedFields[1])
    local fieldEdgeX, fieldEdgeZ = self:getFieldEdgePosition(field)
    if not fieldEdgeX then
        if callback then callback(nil) end
        return
    end

    local tractorFile = self:getTractorFilename(npc)

    local loadingData = VehicleLoadingData.new()
    loadingData:setFilename(tractorFile)
    loadingData:setPosition(fieldEdgeX, nil, fieldEdgeZ)  -- nil y = auto terrain height
    loadingData:setRotation(0, (npc.id or 0) * 1.2, 0)   -- varied facing

    -- Use spectator farm ID so it doesn't appear in player's vehicle list
    local spectatorFarmId = FarmManager.SPECTATOR_FARM_ID or 0
    loadingData:setOwnerFarmId(spectatorFarmId)
    loadingData:setPropertyState(VehiclePropertyState.OWNED)
    loadingData:setIsRegistered(true)
    loadingData:setAddToPhysics(true)
    loadingData:setIsSaved(false)  -- Don't persist — we respawn on load

    loadingData:load(function(_, loadedVehicles, loadingState, args)
        -- VehicleLoadingData calls back as (callbackTarget, loadedVehicles, loadingState, callbackArguments).
        -- loadedVehicles is a list; the root vehicle is entry [1].
        local vehicle = loadedVehicles and loadedVehicles[1] or nil
        if vehicle and VehicleLoadingState ~= nil and loadingState ~= VehicleLoadingState.OK then
            vehicle = nil
        end

        if vehicle then
            npc.realTractor = vehicle
            npc.realTractor.isNPCVehicle = true  -- tag for identification

            -- Prevent player from entering the NPC's tractor.
            -- FS25 entry flow: VehicleSystem.interactiveVehicles → getDistanceToNode()
            -- → interactiveVehicleInRange → E key → vehicle:interact(player)
            -- → player:requestToEnterVehicle(). We attack at multiple levels.
            self:lockNPCVehicle(vehicle)
            print(string.format("[NPC Favor] Tractor locked for %s (not enterable)", npc.name or "?"))

            -- Keep fuel topped so the base game never auto-refuels (and bills the
            -- spectator farm) mid-session — the NPCFavor-side spectator-cost guard.
            self:suppressVehicleFuelCost(vehicle)

            -- The NPC is seated only on reaching the field and entering WORKING
            -- state (activateNPCTractor), so the tractor stays parked until then.

            print(string.format("[NPC Favor] Real tractor spawned for %s at (%.0f, %.0f) — %s",
                npc.name or "?", fieldEdgeX, fieldEdgeZ, tractorFile))

            -- Give the tractor a field-work implement so it is actually
            -- field-work capable (getCanStartFieldWork). Async; attaches when
            -- loaded. On any failure the implement is cleaned up and the NPC
            -- falls back to the visual row-driving path (never strands a tool).
            -- The caller's callback fires only AFTER the implement attach attempt
            -- resolves, so on-demand activation sees a field-work-ready combo
            -- rather than a bare tractor that would always fall through to driving.
            --
            -- Churn guard (on-demand field spawns only): if the NPC already left
            -- WORKING while the tractor loaded async, don't load an implement at all.
            -- Despawn now instead of spawning + attaching a full header just to delete
            -- it moments later. Gated on npc._pendingFieldSpawn so any other caller of
            -- spawnNPCTractor is unaffected.
            if npc._pendingFieldSpawn and npc.aiState ~= "working" then
                if self.settings.debugMode then
                    print(string.format("[NPC Favor] %s left work during tractor load — skipping implement, despawning", npc.name or "?"))
                end
                pcall(function() self:removeNPCTractor(npc) end)
                if callback then callback(nil) end
                return
            end

            -- [RSF-F206] item 9: re-admit at the START of the tractor-load callback,
            -- BEFORE the implement is attached. This leg checks _pendingFieldSpawn and
            -- aiState and reads no land at all today. Gated on _pendingFieldSpawn like
            -- the churn guard above, so any other caller of spawnNPCTractor is
            -- unaffected. The refusal is carried out to the field-spawn callback, which
            -- owns the terminal pair.
            if npc._pendingFieldSpawn then
                local loadStatus = self:admitWorkTarget(npc)
                if loadStatus ~= NPCLandAdmission.ALLOW then
                    npc._landRefusedDuringSpawn = loadStatus
                    pcall(function() self:removeNPCTractor(npc) end)
                    if callback then callback(nil) end
                    return
                end
            end

            self:spawnNPCImplement(npc, vehicle, function(_attached)
                if callback then callback(vehicle) end
            end)
        else
            print(string.format("[NPC Favor] Tractor spawn FAILED for %s — %s",
                npc.name or "?", tractorFile))
            if callback then callback(nil) end
        end
    end, self, {npc = npc})
end

--- Spawn a field-work implement for an NPC and attach it to their tractor.
-- Async: loads the implement, then attaches via joint-compatibility matching.
-- Robust: if the tractor vanished, the pool is empty, or the attach fails, the
-- implement is deleted (never stranded) and the NPC uses the visual fallback.
-- @param npc       NPC data table (must already have npc.realTractor == tractor)
-- @param tractor   The spawned tractor vehicle to attach to
-- @param callback  Optional function(success) called after the attach attempt
function NPCSystem:spawnNPCImplement(npc, tractor, callback)
    if not VehicleLoadingData or not tractor or tractor.rootNode == nil then
        if callback then callback(false) end
        return
    end

    -- Harvest: many combines spawn WITH a header from their store config, so the
    -- cutter joint is already occupied. If the combine can already do field work,
    -- skip spawning a header (attaching a second one fails and would otherwise
    -- scrap a perfectly good combine).
    if self:getNPCJobRole(npc) == "harvest" then
        local canWork = false
        pcall(function() canWork = tractor.getCanStartFieldWork ~= nil and tractor:getCanStartFieldWork() end)
        if canWork then
            if self.settings.debugMode then
                print(string.format("[NPC Favor] %s combine already has a header, ready to harvest", npc.name or "?"))
            end
            if callback then callback(true) end
            return
        end
    end

    -- Implement depends on the NPC's job role (plow/cultivator, seeder, or header).
    local implementFile = self:getImplementFilename(npc)
    if not implementFile then
        if self.settings.debugMode then
            print(string.format("[NPC Favor] No implement for %s (role=%s) — visual work only",
                npc.name or "?", self:getNPCJobRole(npc)))
        end
        if callback then callback(false) end
        return
    end

    -- Spawn a few metres behind the tractor. attachImplement snaps the tool to
    -- the attacher joint, so exact placement only needs to be in the vicinity.
    local sx, sz, yaw = 0, 0, 0
    local okPos = pcall(function()
        local tx, _, tz = getWorldTranslation(tractor.rootNode)
        local bx, _, bz = localDirectionToWorld(tractor.rootNode, 0, 0, -1)  -- tractor rear
        sx, sz = tx + bx * 5, tz + bz * 5
        local fx, _, fz = localDirectionToWorld(tractor.rootNode, 0, 0, 1)   -- match facing
        yaw = MathUtil.getYRotationFromDirection(fx, fz)
    end)
    if not okPos then
        if callback then callback(false) end
        return
    end

    local loadingData = VehicleLoadingData.new()
    loadingData:setFilename(implementFile)
    loadingData:setPosition(sx, nil, sz)  -- nil y = auto terrain height
    loadingData:setRotation(0, yaw, 0)
    loadingData:setOwnerFarmId(FarmManager.SPECTATOR_FARM_ID or 0)
    loadingData:setPropertyState(VehiclePropertyState.OWNED)
    loadingData:setIsRegistered(true)
    loadingData:setAddToPhysics(true)
    loadingData:setIsSaved(false)  -- respawned on load, never persisted

    loadingData:load(function(_, loadedVehicles, loadingState, args)
        local implement = loadedVehicles and loadedVehicles[1] or nil
        if implement and VehicleLoadingState ~= nil and loadingState ~= VehicleLoadingState.OK then
            implement = nil
        end
        if not implement then
            print(string.format("[NPC Favor] Implement spawn FAILED for %s — %s", npc.name or "?", implementFile))
            if callback then callback(false) end
            return
        end

        -- The tractor may have been removed while we loaded async. Don't strand.
        if npc.realTractor ~= tractor then
            pcall(function() if implement.delete then implement:delete() end end)
            if callback then callback(false) end
            return
        end

        implement.isNPCVehicle = true
        self:lockNPCVehicle(implement)

        if self:attachImplementToTractor(tractor, implement) then
            npc.realImplement = implement
            -- Sowers need seed loaded to actually plant.
            if self:getNPCJobRole(npc) == "sow" then
                pcall(function() self:fillSeederWithSeed(implement) end)
            elseif self:getNPCJobRole(npc) == "treat" then
                pcall(function() self:fillSprayer(implement) end)
            end
            print(string.format("[NPC Favor] Implement attached for %s — %s", npc.name or "?", implementFile))
            if callback then callback(true) end
        else
            -- Could not attach. Delete the tool rather than leave it in the field.
            pcall(function() if implement.delete then implement:delete() end end)
            -- A combine with no header is useless: remove it too so the NPC falls
            -- back cleanly (prop/visual) instead of a headerless combine that can
            -- do nothing.
            if self:getNPCJobRole(npc) == "harvest" then
                pcall(function() self:removeNPCTractor(npc) end)
            end
            if self.settings.debugMode then
                print(string.format("[NPC Favor] Implement attach failed for %s — removed, using visual work", npc.name or "?"))
            end
            if callback then callback(false) end
        end
    end, self, {npc = npc})
end

--- Attach an implement to a tractor by matching a free attacher joint on the
-- tractor with a compatible input attacher joint on the implement.
-- Mirrors the engine's own compatibility test (jointType + getAttacherJointCompatibility).
-- @param tractor    Attacher vehicle (has attacherJoints)
-- @param implement  Attachable (has inputAttacherJoints)
-- @return boolean   true if attached
function NPCSystem:attachImplementToTractor(tractor, implement)
    local ok, result = pcall(function()
        if not tractor.getAttacherJoints or not implement.getInputAttacherJoints then
            return false
        end
        local attacherJoints = tractor:getAttacherJoints()
        local inputJoints = implement:getInputAttacherJoints()
        if not attacherJoints or not inputJoints then return false end

        -- Pass 1: strict compatibility (jointType + getAttacherJointCompatibility).
        for aIdx, aJoint in ipairs(attacherJoints) do
            -- jointIndex 0 == this attacher joint is free (nothing attached)
            if (aJoint.jointIndex or 0) == 0 then
                for iIdx, iJoint in ipairs(inputJoints) do
                    if aJoint.jointType == iJoint.jointType then
                        local compatible = true
                        if AttacherJoints ~= nil and AttacherJoints.getAttacherJointCompatibility ~= nil then
                            compatible = AttacherJoints.getAttacherJointCompatibility(tractor, aJoint, implement, iJoint)
                        end
                        if compatible then
                            tractor:attachImplement(implement, iIdx, aIdx)
                            return true
                        end
                    end
                end
            end
        end

        -- Pass 2: fall back to a jointType match alone. Header/cutter joints often
        -- fail the strict subType compatibility check even for a valid pairing; a
        -- slightly-relaxed attach is better than a headerless combine.
        for aIdx, aJoint in ipairs(attacherJoints) do
            if (aJoint.jointIndex or 0) == 0 then
                for iIdx, iJoint in ipairs(inputJoints) do
                    if aJoint.jointType == iJoint.jointType then
                        tractor:attachImplement(implement, iIdx, aIdx)
                        return true
                    end
                end
            end
        end
        return false
    end)
    return ok and result == true
end

--- Seat an NPC's HumanModel character in a vehicle's cab via VehicleCharacter.
-- @param npc      NPC data table
-- @param vehicle  The spawned FS25 Vehicle object
function NPCSystem:seatNPCInVehicle(npc, vehicle)
    pcall(function()
        if not vehicle.spec_enterable or not vehicle.spec_enterable.vehicleCharacter then
            return
        end

        local vc = vehicle.spec_enterable.vehicleCharacter
        local entity = self.entityManager and self.entityManager.npcEntities[npc.id]

        if entity and entity.playerStyle then
            -- Correct signature is loadCharacter(playerStyle, asyncCallbackObject,
            -- asyncCallbackFunction, asyncCallbackArguments); the engine then calls
            -- asyncCallbackFunction(asyncCallbackObject, loadingState, args).
            -- The old call passed a closure as the OBJECT and self as the FUNCTION,
            -- so the engine tried to call a table (VehicleCharacter.lua:190).
            vc:loadCharacter(entity.playerStyle, self, self.onNPCCharacterLoaded, {npc = npc, entity = entity})
        end
    end)
end

--- Async callback fired when an NPC character finishes loading into a vehicle
-- seat. Invoked by the engine as self:onNPCCharacterLoaded(loadingState, args).
-- @param loadingState  Engine loading state (unused)
-- @param args          { npc = <npc>, entity = <entity> }
function NPCSystem:onNPCCharacterLoaded(loadingState, args)
    if not args then return end
    local npc, entity = args.npc, args.entity
    if entity and entity.node then
        pcall(function() setVisibility(entity.node, false) end)  -- hide standalone walking model
    end
    if npc then npc.isSeatedInVehicle = true end
end

--- Unseat an NPC from their vehicle and restore the walking model.
-- @param npc  NPC data table
function NPCSystem:unseatNPCFromVehicle(npc)
    pcall(function()
        if npc.realTractor and npc.realTractor.spec_enterable then
            local vc = npc.realTractor.spec_enterable.vehicleCharacter
            if vc and vc.setCharacterVisibility then
                vc:setCharacterVisibility(false)
            end
        end

        self:setNPCEntityHidden(npc, false)
        npc.isSeatedInVehicle = false
    end)
end

--- Hide or show an NPC's standalone walking/human model.
-- Used while the game's AI helper drives the NPC's tractor: the helper occupies
-- the cab (via createAgent), so our separate model must be hidden to avoid a
-- visible duplicate person.
-- @param npc     NPC data table
-- @param hidden  true to hide the model, false to show it
function NPCSystem:setNPCEntityHidden(npc, hidden)
    local entity = self.entityManager and self.entityManager.npcEntities[npc.id]
    if not entity then return end
    if entity.node then
        pcall(function() setVisibility(entity.node, not hidden) end)
    end
    if entity.humanModel and entity.humanModel.rootNode then
        pcall(function() setVisibility(entity.humanModel.rootNode, not hidden) end)
    end
end

--- Count NPCs currently running a real game AI field-work job.
-- @return number  active NPC AI job count
function NPCSystem:countActiveNPCAIJobs()
    local n = 0
    for _, npc in ipairs(self.activeNPCs) do
        if npc.activeAIJob then n = n + 1 end
    end
    return n
end

--- Start an AI field work job for an NPC using their real tractor.
-- Follows the game's own start recipe (see AISystem:consoleCommandAIStart):
--   createJob(FIELDWORK) -> set vehicle + position -> setValues() -> validate() -> startJob().
-- The critical step is job:setValues(): it wires the vehicle and drive target
-- into the drive/fieldwork tasks. Skipping it leaves AITaskDriveTo running
-- against a nil vehicle every frame, which is what spammed the console.
-- We also gate on vehicle:getCanStartFieldWork() — the engine's own check for
-- "is this vehicle actually field-work capable". A bare tractor (no lowered
-- implement with work areas) returns false, so we never hand the AI machine a
-- job it cannot run. Returns true only when the job actually started.
-- @param npc  NPC data table (requires npc.realTractor and npc.assignedField)
function NPCSystem:startNPCFieldWork(npc)
    local vehicle = npc.realTractor
    if not vehicle or not g_currentMission or not g_currentMission.aiJobTypeManager then
        return false
    end
    if AIJobType == nil or AIJobType.FIELDWORK == nil then
        return false
    end

    -- Never start unsolicited fieldwork on player-owned land, even if an older save
    -- or a pre-fix assignment already pointed this NPC at it. Drop the assignment so
    -- the scheduler re-picks a legal field instead of retrying this one forever.
    if npc.assignedField and self:isPlayerOwnedFarmland(npc.assignedField.id) then
        if self.settings.debugMode then
            print(string.format("[NPC Favor] %s assigned to player-owned farmland %s - clearing, no ambient work on player land",
                npc.name or "?", tostring(npc.assignedField.id)))
        end
        npc.assignedField = nil
        return false
    end

    -- Never start unsolicited fieldwork on player-owned land, even if an older save
    -- or a pre-fix assignment already pointed this NPC at it. Drop the assignment so
    -- the scheduler re-picks a legal field instead of retrying this one forever.
    if npc.assignedField and self:isPlayerOwnedFarmland(npc.assignedField.id) then
        if self.settings.debugMode then
            print(string.format("[NPC Favor] %s assigned to player-owned farmland %s - clearing, no ambient work on player land",
                npc.name or "?", tostring(npc.assignedField.id)))
        end
        npc.assignedField = nil
        return false
    end

    -- Engine gate: only start field work on a field-work-capable vehicle.
    -- Bare tractor -> false -> fall back to the visual path (no spam, no crash).
    local canFieldWork = false
    pcall(function()
        canFieldWork = vehicle.getCanStartFieldWork ~= nil and vehicle:getCanStartFieldWork()
    end)
    if not canFieldWork then
        if self.settings.debugMode then
            print(string.format("[NPC Favor] %s cannot start AI field work (no field-work implement) — using visual work",
                npc.name or "?"))
        end
        return false
    end

    -- Guardrail: the game AI limit (maxNumHirables) is shared with the player's
    -- hired helpers. Respect it, and cap concurrent NPC jobs so we never starve
    -- the player's ability to hire. Fall back to visual work when at capacity.
    local aiSystem = g_currentMission.aiSystem
    if aiSystem and aiSystem.getAILimitedReached and aiSystem:getAILimitedReached() then
        return false
    end
    if self:countActiveNPCAIJobs() >= (self.MAX_NPC_AI_JOBS or 2) then
        return false
    end

    -- Determine field target
    local field = npc.assignedField or (npc.assignedFields and npc.assignedFields[1])
    if not field then return false end

    local cx = (field.center and field.center.x) or 0
    local cz = (field.center and field.center.z) or 0

    local job = g_currentMission.aiJobTypeManager:createJob(AIJobType.FIELDWORK)
    if not job then return false end

    -- Set vehicle via named parameter
    pcall(function()
        local vehicleParam = job:getNamedParameter("vehicle")
        if vehicleParam and vehicleParam.setVehicle then
            vehicleParam:setVehicle(vehicle)
        end
    end)

    -- Set field position/angle
    pcall(function()
        local posParam = job:getNamedParameter("positionAngle")
        if posParam and posParam.setPosition then
            posParam:setPosition(cx, cz)
            posParam:setAngle(0)
        end
    end)

    -- CRITICAL: transfer the parameters into the tasks (task vehicle + drive
    -- target). Without this the AI tasks run unconfigured and spam every frame.
    local valuesOk = pcall(function() job:setValues() end)
    if not valuesOk then
        if self.settings.debugMode then
            print(string.format("[NPC Favor] AI job setValues failed for %s — aborting", npc.name or "?"))
        end
        return false
    end

    -- Validate before starting
    local farmId = npc.ownerFarmId or FarmManager.SPECTATOR_FARM_ID or 0
    local valid, errorMsg = false, "unknown"
    pcall(function()
        valid, errorMsg = job:validate(farmId)
    end)

    if valid then
        local started = pcall(function()
            g_currentMission.aiSystem:startJob(job, farmId)
        end)
        if not started then
            if self.settings.debugMode then
                print(string.format("[NPC Favor] AI startJob failed for %s", npc.name or "?"))
            end
            return false
        end
        npc.activeAIJob = job
        npc.currentAction = "field work (AI)"

        -- The game's AI helper drives the tractor: createAgent seats a helper in
        -- the cab. Do NOT also load our own character into the same seat — that
        -- double-loads the vehicleCharacter and throws in loadSharedI3DFileAsyncFinished.
        -- Just hide our standalone walking model while the AI works.
        npc.isSeatedInVehicle = true
        self:setNPCEntityHidden(npc, true)

        if self.settings.debugMode then
            print(string.format("[NPC Favor] AI field work started for %s on field at (%.0f, %.0f)",
                npc.name or "?", cx, cz))
        end
        return true
    else
        if self.settings.debugMode then
            print(string.format("[NPC Favor] AI job validation failed for %s: %s",
                npc.name or "?", tostring(errorMsg)))
        end
        return false
    end
end

--- Stop an active AI field work job for an NPC.
-- @param npc  NPC data table
function NPCSystem:stopNPCFieldWork(npc)
    -- If the base-game AI GoTo chain is driving, stop that (handles unseat too).
    if npc.goToActive then
        self:stopNPCGoTo(npc)
        if self.settings.debugMode then
            print(string.format("[NPC Favor] AI GoTo driving stopped for %s", npc.name or "?"))
        end
        return
    end

    if npc.activeAIJob then
        pcall(function()
            g_currentMission.aiSystem:stopJob(npc.activeAIJob)
        end)
        npc.activeAIJob = nil
    end

    -- Restore any temporary field ownership from a tillage job.
    if npc.usingFieldWorkOwned then
        self:_restoreNPCFieldOwnership(npc)
        npc.usingFieldWorkOwned = false
    end

    -- Unseat NPC from tractor
    self:unseatNPCFromVehicle(npc)

    if self.settings.debugMode then
        print(string.format("[NPC Favor] AI field work stopped for %s", npc.name or "?"))
    end
end

--- React to the game stopping an AI job (field finished, blocked, vehicle gone).
-- If it was one of our NPCs' field-work jobs, drop the reference, unseat the NPC
-- and return them to idle so they re-decide. Fires for ALL AI jobs including the
-- player's hired helpers, so we only touch a job we own.
-- @param job        The AIJob that stopped
-- @param aiMessage  The stop reason (unused)
function NPCSystem:onAIJobStopped(job, aiMessage)
    if job == nil then return end
    for _, npc in ipairs(self.activeNPCs) do
        if npc.activeAIJob == job then
            npc.activeAIJob = nil
            if npc.goToActive then
                -- A GoTo waypoint finished: drive to the next one (keep working).
                self:advanceNPCGoTo(npc, aiMessage)
            else
                -- Real tillage job ended: restore the field's original owner.
                if npc.usingFieldWorkOwned then
                    self:_restoreNPCFieldOwnership(npc)
                    npc.usingFieldWorkOwned = false
                end
                pcall(function() self:unseatNPCFromVehicle(npc) end)
                npc.aiState = "idle"
                npc.currentAction = "idle"
                npc.workTimer = 0
                -- [SF-10] NPC TREATMENT: on session completion, run the queued
                -- treatment through SF's own public entry with charge = false
                -- (the NO-MONEY law). Server-side only; neutral when no SF.
                if g_server ~= nil and NPCTreatment and NPCTreatment.ENABLED then
                    pcall(function() NPCTreatment:runPendingTreatment(npc, self) end)
                end
                if self.settings.debugMode then
                    local reason = "?"
                    pcall(function()
                        if aiMessage ~= nil then
                            if aiMessage.getMessage ~= nil then
                                local m = aiMessage:getMessage(job)
                                if m ~= nil and m ~= "" then reason = tostring(m) end
                            end
                            if reason == "?" and aiMessage.getType ~= nil then
                                reason = "type=" .. tostring(aiMessage:getType())
                            end
                            if reason == "?" and ClassUtil and ClassUtil.getClassNameByObject then
                                reason = tostring(ClassUtil.getClassNameByObject(aiMessage))
                            end
                        end
                    end)
                    print(string.format("[NPC Favor] AI job ended for %s (released) reason=%s", npc.name or "?", reason))
                end
            end
            break
        end
    end
end


--- Remove an NPC's real tractor and implement from the world.
-- @param npc  NPC data table
function NPCSystem:removeNPCTractor(npc)
    -- Stop active AI job first
    self:stopNPCFieldWork(npc)

    -- Remove implement. Vehicle:delete() is the real FS25 deletion API;
    -- g_currentMission:removeVehicle does not exist and silently no-ops inside
    -- the pcall, which is why NPC tractors used to strand on the map.
    if npc.realImplement then
        pcall(function()
            if npc.realTractor and npc.realTractor.detachImplement then
                npc.realTractor:detachImplement(npc.realImplement)
            end
        end)
        pcall(function()
            if npc.realImplement.delete then npc.realImplement:delete() end
        end)
        npc.realImplement = nil
    end

    -- Remove tractor
    if npc.realTractor then
        pcall(function()
            if npc.realTractor.delete then npc.realTractor:delete() end
        end)
        npc.realTractor = nil
    end

    npc.isSeatedInVehicle = false
end

--- Spawn a commute vehicle for an NPC (car or tractor fallback).
-- Hides walking entity on spawn; caller must call removeNPCCar on arrival.
-- @param npc       NPC data table
-- @param callback  Optional function(vehicle) called after spawn attempt
function NPCSystem:spawnNPCCar(npc, callback)
    if not VehicleLoadingData then
        if callback then callback(nil) end
        return
    end

    -- Guard: don't double-spawn. If NPC already has a car or a load is in-flight, bail.
    if npc.realCar or npc.pendingVehicleLoad then
        if callback then callback(npc.realCar) end
        return
    end

    local pool = self.COMMUTE_VEHICLE_POOL
    if not pool or #pool == 0 then
        if callback then callback(nil) end
        return
    end

    local seed = npc.appearanceSeed or npc.id or 1
    local vehicleFile = pool[(seed % #pool) + 1]

    -- Spawn 15 m ahead of the NPC in the direction of travel so the vehicle
    -- starts outside the home building rather than clipped into it.
    local spawnX, spawnZ = npc.position.x, npc.position.z
    if npc.driveDestination then
        local dx = npc.driveDestination.x - npc.position.x
        local dz = npc.driveDestination.z - npc.position.z
        local dist = math.sqrt(dx * dx + dz * dz)
        if dist > 20 then
            spawnX = npc.position.x + (dx / dist) * 15
            spawnZ = npc.position.z + (dz / dist) * 15
        end
    end

    local loadingData = VehicleLoadingData.new()
    loadingData:setFilename(vehicleFile)
    loadingData:setPosition(spawnX, nil, spawnZ)
    loadingData:setRotation(0, npc.rotation.y or 0, 0)

    -- Use the player's farm so createAgent/setAITarget work (spectator farm blocks AI helpers)
    local playerFarmId = (g_currentMission and g_currentMission.player and g_currentMission.player.farmId) or 1
    loadingData:setOwnerFarmId(playerFarmId)
    loadingData:setPropertyState(VehiclePropertyState.OWNED)
    loadingData:setIsRegistered(true)
    loadingData:setAddToPhysics(true)
    loadingData:setIsSaved(false)

    loadingData:load(function(_, loadedVehicles, loadingState, args)
        -- Clear pending flag regardless of outcome
        npc.pendingVehicleLoad = false

        -- VehicleLoadingData calls back as (callbackTarget, loadedVehicles, loadingState, callbackArguments).
        -- loadedVehicles is a list; the root vehicle is entry [1].
        local vehicle = loadedVehicles and loadedVehicles[1] or nil
        if vehicle and VehicleLoadingState ~= nil and loadingState ~= VehicleLoadingState.OK then
            vehicle = nil
        end

        if vehicle then
            -- Guard: NPC must still be in DRIVING state and awake
            if not npc.isActive or npc.aiState ~= "driving" or npc.isSleeping then
                if self.settings.debugMode then
                    print(string.format("[NPC Favor] spawnNPCCar: discarding orphan vehicle for %s (state=%s sleeping=%s)",
                        npc.name or "?", tostring(npc.aiState), tostring(npc.isSleeping)))
                end
                pcall(function() if vehicle.delete then vehicle:delete() end end)
                if callback then callback(nil) end
                return
            end
            -- Guard: race condition — if a second spawn somehow completed first, discard this one
            if npc.realCar then
                if self.settings.debugMode then
                    print(string.format("[NPC Favor] spawnNPCCar: race condition discard for %s", npc.name or "?"))
                end
                pcall(function() if vehicle.delete then vehicle:delete() end end)
                if callback then callback(npc.realCar) end
                return
            end
            npc.realCar = vehicle
            vehicle.isNPCVehicle = true
            self:lockNPCVehicle(vehicle)
            self:seatNPCInVehicle(npc, vehicle)
            self:startNPCCarDriving(npc, vehicle)
            if self.settings.debugMode then
                print(string.format("[NPC Favor] Commute vehicle spawned for %s — %s",
                    npc.name or "?", vehicleFile))
            end
        else
            -- Spawn failed: restore entity visibility (was hidden in startCommute)
            local entity = self.entityManager and self.entityManager.npcEntities[npc.id]
            if entity and entity.node then
                pcall(function() setVisibility(entity.node, true) end)
            end
        end
        if callback then callback(vehicle) end
    end, self, {npc = npc})
end

--- Start AI driving on the NPC's commute vehicle toward npc.driveDestination.
-- Calls prepareForAIDriving; NPCAI:updateDrivingState polls readiness and calls setAITarget.
-- @param npc      NPC data table (must have driveDestination set)
-- @param vehicle  Spawned commute vehicle
function NPCSystem:startNPCCarDriving(npc, vehicle)
    if not vehicle or not npc.driveDestination then return end
    if not vehicle.createAgent or not vehicle.setAITarget then return end

    -- Minimal task proxy: called back by AIDrivable when target is reached or errors
    local task = {
        onTargetReached = function()
            npc.vehicleReachedTarget = true
        end,
        onError = function(_, msg)
            if self.settings.debugMode then
                print("[NPC Favor] AI commute error for " .. (npc.name or "?") .. ": " .. tostring(msg))
            end
        end,
    }
    npc.realCarTask = task
    npc.realCarPreparing = true

    pcall(function()
        vehicle:createAgent(1)
        vehicle:prepareForAIDriving()
    end)

    if self.settings.debugMode then
        print(string.format("[NPC Favor] AI driving prepared for %s → (%.0f, %.0f)",
            npc.name or "?", npc.driveDestination.x, npc.driveDestination.z))
    end
end

--- Remove an NPC's commute vehicle and restore their walking character.
-- @param npc  NPC data table
function NPCSystem:removeNPCCar(npc)
    if not npc.realCar then return end

    -- Stop AI driving cleanly before removing
    pcall(function()
        if npc.realCar.unsetAITarget then npc.realCar:unsetAITarget() end
        if npc.realCar.deleteAgent   then npc.realCar:deleteAgent()   end
    end)
    npc.realCarTask     = nil
    npc.realCarPreparing = nil
    npc.vehicleReachedTarget = nil

    -- Restore walking entity visibility
    local entity = self.entityManager and self.entityManager.npcEntities[npc.id]
    if entity and entity.node then
        pcall(function() setVisibility(entity.node, true) end)
    end
    npc.isSeatedInVehicle = false

    -- Remove vehicle from world (Vehicle:delete is the real FS25 API)
    pcall(function()
        if npc.realCar and npc.realCar.delete then npc.realCar:delete() end
    end)
    npc.realCar = nil
end

--- Activate an NPC's parked tractor for field work (hybrid mode).
-- Seats the NPC in the tractor and starts AI field work.
-- Called when NPC enters WORKING state.
-- @param npc  NPC data table
-- =========================================================
-- Real AI tillage via AIJobFieldWork + temporary field ownership
-- =========================================================
-- AIJobFieldWork refuses to work a field the job's farm does not own, and NPC
-- farms aren't real land-owning farms (the engine has no farm-creation API). So
-- we TEMPORARILY transfer the field's farmland to a real farm (the local
-- player's) for the duration of the job, then restore the original owner when it
-- ends. The farmland file is written by FarmlandManager:saveToXMLFile, which the
-- base game calls INSIDE FSCareerMissionInfo:saveToXMLFile. This mod's own save
-- function is appended to that one, so it runs after the farmland file is
-- written: restoreAllOwnershipFlips there cannot keep a flip off the disk.
-- writeFarmlandWithOriginalOwners (hooked on FarmlandManager:saveToXMLFile in
-- main.lua) puts the original owners into the manager's table for the length of
-- the write only, so the file never holds a borrowed owner and a job that is
-- still running keeps its borrowed farm.

--- Flip a farmland's owner to toFarmId, remembering the original for restore.
function NPCSystem:_flipFarmlandOwnership(farmlandId, toFarmId)
    if not g_farmlandManager or not farmlandId then return false end
    self._ownershipFlips = self._ownershipFlips or {}
    if self._ownershipFlips[farmlandId] == nil then
        self._ownershipFlips[farmlandId] = g_farmlandManager:getFarmlandOwner(farmlandId) or 0
    end
    local ok = false
    pcall(function() ok = g_farmlandManager:setLandOwnership(farmlandId, toFarmId) end)
    return ok
end

--- Restore a single flipped farmland to its original owner (idempotent).
function NPCSystem:_restoreFarmlandOwnership(farmlandId)
    if not g_farmlandManager or not farmlandId or not self._ownershipFlips then return end
    local original = self._ownershipFlips[farmlandId]
    if original == nil then return end
    pcall(function() g_farmlandManager:setLandOwnership(farmlandId, original) end)
    self._ownershipFlips[farmlandId] = nil
end

--- Restore the ownership flip for a specific NPC's field, if any.
function NPCSystem:_restoreNPCFieldOwnership(npc)
    if npc._ownedFarmland then
        self:_restoreFarmlandOwnership(npc._ownedFarmland)
        npc._ownedFarmland = nil
    end
end

--- Restore ALL flipped farmlands (town teardown and mission delete), so no
-- temporary ownership ever persists.
function NPCSystem:restoreAllOwnershipFlips()
    if not self._ownershipFlips or not g_farmlandManager then return end
    for farmlandId, original in pairs(self._ownershipFlips) do
        pcall(function() g_farmlandManager:setLandOwnership(farmlandId, original) end)
    end
    self._ownershipFlips = {}
    for _, npc in ipairs(self.activeNPCs) do
        npc._ownedFarmland = nil
    end
end

--- Run the farmland file write with the ORIGINAL owner of every flipped parcel.
-- Only the manager's owner table is swapped (no message is published, no job sees a
-- change), and it is put back even when the write raises an error.
-- @param farmlandManager  the FarmlandManager the write is for
-- @param superFunc        the base FarmlandManager.saveToXMLFile
-- @return whatever the base write returns
function NPCSystem:writeFarmlandWithOriginalOwners(farmlandManager, superFunc, ...)
    local flips = self._ownershipFlips
    local mapping = farmlandManager and farmlandManager.farmlandMapping
    if flips == nil or mapping == nil or next(flips) == nil then
        return superFunc(farmlandManager, ...)
    end
    local ids, borrowed = {}, {}
    for farmlandId, original in pairs(flips) do
        ids[#ids + 1] = farmlandId
        borrowed[farmlandId] = mapping[farmlandId]   -- nil is kept: an unmapped parcel is put back unmapped
        mapping[farmlandId] = original
    end
    -- Lua 5.1: no table.pack. The base write returns one value (true or false).
    local ok, result = pcall(superFunc, farmlandManager, ...)
    for _, farmlandId in ipairs(ids) do
        mapping[farmlandId] = borrowed[farmlandId]
    end
    if not ok then error(result, 0) end
    return result
end

--- Classify what job a field needs right now by reading its crop + growth state.
-- Uses FieldState (verified: FieldState.new():update(x,z) -> fruitTypeIndex /
-- growthState) + FruitTypeDesc growth predicates.
-- @param field  assignedField-style table with .center
-- @return string  "open" (no crop / stubble: tillable + sowable), "harvest"
--                 (ripe crop), or "protect" (growing crop, never touched).
function NPCSystem:getFieldJobType(field)
    if not field or not field.center or FieldState == nil then return "open" end

    local fruitIndex, growth
    local ok = pcall(function()
        local fs = FieldState.new()
        fs:update(field.center.x, field.center.z)
        fruitIndex = fs.fruitTypeIndex
        growth = fs.growthState
    end)
    if not ok then return "open" end

    -- No crop (or unknown) -> open ground: tillable and sowable.
    local unknown = (FruitType and FruitType.UNKNOWN) or 0
    if not fruitIndex or fruitIndex == unknown or fruitIndex == 0 then
        return "open"
    end

    local fruitDesc = g_fruitTypeManager and g_fruitTypeManager:getFruitTypeByIndex(fruitIndex)
    if fruitDesc then
        if fruitDesc.getIsHarvestable and fruitDesc:getIsHarvestable(growth) then
            return "harvest"   -- ripe: harvesters only
        end
        if fruitDesc.getIsCut and fruitDesc:getIsCut(growth) then
            return "open"      -- stubble after harvest: fine to work under
        end
        if fruitDesc.getIsGrowing and fruitDesc:getIsGrowing(growth) then
            return "protect"   -- growing crop: never plow or cut it
        end
    end
    -- Unclassified but a crop is present: protect it rather than risk destroying it.
    return "protect"
end

--- Start real AI tillage for an NPC: temporarily own the field, run AIJobFieldWork.
-- @return boolean  true if the tillage job started
function NPCSystem:startNPCFieldWorkOwned(npc)
    local vehicle = npc.realTractor
    if not vehicle or not g_currentMission or not g_currentMission.aiJobTypeManager then return false end
    if AIJobType == nil or AIJobType.FIELDWORK == nil or not g_farmlandManager then return false end

    -- This path temporarily flips farmland ownership to make AIJobFieldWork run. Never
    -- do that to land the player already owns: it is both the wrong tool and it makes
    -- the land-steal worse (George ENGINE ACK 2026-08-07).
    -- [RSF-F206] hole one. This guard used to be
    --     self:isPlayerOwnedFarmland(npc.assignedField.id)
    -- and every selector record carried id 0 because native Field has no farmlandId,
    -- so the guard's own early return (`farmlandId == 0 -> not player owned`) passed
    -- every field straight through. Admission now resolves from the record's centre.
    local targetStatus, targetRecord = self:admitWorkTarget(npc)
    if targetStatus ~= NPCLandAdmission.ALLOW then
        self:_logLandRefusal(npc, "startNPCFieldWorkOwned", targetStatus)
        if npc.assignedField ~= nil and targetRecord == npc.assignedField then
            npc.assignedField = nil
        end
        return false
    end

    -- Needs a field-work-capable combo (tractor + lowerable implement with work areas).
    local canFieldWork = false
    pcall(function() canFieldWork = vehicle.getCanStartFieldWork ~= nil and vehicle:getCanStartFieldWork() end)
    if not canFieldWork then return false end

    -- Guardrail: shared AI hire limit + our own cap.
    local aiSystem = g_currentMission.aiSystem
    if aiSystem and aiSystem.getAILimitedReached and aiSystem:getAILimitedReached() then return false end
    if self:countActiveNPCAIJobs() >= (self.MAX_NPC_AI_JOBS or 2) then return false end

    local field = npc.assignedField or (npc.assignedFields and npc.assignedFields[1])
    if not field or not field.center then return false end
    local cx, cz = field.center.x, field.center.z

    -- Job-to-field matching: run the AI only when the field's current need matches
    -- this NPC's job role. "open" (no crop / stubble) is worked by tillers + sowers;
    -- "harvest" (ripe) by harvesters; a "protect" (growing) field is never touched.
    -- A mismatch falls through to GoTo driving (drive/inspect).
    local need = self:getFieldJobType(field)
    local role = self:getNPCJobRole(npc)
    local matches = (need == "harvest" and role == "harvest")
        or (need == "open" and (role == "till" or role == "sow"))
    if not matches then
        if self.settings.debugMode then
            print(string.format("[NPC Favor] %s (role=%s): field need=%s, skipping (drive/inspect)",
                npc.name or "?", role, need))
        end
        return false
    end

    local farmlandId
    pcall(function() farmlandId = g_farmlandManager:getFarmlandIdAtWorldPosition(cx, cz) end)
    if not farmlandId then return false end

    -- [RSF-F206] item 6: the ownership BORROW is its own door and it is the one
    -- irreversible act on this path. `assignedField.id` is never the value handed to
    -- the native owner write: the centre is resolved to a parcel here, and THAT id is
    -- flipped. So a synthetic centre sitting on a positive parcel would be flipped
    -- normally, which is the one thing the position judgement alone cannot stop.
    -- A synthetic record never borrows a real parcel's ownership, and a real record
    -- re-admits the parcel it actually resolved before the write.
    if NPCLandAdmission.isSyntheticRecord(field) then
        self:_logLandRefusal(npc, "startNPCFieldWorkOwned/borrow", "SYNTHETIC")
        return false
    end
    local borrowStatus = self:admitFarmlandId(farmlandId)
    if borrowStatus ~= NPCLandAdmission.ALLOW then
        self:_logLandRefusal(npc, "startNPCFieldWorkOwned/borrow", borrowStatus)
        return false
    end

    -- Temporarily own the field with a GUARDED real farm id (a guaranteed real farm).
    -- [SF-27] LANE B: the flip stays mechanically (the job needs a real farm id),
    -- but it is DEFUSED against the dedicated-server flip bug: never read
    -- getFarmId() on a dedicated server, and never or-fallback past a possible 0.
    -- SF's designation filter handles the rest (NPC ground never churns SF
    -- membership, never leaks into owned surfaces, never wipes GRLE).
    local jobFarmId = FarmManager and FarmManager.SINGLEPLAYER_FARM_ID or 1
    if g_server == nil then
        local fid = g_currentMission and g_currentMission.getFarmId and g_currentMission:getFarmId()
        if fid and fid > 0 then jobFarmId = fid end
    end
    if not self:_flipFarmlandOwnership(farmlandId, jobFarmId) then return false end
    npc._ownedFarmland = farmlandId

    local job = g_currentMission.aiJobTypeManager:createJob(AIJobType.FIELDWORK)
    if not job then self:_restoreNPCFieldOwnership(npc); return false end

    pcall(function()
        local vp = job:getNamedParameter("vehicle")
        if vp and vp.setVehicle then vp:setVehicle(vehicle) end
    end)
    pcall(function()
        local pp = job:getNamedParameter("positionAngle")
        if pp and pp.setPosition then
            pp:setPosition(cx, cz)
            pp:setAngle(0)
        end
    end)
    if not pcall(function() job:setValues() end) then
        self:_restoreNPCFieldOwnership(npc)
        return false
    end

    -- Don't charge the borrowed farm for the NPC's own work.
    job.getPricePerMs = function() return 0 end

    local valid = false
    pcall(function() valid = job:validate(jobFarmId) end)
    if not valid then
        self:_restoreNPCFieldOwnership(npc)
        return false
    end

    if not pcall(function() g_currentMission.aiSystem:startJob(job, jobFarmId) end) then
        self:_restoreNPCFieldOwnership(npc)
        return false
    end

    npc.activeAIJob = job
    npc.usingFieldWorkOwned = true
    npc.currentAction = "field work (AI)"
    -- The game's helper (createAgent) drives; hide our walking model.
    self:setNPCEntityHidden(npc, true)
    return true
end

-- =========================================================
-- Base-game AI driving via chained AIJobGoTo
-- =========================================================
-- AIJobFieldWork can't be used on NPC fields (the farm must own the field, and
-- NPC farms don't own land -> "field not owned"). AIJobGoTo has NO ownership
-- check, so we use the REAL base-game AI to DRIVE the combo (pathfinding,
-- collision avoidance, road following) across the field's row waypoints, one
-- GoTo target at a time, chaining on job completion. This is genuine game-AI
-- driving without the ownership wall. FOLLOW-UP: real tillage via AIJobFieldWork
-- would need NPC-owned farmland (setLandOwnership + a real NPC farm); deferred.

--- Start (or restart) a GoTo job to the NPC's current field waypoint.
-- @return boolean  true if the job started
function NPCSystem:startGoToWaypoint(npc)
    local vehicle = npc.realTractor
    if not vehicle or not g_currentMission or not g_currentMission.aiJobTypeManager then return false end
    if AIJobType == nil or AIJobType.GOTO == nil then return false end

    local wps = npc.goToWaypoints
    local idx = npc.goToIndex or 1
    local wp = wps and wps[idx]
    if not wp then return false end

    -- [RSF-F206] item 6: EACH chained waypoint re-admits before it creates the next
    -- native job. AIJobGoTo has no ownership check of its own, so without this a
    -- neighbour keeps driving the farmer's field one waypoint at a time after the
    -- ground changed hands under it.
    local status = self:admitWorkTarget(npc)
    if status ~= NPCLandAdmission.ALLOW then
        self:_logLandRefusal(npc, "startGoToWaypoint", status)
        return false
    end

    local job = g_currentMission.aiJobTypeManager:createJob(AIJobType.GOTO)
    if not job then return false end

    pcall(function()
        local vp = job:getNamedParameter("vehicle")
        if vp and vp.setVehicle then vp:setVehicle(vehicle) end
    end)

    -- Head toward the next waypoint for a natural final heading.
    local angle = 0
    local nextWp = wps[idx + 1]
    if nextWp and MathUtil and MathUtil.getYRotationFromDirection then
        pcall(function() angle = MathUtil.getYRotationFromDirection(nextWp.x - wp.x, nextWp.z - wp.z) end)
    end
    pcall(function()
        local pp = job:getNamedParameter("positionAngle")
        if pp and pp.setPosition then
            pp:setPosition(wp.x, wp.z)
            pp:setAngle(angle)
        end
    end)

    if not pcall(function() job:setValues() end) then return false end

    -- NPC GoTo jobs run under the spectator farm; zero the AI cost so it never
    -- tries to charge it ("Can't change money of spectator farm").
    job.getPricePerMs = function() return 0 end

    local farmId = npc.ownerFarmId or (FarmManager and FarmManager.SPECTATOR_FARM_ID) or 0
    local valid = false
    pcall(function() valid = job:validate(farmId) end)
    if not valid then return false end

    if not pcall(function() g_currentMission.aiSystem:startJob(job, farmId) end) then return false end

    npc.activeAIJob = job
    npc.goToStartTime = (g_currentMission and g_currentMission.time) or 0
    return true
end

--- Begin driving an NPC's combo across its field via chained GoTo jobs.
-- @return boolean  true if the first GoTo started (real AI driving is active)
function NPCSystem:startNPCComboGoTo(npc)
    if not npc.realTractor then return false end

    -- Respect the shared AI hire limit and our own cap so the player isn't starved.
    local aiSystem = g_currentMission and g_currentMission.aiSystem
    if aiSystem and aiSystem.getAILimitedReached and aiSystem:getAILimitedReached() then return false end
    if self:countActiveNPCAIJobs() >= (self.MAX_NPC_AI_JOBS or 2) then return false end

    local field = npc.assignedField or (npc.assignedFields and npc.assignedFields[1])
    if not field then return false end

    -- [RSF-F206] item 6: admit BEFORE getWorkPattern, because that call is what takes
    -- the field-work reservation. Refusing after it would leak a worker slot on every
    -- refusal.
    local status = self:admitFieldRecord(field)
    if status ~= NPCLandAdmission.ALLOW then
        self:_logLandRefusal(npc, "startNPCComboGoTo", status)
        return false
    end

    local waypoints
    if self.fieldWork and self.fieldWork.getWorkPattern then
        pcall(function() waypoints = self.fieldWork:getWorkPattern(npc, field) end)
    end
    if not waypoints or #waypoints == 0 then return false end

    npc.goToWaypoints = waypoints
    npc.goToIndex = 1
    npc.goToActive = true
    npc.goToFailCount = 0
    npc.usingComboFieldWork = false
    npc.currentAction = "field work (AI)"

    -- The game's helper (createAgent) occupies the cab; hide our walking model.
    self:setNPCEntityHidden(npc, true)

    if self:startGoToWaypoint(npc) then
        return true
    end

    -- Could not start the first GoTo; roll back.
    npc.goToActive = false
    npc.goToWaypoints = nil
    npc.goToIndex = nil
    self:setNPCEntityHidden(npc, false)
    return false
end

--- Advance the GoTo chain when a waypoint job finishes. Detects likely failures
-- (a job that stopped almost immediately) and gives up after a few in a row.
-- @param npc        the NPC whose GoTo just stopped
-- @param aiMessage  the stop message (unused; timing is the reliable signal)
function NPCSystem:advanceNPCGoTo(npc, aiMessage)
    if not npc.goToActive then return end

    -- A GoTo that stops within ~1s almost certainly failed to path rather than
    -- actually drove somewhere. Class-name detection of the AIMessage is unreliable.
    local now = (g_currentMission and g_currentMission.time) or 0
    local elapsed = now - (npc.goToStartTime or now)
    if elapsed >= 0 and elapsed < 1000 then
        npc.goToFailCount = (npc.goToFailCount or 0) + 1
    else
        npc.goToFailCount = 0
    end

    if (npc.goToFailCount or 0) >= 3 then
        -- The AI can't drive this field; stop and let the NPC idle out.
        self:stopNPCGoTo(npc)
        return
    end

    npc.goToIndex = (npc.goToIndex or 1) + 1
    if npc.goToIndex > #(npc.goToWaypoints or {}) then
        npc.goToIndex = 1  -- loop the field pass until the NPC leaves WORKING
    end

    if not self:startGoToWaypoint(npc) then
        self:stopNPCGoTo(npc)
    end
end

--- Stop an NPC's GoTo chain cleanly (order avoids re-entrancy via onAIJobStopped).
function NPCSystem:stopNPCGoTo(npc)
    npc.goToActive = false
    npc.goToWaypoints = nil
    npc.goToIndex = nil
    local job = npc.activeAIJob
    npc.activeAIJob = nil  -- clear BEFORE stopJob so onAIJobStopped won't re-match
    if job then
        pcall(function() g_currentMission.aiSystem:stopJob(job) end)
    end
    self:unseatNPCFromVehicle(npc)
end

--- Count NPCs that currently hold (or are loading) an on-demand field-work
-- vehicle. Used to cap concurrent spawns for performance.
-- @return number  count of active/pending field vehicles
function NPCSystem:countActiveFieldVehicles()
    local n = 0
    for _, npc in ipairs(self.activeNPCs) do
        if npc.realTractor or npc._pendingFieldSpawn then
            n = n + 1
        end
    end
    return n
end

--- On-demand field-work vehicle spawn. Called when an NPC reaches their field and
-- enters WORKING (NPCAI:startWorking). Reads the field's CURRENT need, spawns
-- matching equipment at the field edge (async), then seats the NPC + starts the AI
-- job inside the spawn callback. The vehicle is despawned again when the NPC leaves
-- WORKING (NPCAI:setState). Because the role + equipment are decided here, at work
-- time, from the live field, they can never go stale the way pre-spawned ones did.
-- @param npc  NPC data table (should be at its assigned field, in WORKING state)
-- @return boolean  true if a spawn was started (caller should NOT show the prop)
function NPCSystem:spawnFieldWorkVehicle(npc)
    -- Mode / capability guards.
    if not self.settings.npcDriveVehicles then return false end
    local mode = self.settings.npcVehicleMode
    if mode ~= "realistic" and mode ~= "hybrid" then return false end
    if not g_currentMission or not g_currentMission:getIsServer() then return false end
    if not VehicleLoadingData then return false end

    -- Already have (or are loading) a vehicle for this NPC: don't double-spawn.
    if npc.realTractor or npc._pendingFieldSpawn then return false end

    -- Need an assigned field to work.
    local field = npc.assignedField or (npc.assignedFields and npc.assignedFields[1])
    if not field or not field.center then return false end

    -- [RSF-F206] item 6: admit BEFORE the vehicle load is requested, not only after it
    -- returns. The load is asynchronous and the callback below is a terminal site in
    -- its own right; refusing only there would still have spent the spawn.
    local spawnStatus = self:admitFieldRecord(field)
    if spawnStatus ~= NPCLandAdmission.ALLOW then
        self:endAttemptOnLandRefusal(npc, "spawnFieldWorkVehicle", spawnStatus)
        return false
    end
    -- [RSF-F206] item 9: capture the parcel this attempt was admitted for, so each
    -- re-admission across the async gap can compare it to the NPC's CURRENT assignment.
    -- A changed target is a refusal, never an inherited permission.
    local admittedParcel = field.farmlandId
    local admittedRecord = field

    -- Concurrency cap for performance; extra NPCs work the field on foot.
    if self:countActiveFieldVehicles() >= (self.MAX_FIELD_VEHICLES or 4) then
        if self.settings.debugMode then
            print(string.format("[NPC Favor] Field-vehicle cap reached — %s works on foot", npc.name or "?"))
        end
        return false
    end

    -- Re-evaluate the role from the field's CURRENT state. Clearing these cached
    -- values is the crux of the on-demand fix: getNPCJobRole / getWorkVehicleFilename
    -- rebuild the role and combo from the live field instead of an init snapshot.
    npc.jobRole = nil
    npc._harvestComboIndex = nil

    -- Growing crop -> nothing to work. Don't spawn equipment; the NPC just visits
    -- on foot. This structurally eliminates plow/combine-on-standing-crop.
    -- B2 exception: treat role sprays a growing crop (visual only; B4 does the work).
    local need = self:getFieldJobType(field)
    if need == "protect" and not npc._pendingTreat then
        if self.settings.debugMode then
            print(string.format("[NPC Favor] %s: field has a growing crop — no equipment, visiting on foot", npc.name or "?"))
        end
        return false
    end

    npc._pendingFieldSpawn = true

    self:spawnNPCTractor(npc, function(vehicle)
        -- Clear the pending flag FIRST so the concurrency cap never leaks a slot,
        -- whatever path we take below.
        npc._pendingFieldSpawn = false

        -- The NPC may have left WORKING (storm, go-home, break) while we loaded
        -- async. Never strand a vehicle: remove it and bail. If the spawn itself
        -- failed (vehicle == nil), there is nothing to remove and the NPC simply
        -- works the field on foot.
        -- [RSF-F206] a land refusal raised by the tractor-load leg lands here. It is
        -- NOT an ordinary spawn failure: an ordinary one leaves the NPC working the
        -- field on foot, which on refused ground is the defect itself.
        local carriedRefusal = npc._landRefusedDuringSpawn
        npc._landRefusedDuringSpawn = nil
        if carriedRefusal ~= nil then
            if npc.realTractor then
                pcall(function() self:removeNPCTractor(npc) end)
            end
            self:endAttemptOnLandRefusal(npc, "spawnNPCTractor/load", carriedRefusal)
            return
        end

        if not vehicle or npc.aiState ~= "working" or not npc.realTractor then
            if npc.realTractor then
                pcall(function() self:removeNPCTractor(npc) end)
            end
            return
        end

        -- [RSF-F206] item 9: re-admit across the async gap, in the ACTIVATION callback,
        -- before activateNPCTractor runs. Neither leg of the spawn reads land today:
        -- the tractor-load leg checks _pendingFieldSpawn and aiState, the
        -- implement-attach leg re-checks tractor identity. The captured parcel is
        -- compared to the NPC's current assignment, so a target that changed while we
        -- loaded is a refusal rather than an inherited permission.
        local current = self:_workTargetRecord(npc)
        local gapStatus = self:admitFieldRecord(current)
        local sameTarget = (current == admittedRecord)
            or (current ~= nil and admittedParcel ~= nil and current.farmlandId == admittedParcel)
        if gapStatus ~= NPCLandAdmission.ALLOW or not sameTarget then
            -- THIS CALLBACK IS A TERMINAL SITE IN ITS OWN RIGHT. startWorking has
            -- already set WORKING and called initFieldWork, which took the reservation
            -- and planted fieldWorkPath, BEFORE any vehicle existed, and this callback's
            -- own failure path leaves the NPC working the field ON FOOT. A refusal that
            -- fired only inside activateNPCTractor, or only at the five-second sweep,
            -- would leave a neighbour walking the farmer's rows with no tractor for up
            -- to ten minutes.
            pcall(function() self:removeNPCTractor(npc) end)
            self:endAttemptOnLandRefusal(npc, "spawnFieldWorkVehicle/callback",
                sameTarget and gapStatus or "TARGET_CHANGED")
            return
        end

        -- Seat the NPC and start the AI job (tillage -> GoTo -> kinematic fallback).
        -- [RSF-F206] item 4: the return is CAPTURED now. A land refusal ends the
        -- attempt here instead of being discarded inside the pcall.
        local started, landStatus
        pcall(function() started, landStatus = self:activateNPCTractor(npc) end)
        if not started and landStatus ~= nil then
            pcall(function() self:removeNPCTractor(npc) end)
            self:endAttemptOnLandRefusal(npc, "activateNPCTractor/callback", landStatus)
        end
    end)

    return true
end

--- Seat the NPC and start the best available job.
-- [RSF-F206] item 4. THE SIGNATURE IS TWO VALUES: the existing boolean FIRST, so
-- nothing that reads it today changes meaning, and the admission status SECOND.
-- An ordinary failure (AI capacity, a missing implement) returns its existing boolean
-- with NO status, which preserves the visual fallback. A LAND refusal returns false
-- with DENY_PLAYER, UNAVAILABLE or INVALID, and the caller stops the attempt.
-- @return boolean started, string|nil landStatus
function NPCSystem:activateNPCTractor(npc)
    if not npc.realTractor then return false end

    -- THE LAND STATUS IS CONSULTED BEFORE THE FALLBACK CHAIN, NOT AFTER IT. A check
    -- placed inside startNPCFieldWorkOwned alone, with the boolean still meaning
    -- "try the next fallback", would drive the neighbour to the refused parcel via
    -- GoTo or work it kinematically until the sweep fires, which is the exact churn
    -- this repair exists to end.
    local status = self:admitWorkTarget(npc)
    if status ~= NPCLandAdmission.ALLOW then
        self:_logLandRefusal(npc, "activateNPCTractor", status)
        return false, status
    end

    -- 1. Real AI TILLAGE via AIJobFieldWork with temporary field ownership
    --    (the AI actually works the ground).
    if self:startNPCFieldWorkOwned(npc) then
        print(string.format("[NPC Favor] %s tilling field via base-game AI (temp ownership)", npc.name or "?"))
        return true
    end

    -- 2. Real AI DRIVING via chained AIJobGoTo (no ownership needed; drives but
    --    does not till). Used when there's no implement or the ownership flip fails.
    if self:startNPCComboGoTo(npc) then
        print(string.format("[NPC Favor] %s driving combo via base-game AI (GoTo)", npc.name or "?"))
        return true
    end

    -- 3. Kinematic visual fallback (AI hire limit reached, etc.).
    self:seatNPCInVehicle(npc, npc.realTractor)
    npc.usingComboFieldWork = true
    npc.currentAction = "field work"
    print(string.format("[NPC Favor] %s working field with combo (visual fallback)", npc.name or "?"))
    return true
end

--- Deactivate an NPC's tractor after field work (hybrid mode).
-- Unseats the NPC and stops AI. Tractor stays parked where it is.
-- Called when NPC leaves WORKING state.
-- @param npc  NPC data table
function NPCSystem:deactivateNPCTractor(npc)
    if not npc.realTractor then return end

    npc.usingComboFieldWork = false

    if npc.goToActive then
        -- Stop the base-game AI GoTo chain (also unseats).
        self:stopNPCGoTo(npc)
    else
        -- Stop any AI job (no-op in visual mode) and unseat, restoring the walking model
        self:stopNPCFieldWork(npc)
        self:unseatNPCFromVehicle(npc)
    end

    print(string.format("[NPC Favor] %s left tractor (parked at field)", npc.name or "?"))
end

--- Initialize real vehicles for all farmer NPCs (called after NPC init).
-- Modes: "hybrid" = spawn parked tractors at fields (activated when NPC works),
--        "realistic" = spawn + immediately available for AI,
--        "visual" = no real vehicles (prop-only).
function NPCSystem:initializeNPCVehicles()
    if not self.settings.npcDriveVehicles then return end
    local mode = self.settings.npcVehicleMode
    if mode ~= "realistic" and mode ~= "hybrid" then return end
    if not g_currentMission:getIsServer() then return end  -- server authority only

    -- Validate vehicle pools against the store once, so on-demand spawns have a
    -- ready pool to draw from.
    self:validateVehiclePools()

    if #self.TRACTOR_POOL == 0 then
        print("[NPC Favor] No valid tractors available — on-demand field vehicles disabled")
        return
    end

    -- On-demand model: vehicles are NOT pre-spawned/parked at fields anymore. Each
    -- NPC's equipment is spawned at the field edge when they actually enter WORKING
    -- (NPCSystem:spawnFieldWorkVehicle), matched to the field's CURRENT need, and
    -- despawned when they leave. This structurally removes the stale-equipment
    -- mismatch that came from deciding a role once at init from a field snapshot.
    print("[NPC Favor] Field vehicles are on-demand (spawn at work start, despawn on leave)")
end

--- Switch vehicle mode at runtime (called from console command).
-- @param oldMode  Previous mode string
-- @param newMode  New mode string ("hybrid", "realistic", or "visual")
function NPCSystem:switchVehicleMode(oldMode, newMode)
    if oldMode == newMode then return end

    if newMode == "visual" then
        -- Despawn all real vehicles
        for _, npc in ipairs(self.activeNPCs) do
            if npc.realTractor then
                self:removeNPCTractor(npc)
            end
        end
        print("[NPC Favor] Switched to visual mode — real vehicles removed")
    elseif newMode == "realistic" or newMode == "hybrid" then
        -- Remove existing vehicles first (clean slate)
        for _, npc in ipairs(self.activeNPCs) do
            if npc.realTractor then
                self:removeNPCTractor(npc)
            end
        end
        -- Spawn fresh
        self:initializeNPCVehicles()
        print(string.format("[NPC Favor] Switched to %s mode — spawning vehicles", newMode))
    end
end

--- Lock an NPC vehicle so the player cannot enter it.
-- Uses three independent layers that each prevent entry on their own:
-- 1) Remove from VehicleSystem.interactiveVehicles (no E prompt)
-- 2) Override getDistanceToNode to return math.huge (invisible to proximity)
-- 3) Override interact() to no-op (blocks entry if proximity somehow fires)
-- Also schedules a delayed re-lock because async vehicle finalization
-- can re-register the vehicle after our initial lock.
function NPCSystem:lockNPCVehicle(vehicle)
    if not vehicle then return end

    local function applyLock(v)
        -- Layer 1: Remove from interactive vehicles list
        pcall(function()
            if g_currentMission and g_currentMission.vehicleSystem then
                g_currentMission.vehicleSystem:removeInteractiveVehicle(v)
            end
        end)

        -- Layer 2: Override getDistanceToNode — makes vehicle invisible to
        -- the proximity scan in BaseMission:getInteractiveVehicleInRange()
        v.getDistanceToNode = function(self, node)
            self.interactionFlag = Vehicle.INTERACTION_FLAG_NONE or 0
            return math.huge
        end

        -- Layer 3: Override interact() on instance — blocks the E key action
        v.interact = function(self, player) return end

        -- Layer 4: Prevent Tab-cycling
        pcall(function()
            if v.setIsTabbable then v:setIsTabbable(false) end
        end)
        pcall(function()
            if v.spec_enterable then
                v.spec_enterable.isTabbable = false
                v.spec_enterable.isEnterable = false
            end
        end)
    end

    -- Apply immediately
    applyLock(vehicle)

    -- Re-apply after a short delay — async vehicle finalization may
    -- re-register the vehicle with VehicleSystem after our initial lock
    if g_currentMission and g_currentMission.addDelayedCallback then
        pcall(function()
            g_currentMission:addDelayedCallback(function()
                if vehicle ~= nil then
                    applyLock(vehicle)
                end
            end, 2000) -- 2 second delay
        end)
    end

    -- Also schedule a one-shot delayed re-lock via our own timer
    if not vehicle._npcLockScheduled then
        vehicle._npcLockScheduled = true
        self._pendingVehicleLocks = self._pendingVehicleLocks or {}
        table.insert(self._pendingVehicleLocks, {
            vehicle = vehicle,
            timer = 3.0  -- seconds until re-lock
        })
    end
end

--- Eject the player from any NPC vehicle they've managed to enter.
-- This is the nuclear fallback — runs every 2 seconds in the update loop.
function NPCSystem:ejectPlayerFromNPCVehicles()
    for _, npc in ipairs(self.activeNPCs) do
        if npc.realTractor then
            pcall(function()
                local vehicle = npc.realTractor
                if vehicle.spec_enterable and vehicle.spec_enterable.isControlled then
                    -- Player somehow got into this NPC vehicle — eject them
                    if vehicle.spec_enterable.exitVehicle then
                        vehicle.spec_enterable:exitVehicle()
                    elseif vehicle.leaveVehicle then
                        vehicle:leaveVehicle()
                    end
                    print(string.format("[NPC Favor] Ejected player from %s's tractor!", npc.name or "?"))

                    -- Re-apply full lockdown
                    vehicle._npcLockScheduled = nil
                    self:lockNPCVehicle(vehicle)
                end
            end)

            -- Also ensure lock is maintained every check cycle
            -- (vehicle may have been re-registered by VehicleSystem)
            pcall(function()
                local v = npc.realTractor
                if g_currentMission and g_currentMission.vehicleSystem then
                    g_currentMission.vehicleSystem:removeInteractiveVehicle(v)
                end
                v.interact = function(self, player) return end
                v.getDistanceToNode = function(self, node)
                    self.interactionFlag = 0
                    return math.huge
                end
            end)
        end
    end
end

--- Get a position at the edge of a field closest to the nearest road spline.
-- Used to position NPCs at field edges rather than field centers when they
-- are "planning" or "inspecting" their fields.
-- @param field  Field data table (from g_fieldManager.fields or assignedFields entry)
-- @return x, z  World position at field edge, or nil if field is invalid
function NPCSystem:getFieldEdgePosition(field)
    if not field then
        return nil, nil
    end

    -- Get field center position
    local cx, cz = nil, nil

    pcall(function()
        if field.center then
            cx = field.center.x
            cz = field.center.z
        elseif field.posX and field.posZ then
            cx = field.posX
            cz = field.posZ
        elseif field.rootNode then
            local ok, fx, _, fz = pcall(getWorldTranslation, field.rootNode)
            if ok and fx then
                cx = fx
                cz = fz
            end
        end
    end)

    if not cx or not cz then
        return nil, nil
    end

    -- Try to find nearest road spline via AI pathfinder
    local splineX, splineZ = nil, nil
    pcall(function()
        if self.aiSystem and self.aiSystem.pathfinder and self.aiSystem.pathfinder.findNearestSpline then
            local ok, sx, _, sz = pcall(self.aiSystem.pathfinder.findNearestSpline,
                self.aiSystem.pathfinder, cx, 0, cz, 100)
            if ok and sx then
                splineX = sx
                splineZ = sz
            end
        end
    end)

    if splineX and splineZ then
        -- Position at field edge closest to the spline
        -- Direction from field center to spline
        local dirX = splineX - cx
        local dirZ = splineZ - cz
        local dist = math.sqrt(dirX * dirX + dirZ * dirZ)
        if dist > 0.1 then
            -- Normalize and offset 10-15m from center toward road
            local edgeDist = 10 + math.random() * 5
            local ex = cx + (dirX / dist) * edgeDist
            local ez = cz + (dirZ / dist) * edgeDist
            return ex, ez
        end
    end

    -- Fallback: offset 10-15m from field center in a random direction
    local angle = math.random() * math.pi * 2
    local offset = 10 + math.random() * 5
    local ex = cx + math.cos(angle) * offset
    local ez = cz + math.sin(angle) * offset
    return ex, ez
end

--- Main update loop, called every frame by the mission.
-- Converts dt from milliseconds to seconds, then dispatches to subsystems.
-- Server: runs full simulation + periodic multiplayer sync.
-- Client: UI rendering + proximity checks using synced positions.
-- @param dt  Delta time in milliseconds (from FS25 engine)
function NPCSystem:update(dt)
    if not self.settings.enabled or not self.isInitialized then
        return
    end

    -- RSF-F357 section 9b: the shared 2-second work-page refresh and the farm
    -- change clear, on both sides (presentation timing, never a favour clock).
    if self.tickPersonalWork ~= nil then
        self:tickPersonalWork(dt)
    end

    -- FS25 passes dt in milliseconds - convert to seconds for all timers/movement
    dt = dt / 1000

    self.updateCounter = self.updateCounter + 1

    -- RSF-F357: during person WAITING or FAILED the server fills no town place,
    -- accepts or advances no work, mutates no trust and publishes no ready town.
    if self.isServer and self.people ~= nil and not self.people:isReady() then
        if self.settingsPanel then
            self.settingsPanel:update()
        end
        return
    end

    -- Both server and client need player position for proximity checks / UI
    self:updatePlayerPosition()

    -- Periodically relocate far-away NPCs near the player (server only —
    -- clients receive authoritative positions via sync events)
    if self.isServer then
        self.relocateTimer = self.relocateTimer + dt
        if self.relocateTimer >= self.RELOCATE_INTERVAL then
            self.relocateTimer = 0
            self:relocateFarNPCs()
        end
    end

    if self.isServer then
        -- SERVER: Full simulation
        self:updateNPCs(dt)                    -- AI states + entity positions
        self.contractorBridge:update(dt)       -- Sync ContractorMod worker positions
        self.scheduler:update(dt)              -- Time tracking + daily events
        self.favorSystem:update(dt)            -- Favor timers + generation
        self.relationshipManager:update(dt)    -- Mood decay + behavior updates
        self.interactionUI:update(dt)          -- Timers + logic only (no rendering)
        if self.favorHUD then
            self.favorHUD:update(dt)           -- HUD edit mode auto-exit checks
        end

        -- Check emergent events once per game hour
        local currentHour = self.scheduler:getCurrentHour()
        if self.eventScheduler and currentHour ~= self.eventScheduler.lastCheckHour then
            self.eventScheduler.lastCheckHour = currentHour
            local weatherFactor = self:getWeatherFactor()
            local currentDay = self.scheduler:getCurrentDay()
            self:updateEventScheduler(currentHour, currentDay, weatherFactor)
        end

        -- Update town reputation every ~10 seconds (not every frame)
        self.reputationTimer = (self.reputationTimer or 0) + dt
        if self.reputationTimer >= 10 then
            self.reputationTimer = 0
            self:updateTownReputation()
        end

        -- NPC vehicle protection: process pending locks + eject player
        self.vehicleCheckTimer = (self.vehicleCheckTimer or 0) + dt
        if self.vehicleCheckTimer >= 2 then  -- check every 2 seconds
            self.vehicleCheckTimer = 0
            self:ejectPlayerFromNPCVehicles()
        end

        -- Periodic auto-save (every 5 real minutes) to prevent data loss on crash
        self.autoSaveTimer = (self.autoSaveTimer or 0) + dt
        if self.autoSaveTimer >= 300 then
            self.autoSaveTimer = 0
            if g_currentMission and g_currentMission.missionInfo and self.isInitialized then
                self:saveToXMLFile(g_currentMission.missionInfo)
            end
        end

        -- Bug 1 fix: orphan vehicle cleanup — remove vehicles whose NPC left DRIVING state
        -- after the async spawn completed (e.g. NPC went to sleep mid-commute).
        self.orphanCheckTimer = (self.orphanCheckTimer or 0) + dt
        if self.orphanCheckTimer >= 15 then
            self.orphanCheckTimer = 0
            for _, npc in ipairs(self.activeNPCs) do
                if npc.realCar and npc.aiState ~= "driving" and not npc.pendingVehicleLoad then
                    if self.settings.debugMode then
                        print(string.format("[NPC Favor] Orphan vehicle cleanup: removing car for %s (state=%s)",
                            npc.name or "?", tostring(npc.aiState)))
                    end
                    self:removeNPCCar(npc)
                end
            end
        end

        -- Bug 4 fix: deferred field assignment for NPCs whose field was nil at init
        -- (g_fieldManager.fields may have been empty when the NPC was first created).
        self.fieldRetryTimer = (self.fieldRetryTimer or 0) + dt
        if self.fieldRetryTimer >= 5 then
            self.fieldRetryTimer = 0

            -- Evict any NPC doing unsolicited work on player-owned land. Catches saves
            -- made before this fix and anything that slipped past the assign-time gates:
            -- stop the AI job (also restores any borrowed ownership and unseats), despawn
            -- the combo, drop the assignment so the NPC re-picks a legal field and leaves.
            -- Player-accepted favours are a separate path and are not touched here.
            for _, npc in ipairs(self.activeNPCs) do
                local onPlayerLand = false
                if npc.assignedField then
                    onPlayerLand = self:isPlayerOwnedFarmland(npc.assignedField.id)
                    -- Synthetic fields carry id 0, so judge those by where they landed.
                    if not onPlayerLand and npc.assignedField.center then
                        onPlayerLand = self:isPlayerOwnedAtPosition(
                            npc.assignedField.center.x, npc.assignedField.center.z)
                    end
                end
                if onPlayerLand then
                    print(string.format("[NPC Favor] %s was working player-owned farmland %s - stopping and leaving",
                        npc.name or "?", tostring(npc.assignedField.id)))
                    pcall(function() self:stopNPCFieldWork(npc) end)
                    pcall(function() self:removeNPCTractor(npc) end)
                    npc.assignedField = nil
                    npc._fieldRetryAge = 0
                    -- [RSF-F206] item 7. stopNPCFieldWork does NOT call setState and
                    -- does not clear fieldWorkPath, and the sweep released nothing, so
                    -- an evicted NPC kept aiState WORKING with its waypoints intact and
                    -- KEPT WALKING THE FARMER'S ROWS on foot for the rest of the work
                    -- timer while its tractor vanished, leaking its worker slot too.
                    self:endAttemptOnLandRefusal(npc, "evictionSweep",
                        NPCLandAdmission.DENY_PLAYER)
                end
            end

            for _, npc in ipairs(self.activeNPCs) do
                if not npc.assignedField and npc.homePosition then
                    npc.assignedField = self:findNearestField(npc.homePosition.x, npc.homePosition.z, npc.id)
                    -- After 30s without a real field, create a synthetic one so the NPC can work
                    if not npc.assignedField then
                        npc._fieldRetryAge = (npc._fieldRetryAge or 0) + 5
                        if npc._fieldRetryAge >= 30 then
                            -- Try a few spots so the fallback never lands on player-owned
                            -- ground. If every try is player land, leave the NPC without a
                            -- field this pass (idling beats working the player's parcel).
                            local sx, sz
                            for _ = 1, 8 do
                                local angle = math.random() * math.pi * 2
                                local dist  = math.random(80, 200)
                                local tx = npc.homePosition.x + math.cos(angle) * dist
                                local tz = npc.homePosition.z + math.sin(angle) * dist
                                if not self:isPlayerOwnedAtPosition(tx, tz) then
                                    sx, sz = tx, tz
                                    break
                                end
                            end
                            if sx then
                                npc.assignedField = {
                                    id = 0,
                                    center = { x = sx, y = npc.homePosition.y, z = sz },
                                    size = 1,
                                    isSynthetic = true
                                }
                                if self.settings.debugMode then
                                    print(string.format("[NPC Favor] Synthetic field assigned to %s after field-manager timeout",
                                        npc.name or "?"))
                                end
                            elseif self.settings.debugMode then
                                print(string.format("[NPC Favor] No synthetic field for %s - all candidate spots are player-owned land",
                                    npc.name or "?"))
                            end
                        end
                    else
                        npc._fieldRetryAge = nil  -- found a real field; clear the counter
                    end
                end
            end
        end

        -- Process delayed vehicle re-locks (async finalization workaround)
        if self._pendingVehicleLocks then
            for i = #self._pendingVehicleLocks, 1, -1 do
                local entry = self._pendingVehicleLocks[i]
                entry.timer = entry.timer - dt
                if entry.timer <= 0 then
                    if entry.vehicle then
                        -- Re-apply lock directly (don't call lockNPCVehicle to avoid recursion)
                        pcall(function()
                            local v = entry.vehicle
                            if g_currentMission and g_currentMission.vehicleSystem then
                                g_currentMission.vehicleSystem:removeInteractiveVehicle(v)
                            end
                            v.getDistanceToNode = function(self, node)
                                self.interactionFlag = 0
                                return math.huge
                            end
                            v.interact = function(self, player) return end
                        end)
                    end
                    table.remove(self._pendingVehicleLocks, i)
                end
            end
        end

        -- Periodic sync to clients
        self.syncTimer = self.syncTimer + dt
        if self.syncTimer >= self.SYNC_INTERVAL or self.syncDirty then
            self.syncTimer = 0
            self.syncDirty = false
            -- delegate-when-present: fold the NPC state broadcast into NetworkSync's 1Hz
            -- batch when it is installed; otherwise fire our own NPCStateSyncEvent.
            if NPCNetworkSyncBridge ~= nil and NPCNetworkSyncBridge.markDirty() then
                -- handled by NetworkSync
            elseif NPCStateSyncEvent then
                NPCStateSyncEvent.broadcastState()
            end
        end

        -- Debug info occasionally
        if self.updateCounter % 300 == 0 then
            print(string.format("[NPC Favor] Update #%d - Active NPCs: %d (server)",
                self.updateCounter, self.npcCount))
        end
    else
        -- CLIENT: Display only, state comes from server sync events
        self.interactionUI:update(dt)          -- Timers + logic only (no rendering)
        if self.favorHUD then
            self.favorHUD:update(dt)           -- HUD edit mode auto-exit checks
        end

        -- Sync entity visuals + map hotspot positions from server-synced NPC data.
        -- Without this, entities stay at their client-local init positions and
        -- map Visit teleport targets are never refreshed.
        -- [#137] The client also rebuilds its list of neighbours in talking range,
        -- as the server's updateNPCs does: the talk key (main.lua) is active only
        -- while this list holds someone, and picks the nearest from it.
        self.nearbyNPCs = {}
        for _, npc in ipairs(self.activeNPCs) do
            self.entityManager:updateNPCEntity(npc, dt)
            self:checkPlayerProximity(npc)
            if npc.canInteract then
                table.insert(self.nearbyNPCs, npc)
            end
        end
    end

    -- Settings panel update (cursor + camera freeze while open)
    if self.settingsPanel then
        self.settingsPanel:update()
    end
end

--- Draw loop, called every frame from FSBaseMission.draw.
-- FS25 requires all renderOverlay/renderText calls to happen inside draw callbacks.
-- This method handles all HUD rendering for the NPC system.
function NPCSystem:draw()
    if not self.settings.enabled or not self.isInitialized then
        return
    end

    -- HUD rendering (interaction hints, speech bubbles, name tags)
    if self.interactionUI and self.interactionUI.draw then
        self.interactionUI:draw()
    end

    -- Moveable favor list HUD (replaces old interactionUI:drawFavorList)
    if self.favorHUD and self.favorHUD.draw then
        self.favorHUD:draw()
    end

    -- Custom settings panel (drawn on top of everything)
    if self.settingsPanel then
        self.settingsPanel:draw()
    end
end

function NPCSystem:updatePlayerPosition()
    if not g_currentMission then
        self.playerPositionValid = false
        return
    end

    -- Periodic diagnostic (only when debugMode is on)
    self._playerDiagCounter = (self._playerDiagCounter or 0) + 1
    local shouldLog = self.settings.debugMode and
        ((self._playerDiagCounter <= 3) or (self._playerDiagCounter % 600 == 0))

    -- Method 1: g_localPlayer:getPosition() — proven pattern from FieldServiceKit (UsedPlus)
    if g_localPlayer then
        local x, y, z

        if g_localPlayer.getPosition then
            x, y, z = g_localPlayer:getPosition()
        elseif g_localPlayer.rootNode and g_localPlayer.rootNode ~= 0 then
            local ok
            ok, x, y, z = pcall(getWorldTranslation, g_localPlayer.rootNode)
            if not ok then x = nil end
        end

        if x then
            self.playerPosition.x = x
            self.playerPosition.y = y
            self.playerPosition.z = z
            self.playerPositionValid = true
            if shouldLog then
                print(string.format("[NPC Favor] PlayerPos via g_localPlayer: (%.0f, %.0f, %.0f)", x, y, z))
            end
            return
        end

        -- Player is in vehicle — get vehicle position
        if g_localPlayer.getIsInVehicle and g_localPlayer:getIsInVehicle() then
            local vehicle = g_localPlayer:getCurrentVehicle()
            if vehicle and vehicle.rootNode and vehicle.rootNode ~= 0 then
                local ok
                ok, x, y, z = pcall(getWorldTranslation, vehicle.rootNode)
                if ok and x then
                    self.playerPosition.x = x
                    self.playerPosition.y = y
                    self.playerPosition.z = z
                    self.playerPositionValid = true
                    if shouldLog then
                        print(string.format("[NPC Favor] PlayerPos via g_localPlayer.vehicle: (%.0f, %.0f, %.0f)", x, y, z))
                    end
                    return
                end
            end
        end
    end

    -- Method 2: g_currentMission.player.rootNode
    local player = g_currentMission.player
    if player and player.rootNode and player.rootNode ~= 0 then
        local ok, x, y, z = pcall(getWorldTranslation, player.rootNode)
        if ok and x then
            self.playerPosition.x = x
            self.playerPosition.y = y
            self.playerPosition.z = z
            self.playerPositionValid = true
            if shouldLog then
                print(string.format("[NPC Favor] PlayerPos via mission.player: (%.0f, %.0f, %.0f)", x, y, z))
            end
            return
        end
    end

    -- Method 3: Controlled vehicle
    local vehicle = g_currentMission.controlledVehicle
    if vehicle and vehicle.rootNode and vehicle.rootNode ~= 0 then
        local ok, x, y, z = pcall(getWorldTranslation, vehicle.rootNode)
        if ok and x then
            self.playerPosition.x = x
            self.playerPosition.y = y
            self.playerPosition.z = z
            self.playerPositionValid = true
            if shouldLog then
                print(string.format("[NPC Favor] PlayerPos via controlledVehicle: (%.0f, %.0f, %.0f)", x, y, z))
            end
            return
        end
    end

    -- Method 4: Camera position (last resort)
    if getCamera then
        local ok, cameraNode = pcall(getCamera)
        if ok and cameraNode and cameraNode ~= 0 then
            local ok2, x, y, z = pcall(getWorldTranslation, cameraNode)
            if ok2 and x then
                self.playerPosition.x = x
                self.playerPosition.y = y
                self.playerPosition.z = z
                self.playerPositionValid = true
                if shouldLog then
                    print(string.format("[NPC Favor] PlayerPos via camera: (%.0f, %.0f, %.0f)", x, y, z))
                end
                return
            end
        end
    end

    self.playerPositionValid = false
    if shouldLog then
        print(string.format("[NPC Favor] PlayerPos FAILED! g_localPlayer=%s hasGetPosition=%s rootNode=%s | mission.player=%s | controlledVehicle=%s",
            tostring(g_localPlayer ~= nil),
            tostring(g_localPlayer and g_localPlayer.getPosition ~= nil),
            tostring(g_localPlayer and g_localPlayer.rootNode),
            tostring(player ~= nil),
            tostring(vehicle ~= nil)))
    end
end

function NPCSystem:updateNPCs(dt)
    -- Clear nearby NPCs cache
    self.nearbyNPCs = {}
    
    for _, npc in ipairs(self.activeNPCs) do
        if npc.isActive then
            -- Update AI state
            self.aiSystem:updateNPCState(npc, dt)
            
            -- Update entity position
            self.entityManager:updateNPCEntity(npc, dt)
            
            -- Check for player proximity
            self:checkPlayerProximity(npc)
            
            -- Update timers
            if npc.favorCooldown > 0 then
                npc.favorCooldown = npc.favorCooldown - dt
                if npc.favorCooldown < 0 then
                    npc.favorCooldown = 0
                end
            end
            
            -- Add to nearby list if close enough
            if npc.canInteract then
                table.insert(self.nearbyNPCs, npc)
            end
            
            -- Update last update time
            npc.lastUpdateTime = self:getCurrentGameTime()
        end
    end
end

--- Find buildings/placeables near a world position within a given radius.
-- Filters out fences, deleted objects. Includes all non-fence placeables.
-- @param centerX  World X center position
-- @param centerZ  World Z center position
-- @param radius   Search radius in meters
-- @return table   Array of {x, y, z, distance, name, placeable} sorted by distance
--- Look up a placeable's cached radius from classifiedBuildings.
-- @param placeable  FS25 placeable object
-- @return number|nil  Radius if found, nil otherwise
function NPCSystem:getBuildingRadius(placeable)
    if not self.classifiedBuildings then return nil end
    for _, entries in pairs(self.classifiedBuildings) do
        for _, entry in ipairs(entries) do
            if entry.placeable == placeable then
                return entry.radius
            end
        end
    end
    return nil
end

function NPCSystem:findNearbyBuildings(centerX, centerZ, radius)
    local buildings = {}

    if not g_currentMission or not g_currentMission.placeableSystem then
        return buildings
    end

    local placeables = g_currentMission.placeableSystem.placeables
    if not placeables and g_currentMission.placeableSystem.getPlaceables then
        placeables = g_currentMission.placeableSystem:getPlaceables()
    end

    for _, placeable in pairs(placeables or {}) do
        if not placeable.markedForDeletion and not placeable.isDeleted then
            local typeName = placeable.typeName or ""
            if typeName ~= "newFence" and typeName ~= "fence" then
                if placeable.rootNode then
                    local ok, x, y, z = pcall(getWorldTranslation, placeable.rootNode)
                    if ok and x then
                        local dx = x - centerX
                        local dz = z - centerZ
                        local dist = math.sqrt(dx * dx + dz * dz)
                        if dist <= radius then
                            -- Look up building radius from classified data, or estimate
                            local bRadius = self:getBuildingRadius(placeable) or 5
                            table.insert(buildings, {
                                x = x, y = y, z = z,
                                distance = dist,
                                name = (placeable.getName and placeable:getName()) or "Building",
                                placeable = placeable,
                                radius = bRadius
                            })
                        end
                    end
                end
            end
        end
    end

    table.sort(buildings, function(a, b) return a.distance < b.distance end)
    return buildings
end

--- Relocate only HOMELESS NPCs that are truly lost (no home, no field, drifted far).
-- NPCs with assigned homes or fields live their lives at those locations — they are
-- NOT teleported to follow the player. This creates a realistic spread-out world
-- where you encounter different NPCs as you travel to different parts of the map.
function NPCSystem:relocateFarNPCs()
    if not self.playerPositionValid then return end

    for _, npc in ipairs(self.activeNPCs) do
        if npc.isActive then
            -- Skip NPCs that have a home — they belong where they are
            if npc.homePosition then
                -- If NPC drifted very far from their own home (>400m), send them home
                local hx = npc.homePosition.x - npc.position.x
                local hz = npc.homePosition.z - npc.position.z
                local homeDist = math.sqrt(hx * hx + hz * hz)
                if homeDist > 400 then
                    local newY = npc.homePosition.y or npc.position.y
                    if g_currentMission and g_currentMission.terrainRootNode then
                        local ok, h = pcall(getTerrainHeightAtWorldPos,
                            g_currentMission.terrainRootNode, npc.homePosition.x, 0, npc.homePosition.z)
                        if ok and h then newY = h + 0.05 end
                    end
                    npc.position.x = npc.homePosition.x
                    npc.position.y = newY
                    npc.position.z = npc.homePosition.z
                    self.entityManager:updateNPCEntity(npc, 0)
                    if self.settings.debugMode then
                        print(string.format("[NPC Favor] %s drifted too far, sent home (%.0f, %.0f)",
                            npc.name, npc.position.x, npc.position.z))
                    end
                end
            else
                -- Homeless NPC — only relocate if truly far from player
                local dx = npc.position.x - self.playerPosition.x
                local dz = npc.position.z - self.playerPosition.z
                local distance = math.sqrt(dx * dx + dz * dz)

                if distance > self.RELOCATE_MAX_DISTANCE then
                    -- Place near a random building within range of player
                    local nearbyBuildings = self:findNearbyBuildings(
                        self.playerPosition.x, self.playerPosition.z, self.RELOCATE_MAX_SPAWN)
                    if #nearbyBuildings > 0 then
                        local building = nearbyBuildings[math.random(1, #nearbyBuildings)]
                        local newX, newZ = self:getExteriorPositionNear(
                            building.x, building.z, building, npc.homeBuilding)
                        local newY = building.y
                        if g_currentMission and g_currentMission.terrainRootNode then
                            local ok, h = pcall(getTerrainHeightAtWorldPos,
                                g_currentMission.terrainRootNode, newX, 0, newZ)
                            if ok and h then newY = h + 0.05 end
                        end
                        npc.position.x = newX
                        npc.position.y = newY
                        npc.position.z = newZ
                        self.entityManager:updateNPCEntity(npc, 0)
                        if self.settings.debugMode then
                            print(string.format("[NPC Favor] Relocated homeless %s near %s (%.0f, %.0f)",
                                npc.name, building.name or "?", newX, newZ))
                        end
                    end
                end
            end
        end
    end
end

function NPCSystem:checkPlayerProximity(npc)
    if not self.playerPositionValid then
        npc.canInteract = false
        return
    end

    -- Sleeping NPCs cannot be interacted with (they're inside their house)
    if npc.isSleeping then
        npc.canInteract = false
        if self.interactionUI and self.interactionUI.interactionHintNPC == npc then
            self.interactionUI:hideInteractionHint()
        end
        return
    end

    local dx = npc.position.x - self.playerPosition.x
    local dz = npc.position.z - self.playerPosition.z
    local distance = math.sqrt(dx * dx + dz * dz)

    -- Show interaction hint when player is close
    if distance < 5 then
        npc.canInteract = true
        npc.interactionDistance = distance

        -- Show world-space "Press [E] to talk" hint above NPC head
        if self.interactionUI then
            self.interactionUI:showInteractionHint(npc, distance)
        end
    else
        npc.canInteract = false

        -- Hide hint if this NPC was the one being shown
        if self.interactionUI and self.interactionUI.interactionHintNPC == npc then
            self.interactionUI:hideInteractionHint()
        end
    end
end

function NPCSystem:getCurrentGameTime()
    -- SAFE time getter
    if g_currentMission and g_currentMission.time then
        return g_currentMission.time
    end
    return 0
end

function NPCSystem:showNotification(title, message)
    if not self.settings.showNotifications then
        return
    end

    -- Route to HUD flash instead of game's messageCenter
    if self.favorHUD then
        self.favorHUD:flashFavor(message, {1, 0.9, 0.3, 1})
    end

    if self.settings.debugMode then
        print(string.format("[NPC Favor] %s: %s", title, message))
    end
end

function NPCSystem:consoleCommandStatus()
    local gameTime = self:getCurrentGameTime()
    local status = "=== NPC Favor System Status ===\n"
    status = status .. string.format("Enabled: %s | Initialized: %s | Debug: %s\n",
        tostring(self.settings.enabled), tostring(self.isInitialized), tostring(self.settings.debugMode))
    status = status .. string.format("Active NPCs: %d/%d | Nearby: %d | Updates: %d\n",
        self.npcCount, self.settings.maxNPCs, #self.nearbyNPCs, self.updateCounter)

    -- Player position
    if self.playerPositionValid then
        status = status .. string.format("Player: (%.0f, %.0f, %.0f)\n",
            self.playerPosition.x, self.playerPosition.y, self.playerPosition.z)
    else
        status = status .. "Player: position unknown\n"
    end

    -- Game time info
    if g_currentMission and g_currentMission.environment then
        local env = g_currentMission.environment
        local dayTime = env.dayTime or 0
        local hours = math.floor(dayTime / 3600000)
        local minutes = math.floor((dayTime % 3600000) / 60000)
        status = status .. string.format("Game Time: %02d:%02d | Day: %s\n",
            hours, minutes, tostring(env.currentDay or "?"))
    end

    -- Town reputation
    local repLabel = self:getReputationLabel(self.townReputation)
    status = status .. string.format("Town Reputation: %s (%d/100)\n", repLabel, self.townReputation)

    -- Subsystem health
    status = status .. string.format("Subsystems: Entity=%s AI=%s Sched=%s Rel=%s Favor=%s UI=%s\n",
        tostring(self.entityManager ~= nil), tostring(self.aiSystem ~= nil),
        tostring(self.scheduler ~= nil), tostring(self.relationshipManager ~= nil),
        tostring(self.favorSystem ~= nil), tostring(self.interactionUI ~= nil))

    -- Settings snapshot
    status = status .. string.format("Settings: names=%s notif=%s favors=%s\n",
        tostring(self.settings.showNames), tostring(self.settings.showNotifications),
        tostring(self.settings.enableFavors))

    -- Per-NPC detail
    status = status .. "\n--- NPCs ---\n"
    for i, npc in ipairs(self.activeNPCs) do
        if npc.isActive then
            -- Distance from player
            local dist = "?"
            if self.playerPositionValid then
                local dx = npc.position.x - self.playerPosition.x
                local dz = npc.position.z - self.playerPosition.z
                dist = string.format("%.0f", math.sqrt(dx * dx + dz * dz))
            end

            -- Time since last update
            local age = "never"
            if npc.lastUpdateTime and npc.lastUpdateTime > 0 and gameTime > 0 then
                local ms = gameTime - npc.lastUpdateTime
                if ms < 2000 then
                    age = "LIVE"
                else
                    age = string.format("%.1fs ago", ms / 1000)
                end
            end

            status = status .. string.format(
                "%d. %s [%s] role=%s | pos=(%.0f,%.0f,%.0f) | dist=%sm | action=%s | ai=%s | rel=%d | upd=%s\n",
                i, npc.name, npc.personality, npc.role or "farmer",
                npc.position.x, npc.position.y, npc.position.z,
                dist, npc.currentAction or "?", npc.aiState or "?",
                npc.relationship or 0, age)

            -- Show favor stats if any activity
            if (npc.totalFavorsCompleted or 0) > 0 or (npc.totalFavorsFailed or 0) > 0 then
                status = status .. string.format("   Favors: %d done / %d failed | cooldown=%.0f\n",
                    npc.totalFavorsCompleted or 0, npc.totalFavorsFailed or 0, npc.favorCooldown or 0)
            end
        end
    end

    -- Farmland summary section
    status = status .. "\n--- Farmland Summary ---\n"
    local totalFarmlandsAssigned = 0
    local farmerCount = 0
    for _, npc in ipairs(self.activeNPCs) do
        if npc.isActive then
            local isFarmer = (npc.role == "farmer" or npc.role == "farmhand")
            if isFarmer then
                farmerCount = farmerCount + 1
            end
            if npc.assignedFarmland then
                totalFarmlandsAssigned = totalFarmlandsAssigned + 1
                local numFields = npc.assignedFields and #npc.assignedFields or 0
                status = status .. string.format("  %s (%s): farmland=#%d '%s' | %d fields\n",
                    npc.name or "?",
                    npc.farmName or "?",
                    npc.assignedFarmland.farmlandId or 0,
                    npc.assignedFarmland.name or "?",
                    numFields)
            end
        end
    end
    status = status .. string.format("Total: %d farmlands assigned to %d farmer NPCs\n",
        totalFarmlandsAssigned, farmerCount)

    return status
end

function NPCSystem:consoleCommandSpawn(name)
    if not self.isInitialized then
        return "NPC System not initialized. Try 'npcReset' first."
    end
    
    if self.npcCount >= self.settings.maxNPCs then
        return string.format("Cannot spawn NPC: maximum NPC limit reached (%d/%d)", 
            self.npcCount, self.settings.maxNPCs)
    end
    
    -- Find position near player
    local location = nil
    if self.playerPositionValid then
        local angle = math.random() * math.pi * 2
        local distance = 20 + math.random(0, 30)

        location = {
            x = self.playerPosition.x + math.cos(angle) * distance,
            y = self.playerPosition.y,
            z = self.playerPosition.z + math.sin(angle) * distance
        }
    else
        location = {x = 0, y = 0, z = 0}
    end

    if not self.isServer or self.people == nil or not self.people:isReady() then
        return "Cannot spawn NPC: the neighbours are not ready on this side"
    end

    -- RSF-F357: the console creator uses the same allocator and roster as the
    -- town fill; a caller-chosen display name is a label, never identity.
    local npc, why = self:createPersonAtLocation(location, NPCPersonRoster.ORIGIN_TOWN)
    if npc then
        if name and name ~= "" then
            npc.name = name
        end
        name = npc.name
        return string.format("NPC '%s' (#%d) spawned at (%.1f, %.1f, %.1f)",
            name, npc.id, location.x, location.y, location.z)
    end
    
    return "Failed to spawn NPC: " .. tostring(why)
end

--- Convert world coordinates to map display coordinates.
-- FS25 world origin is at terrain center; map HUD shows coords from corner.
-- @param worldX  World X coordinate
-- @param worldZ  World Z coordinate
-- @return mapX, mapZ  Map display coordinates
function NPCSystem:worldToMap(worldX, worldZ)
    local halfSize = (g_currentMission and g_currentMission.terrainSize or 2048) / 2
    return worldX + halfSize, worldZ + halfSize
end

function NPCSystem:consoleCommandList()
    if self.npcCount == 0 then
        return "No active NPCs. System initialized: " .. tostring(self.isInitialized)
    end

    local gameTime = self:getCurrentGameTime()
    local terrainSize = g_currentMission and g_currentMission.terrainSize or 2048
    local list = string.format("=== Active NPCs (%d/%d) | Updates: %d | Terrain: %d ===\n",
        self.npcCount, self.settings.maxNPCs, self.updateCounter, terrainSize)
    list = list .. string.format("%-4s %-18s %-10s %-8s %5s %3s %-15s %-15s %s\n",
        "#", "Name", "Role", "Action", "Dist", "Rel", "Map Pos (X,Z)", "Map Home (X,Z)", "Building")
    list = list .. string.rep("-", 110) .. "\n"

    for i, npc in ipairs(self.activeNPCs) do
        if npc.isActive then
            -- Distance from player
            local dist = "  -"
            if self.playerPositionValid then
                local dx = npc.position.x - self.playerPosition.x
                local dz = npc.position.z - self.playerPosition.z
                dist = string.format("%4.0f", math.sqrt(dx * dx + dz * dz))
            end

            -- Map display coordinates (offset from world coords)
            local mx, mz = self:worldToMap(npc.position.x, npc.position.z)
            local pos = string.format("(%d, %d)", math.floor(mx), math.floor(mz))
            local homePos = "  -"
            if npc.homePosition then
                local hx, hz = self:worldToMap(npc.homePosition.x, npc.homePosition.z)
                homePos = string.format("(%d, %d)", math.floor(hx), math.floor(hz))
            end

            list = list .. string.format("%-4d %-18s %-10s %-8s %4sm %3d %-15s %-15s %s\n",
                i,
                (npc.name or "?"):sub(1, 18),
                (npc.role or "farmer"):sub(1, 10),
                (npc.currentAction or "?"):sub(1, 8),
                dist,
                npc.relationship or 0,
                pos,
                homePos,
                (npc.homeBuildingName or "?"):sub(1, 20))
        end
    end

    -- Debug footer (only shown when debugMode is on)
    if self.settings and self.settings.debugMode then
        list = list .. "\n--- Debug Details ---\n"
        for i, npc in ipairs(self.activeNPCs) do
            if npc.isActive then
                local mx, mz = self:worldToMap(npc.position.x, npc.position.z)
                local parts = {string.format("  %d. %s @ map(%d, %d)", i, npc.name, math.floor(mx), math.floor(mz))}
                if npc.farmName then table.insert(parts, "farm=" .. npc.farmName) end
                if npc.assignedFarmland then table.insert(parts, string.format("farmland=#%d", npc.assignedFarmland.farmlandId or 0)) end
                if npc.assignedField then table.insert(parts, string.format("field=#%d", npc.assignedField.id or 0)) end
                local numFields = npc.assignedFields and #npc.assignedFields or 0
                if numFields > 0 then table.insert(parts, string.format("fields=%d", numFields)) end
                if npc.ownerFarmId and npc.ownerFarmId > 0 then table.insert(parts, string.format("farm#%d", npc.ownerFarmId)) end
                if npc.homeToFieldDistance then table.insert(parts, string.format("fieldDist=%.0fm", npc.homeToFieldDistance)) end
                list = list .. table.concat(parts, "  ") .. "\n"
            end
        end
    end

    return list
end

function NPCSystem:consoleCommandReset()
    print("NPC Favor: Resetting NPC system...")

    -- RSF-F357: explicitly end the old town, clear its dependent runtime caches
    -- and start one new controlled load. The high-water mark is never reset for
    -- the same saved population, so no number is reused.
    self:teardownTown(true)

    -- Reset state
    self.isInitialized = false
    self.initializing = false
    self.initDone = false
    self.delayedInitAttempts = 0
    self.npcCount = 0
    
    -- Try to reinitialize
    self:onMissionLoaded()

    return "NPC system reset and reinitializing..."
end

--- Clear any NPC references to a vehicle about to be deleted, so the AI never
-- touches a deleted object. Stops an active AI job for that NPC as well.
-- @param vehicle  The vehicle being removed
function NPCSystem:clearNPCVehicleReferences(vehicle)
    if not vehicle then return end
    for _, npc in ipairs(self.activeNPCs) do
        local matches = (npc.realTractor == vehicle)
            or (npc.realImplement == vehicle)
            or (npc.realCar == vehicle)
            or (npc.currentVehicle == vehicle)
        if matches then
            if npc.activeAIJob then
                pcall(function() g_currentMission.aiSystem:stopJob(npc.activeAIJob) end)
                npc.activeAIJob = nil
            end
            if npc.realTractor == vehicle then npc.realTractor = nil end
            if npc.realImplement == vehicle then npc.realImplement = nil end
            if npc.realCar == vehicle then npc.realCar = nil end
            if npc.currentVehicle == vehicle then npc.currentVehicle = nil end
            npc.isSeatedInVehicle = false
        end
    end
end

--- Is this whole combination the mod's own? Every vehicle the mod spawns (the NPC tractor, its implement and
-- the car) carries isNPCVehicle, set where it is spawned. A combination counts only when its root and every
-- part carry it, so a player's implement hitched to a stranded NPC tractor makes the combination not ours.
-- A function on NPCSystem and not a file-level local: the offline bench harness joins every loaded file into
-- one chunk, and Lua allows 200 locals in a chunk.
function NPCSystem.isNPCCombo(root)
    if root == nil or root.isNPCVehicle ~= true then return false end
    if type(root.childVehicles) == "table" then
        for _, v in ipairs(root.childVehicles) do
            if v.isNPCVehicle ~= true then return false end
        end
    end
    return true
end

--- Console: delete the nearest NPC vehicle (and its whole attached combo) to the
-- player. Cleanup tool for stranded NPC tractors/implements. Server/SP only.
-- Only vehicles the mod spawned are ever candidates: another farm's or the player's own vehicles are
-- never deleted, however close. Never deletes the vehicle the player is currently inside.
-- @param radiusArg  optional search radius in metres (default 30, clamped 1-200)
function NPCSystem:consoleCommandDeleteNearestVehicle(radiusArg)
    if g_currentMission == nil then
        return "Not in a game"
    end
    if g_currentMission.getIsServer and not g_currentMission:getIsServer() then
        return "npcDeleteVehicle only works on the host / single player"
    end

    local vehicleSystem = g_currentMission.vehicleSystem
    if vehicleSystem == nil or vehicleSystem.vehicles == nil then
        return "Vehicle system unavailable"
    end

    -- Refresh and read the player's current position
    pcall(function() self:updatePlayerPosition() end)
    if not self.playerPositionValid then
        return "Could not determine player position"
    end
    local px, pz = self.playerPosition.x, self.playerPosition.z

    local radius = tonumber(radiusArg) or 30
    radius = math.max(1, math.min(200, radius))

    -- The vehicle the player is currently controlling — never delete it
    local controlled = nil
    if g_localPlayer and g_localPlayer.getCurrentVehicle then
        pcall(function() controlled = g_localPlayer:getCurrentVehicle() end)
    end
    if controlled == nil then
        controlled = g_currentMission.controlledVehicle
    end
    local controlledRoot = controlled and (controlled.rootVehicle or controlled) or nil

    -- Find the nearest NPC vehicle within radius (by root node distance)
    local nearest, nearestDist = nil, radius + 1
    for _, vehicle in ipairs(vehicleSystem.vehicles) do
        if vehicle ~= nil and vehicle.rootNode ~= nil and vehicle.rootNode ~= 0 then
            local root = vehicle.rootVehicle or vehicle
            if root ~= controlledRoot and NPCSystem.isNPCCombo(root) then
                local ok, vx, _, vz = pcall(getWorldTranslation, vehicle.rootNode)
                if ok and vx then
                    local dist = math.sqrt((px - vx) ^ 2 + (pz - vz) ^ 2)
                    if dist <= radius and dist < nearestDist then
                        nearestDist = dist
                        nearest = vehicle
                    end
                end
            end
        end
    end

    if nearest == nil then
        return string.format("No NPC vehicle found within %.0fm of you", radius)
    end

    -- Collect the whole combo the nearest vehicle belongs to
    local root = nearest.rootVehicle or nearest
    local combo = {}
    if type(root.childVehicles) == "table" and #root.childVehicles > 0 then
        for _, v in ipairs(root.childVehicles) do
            table.insert(combo, v)
        end
    else
        table.insert(combo, root)
    end

    -- Friendly name for feedback (grab before deletion)
    local name = "vehicle"
    pcall(function()
        if root.getName then name = root:getName() or name end
    end)

    -- Drop any NPC references so the AI won't touch the deleted objects
    for _, v in ipairs(combo) do
        self:clearNPCVehicleReferences(v)
    end

    -- Delete children first, then the root (Vehicle:delete stops the AI job too)
    local removed = 0
    for _, v in ipairs(combo) do
        if v ~= root then
            local ok = pcall(function() if v.delete then v:delete() end end)
            if ok then removed = removed + 1 end
        end
    end
    local okRoot = pcall(function() if root.delete then root:delete() end end)
    if okRoot then removed = removed + 1 end

    return string.format("Deleted '%s' (%d part%s) %.0fm away",
        tostring(name), removed, removed == 1 and "" or "s", nearestDist)
end

function NPCSystem:clearAllNPCs()
    for _, npc in ipairs(self.activeNPCs) do
        -- Remove real vehicles before entity cleanup
        if npc.realTractor then
            self:removeNPCTractor(npc)
        end
        if npc.realCar then
            self:removeNPCCar(npc)
        end
        if self.entityManager ~= nil then
            self.entityManager:removeNPCEntity(npc)
        end
        npc.live = false
    end

    self.activeNPCs = {}
    self.npcCount = 0
    self.nearbyNPCs = {}
end

-- =========================================================
-- Multiplayer: Sync Data Collection + Application
-- =========================================================

--- RSF-F357: the complete public roster as one stamped snapshot (server). Every
--- retained person (live and waiting), every worker presence and every opaque
--- row travels; personal trust and position only for a live person; no favour,
--- owner, payment or recovery detail. Both transports send the same snapshot
--- with the same sequence number, so duplicate deliveries are idempotent.
function NPCSystem:publishSnapshot()
    if self.people == nil then return nil end
    return self.people:publishSnapshot()
end

--- RSF-F357: the atomic client apply. Runs only after the roster validated a
--- complete snapshot (every page present and agreeing, ids unique and valid).
--- Live durable people are reconciled by number into the activeNPCs view and
--- get bodies; waiting, presence and opaque rows stay display rows; people no
--- longer in the snapshot are removed. Nothing here mints, spawns or saves.
function NPCSystem:installClientSnapshot(loadState, rows, sequence)
    if self.isServer then return end
    local keep = {}
    if loadState == NPCPersonRoster.LOAD_READY then
        for _, rec in ipairs(rows or {}) do
            if rec.kind == NPCPersonRoster.KIND_LIVE and rec.personIdPresent then
                keep[rec.personId] = true
                local npc = nil
                for _, candidate in ipairs(self.activeNPCs) do
                    if candidate.id == rec.personId then npc = candidate break end
                end
                if npc == nil then
                    npc = {
                        id = rec.personId,
                        personKind = NPCPersonRoster.PERSON_DURABLE,
                        origin = NPCPersonRoster.ORIGIN_TOWN,
                        live = true,
                        name = rec.name,
                        personality = rec.personality,
                        isFemale = rec.isFemale == true,
                        appearanceSeed = rec.appearanceSeed or 1,
                        position = { x = rec.x or 0, y = rec.y or 0, z = rec.z or 0 },
                        rotation = { x = 0, y = 0, z = 0 },
                        isActive = true,
                        currentAction = rec.currentAction,
                        aiState = rec.aiState,
                        relationship = rec.trustPresent and rec.trust or nil,
                        favorCooldown = 0,
                        canInteract = false,
                        interactionDistance = 999,
                        homePosition = { x = rec.x or 0, y = rec.y or 0, z = rec.z or 0 },
                        homeBuildingName = rec.houseLabel,
                        role = rec.roleLabel,
                        movementSpeed = 1.0,
                        totalFavorsCompleted = 0,
                        totalFavorsFailed = 0,
                        lastUpdateTime = 0,
                        model = "farmer",
                        clothing = { "farmer" },
                        entityId = nil,
                    }
                    table.insert(self.activeNPCs, npc)
                    self.npcCount = self.npcCount + 1
                    if self.entityManager ~= nil and self.entityManager.createNPCEntity ~= nil and rec.positionPresent then
                        pcall(self.entityManager.createNPCEntity, self.entityManager, npc)
                    end
                else
                    npc.name = rec.name
                    npc.personality = rec.personality
                    npc.isFemale = rec.isFemale == true
                    npc.appearanceSeed = rec.appearanceSeed or npc.appearanceSeed
                    if rec.positionPresent then
                        npc.position.x, npc.position.y, npc.position.z = rec.x, rec.y, rec.z
                    end
                    npc.aiState = rec.aiState
                    npc.currentAction = rec.currentAction
                    npc.relationship = rec.trustPresent and rec.trust or nil
                    npc.role = rec.roleLabel
                    npc.homeBuildingName = rec.houseLabel
                    npc.isActive = true
                    npc.live = true
                end
            end
        end
    end
    -- Remove people the complete snapshot no longer carries (a complete empty
    -- snapshot removes every body).
    local i = 1
    while i <= #self.activeNPCs do
        local npc = self.activeNPCs[i]
        if not keep[npc.id] then
            if self.entityManager ~= nil then
                pcall(self.entityManager.removeNPCEntity, self.entityManager, npc)
            end
            table.remove(self.activeNPCs, i)
            self.npcCount = self.npcCount - 1
        else
            i = i + 1
        end
    end
end

--- RSF-F357: a pure client's start. Empty read/cache/UI containers, person
--- WAITING, no local roster, no allocator, no town, no contractor ingestion.
function NPCSystem:bootstrapClient()
    self:clearAllNPCs()
    if self.people ~= nil then
        self.people:reset(false)
        self.people:_clearReceiveState()
    end
    self:initEventScheduler()
    print("[NPC Favor] Client: neighbours WAITING for the server's roster")
end

--- RSF-F357 section 9a: the copied public roster view for the host's own
--- surfaces and companions. Schema 1; see NPCPersonRoster:getRosterView.
function NPCSystem:getNeighbourRosterView()
    if self.people == nil then
        return { schema = 1, personLoadState = NPCPersonRoster.LOAD_WAITING,
            snapshotState = NPCPersonRoster.SNAPSHOT_UNAVAILABLE, revision = 0,
            reasonKey = NPCPersonRoster.REASON_LOADING, rows = {} }
    end
    return self.people:getRosterView(self.isServer == true)
end

--- RSF-F357 section 7, host half. Server only. The only provider token is the
--- fixed consultant token; the caller supplies a bounded display name and a
--- finite position and nothing else. No matching record: create one consultant
--- through the normal default-person path with normal starting trust. Exactly
--- one validated record: wake her and return her number. More than one: keep
--- every row, mark the association conflicted, return nil.
--- @return personId or nil, reasonKey
function NPCSystem:claimCropStressConsultant(displayName, position)
    if not self.isServer then return nil, "npc_person_server_only" end
    if self.people == nil or not self.people:isReady() then return nil, NPCPersonRoster.REASON_LOADING end
    if type(displayName) ~= "string" or displayName == "" then return nil, "npc_person_bad_claim" end
    if type(position) ~= "table" or not NPCPersonRoster.isFiniteNumber(position.x)
        or not NPCPersonRoster.isFiniteNumber(position.z) then
        return nil, "npc_person_bad_claim"
    end
    local token = NPCPersonRoster.CONSULTANT_TOKEN
    local matches = self.people:peopleWithToken(token)
    if #matches > 1 then
        for _, person in ipairs(matches) do
            person.providerConflict = true
            if person.live then
                self:setPersonLive(person, false, NPCPersonRoster.REASON_IDENTITY_CONFLICT)
            else
                person.waitingReason = NPCPersonRoster.REASON_IDENTITY_CONFLICT
            end
        end
        self.people:touch()
        print("[NPC Favor] Consultant claim refused: more than one saved record carries the provider token")
        return nil, NPCPersonRoster.REASON_IDENTITY_CONFLICT
    end
    if #matches == 1 then
        local person = matches[1]
        if person.providerConflict then return nil, NPCPersonRoster.REASON_IDENTITY_CONFLICT end
        if not person.live then
            local location = self:resolvePersonHome(person, nil)
                or { x = position.x, y = NPCPersonRoster.isFiniteNumber(position.y) and position.y or 0, z = position.z,
                     building = nil, buildingName = person.homeBuildingName or "", ownerFarmId = 0 }
            self:assignPersonPlaces(person, location, true)
            self:setPersonLive(person, true)
            self.syncDirty = true
        end
        return person.id
    end
    local location = { x = position.x, y = NPCPersonRoster.isFiniteNumber(position.y) and position.y or 0,
        z = position.z, building = nil, buildingName = "", ownerFarmId = 0 }
    local npc, why = self:createNPCAtLocation(location)
    if npc == nil then return nil, why end
    npc.name = NPCPersonRoster.boundLabel(displayName, NPCPersonRoster.NAME_LIMIT)
    npc.origin = NPCPersonRoster.ORIGIN_CONSULTANT
    npc.townCandidate = false
    npc.providerToken = token
    npc.role = "agronomist"
    self:initializeNPCData(npc, location, npc.id)
    npc.role = "agronomist"
    self.people:addPerson(npc)
    self:setPersonLive(npc, true)
    self.syncDirty = true
    return npc.id
end

--- NPC-204: the provider verbs, API version 1, on the published mission
--- handle (g_currentMission.npcFavorSystem). Server only; every verb answers a
--- table { result, reason, ... } and never a silent nil. A companion binds with
--- a protected call and treats a missing handle or method as NPCFavor absent.
function NPCSystem:_companionCall(name, ...)
    if not self.isServer then return { result = "REFUSED", reason = "not_server" } end
    local fav = self.favorSystem
    if fav == nil or type(fav[name]) ~= "function" then return { result = "UNAVAILABLE", reason = "favours_absent" } end
    local ok, reply = pcall(fav[name], fav, ...)
    if not ok then
        print(string.format("[NPC Favor] Companion verb %s failed: %s", name, tostring(reply)))
        return { result = "UNAVAILABLE", reason = "internal_error" }
    end
    if type(reply) ~= "table" then return { result = "UNAVAILABLE", reason = "internal_error" } end
    return reply
end

function NPCSystem:registerCompanionProvider(spec)
    return self:_companionCall("registerCompanionProvider", spec)
end

function NPCSystem:unregisterCompanionProvider(namespace)
    return self:_companionCall("unregisterCompanionProvider", namespace)
end

function NPCSystem:registerFavorType(namespace, declaration)
    return self:_companionCall("registerFavorType", namespace, declaration)
end

function NPCSystem:requestFavorOffer(namespace, kindKey, request)
    return self:_companionCall("requestFavorOffer", namespace, kindKey, request)
end

function NPCSystem:reportFavorStep(namespace, report)
    return self:_companionCall("reportFavorStep", namespace, report)
end

--- NPC-204 3.12: the provider's own open offers and jobs, copied.
function NPCSystem:getProviderWork(namespace)
    return self:_companionCall("getProviderWork", namespace)
end

--- NPC-204 3.2: F357's saved-person claim, generalized to a provider's own
--- people in the same durable store. The identity is (namespace, personKey);
--- a unique proved saved row wakes, ambiguity creates nothing, and at most four
--- people per provider exist. The consultant claim above stays its own alias.
function NPCSystem:claimProviderPerson(namespace, personKey, spec)
    if not self.isServer then return { result = "REFUSED", reason = "not_server" } end
    local ok, reply = pcall(self._claimProviderPerson, self, namespace, personKey, spec)
    if not ok then
        print(string.format("[NPC Favor] Companion verb claimProviderPerson failed: %s", tostring(reply)))
        return { result = "UNAVAILABLE", reason = "internal_error" }
    end
    return reply
end

local PERSON_SPEC_KEYS = { displayName = true, roleTextKey = true, home = true }
local HOME_KEYS = { x = true, z = true }

function NPCSystem:_claimProviderPerson(namespace, personKey, spec)
    local fav = self.favorSystem
    if fav == nil or fav.getCompanionProvider == nil then return { result = "UNAVAILABLE", reason = "favours_absent" } end
    if not NPCCompanion.validNamespace(namespace) then return { result = "REFUSED", reason = "bad_namespace" } end
    if fav:getCompanionProvider(namespace) == nil then return { result = "REFUSED", reason = "provider_unknown" } end
    if not NPCCompanion.validKey(personKey) then return { result = "REFUSED", reason = "bad_person_key" } end
    if type(spec) ~= "table" then return { result = "REFUSED", reason = "bad_spec" } end
    for k in pairs(spec) do
        if PERSON_SPEC_KEYS[k] ~= true then return { result = "REFUSED", reason = "bad_spec" } end
    end
    local name = spec.displayName
    if type(name) ~= "string" or #name < 1 or #name > 64 then return { result = "REFUSED", reason = "bad_name" } end
    local role = spec.roleTextKey
    if role ~= nil and (type(role) ~= "string" or #role < 1 or #role > 64) then
        return { result = "REFUSED", reason = "bad_role" }
    end
    local home = spec.home
    if type(home) ~= "table" then return { result = "REFUSED", reason = "bad_home" } end
    for k in pairs(home) do
        if HOME_KEYS[k] ~= true then return { result = "REFUSED", reason = "bad_home" } end
    end
    if not NPCPersonRoster.isFiniteNumber(home.x) or not NPCPersonRoster.isFiniteNumber(home.z) then
        return { result = "REFUSED", reason = "bad_home" }
    end
    if self.people == nil or not self.people:isReady() then return { result = "WAIT", reason = "people_loading" } end

    local token = NPCPersonRoster.providerPersonToken(namespace, personKey)
    local matches = self.people:peopleWithToken(token)
    if #matches > 1 then
        for _, person in ipairs(matches) do
            person.providerConflict = true
            if person.live then
                self:setPersonLive(person, false, NPCPersonRoster.REASON_IDENTITY_CONFLICT)
            else
                person.waitingReason = NPCPersonRoster.REASON_IDENTITY_CONFLICT
            end
        end
        self.people:touch()
        print(string.format("[NPC Favor] Provider person claim refused: more than one saved record is %s", token))
        return { result = "UNAVAILABLE", reason = "identity_conflict" }
    end
    if #matches == 1 then
        local person = matches[1]
        if person.providerConflict then return { result = "UNAVAILABLE", reason = "identity_conflict" } end
        if not person.live then
            local location = self:resolvePersonHome(person, nil)
                or { x = home.x, y = 0, z = home.z, building = nil, buildingName = person.homeBuildingName or "", ownerFarmId = 0 }
            self:assignPersonPlaces(person, location, true)
            self:setPersonLive(person, true)
            self.syncDirty = true
        end
        return { result = "READY", reason = "claimed", personId = person.id }
    end
    if #self.people:peopleOfProvider(namespace) >= NPCCompanion.MAX_PEOPLE then
        return { result = "REFUSED", reason = "person_limit" }
    end
    local location = { x = home.x, y = 0, z = home.z, building = nil, buildingName = "", ownerFarmId = 0 }
    local npc, why = self:createPersonAtLocation(location, NPCPersonRoster.ORIGIN_PROVIDER)
    if npc == nil then return { result = "UNAVAILABLE", reason = tostring(why or "person_unplaced") } end
    npc.name = NPCPersonRoster.boundLabel(name, NPCPersonRoster.NAME_LIMIT)
    npc.providerToken = token
    npc.providerRoleTextKey = role
    self.people:touch()
    self.syncDirty = true
    return { result = "READY", reason = "created", personId = npc.id }
end

--- RSF-F357 section 7: the read-only getter. A number only for the unique live
--- consultant in a complete authoritative local roster; otherwise nil plus an
--- unavailable reason. Copied scalars, never a model table.
function NPCSystem:getCropStressConsultantId()
    local people = self.people
    if people == nil then return nil, NPCPersonRoster.REASON_LOADING end
    local token = NPCPersonRoster.CONSULTANT_TOKEN
    if self.isServer then
        if not people:isReady() then return nil, people.loadReason or NPCPersonRoster.REASON_LOADING end
        local matches = people:peopleWithToken(token)
        if #matches ~= 1 then
            return nil, (#matches > 1) and NPCPersonRoster.REASON_IDENTITY_CONFLICT or "npc_person_consultant_absent"
        end
        local person = matches[1]
        if person.providerConflict then return nil, NPCPersonRoster.REASON_IDENTITY_CONFLICT end
        if not person.live then return nil, person.waitingReason or NPCPersonRoster.REASON_WAITING_COMPANION end
        return person.id
    end
    if people.clientRows == nil or people:getClientSnapshotState() ~= NPCPersonRoster.SNAPSHOT_CURRENT
        or people.clientLoadState ~= NPCPersonRoster.LOAD_READY then
        return nil, NPCPersonRoster.REASON_LOADING
    end
    local found = nil
    for _, rec in ipairs(people.clientRows) do
        if rec.providerPresent then
            if found ~= nil then return nil, NPCPersonRoster.REASON_IDENTITY_CONFLICT end
            found = rec
        end
    end
    if found == nil then return nil, "npc_person_consultant_absent" end
    if found.kind ~= NPCPersonRoster.KIND_LIVE then return nil, found.reasonKey or NPCPersonRoster.REASON_WAITING_COMPANION end
    return found.personId
end

--[[
    Find an NPC by their integer ID.
    @param id - NPC ID
    @return NPC table or nil
]]
function NPCSystem:getNPCById(id)
    -- RSF-F357: ordinary readers get only a unique live durable person. A
    -- waiting reference is the persistence owner's business
    -- (resolveRetainedPerson); a presence is never in this array.
    if not NPCPersonRoster.validId(id) then return nil end
    for _, npc in ipairs(self.activeNPCs) do
        if npc.id == id then
            if self.isServer and self.people ~= nil and self.people:getPerson(id) ~= npc then
                return nil
            end
            return npc
        end
    end
    return nil
end

-- =========================================================
-- COMPANION READ API
-- Read-only relationship / favor reads for companion mods (e.g. DairyCore,
-- ProStaff) reached via g_currentMission.npcFavorSystem. Server-authoritative
-- state; nil/neutral-safe. No writes.
-- =========================================================

--- Relationship value (0-100) for an NPC by id, or 0 when the NPC is unknown.
function NPCSystem:getRelationshipValue(npcId)
    local npc = self:getNPCById(npcId)
    return (npc and npc.relationship) or 0
end

--- True when an NPC's relationship is at least `threshold`.
function NPCSystem:isRelationshipAtLeast(npcId, threshold)
    return self:getRelationshipValue(npcId) >= (threshold or 0)
end

--- Published cross-mod query (RSF-F148 contract). True when any ACCEPTED
--- favor (status active / in_progress) is of the given type.
---
--- Contract, stated for companion readers:
---   * farmId == nil answers across all farms.
---   * farmId that resolves to a live ordinary farm answers true only for that
---     farm's rows at status active or in_progress, compared on ownerFarmId,
---     the one farm field a favor record carries.
---   * farmId that does not resolve to a live ordinary farm, including the
---     spectator, guided-tour and invalid sentinels, always answers false by
---     this explicit branch, regardless of where any orphaned row sits.
---   * Pending, paused_recovery and terminal rows never qualify. The read never
---     mutates or resolves an owner.
function NPCSystem:hasActiveFavorOfType(favorType, farmId)
    if favorType == nil or self.favorSystem == nil then return false end
    if farmId ~= nil and not NPCFarmIdentity.isOrdinaryFarmId(farmId) then
        return false
    end
    local favors = self.favorSystem:getActiveFavors()
    if type(favors) ~= "table" then return false end
    for _, favor in ipairs(favors) do
        if favor.type == favorType
            and (favor.status == "active" or favor.status == "in_progress")
            and (farmId == nil or favor.ownerFarmId == farmId) then
            return true
        end
    end
    return false
end

--- How many accepted favors (status active or in_progress, owned by the farm) a farm
--- holds. Pending offers, recovery holds and finished rows do not count: the same
--- rows hasActiveFavorOfType reads.
function NPCSystem:countActiveFavorsForFarm(farmId)
    local favors = self.favorSystem ~= nil and self.favorSystem:getActiveFavors() or nil
    if type(favors) ~= "table" then return 0 end
    local n = 0
    for _, favor in ipairs(favors) do
        if (favor.status == "active" or favor.status == "in_progress") and favor.ownerFarmId == farmId then
            n = n + 1
        end
    end
    return n
end

--- The Multiple Favors / Max Active Favors settings, applied on the host at the
--- moment a favor is accepted. Returns the refusal key when the farm already holds
--- as many accepted favors as the settings allow, nil when it may accept another.
--- Allow Multiple Favors off means one at a time; Max Active Favors is the cap.
--- A setting that is nil or not a number imposes no limit of its own. An old save
--- without the key loads the shipped default (20, the setting's top), which no farm reaches.
function NPCSystem:favorAcceptLimitKey(farmId)
    local settings = self.settings
    if settings == nil then return nil end
    local limit = nil
    if settings.allowMultipleFavors == false then limit = 1 end
    local maxActive = settings.maxActiveFavors
    if type(maxActive) == "number" and maxActive >= 1 and (limit == nil or maxActive < limit) then
        limit = math.floor(maxActive)
    end
    if limit ~= nil and self:countActiveFavorsForFarm(farmId) >= limit then
        return "npc_dialog_refused_limit"
    end
    return nil
end

-- =========================================================
-- RSF-F148: farm lifecycle messages and recovery entry points
-- =========================================================

--- FARM_DELETED subscriber (server only). Both engine publishers reach here:
--- the immediate publish from FarmManager:destroyFarm and the delayed publish
--- from onFarmObjectDeleted. The favor system refuses a stale notice itself.
function NPCSystem:onFarmDeletedMessage(farmId)
    if not self.isServer or self.favorSystem == nil or self.favorSystem.onFarmDeleted == nil then return end
    self.favorSystem:onFarmDeleted(farmId)
end

--- FARM_CREATED subscriber (server only). The engine also publishes this on
--- the client replication path for every existing farm at join, so the
--- subscription itself is established only when self.isServer.
function NPCSystem:onFarmCreatedMessage(farmId)
    if not self.isServer or self.favorSystem == nil or self.favorSystem.onFarmCreated == nil then return end
    self.favorSystem:onFarmCreated(farmId)
end

--- USER_REMOVED subscriber (server only): a departed user's retained recovery
--- requests and view are discarded (UserManager.lua publishes user, reason).
function NPCSystem:onUserRemovedMessage(user)
    if not self.isServer or self.favorSystem == nil or self.favorSystem.onActorDisconnected == nil then return end
    if user == nil or type(user.getId) ~= "function" then return end
    local ok, userId = pcall(function() return user:getId() end)
    if ok and userId ~= nil then
        self.favorSystem:onActorDisconnected("user:" .. tostring(userId))
        if self.clearDialogSession ~= nil then self:clearDialogSession("user:" .. tostring(userId)) end
    end
end

--- Server-side recovery view for a request from `connection` (nil = local
--- host entry, valid only with g_localPlayer present). Returns a reply table
--- for the requester only, or nil when there is no verified actor.
function NPCSystem:serverRecoveryView(connection, requestId, cursor)
    if not self.isServer or self.favorSystem == nil or self.favorSystem.serverRecoveryView == nil then
        return nil
    end
    local actor = NPCFarmIdentity.resolveActor(connection)
    if actor == nil then return nil end
    return self.favorSystem:serverRecoveryView(actor, requestId, cursor)
end

--- Server-side recovery command for a request from `connection`.
function NPCSystem:serverRecoveryCommand(connection, cmd)
    if not self.isServer or self.favorSystem == nil or self.favorSystem.serverRecoveryCommand == nil then
        return nil
    end
    local actor = NPCFarmIdentity.resolveActor(connection)
    if actor == nil then return nil end
    return self.favorSystem:serverRecoveryCommand(actor, cmd)
end

-- =========================================================
-- Multiplayer: Server-Side Interaction Handlers
-- Called from NPCInteractionEvent.execute() after validation
-- =========================================================

--- RSF-F357: resolve the exact record a selection names, for this person.
--- @return favor|nil, reasonKey
function NPCSystem:_selectedWorkRecord(npc, selection)
    local fav = self.favorSystem
    if fav == nil or type(selection) ~= "table" or fav.getRecoveryRecordByToken == nil then
        return nil, "npc_dialog_refused_stale"
    end
    local record = fav:getRecoveryRecordByToken(selection.token)
    if record == nil or record.npcId ~= npc.id then return nil, "npc_dialog_refused_stale" end
    if (record.recordRevision or 0) ~= selection.recordRevision then return nil, "npc_dialog_refused_stale" end
    return record
end

function NPCSystem:serverAcceptFavor(npc, farmId, selection)
    -- RSF-F357: only a unique live durable person can be the target of a personal mutation or charge.
    if not self:isPersonActionable(npc) then return false, "npc_dialog_refused_person" end
    if not NPCFarmIdentity.isOrdinaryFarmId(farmId) then
        return false, "npc_dialog_refused_farm"
    end
    local fav = self.favorSystem
    if fav == nil or fav.acceptFavorForNPC == nil then return false, "npc_dialog_unavailable" end

    -- RSF-F357: the exact offer the player saw. The generation cooldown keeps
    -- another offer from being created; it is no barrier to accepting the one
    -- already made. Person, revision, durable proof, pending and unowned and
    -- payment facts are all re-resolved here, and the accept is bound to this exact
    -- record: a person who holds two pending offers (the random generator makes a
    -- second one once the cooldown has run) accepts the one that was shown.
    local record, why = self:_selectedWorkRecord(npc, selection)
    if record == nil then return false, why end
    if record.personRefKind ~= "durable" then return false, "npc_dialog_refused_stale" end
    -- NPC-204: companion work has its own accept; this one refuses it.
    if type(record.contribution) == "table" then return false, "npc_dialog_refused_stale" end
    if not (NPCPersonDialog ~= nil and NPCPersonDialog.isPublicOffer(record, TimeHelper.getGameTimeMs())) then
        return false, "npc_dialog_refused_stale"
    end
    if record.rewardPaidPresent ~= true or record.rewardPaid ~= false then return false, "npc_dialog_refused_stale" end

    -- Max Active Favors / Allow Multiple Favors: refused on the host, never only in the dialog.
    local limitKey = self:favorAcceptLimitKey(farmId)
    if limitKey ~= nil then return false, limitKey end

    local accepted, refusal = fav:acceptFavorForNPC(npc.id, farmId, record)
    if accepted ~= record then
        return false, refusal or "npc_dialog_refused_stale"
    end
    self.syncDirty = true
    return true, "npc_dialog_accepted", record
end

function NPCSystem:serverCompleteFavor(npc, farmId, selection)
    -- RSF-F357: only a unique live durable person can be the target of a personal mutation or charge.
    if not self:isPersonActionable(npc) then return false, "npc_dialog_refused_person" end
    local fav = self.favorSystem
    if fav == nil or fav.completeFavor == nil then return false, "npc_dialog_unavailable" end
    local record, why = self:_selectedWorkRecord(npc, selection)
    if record == nil then return false, why end
    -- NPC-204: companion work completes only through its TALK adapter.
    if type(record.contribution) == "table" then return false, "npc_dialog_refused_stale" end
    -- The selected ordinary active work owned by the verified actor farm, not
    -- a recovered row (those use the exact F148 token command).
    local inActive = false
    for _, candidate in ipairs(fav.activeFavors or {}) do
        if candidate == record then inActive = true break end
    end
    if not inActive or not (record.status == "active" or record.status == "in_progress") then
        return false, "npc_dialog_refused_stale"
    end
    if record.recoveredFromLegacy == true then
        return false, "npc_recovery_dialog_use_view"
    end
    if record.ownerFarmId ~= farmId then
        print(string.format("[NPC Favor SECURITY] Complete refused: farm %s does not own favor %s (owner %s)",
            tostring(farmId), tostring(record.id), tostring(record.ownerFarmId)))
        return false, "npc_recovery_refused_not_owner"
    end
    -- Completion re-derives the dialog condition from the server's record:
    -- every preceding step done and the current one a dialog or loan-repay
    -- step, or the awaiting-confirmation condition. Client step flags are
    -- never accepted; an unfinished travel or task step is not a success.
    local eligible, step = NPCPersonDialog.completionEligible(record)
    if not eligible then
        return false, "npc_dialog_refused_not_ready"
    end
    -- NPCFavor #149: a loan's repayment is not collectable before its due time,
    -- also through the awaiting-confirmation condition.
    if NPCFavorSystem ~= nil and NPCFavorSystem.loanCollectionRefused ~= nil
        and NPCFavorSystem.loanCollectionRefused(record) then
        return false, "npc_dialog_refused_not_ready"
    end
    local clearedConfirmation, markedStep = false, nil
    if record.awaitingConfirmation == true then
        record.awaitingConfirmation = false
        clearedConfirmation = true
    elseif step ~= nil then
        step.completed = true
        markedStep = step
    end
    local success = fav:completeFavor(record.id)
    if success then
        if fav.bumpRecordRevision then fav:bumpRecordRevision(record) end
        if fav.retireRecoveryToken then fav:retireRecoveryToken(record) end
        self.syncDirty = true
        return true, "npc_dialog_completed"
    end
    -- The owner refused: the record keeps the facts it had before this call.
    if clearedConfirmation then record.awaitingConfirmation = true end
    if markedStep ~= nil then markedStep.completed = false end
    return false, "npc_dialog_refused_stale"
end

--- NPC-204 3.5: ACCEPT_OFFER for a record carrying a contribution block, routed
--- here by NPCInteractionEvent before any built-in accept check.
function NPCSystem:serverAcceptContributedFavor(npc, farmId, selection)
    if not self:isPersonActionable(npc) then return false, "npc_dialog_refused_person" end
    if not NPCFarmIdentity.isOrdinaryFarmId(farmId) then return false, "npc_dialog_refused_farm" end
    local fav = self.favorSystem
    if fav == nil or fav.acceptContributedFavor == nil then return false, "npc_dialog_unavailable" end
    local record, why = self:_selectedWorkRecord(npc, selection)
    if record == nil then return false, why end
    -- The same host-side limit as the built-in accept (companion work is an active favor of the farm).
    local limitKey = self:favorAcceptLimitKey(farmId)
    if limitKey ~= nil then return false, limitKey end
    local ok, reason = fav:acceptContributedFavor(record.id, selection.recordRevision, npc.id, farmId)
    if not ok then
        if reason == "not_addressed" then return false, "npc_dialog_refused_farm" end
        if reason == "person" then return false, "npc_dialog_refused_person" end
        if reason == "stale" then return false, "npc_dialog_refused_stale" end
        return false, "npc_dialog_unavailable"
    end
    self.syncDirty = true
    return true, "npc_dialog_accepted", record
end

--- NPC-204 3.6: the TALK adapter. COMPLETE_WORK for a record carrying a
--- contribution block, never the built-in serverCompleteFavor. It repeats that
--- function's checks; completionEligible then allows finishing only once the
--- REPORT step (not a dialog step) is done and the open step is TALK.
function NPCSystem:serverCompleteContributedFavor(npc, farmId, selection)
    if not self:isPersonActionable(npc) then return false, "npc_dialog_refused_person" end
    local fav = self.favorSystem
    if fav == nil or fav.completeContributedFavor == nil then return false, "npc_dialog_unavailable" end
    -- A lock takes effect before any completion can pay.
    if fav.readCompanionSurface ~= nil then fav:readCompanionSurface() end
    local record, why = self:_selectedWorkRecord(npc, selection)
    if record == nil then return false, why end
    if not NPCCompanion.isContributed(record) then return false, "npc_dialog_refused_stale" end
    local inActive = false
    for _, candidate in ipairs(fav.activeFavors or {}) do
        if candidate == record then inActive = true break end
    end
    if not inActive or not (record.status == "active" or record.status == "in_progress") then
        return false, "npc_dialog_refused_stale"
    end
    if record.recoveredFromLegacy == true then
        return false, "npc_recovery_dialog_use_view"
    end
    if record.ownerFarmId ~= farmId then
        print(string.format("[NPC Favor SECURITY] Complete refused: farm %s does not own favor %s (owner %s)",
            tostring(farmId), tostring(record.id), tostring(record.ownerFarmId)))
        return false, "npc_recovery_refused_not_owner"
    end
    local eligible, step = NPCPersonDialog.completionEligible(record)
    if not eligible or step == nil or step.isDialogStep ~= true then
        return false, "npc_dialog_refused_not_ready"
    end
    step.completed = true
    if fav:completeContributedFavor(record.id) then
        fav:bumpRecordRevision(record)
        fav:retireRecoveryToken(record)
        self.syncDirty = true
        return true, "npc_dialog_completed"
    end
    -- The owner refused: the record keeps the facts it had before this call.
    step.completed = false
    return false, "npc_dialog_refused_stale"
end

function NPCSystem:serverAbandonFavor(npc, farmId, selection)
    -- RSF-F357: only a unique live durable person can be the target of a personal mutation or charge.
    if not self:isPersonActionable(npc) then return false, "npc_dialog_refused_person" end
    local fav = self.favorSystem
    if fav == nil or fav.abandonFavor == nil then return false, "npc_dialog_unavailable" end
    local record, why = self:_selectedWorkRecord(npc, selection)
    if record == nil then return false, why end
    local inActive = false
    for _, candidate in ipairs(fav.activeFavors or {}) do
        if candidate == record then inActive = true break end
    end
    if not inActive or not (record.status == "active" or record.status == "in_progress") then
        return false, "npc_dialog_refused_stale"
    end
    if record.recoveredFromLegacy == true then
        return false, "npc_recovery_dialog_use_view"
    end
    if record.ownerFarmId ~= farmId then
        print(string.format("[NPC Favor SECURITY] Abandon refused: farm %s does not own favor %s (owner %s)",
            tostring(farmId), tostring(record.id), tostring(record.ownerFarmId)))
        return false, "npc_recovery_refused_not_owner"
    end
    local success = fav:abandonFavor(record.id)
    if success then
        if fav.bumpRecordRevision then fav:bumpRecordRevision(record) end
        if fav.retireRecoveryToken then fav:retireRecoveryToken(record) end
        self.syncDirty = true
        return true, "npc_dialog_abandoned"
    end
    return false, "npc_dialog_refused_stale"
end

function NPCSystem:serverGiveGift(npc, farmId, giftValue, giftType)
    -- RSF-F357: only a unique live durable person can be the target of a personal mutation or charge.
    if not self:isPersonActionable(npc) then return false end
    if self.relationshipManager and self.relationshipManager.giveGiftToNPC then
        -- Server-authoritative money: a money gift moves giftValue out of the acting
        -- farm. Re-check the farm balance on the server (never trust the client's local
        -- check) and deduct only after the gift applies, so a rejected gift never
        -- charges the player and an unaffordable gift is refused cleanly.
        local amount = giftValue or 0
        local isMoneyGift = (giftType == nil or giftType == "money") and amount > 0
        if isMoneyGift then
            local farm = g_farmManager and g_farmManager:getFarmById(farmId)
            local balance = farm and farm.money or 0
            if balance < amount then
                return false
            end
        end
        local success = self.relationshipManager:giveGiftToNPC(npc.id, giftType or "money", giftValue)
        if success then
            if isMoneyGift then
                g_currentMission:addMoney(-amount, farmId, MoneyType.OTHER, true)
            end
            self.syncDirty = true
        end
        return success
    end
    return false
end

function NPCSystem:serverUpdateRelationship(npc, farmId, change, reason)
    -- RSF-F357: only a unique live durable person can be the target of a personal mutation or charge.
    if not self:isPersonActionable(npc) then return false end
    if self.relationshipManager then
        local success = self.relationshipManager:updateRelationship(npc.id, change, reason or "DAILY_INTERACTION")
        if success then
            self.syncDirty = true
        end
        return success
    end
    return false
end

-- =========================================================
-- Town Reputation & NPC Memory
-- =========================================================

--- Update town reputation as weighted average of all NPC relationships.
-- NPCs with more interactions (encounters) contribute more to the score.
-- Called periodically from update loop.
function NPCSystem:updateTownReputation()
    local ok, err = pcall(function()
        if not self.activeNPCs or #self.activeNPCs == 0 then
            return
        end

        local weightedSum = 0
        local totalWeight = 0

        for _, npc in ipairs(self.activeNPCs) do
            if npc.isActive then
                -- Weight by interaction frequency: more encounters = more influence
                local encounterCount = npc.encounters and #npc.encounters or 0
                local weight = 1 + encounterCount  -- minimum weight of 1
                weightedSum = weightedSum + (npc.relationship or 50) * weight
                totalWeight = totalWeight + weight
            end
        end

        if totalWeight > 0 then
            self.townReputation = math.floor(weightedSum / totalWeight + 0.5)
            self.townReputation = math.max(0, math.min(100, self.townReputation))
        end
    end)

    if not ok and self.settings.debugMode then
        print("[NPC Favor] updateTownReputation error: " .. tostring(err))
    end
end

--- Get the reputation label for a given reputation value.
-- @param reputation  Reputation value (0-100)
-- @return string     Label: "Outcast", "Disliked", "Neutral", "Respected", or "Beloved"
function NPCSystem:getReputationLabel(reputation)
    if reputation <= 20 then
        return "Outcast"
    elseif reputation <= 40 then
        return "Disliked"
    elseif reputation <= 60 then
        return "Neutral"
    elseif reputation <= 80 then
        return "Respected"
    else
        return "Beloved"
    end
end

--- Record an encounter with an NPC (max 5 recent entries, newest first).
-- @param npc            NPC data table
-- @param encounterType  String: "talked", "favor_completed", "favor_failed", "gift_given", "helped"
-- @param details        Optional string with extra context
function NPCSystem:recordEncounter(npc, encounterType, details, partnerName, sentiment)
    if not npc then return end

    local ok, err = pcall(function()
        npc.encounters = npc.encounters or {}

        local gameTime = self:getCurrentGameTime()
        local entry = {
            type = encounterType or "talked",
            time = gameTime,
            details = details or "",
            partner = partnerName or nil,      -- who was involved
            sentiment = sentiment or "neutral", -- positive/neutral/negative
        }

        -- Insert at front (newest first)
        table.insert(npc.encounters, 1, entry)

        -- Trim to max 10 entries (expanded from 5)
        while #npc.encounters > 10 do
            table.remove(npc.encounters)
        end

        if self.settings.debugMode then
            print(string.format("[NPC Favor] Recorded encounter: %s with %s (%s, %s)",
                encounterType, npc.name or "?", details or "", sentiment or "neutral"))
        end
    end)

    if not ok and self.settings.debugMode then
        print("[NPC Favor] recordEncounter error: " .. tostring(err))
    end
end

-- =========================================================
-- Save/Load Persistence
-- =========================================================
-- File: savegameX/npc_favor.xml
-- Saves: NPC positions, relationships, favor stats, unique IDs, encounters
-- Follows UsedPlus pattern: XMLFile.create/loadIfExists

local NPC_SAVE_FILE = "npc_favor.xml"
local NPC_SAVE_ROOT = "npcFavor"
local SAVE_SCHEMA_VERSION = "1.2.4"

-- xmlFile:setString does NOT escape XML-special characters (& < > "). The base
-- game wraps every free-form / user-derived string in HTMLUtil.encodeToHTML
-- before writing (Vehicle.lua, Dog.lua, Enterable.lua) and reads it back with a
-- plain getString because the XML parser auto-decodes the entities. We mirror
-- that: a building name, favor description or encounter detail containing '&'
-- would otherwise write malformed XML and corrupt npc_favor.xml, so nothing
-- could be loaded next session. Encoding a clean string is a no-op, so this is
-- safe to apply to every string value; the read side needs no change.
local function encodeXMLValue(s)
    s = tostring(s or "")
    if HTMLUtil ~= nil and HTMLUtil.encodeToHTML ~= nil then
        return HTMLUtil.encodeToHTML(s)
    end
    -- Fallback (HTMLUtil unavailable): escape the XML predefined entities. '&'
    -- must be first so the entities we insert are not themselves re-escaped.
    s = s:gsub("&", "&amp;")
    s = s:gsub("<", "&lt;")
    s = s:gsub(">", "&gt;")
    s = s:gsub("\"", "&quot;")
    return s
end

local function schemaVersionLessThan(a, b)
    local function parts(v)
        local t = {}
        for n in v:gmatch("%d+") do t[#t+1] = tonumber(n) end
        while #t < 3 do t[#t+1] = 0 end
        return t
    end
    local pa, pb = parts(a), parts(b)
    for i = 1, 3 do
        if pa[i] ~= pb[i] then return pa[i] < pb[i] end
    end
    return false
end

-- =========================================================
-- RSF-F148 favor record XML shape (schema 1)
-- =========================================================
-- Mirrors NPCFavorSystem:exportFavorRecord exactly. Presence booleans travel
-- as their own attributes; a value attribute is written only when present, so
-- a false payment flag and an unknown one never look alike on disk.

local function xmlIsNumber(v)
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

--- NPC-204 3.10: the contribution block travels as one packed attribute of a
--- .contribution child: every primitive field as name=type:value, %XX escaped,
--- so a block of a future schema comes back with every field it carried.
local function packContributionFields(block)
    local keys = {}
    for k, v in pairs(block) do
        if type(k) == "string" and (type(v) == "number" or type(v) == "boolean" or type(v) == "string") then
            keys[#keys + 1] = k
        end
    end
    table.sort(keys)
    local parts = {}
    for _, k in ipairs(keys) do
        local v = block[k]
        local encoded = tostring(v):gsub("[^%w%.%- ]", function(c) return string.format("%%%02X", c:byte()) end)
        local kEnc = k:gsub("[^%w_]", function(c) return string.format("%%%02X", c:byte()) end)
        parts[#parts + 1] = kEnc .. "=" .. type(v) .. ":" .. encoded
    end
    return table.concat(parts, ";")
end

local function unpackContributionFields(packed)
    local block = {}
    local function unescape(s) return (s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)) end
    for pair in tostring(packed or ""):gmatch("[^;]+") do
        local k, ty, enc = pair:match("^([^=]+)=(%a+):(.*)$")
        if k ~= nil then
            local v = unescape(enc)
            if ty == "number" then block[unescape(k)] = tonumber(v)
            elseif ty == "boolean" then block[unescape(k)] = (v == "true")
            else block[unescape(k)] = v end
        end
    end
    return block
end

function NPCSystem.writeFavorRecordXML(xmlFile, key, flat)
    xmlFile:setInt(key .. "#f148Schema", flat.f148Schema or 1)
    -- RSF-F357: the durable person mark, written only when present.
    if flat.personRefKind == "durable" then
        xmlFile:setString(key .. "#personRefKind", "durable")
    end
    if xmlIsNumber(flat.favorId) then
        xmlFile:setInt(key .. "#favorId", flat.favorId)
    end
    xmlFile:setInt(key .. "#npcId", flat.npcId or 0)
    xmlFile:setString(key .. "#npcName", encodeXMLValue(flat.npcName or ""))
    xmlFile:setString(key .. "#type", encodeXMLValue(flat.type or ""))
    xmlFile:setString(key .. "#description", encodeXMLValue(flat.description or ""))
    xmlFile:setString(key .. "#status", encodeXMLValue(flat.status or "pending"))
    -- Unknown time is written as absent (presence false), never as 0.
    local timePresent = flat.timeRemainingPresent == true and xmlIsNumber(flat.timeRemaining)
    xmlFile:setBool(key .. "#timeRemainingPresent", timePresent)
    if timePresent then
        xmlFile:setFloat(key .. "#timeRemaining", flat.timeRemaining)
    end
    xmlFile:setFloat(key .. "#progress", xmlIsNumber(flat.progress) and flat.progress or 0)
    xmlFile:setBool(key .. "#awaitingConfirmation", flat.awaitingConfirmation == true)

    local function writePresent(name, value, present, setter)
        xmlFile:setBool(key .. "#" .. name .. "Present", present == true)
        if present == true and value ~= nil then
            setter(key .. "#" .. name, value)
        end
    end
    local function setInt(k, v) if xmlIsNumber(v) then xmlFile:setInt(k, v) end end
    local function setFloat(k, v) if xmlIsNumber(v) then xmlFile:setFloat(k, v) end end
    local function setBool(k, v) if type(v) == "boolean" then xmlFile:setBool(k, v) end end

    writePresent("ownerFarmId", flat.ownerFarmId, flat.ownerFarmIdPresent, setInt)
    writePresent("rewardPaid", flat.rewardPaid, flat.rewardPaidPresent, setBool)
    writePresent("repaymentCollected", flat.repaymentCollected, flat.repaymentCollectedPresent, setBool)
    writePresent("loanAmountDeducted", flat.loanAmountDeducted, flat.loanAmountDeductedPresent, setBool)
    writePresent("loanAmount", flat.loanAmount, flat.loanAmountPresent, setFloat)
    -- NPCFavor #149: game times in whole ms, as text so the value is exact
    -- (a float32 loses about 8 s at game day 1000).
    if xmlIsNumber(flat.loanHandoverTime) then
        xmlFile:setString(key .. "#loanHandoverTime", string.format("%.0f", flat.loanHandoverTime))
    end
    if xmlIsNumber(flat.loanDueTime) then
        xmlFile:setString(key .. "#loanDueTime", string.format("%.0f", flat.loanDueTime))
    end
    writePresent("taskFieldId", flat.taskFieldId, flat.taskFieldIdPresent, setInt)
    writePresent("originalOwnerFarmId", flat.originalOwnerFarmId, flat.originalOwnerFarmIdPresent, setInt)

    xmlFile:setFloat(key .. "#rewardRelationship", flat.rewardRelationship or 0)
    xmlFile:setFloat(key .. "#rewardMoney", flat.rewardMoney or 0)
    xmlFile:setFloat(key .. "#rewardXp", flat.rewardXp or 0)

    xmlFile:setBool(key .. "#recoveredFromLegacy", flat.recoveredFromLegacy == true)
    if type(flat.recoveryReason) == "string" then
        xmlFile:setString(key .. "#recoveryReason", encodeXMLValue(flat.recoveryReason))
    end
    if type(flat.resumable) == "boolean" then
        xmlFile:setBool(key .. "#resumable", flat.resumable)
    end
    if type(flat.originalStatus) == "string" then
        xmlFile:setString(key .. "#originalStatus", encodeXMLValue(flat.originalStatus))
    end

    -- RSF-F221: remaining destinations, one .step(i) child per step. The
    -- index is zero-based like the favor rows themselves (favorIndex - 1
    -- above; XMLFile:iterate walks from zero). Additive keys inside schema 1.
    local count = flat.stepCount
    if xmlIsNumber(count) and math.floor(count) == count and count >= 0 and type(flat.steps) == "table" then
        xmlFile:setInt(key .. "#stepCount", count)
        for i = 1, count do
            local r = flat.steps[i]
            if type(r) == "table" then
                local stepKey = string.format("%s.step(%d)", key, i - 1)
                local present = r.locPresent == true and xmlIsNumber(r.x) and xmlIsNumber(r.y) and xmlIsNumber(r.z)
                xmlFile:setBool(stepKey .. "#completed", r.completed == true)
                xmlFile:setBool(stepKey .. "#locPresent", present)
                if present then
                    xmlFile:setFloat(stepKey .. "#x", r.x)
                    xmlFile:setFloat(stepKey .. "#y", r.y)
                    xmlFile:setFloat(stepKey .. "#z", r.z)
                end
            end
        end
    end

    if type(flat.contribution) == "table" then
        xmlFile:setString(key .. ".contribution#fields", encodeXMLValue(packContributionFields(flat.contribution)))
    end
end

--- Read one favor row into the flat record shape. A row without #f148Schema
--- is legacy: its presence is the attribute's presence (hasProperty) and it
--- carries no status. A schema-1 row reads its explicit presence flags.
function NPCSystem.readFavorRecordXML(xmlFile, key)
    local schema = nil
    if xmlFile:hasProperty(key .. "#f148Schema") then
        schema = xmlFile:getInt(key .. "#f148Schema", 0)
    end
    -- RSF-F357: the durable person mark; absent stays absent (unproven).
    local personRefKind = nil
    if xmlFile:hasProperty(key .. "#personRefKind") and xmlFile:getString(key .. "#personRefKind", "") == "durable" then
        personRefKind = "durable"
    end
    local flat = {
        f148Schema = schema,
        personRefKind = personRefKind,
        npcId = xmlFile:getInt(key .. "#npcId", 0),
        npcName = xmlFile:getString(key .. "#npcName", ""),
        type = xmlFile:getString(key .. "#type", ""),
        description = xmlFile:getString(key .. "#description", ""),
        progress = xmlFile:getFloat(key .. "#progress", 0),
        awaitingConfirmation = xmlFile:getBool(key .. "#awaitingConfirmation", false),
        rewardRelationship = xmlFile:getFloat(key .. "#rewardRelationship", 0),
        rewardMoney = xmlFile:getFloat(key .. "#rewardMoney", xmlFile:getFloat(key .. "#reward", 0)),
        rewardXp = xmlFile:getFloat(key .. "#rewardXp", 0),
    }

    local function readPresent(name, getter)
        local present
        if schema == nil then
            present = xmlFile:hasProperty(key .. "#" .. name)
        else
            present = xmlFile:getBool(key .. "#" .. name .. "Present", false)
        end
        flat[name .. "Present"] = present
        if present and xmlFile:hasProperty(key .. "#" .. name) then
            flat[name] = getter(key .. "#" .. name)
        end
    end
    local function getInt(k) return xmlFile:getInt(k, 0) end
    local function getFloat(k) return xmlFile:getFloat(k, 0) end
    local function getBool(k) return xmlFile:getBool(k, false) end

    readPresent("timeRemaining", getFloat)
    readPresent("ownerFarmId", getInt)
    readPresent("rewardPaid", getBool)
    readPresent("repaymentCollected", getBool)
    readPresent("loanAmountDeducted", getBool)
    readPresent("loanAmount", getFloat)
    for _, name in ipairs({"loanHandoverTime", "loanDueTime"}) do
        if xmlFile:hasProperty(key .. "#" .. name) then
            flat[name] = tonumber(xmlFile:getString(key .. "#" .. name, ""))
        end
    end
    readPresent("taskFieldId", getInt)

    if schema ~= nil then
        if xmlFile:hasProperty(key .. "#favorId") then
            flat.favorId = xmlFile:getInt(key .. "#favorId", 0)
        end
        flat.status = xmlFile:getString(key .. "#status", "")
        flat.recoveredFromLegacy = xmlFile:getBool(key .. "#recoveredFromLegacy", false)
        if xmlFile:hasProperty(key .. "#recoveryReason") then
            flat.recoveryReason = xmlFile:getString(key .. "#recoveryReason", "")
        end
        if xmlFile:hasProperty(key .. "#resumable") then
            flat.resumable = xmlFile:getBool(key .. "#resumable", false)
        end
        if xmlFile:hasProperty(key .. "#originalStatus") then
            flat.originalStatus = xmlFile:getString(key .. "#originalStatus", "")
        end
        readPresent("originalOwnerFarmId", getInt)
    end

    -- RSF-F221: the saved step set, read raw. The read stops at the first
    -- missing child, leaving a hole at that index (a declared count is never
    -- trusted to bound the walk: an edited or corrupt count must not spin the
    -- load); a present-location flag with a missing coordinate keeps
    -- locPresent true with a nil coordinate. NPCFavorRecovery.decodeSavedSteps
    -- applies the partial-row rules for both writers, and a hole reads as no
    -- set at all.
    if xmlFile:hasProperty(key .. "#stepCount") then
        local count = xmlFile:getInt(key .. "#stepCount", 0)
        flat.stepCount = count
        flat.steps = {}
        for i = 1, count do
            local stepKey = string.format("%s.step(%d)", key, i - 1)
            if not (xmlFile:hasProperty(stepKey .. "#completed") or xmlFile:hasProperty(stepKey .. "#locPresent")) then
                break
            end
            local row = {
                completed = xmlFile:getBool(stepKey .. "#completed", false),
                locPresent = xmlFile:getBool(stepKey .. "#locPresent", false),
            }
            if row.locPresent then
                if xmlFile:hasProperty(stepKey .. "#x") then row.x = xmlFile:getFloat(stepKey .. "#x", 0) end
                if xmlFile:hasProperty(stepKey .. "#y") then row.y = xmlFile:getFloat(stepKey .. "#y", 0) end
                if xmlFile:hasProperty(stepKey .. "#z") then row.z = xmlFile:getFloat(stepKey .. "#z", 0) end
            end
            flat.steps[i] = row
        end
    end
    -- NPC-204 3.10: the contribution block, read whatever its schema.
    if xmlFile:hasProperty(key .. ".contribution#fields") then
        flat.contribution = unpackContributionFields(xmlFile:getString(key .. ".contribution#fields", ""))
    end
    return flat
end

--- Save all NPC state to XML file in savegame directory.
-- Called from FSCareerMissionInfo.saveToXMLFile hook in main.lua.
-- @param missionInfo  FS25 missionInfo table (has savegameDirectory)
-- =========================================================
-- RSF-F357 person row XML shape (person schema 1)
-- =========================================================
-- Mirrors NPCPersonRoster.exportPersonRow exactly: the same flat row the ledger
-- writes, spread over attributes. The durable number is #id; the old uniqueId
-- is kept only as #legacyUniqueId, migration evidence.

function NPCSystem.writePersonRowXML(xmlFile, npcKey, d)
    xmlFile:setInt(npcKey .. "#id", d.id)
    xmlFile:setString(npcKey .. "#origin", encodeXMLValue(d.origin or NPCPersonRoster.ORIGIN_TOWN))
    if d.providerToken ~= nil then
        xmlFile:setString(npcKey .. "#providerToken", encodeXMLValue(d.providerToken))
    end
    if d.legacyUniqueId ~= nil then
        xmlFile:setString(npcKey .. "#legacyUniqueId", encodeXMLValue(d.legacyUniqueId))
    end
    if d.role ~= nil then
        xmlFile:setString(npcKey .. "#role", encodeXMLValue(d.role))
    end
    xmlFile:setString(npcKey .. "#name", encodeXMLValue(d.name or ""))
    xmlFile:setString(npcKey .. "#personality", encodeXMLValue(d.personality or ""))
    xmlFile:setInt(npcKey .. "#age", d.age or 30)

    xmlFile:setFloat(npcKey .. ".position#x", d.px or 0)
    xmlFile:setFloat(npcKey .. ".position#y", d.py or 0)
    xmlFile:setFloat(npcKey .. ".position#z", d.pz or 0)
    xmlFile:setFloat(npcKey .. ".rotation#y", d.ry or 0)

    if d.hasHome then
        xmlFile:setFloat(npcKey .. ".home#x", d.hx or 0)
        xmlFile:setFloat(npcKey .. ".home#y", d.hy or 0)
        xmlFile:setFloat(npcKey .. ".home#z", d.hz or 0)
    end
    xmlFile:setString(npcKey .. ".home#buildingName", encodeXMLValue(d.homeBuildingName or ""))
    if d.homeUniqueId ~= nil then
        xmlFile:setString(npcKey .. ".home#uniqueId", encodeXMLValue(d.homeUniqueId))
    end

    xmlFile:setInt(npcKey .. ".stats#relationship", d.relationship or 50)
    xmlFile:setInt(npcKey .. ".stats#favorsCompleted", d.favorsCompleted or 0)
    xmlFile:setInt(npcKey .. ".stats#favorsFailed", d.favorsFailed or 0)
    xmlFile:setFloat(npcKey .. ".stats#favorCooldown", d.favorCooldown or 0)

    xmlFile:setString(npcKey .. ".ai#state", encodeXMLValue(d.aiState or "idle"))
    xmlFile:setString(npcKey .. ".ai#action", encodeXMLValue(d.currentAction or "idle"))

    xmlFile:setFloat(npcKey .. ".personality#workEthic", d.workEthic or 1.0)
    xmlFile:setFloat(npcKey .. ".personality#sociability", d.sociability or 1.0)
    xmlFile:setFloat(npcKey .. ".personality#generosity", d.generosity or 1.0)
    xmlFile:setFloat(npcKey .. ".personality#punctuality", d.punctuality or 1.0)
    xmlFile:setFloat(npcKey .. ".personality#workEthicOffset", d.workEthicOffset or 0)

    xmlFile:setInt(npcKey .. ".visual#appearanceSeed", d.appearanceSeed or 1)
    xmlFile:setBool(npcKey .. ".visual#isFemale", d.isFemale or false)
    xmlFile:setFloat(npcKey .. ".visual#movementSpeed", d.movementSpeed or 1.0)
    xmlFile:setFloat(npcKey .. ".visual#heightScale", d.heightScale or 1.0)

    xmlFile:setFloat(npcKey .. ".needs#energy", d.energy or 20)
    xmlFile:setFloat(npcKey .. ".needs#social", d.social or 30)
    xmlFile:setFloat(npcKey .. ".needs#hunger", d.hunger or 10)
    xmlFile:setFloat(npcKey .. ".needs#workSatisfaction", d.workSatisfaction or 50)
    xmlFile:setString(npcKey .. ".needs#mood", encodeXMLValue(d.mood or "neutral"))

    for ei, encounter in ipairs(d.encounters or {}) do
        if ei > 10 then break end
        local eKey = string.format("%s.encounters.encounter(%d)", npcKey, ei - 1)
        xmlFile:setString(eKey .. "#type", encodeXMLValue(encounter.type or ""))
        xmlFile:setFloat(eKey .. "#time", encounter.time or 0)
        xmlFile:setString(eKey .. "#details", encodeXMLValue(encounter.details or ""))
        xmlFile:setString(eKey .. "#partner", encodeXMLValue(encounter.partner or ""))
        xmlFile:setString(eKey .. "#sentiment", encodeXMLValue(encounter.sentiment or "neutral"))
    end
end

--- Read one saved person row (new or legacy) into the flat shape. A legacy row
--- (no #id) keeps its old uniqueId as legacyUniqueId only.
function NPCSystem.readPersonRowXML(xmlFile, npcKey)
    local d = {}
    if xmlFile:hasProperty(npcKey .. "#id") then
        d.id = xmlFile:getInt(npcKey .. "#id", nil)
    end
    if xmlFile:hasProperty(npcKey .. "#origin") then d.origin = xmlFile:getString(npcKey .. "#origin", nil) end
    if xmlFile:hasProperty(npcKey .. "#providerToken") then d.providerToken = xmlFile:getString(npcKey .. "#providerToken", nil) end
    if xmlFile:hasProperty(npcKey .. "#legacyUniqueId") then
        d.legacyUniqueId = xmlFile:getString(npcKey .. "#legacyUniqueId", nil)
    elseif xmlFile:hasProperty(npcKey .. "#uniqueId") then
        d.legacyUniqueId = xmlFile:getString(npcKey .. "#uniqueId", nil)
    end
    if xmlFile:hasProperty(npcKey .. "#role") then d.role = xmlFile:getString(npcKey .. "#role", nil) end
    d.name = xmlFile:getString(npcKey .. "#name", "")
    d.personality = xmlFile:getString(npcKey .. "#personality", "")
    d.age = xmlFile:getInt(npcKey .. "#age", 30)
    d.px = xmlFile:getFloat(npcKey .. ".position#x", 0)
    d.py = xmlFile:getFloat(npcKey .. ".position#y", 0)
    d.pz = xmlFile:getFloat(npcKey .. ".position#z", 0)
    d.ry = xmlFile:getFloat(npcKey .. ".rotation#y", 0)
    if xmlFile:hasProperty(npcKey .. ".home#x") then
        d.hasHome = true
        d.hx = xmlFile:getFloat(npcKey .. ".home#x", 0)
        d.hy = xmlFile:getFloat(npcKey .. ".home#y", 0)
        d.hz = xmlFile:getFloat(npcKey .. ".home#z", 0)
    end
    d.homeBuildingName = xmlFile:getString(npcKey .. ".home#buildingName", "")
    if xmlFile:hasProperty(npcKey .. ".home#uniqueId") then
        d.homeUniqueId = xmlFile:getString(npcKey .. ".home#uniqueId", nil)
    end
    d.relationship = xmlFile:getInt(npcKey .. ".stats#relationship", 50)
    d.favorsCompleted = xmlFile:getInt(npcKey .. ".stats#favorsCompleted", 0)
    d.favorsFailed = xmlFile:getInt(npcKey .. ".stats#favorsFailed", 0)
    d.favorCooldown = xmlFile:getFloat(npcKey .. ".stats#favorCooldown", 0)
    d.aiState = xmlFile:getString(npcKey .. ".ai#state", "idle")
    d.currentAction = xmlFile:getString(npcKey .. ".ai#action", "idle")
    d.workEthic = xmlFile:getFloat(npcKey .. ".personality#workEthic", 1.0)
    d.sociability = xmlFile:getFloat(npcKey .. ".personality#sociability", 1.0)
    d.generosity = xmlFile:getFloat(npcKey .. ".personality#generosity", 1.0)
    d.punctuality = xmlFile:getFloat(npcKey .. ".personality#punctuality", 1.0)
    d.workEthicOffset = xmlFile:getFloat(npcKey .. ".personality#workEthicOffset", 0)
    d.appearanceSeed = xmlFile:getInt(npcKey .. ".visual#appearanceSeed", 1)
    d.isFemale = xmlFile:getBool(npcKey .. ".visual#isFemale", false)
    d.movementSpeed = xmlFile:getFloat(npcKey .. ".visual#movementSpeed", 1.0)
    d.heightScale = xmlFile:getFloat(npcKey .. ".visual#heightScale", 1.0)
    d.energy = xmlFile:getFloat(npcKey .. ".needs#energy", 20)
    d.social = xmlFile:getFloat(npcKey .. ".needs#social", 30)
    d.hunger = xmlFile:getFloat(npcKey .. ".needs#hunger", 10)
    d.workSatisfaction = xmlFile:getFloat(npcKey .. ".needs#workSatisfaction", 50)
    d.mood = xmlFile:getString(npcKey .. ".needs#mood", "neutral")
    d.encounters = {}
    xmlFile:iterate(npcKey .. ".encounters.encounter", function(_, eKey)
        if #d.encounters >= 10 then return end
        d.encounters[#d.encounters + 1] = {
            type = xmlFile:getString(eKey .. "#type", ""),
            time = xmlFile:getFloat(eKey .. "#time", 0),
            details = xmlFile:getString(eKey .. "#details", ""),
            partner = xmlFile:getString(eKey .. "#partner", ""),
            sentiment = xmlFile:getString(eKey .. "#sentiment", "neutral"),
        }
    end)
    return d
end

--- Opaque evidence rows: retained saved rows that name no person. Only their
--- primitive fields can be written; a primitive row is written as #value.
local function writeOpaqueRowXML(xmlFile, key, raw)
    if type(raw) == "table" then
        -- Every primitive field, packed into one attribute so the reader can
        -- give them all back without knowing their names: name=type:value
        -- pairs, the value URL-style escaped (%XX) so '=', ';' and ':' are safe.
        local parts = {}
        local keys = {}
        for k, v in pairs(raw) do
            if type(k) == "string" and (type(v) == "number" or type(v) == "boolean" or type(v) == "string") then
                keys[#keys + 1] = k
            end
        end
        table.sort(keys)
        for _, k in ipairs(keys) do
            local v = raw[k]
            local encoded = tostring(v):gsub("[^%w%.%- ]", function(c) return string.format("%%%02X", c:byte()) end)
            local kEnc = k:gsub("[^%w_]", function(c) return string.format("%%%02X", c:byte()) end)
            parts[#parts + 1] = kEnc .. "=" .. type(v) .. ":" .. encoded
        end
        xmlFile:setString(key .. "#fields", encodeXMLValue(table.concat(parts, ";")))
        if type(raw.name) == "string" then
            xmlFile:setString(key .. "#name", encodeXMLValue(raw.name))
        end
        xmlFile:setBool(key .. "#opaqueTable", true)
    else
        xmlFile:setString(key .. "#value", encodeXMLValue(tostring(raw)))
        xmlFile:setString(key .. "#valueType", type(raw))
    end
end

--- A skipped save must not take npc_favor.xml out of the savegame. The engine writes each save into a new folder
--- that holds only what the mods wrote in that save, and that folder replaces the old one, so a file that is not
--- written is gone after the save. This copies the file that was read at load, as it is, into the folder being
--- saved. Returns the words the log line uses for what happened; it never raises.
function NPCSystem:_keepSavedXml(savegameDirectory)
    local source = self._savedXmlPath
    local target = savegameDirectory .. "/" .. NPC_SAVE_FILE
    if source == nil then
        return "was not read at load, so there is nothing to carry over"
    end
    if source == target then
        return "is already in this save"
    end
    local ok, result = pcall(function()
        if type(fileExists) ~= "function" or type(copyFile) ~= "function" then
            return "could not be carried over (this game version has no file copy)"
        end
        if not fileExists(source) then
            return "was not found at load, so there is nothing to carry over"
        end
        copyFile(source, target, true)
        if not fileExists(target) then
            return "could not be carried over (the copy is not in the save folder)"
        end
        return "was carried into this save unchanged"
    end)
    if not ok then
        return "could not be carried over (" .. tostring(result) .. ")"
    end
    return result
end

function NPCSystem:saveToXMLFile(missionInfo)
    -- No flip restore here. This function is appended to the base save, which has
    -- already written farmland.xml, so a restore here cannot change the file and
    -- would only take the borrowed farm from a job that is still running. The file
    -- is kept clean by writeFarmlandWithOriginalOwners (hooked in main.lua); the
    -- flips are restored at job end, on town teardown and on mission delete.
    local ok, err = pcall(function()
        self:_doSaveToXMLFile(missionInfo)
    end)
    if not ok then
        print(string.format("[NPC Favor] Save error (non-fatal): %s", tostring(err)))
    end
end

function NPCSystem:_doSaveToXMLFile(missionInfo)
    local savegameDirectory = missionInfo and missionInfo.savegameDirectory
    if not savegameDirectory then
        return
    end

    if not self.isInitialized then
        return
    end

    -- RSF-F357: the gate is the selected-state readiness, not npcCount. A
    -- waiting-only roster, an empty roster with held work and an empty roster
    -- with an allocated high-water mark all persist. WAITING or FAILED writes
    -- nothing new and carries the file that was read at load into this save.
    if self.people == nil or not self.people:isReady() then
        print(string.format("[NPC Favor] Save skipped: person load state is %s; npc_favor.xml %s",
            tostring(self.people and self.people:getLoadState()), self:_keepSavedXml(savegameDirectory)))
        self:notifyPersonLoadFailed()
        return
    end

    -- RSF-F148: never overwrite the safety copy until the selected favor
    -- snapshot is installed. A FAILED or still-WAITING load carries the file
    -- that was read into this save, as it is, so the fallback is still there
    -- next load. The player is told (once per session) that NPC progress is
    -- not being saved to XML.
    if self.favorSystem and self.favorSystem.isFavorLoadReady and not self.favorSystem:isFavorLoadReady() then
        print(string.format("[NPC Favor] Save skipped: favor load state is %s; npc_favor.xml %s",
            tostring(self.favorSystem:getFavorLoadState()), self:_keepSavedXml(savegameDirectory)))
        self:notifyFavorLoadFailed()
        return
    end

    local filePath = savegameDirectory .. "/" .. NPC_SAVE_FILE

    -- XMLFile.create overwrites existing file
    local xmlFile = XMLFile.create("npcFavorXML", filePath, NPC_SAVE_ROOT)
    if xmlFile == nil then
        print("[NPC Favor] ERROR: Failed to create save file: " .. filePath)
        return
    end

    local state = self:serializeState()

    xmlFile:setString(NPC_SAVE_ROOT .. "#version", SAVE_SCHEMA_VERSION)
    xmlFile:setInt(NPC_SAVE_ROOT .. "#npcCount", self.npcCount)
    xmlFile:setInt(NPC_SAVE_ROOT .. "#personSchema", state.personSchema)
    xmlFile:setInt(NPC_SAVE_ROOT .. "#personIdHighWater", state.personIdHighWater)
    -- NPC-204 3.10: the next favour number, so none is ever issued twice.
    if type(state.nextFavorId) == "number" then
        xmlFile:setInt(NPC_SAVE_ROOT .. "#nextFavorId", state.nextFavorId)
    end

    -- NPCFavor #149: the loan cooldowns, one entry per (farm, neighbour); the
    -- end time is whole game ms written as text so it is exact.
    for i, e in ipairs(state.loanCooldowns or {}) do
        if xmlIsNumber(e.farmId) and xmlIsNumber(e.npcId) and xmlIsNumber(e.untilTime) then
            local key = string.format(NPC_SAVE_ROOT .. ".loanCooldowns.entry(%d)", i - 1)
            xmlFile:setInt(key .. "#farmId", e.farmId)
            xmlFile:setInt(key .. "#npcId", e.npcId)
            xmlFile:setString(key .. "#until", string.format("%.0f", e.untilTime))
        end
    end

    -- Every retained person, live and waiting, through the shared row shape.
    for npcIndex, d in ipairs(state.npcs) do
        NPCSystem.writePersonRowXML(xmlFile, string.format(NPC_SAVE_ROOT .. ".npcs.npc(%d)", npcIndex - 1), d)
    end
    for i, raw in ipairs(state.opaquePeople or {}) do
        writeOpaqueRowXML(xmlFile, string.format(NPC_SAVE_ROOT .. ".opaquePeople.row(%d)", i - 1), raw)
    end

    -- Save favors from the favor system (RSF-F148 schema 1). Ordinary rows
    -- keep the .favors.favor(i) location; paused / inspect-only rows go to
    -- .recoveryFavors.favor(i). Both arrays are captured from the same owner
    -- state and written through one flat record shape.
    for favorIndex, flat in ipairs(state.favors or {}) do
        NPCSystem.writeFavorRecordXML(xmlFile, string.format(NPC_SAVE_ROOT .. ".favors.favor(%d)", favorIndex - 1), flat)
    end
    for favorIndex, flat in ipairs(state.recoveryFavors or {}) do
        NPCSystem.writeFavorRecordXML(xmlFile, string.format(NPC_SAVE_ROOT .. ".recoveryFavors.favor(%d)", favorIndex - 1), flat)
    end

    -- NPC-NPC ties: reconnected ties carry the durable endpoint mark; legacy
    -- ties are re-emitted as they were, without it.
    for relIndex, r in ipairs(state.relationships or {}) do
        local relKey = string.format(NPC_SAVE_ROOT .. ".npcRelationships.rel(%d)", relIndex - 1)
        xmlFile:setString(relKey .. "#key", encodeXMLValue(r.key or ""))
        xmlFile:setFloat(relKey .. "#value", r.value or 50)
        xmlFile:setFloat(relKey .. "#lastInteraction", r.lastInteraction or 0)
        xmlFile:setInt(relKey .. "#interactionCount", r.interactionCount or 0)
        if r.endpointKind ~= nil then
            xmlFile:setString(relKey .. "#endpointKind", encodeXMLValue(r.endpointKind))
        end
    end

    xmlFile:save()
    xmlFile:delete()

    -- Save settings to the same directory (tempsavegame during game save)
    if self.settings and self.settings.saveToXMLFile then
        local ok, settingsErr = pcall(function()
            self.settings:saveToXMLFile(missionInfo)
        end)
        if not ok then
            print(string.format("[NPC Favor] Settings save error (non-fatal): %s", tostring(settingsErr)))
        end
    end

    if self.settings.debugMode then
        print(string.format("[NPC Favor] Saved %d people to %s", #state.npcs, filePath))
    end
end

function NPCSystem:migrateSaveData(xmlFile, fromVersion)
    if not schemaVersionLessThan(fromVersion, SAVE_SCHEMA_VERSION) then
        return
    end

    print(string.format("[NPC Favor] Migrating save from v%s to v%s", fromVersion, SAVE_SCHEMA_VERSION))

    if fromVersion == "0.0.0.0" then
        print("[NPC Favor] Legacy save detected (pre-versioned)")
        self.legacySaveLoaded = true
    end

    if schemaVersionLessThan(fromVersion, "1.2.0") then
        -- Future: backfill personality field if missing
    end
end

--- Load saved NPC state from XML file, restoring relationships and positions.
-- Called after initializeNPCs() in the delayed init updater.
-- Matches saved NPCs to spawned NPCs by uniqueId or name.
--
-- Thin wrapper: the actual parse runs under pcall so a malformed or legacy
-- npc_favor.xml (e.g. one written before string values were XML-encoded) can
-- never throw out of the init updater. A throw there would leave the mod half
-- initialised (isInitialized stays false), which silently disables every future
-- save. Mirrors the saveToXMLFile/_doSaveToXMLFile split above.
-- @param missionInfo  FS25 missionInfo table (has savegameDirectory)
function NPCSystem:loadFromXMLFile(missionInfo)
    -- RSF-F357: every load entry point (first-frame init, onStartMission, an
    -- explicit call, a repeated service callback) goes through the one
    -- selected-load procedure, which does nothing after the first selection.
    self:runPersonLoad(missionInfo)
end

--- RSF-F357: the second startup path, appended to Mission00.onStartMission by
--- main.lua. Protected the same way as the first-frame init.
function NPCSystem:onStartMissionLoad(missionInfo)
    if not self.isInitialized or not self.isServer then return end
    self:runPersonLoad(missionInfo)
end

--- RSF-F357: tell the player, once, that the saved people could not be read
--- and are being left untouched on disk.
function NPCSystem:notifyPersonLoadFailed()
    if self.people == nil or not self.people:isFailed() then return end
    if self._personLoadFailedNotified then return end
    self._personLoadFailedNotified = true
    local key = "npc_person_load_failed_notice"
    local fallback = "NPC Favor: saved neighbours could not be read and were left untouched on disk. "
        .. "The town is unavailable and nothing is saved this session."
    local text = (g_i18n ~= nil and g_i18n.hasText ~= nil and g_i18n:hasText(key))
        and g_i18n:getText(key) or fallback
    print("[NPC Favor] " .. text)
    if g_currentMission ~= nil and g_currentMission.addIngameNotification ~= nil then
        local typ = (FSBaseMission and FSBaseMission.INGAME_NOTIFICATION_CRITICAL) or 1
        pcall(function() g_currentMission:addIngameNotification(typ, text) end)
    end
end

--- RSF-F148: tell the player, once, that saved favors could not be read and
--- are being left untouched on disk.
function NPCSystem:notifyFavorLoadFailed()
    if self._favorLoadFailedNotified then return end
    self._favorLoadFailedNotified = true
    -- Which notice: on the XML route the whole save is skipped, and on the
    -- ledger route an aborted apply hands the delivered block back unchanged,
    -- so in both cases NPC progress is not saved either. Only a ledger load
    -- that read the table in full and refused a favor record still saves NPC
    -- progress.
    local key = "npc_recovery_load_failed_notice"
    local fallback = "NPC Favor: saved favors could not be read and were left untouched on disk. "
        .. "Favors are unavailable, and NPC progress and favors are not saved this session."
    if self:isFavorLoadFailureFavorsOnly() then
        key = "npc_recovery_load_failed_notice_favors_only"
        fallback = "NPC Favor: saved favors could not be read and were left untouched on disk. "
            .. "Favors are unavailable and not saved this session. NPC progress still saves."
    end
    local text = (g_i18n ~= nil and g_i18n.hasText ~= nil and g_i18n:hasText(key))
        and g_i18n:getText(key) or fallback
    print("[NPC Favor] " .. text)
    if g_currentMission ~= nil and g_currentMission.addIngameNotification ~= nil then
        local typ = (FSBaseMission and FSBaseMission.INGAME_NOTIFICATION_CRITICAL) or 1
        pcall(function() g_currentMission:addIngameNotification(typ, text) end)
    end
end

--- True when the ledger owns this load, delivered a block, and the failure
--- was a refused favor record rather than an abort: live NPC progress is then
--- still written around the copied-back favor blocks (see serializeState).
function NPCSystem:isFavorLoadFailureFavorsOnly()
    if self.favorSystem == nil or self.favorSystem.getFavorLoadFailOrigin == nil then return false end
    if self.favorSystem:getFavorLoadFailOrigin() ~= NPCFavorRecovery.FAIL_ORIGIN_RECORD then return false end
    if self._ledgerOriginalState == nil then return false end
    return NPCStateLedgerBridge ~= nil and NPCStateLedgerBridge.hasLedgerState ~= nil
        and NPCStateLedgerBridge.hasLedgerState() == true
end

--- RSF-F357: read npc_favor.xml into the same table shape the ledger delivers
--- (people rows, opaque rows, both favour blocks as flat records, ties). Returns
--- nil when there is no file. Raises on an unreadable file; the caller's
--- protected call makes that FAILED.
function NPCSystem:readSavedStateFromXML(missionInfo)
    local savegameDirectory = missionInfo and missionInfo.savegameDirectory
    if not savegameDirectory then
        return nil
    end
    local filePath = savegameDirectory .. "/" .. NPC_SAVE_FILE
    local xmlFile = XMLFile.loadIfExists("npcFavorXML", filePath, NPC_SAVE_ROOT)
    if xmlFile == nil then
        if self.settings.debugMode then
            print("[NPC Favor] No save file found (new game)")
        end
        return nil
    end

    local data = { npcs = {}, opaquePeople = {}, favors = {}, recoveryFavors = {}, relationships = {} }
    data.schemaVersion = xmlFile:getString(NPC_SAVE_ROOT .. "#version", "0.0.0.0")
    if xmlFile:hasProperty(NPC_SAVE_ROOT .. "#personSchema") then
        data.personSchema = xmlFile:getInt(NPC_SAVE_ROOT .. "#personSchema", nil)
    end
    if xmlFile:hasProperty(NPC_SAVE_ROOT .. "#personIdHighWater") then
        data.personIdHighWater = xmlFile:getInt(NPC_SAVE_ROOT .. "#personIdHighWater", nil)
    end
    if xmlFile:hasProperty(NPC_SAVE_ROOT .. "#nextFavorId") then
        data.nextFavorId = xmlFile:getInt(NPC_SAVE_ROOT .. "#nextFavorId", nil)
    end
    if schemaVersionLessThan(data.schemaVersion, SAVE_SCHEMA_VERSION) then
        self:migrateSaveData(xmlFile, data.schemaVersion)
    end

    xmlFile:iterate(NPC_SAVE_ROOT .. ".npcs.npc", function(_, npcKey)
        data.npcs[#data.npcs + 1] = NPCSystem.readPersonRowXML(xmlFile, npcKey)
    end)
    xmlFile:iterate(NPC_SAVE_ROOT .. ".opaquePeople.row", function(_, key)
        if xmlFile:hasProperty(key .. "#value") then
            local raw = xmlFile:getString(key .. "#value", "")
            local valueType = xmlFile:getString(key .. "#valueType", "string")
            if valueType == "number" then raw = tonumber(raw) or raw
            elseif valueType == "boolean" then raw = (raw == "true") end
            data.opaquePeople[#data.opaquePeople + 1] = raw
        else
            -- A table row: every primitive field packed by the writer comes back.
            local row = {}
            local packed = xmlFile:getString(key .. "#fields", "")
            for pair in tostring(packed):gmatch("[^;]+") do
                local k, ty, enc = pair:match("^([^=]+)=(%a+):(.*)$")
                if k ~= nil then
                    local unescape = function(s) return (s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)) end
                    local name = unescape(k)
                    local v = unescape(enc)
                    if ty == "number" then row[name] = tonumber(v)
                    elseif ty == "boolean" then row[name] = (v == "true")
                    else row[name] = v end
                end
            end
            if row.name == nil then row.name = xmlFile:getString(key .. "#name", "") end
            data.opaquePeople[#data.opaquePeople + 1] = row
        end
    end)
    xmlFile:iterate(NPC_SAVE_ROOT .. ".favors.favor", function(_, favorKey)
        data.favors[#data.favors + 1] = NPCSystem.readFavorRecordXML(xmlFile, favorKey)
    end)
    xmlFile:iterate(NPC_SAVE_ROOT .. ".recoveryFavors.favor", function(_, favorKey)
        data.recoveryFavors[#data.recoveryFavors + 1] = NPCSystem.readFavorRecordXML(xmlFile, favorKey)
    end)
    -- NPCFavor #149: loan cooldowns; absent in a save from before them.
    data.loanCooldowns = {}
    xmlFile:iterate(NPC_SAVE_ROOT .. ".loanCooldowns.entry", function(_, entryKey)
        local untilTime = tonumber(xmlFile:getString(entryKey .. "#until", ""))
        if untilTime ~= nil then
            data.loanCooldowns[#data.loanCooldowns + 1] = {
                farmId = xmlFile:getInt(entryKey .. "#farmId", 0),
                npcId = xmlFile:getInt(entryKey .. "#npcId", 0),
                untilTime = untilTime,
            }
        end
    end)
    xmlFile:iterate(NPC_SAVE_ROOT .. ".npcRelationships.rel", function(_, relKey)
        local r = {
            key = xmlFile:getString(relKey .. "#key", ""),
            value = xmlFile:getFloat(relKey .. "#value", 50),
            lastInteraction = xmlFile:getFloat(relKey .. "#lastInteraction", 0),
            interactionCount = xmlFile:getInt(relKey .. "#interactionCount", 0),
        }
        if xmlFile:hasProperty(relKey .. "#endpointKind") then
            r.endpointKind = xmlFile:getString(relKey .. "#endpointKind", nil)
        end
        data.relationships[#data.relationships + 1] = r
    end)
    xmlFile:delete()
    return data
end

-- =========================================================
-- RSF-F357: the selected person load
-- =========================================================

--- Select the save source once and apply it. A registered StateLedger that has
--- not delivered keeps WAITING (XML is never chosen because the provider is
--- late); a delivered non-nil block owns the load; a delivered nil block or an
--- absent service permits the own XML; no file is a new career. Every entry
--- point reaches this, and it does nothing after the first selection. SERVER
--- ONLY: a pure client keeps its receive-only state.
function NPCSystem:runPersonLoad(missionInfo)
    if not self.isServer or self.people == nil then return false end
    -- Where npc_favor.xml lives in the folder this game was loaded from, remembered on the first call (a later
    -- call can come after a save, with the folder that save wrote), whether or not the file is read: a save that
    -- is skipped carries it over from here (_keepSavedXml), and a StateLedger that has not delivered never reads it.
    if self._savedXmlPath == nil and missionInfo ~= nil and missionInfo.savegameDirectory ~= nil then
        self._savedXmlPath = missionInfo.savegameDirectory .. "/" .. NPC_SAVE_FILE
    end
    if not self.people:isWaiting() then return false end

    local source, block = nil, nil
    if NPCStateLedgerBridge ~= nil and NPCStateLedgerBridge.active == true then
        if NPCStateLedgerBridge.delivered ~= true then
            self.people:noteWaitingOnLedger()
            print("[NPC Favor] Person load WAITING: StateLedger is registered but has not delivered a block yet")
            return false
        end
        block = NPCStateLedgerBridge.pendingState
        if block ~= nil then source = "ledger" end
    end

    if source == nil then
        local ok, result = pcall(function() return self:readSavedStateFromXML(missionInfo) end)
        if not ok then
            self.people:selectSource("xml", nil)
            self:_failSelectedLoad("npc_favor.xml load aborted: " .. tostring(result))
            return false
        end
        block = result
        source = (block ~= nil) and "xml" or "new"
    end

    return self:applySelectedSnapshot(source, block)
end

--- Reduce a delivered or read table to what the roster stages: the person
--- schema and high-water mark, the person rows, the opaque rows, the favour
--- references of both blocks and the tie rows with their endpoints.
function NPCSystem:normalizeSavedState(data)
    local selected = { rows = {}, opaqueRows = {}, favourRefIds = {}, tieRows = {} }
    if type(data) ~= "table" then return selected end
    selected.personSchema = data.personSchema
    selected.highWater = data.personIdHighWater
    if type(data.npcs) == "table" then
        for _, row in ipairs(data.npcs) do selected.rows[#selected.rows + 1] = row end
    elseif data.npcs ~= nil then
        error("saved people block is not a table")
    end
    if type(data.opaquePeople) == "table" then
        for _, raw in ipairs(data.opaquePeople) do selected.opaqueRows[#selected.opaqueRows + 1] = raw end
    end
    for _, blockName in ipairs({"favors", "recoveryFavors"}) do
        if type(data[blockName]) == "table" then
            for _, f in ipairs(data[blockName]) do
                if type(f) == "table" then selected.favourRefIds[#selected.favourRefIds + 1] = f.npcId end
            end
        end
    end
    if type(data.relationships) == "table" then
        for _, r in ipairs(data.relationships) do
            if type(r) == "table" then
                local a, b = nil, nil
                if type(r.key) == "string" then
                    local sa, sb = r.key:match("^(%d+):(%d+)$")
                    a, b = tonumber(sa), tonumber(sb)
                end
                selected.tieRows[#selected.tieRows + 1] = {
                    key = r.key, a = a, b = b, endpointKind = r.endpointKind,
                    value = r.value, lastInteraction = r.lastInteraction, interactionCount = r.interactionCount,
                }
            end
        end
    end
    return selected
end

function NPCSystem:_failSelectedLoad(reason)
    if self.people ~= nil and not self.people:isFailed() then
        self.people:fail(NPCPersonRoster.REASON_FAILED, reason)
    end
    -- The favour blocks were never reached: FAILED with origin abort, so the
    -- existing copy-back guarantee hands the original delivered block back.
    if self.favorSystem and self.favorSystem.getFavorLoadState
        and self.favorSystem:getFavorLoadState() ~= NPCFavorRecovery.LOAD_READY then
        self.favorSystem:failFavorLoad("person load failed: " .. tostring(reason), NPCFavorRecovery.FAIL_ORIGIN_ABORT)
    end
    self:notifyPersonLoadFailed()
    self:notifyFavorLoadFailed()
end

--- Apply the selected snapshot once: reserve, stage and commit the people;
--- fill the town; expose person READY; then reconnect ties and restore the
--- favour blocks through the F148 staged seam. A throw or a refused structure
--- sets FAILED with the original preserved and no live mutation.
--- @return true when the people are READY after this call
function NPCSystem:applySelectedSnapshot(source, block)
    local people = self.people
    if people == nil or not people:isWaiting() then return people ~= nil and people:isReady() end
    people:selectSource(source, block)
    if source == "ledger" and self._ledgerOriginalState == nil then
        self._ledgerOriginalState = block
    end

    local committed = false
    local ok, err = pcall(function()
        local selected = self:normalizeSavedState(block)
        local applied, why = people:applySelected(selected)
        if not applied then
            error(tostring(why))
        end
        committed = true
        self:initializeNPCs()
        people:markReady()
    end)
    if not ok or not people:isReady() then
        if committed then
            -- The throw came from the town fill, after newcomers, bodies and
            -- vehicles may have been made: a FAILED session makes no live
            -- person mutation, so everything the fill built goes with it.
            pcall(function() self:clearAllNPCs() end)
        end
        self:_failSelectedLoad(tostring(err))
        return false
    end

    self:_onPersonReady(block)
    return true
end

--- What follows person READY on the server, on either timing: ties, the
--- favour restore from the same block (or the valid empty snapshot of a new
--- career), then the contractor presences. Companion claims come later and
--- never gate readiness.
function NPCSystem:_onPersonReady(block)
    self:restoreTies()
    self:restoreFavorsFromState(block)
    if self.contractorBridge ~= nil and self.contractorBridge.initialize ~= nil then
        pcall(function() self.contractorBridge:initialize() end)
    end
    self.syncDirty = true
end

--- Reconnected ties enter the relationship manager's pair graph; legacy ties
--- stay retained evidence on the roster.
function NPCSystem:restoreTies()
    if self.relationshipManager == nil or self.people == nil then return end
    local rm = self.relationshipManager
    rm.npcRelationships = rm.npcRelationships or {}
    for _, tie in ipairs(self.people.reconnectTies or {}) do
        local key = rm.getNPCPairKey and rm:getNPCPairKey(tie.a, tie.b) or tie.key
        rm.npcRelationships[key] = {
            value = tie.value or 50,
            lastInteraction = tie.lastInteraction or 0,
            interactionCount = tie.interactionCount or 0,
        }
    end
    self.people.reconnectTies = nil
end

--- RSF-F148: one selected initial application of both favour blocks. Rows are
--- classified into a staging pair and swapped in once. A repeated call after
--- READY returns without clearing, appending or re-resolving anything. Legacy
--- ledger rows carry no f148Schema and no presence flags; restoreFavor reads
--- their key presence directly. A new career (nil block) installs the valid
--- empty snapshot.
function NPCSystem:restoreFavorsFromState(data)
    local fav = self.favorSystem
    if fav == nil or fav.restoreFavor == nil or fav.beginFavorLoad == nil then return end
    local staging = fav:beginFavorLoad()
    if staging == nil then return end
    -- NPC-204 3.10: the saved favour-number high-water, when it is usable.
    if type(data) == "table" and NPCFarmIdentity.isInteger(data.nextFavorId) and data.nextFavorId >= 1 then
        staging.savedNextId = data.nextFavorId
    end
    -- NPCFavor #149: the saved loan cooldowns, applied with the snapshot.
    if type(data) == "table" and type(data.loanCooldowns) == "table" then
        staging.savedLoanCooldowns = data.loanCooldowns
    end
    local ok, err = pcall(function()
        if type(data) == "table" then
            for _, f in ipairs(data.favors or {}) do
                if not staging.failed and type(f) == "table" then
                    fav:restoreFavor(f, staging)
                end
            end
            for _, f in ipairs(data.recoveryFavors or {}) do
                if not staging.failed and type(f) == "table" then
                    fav:restoreFavor(f, staging)
                end
            end
        end
    end)
    if not ok then
        staging.failed = true
        staging.failReason = tostring(err)
        staging.failOrigin = NPCFavorRecovery.FAIL_ORIGIN_ABORT
    end
    if not fav:installFavorSnapshot(staging) then
        self:notifyFavorLoadFailed()
    end
end

-- =========================================================
-- StateLedger table serialization (delegate-when-present)
-- =========================================================
-- serializeState / deserializeState round-trip the SAME data the XML save/load handles,
-- but as a plain Lua table, so FS25_StateLedger can own the save when it is installed
-- while npc_favor.xml stays the standalone fallback. The two halves are written together
-- and mirror each other; the XML path above is independent and untouched. NPCStateLedgerBridge
-- calls these when the ledger is present.

function NPCSystem:serializeState()
    -- RSF-F357: while the person load is WAITING or FAILED, the delivered
    -- block goes back unchanged (nil omits the module when nothing was
    -- delivered): no unfinished or refused load ever writes a new
    -- authoritative person set.
    if self.people == nil or not self.people:isReady() then
        return self._ledgerOriginalState
    end

    -- RSF-F148: while the favor load is WAITING, APPLYING or FAILED, the favor
    -- blocks are copied back from the unmodified delivered table (nil omits
    -- the whole block when nothing was delivered), so a bad or unfinished load
    -- never writes a new empty authoritative favor set. Live NPC and
    -- relationship progress is still written below in that case.
    local favorLoadReady = true
    if self.favorSystem and self.favorSystem.isFavorLoadReady and not self.favorSystem:isFavorLoadReady() then
        favorLoadReady = false
        if self._ledgerOriginalState == nil then
            return nil
        end
        -- An aborted apply (a throw, not a refused favor record) stopped at
        -- an unknown point in the delivered table, so no live reconstruction
        -- is trusted: the whole delivered block goes back unchanged, NPC data
        -- included.
        if self.favorSystem.getFavorLoadFailOrigin
            and self.favorSystem:getFavorLoadFailOrigin() == NPCFavorRecovery.FAIL_ORIGIN_ABORT then
            return self._ledgerOriginalState
        end
    end

    local state = {
        schemaVersion = SAVE_SCHEMA_VERSION,
        personSchema = NPCPersonRoster.SCHEMA,
        personIdHighWater = self.people:getHighWater(),
        npcs = {}, opaquePeople = {}, favors = {}, relationships = {},
    }
    if not favorLoadReady then
        state.favors = self._ledgerOriginalState.favors
        state.recoveryFavors = self._ledgerOriginalState.recoveryFavors
        state.nextFavorId = self._ledgerOriginalState.nextFavorId
        state.loanCooldowns = self._ledgerOriginalState.loanCooldowns
    end

    -- Every retained person, live and waiting, in number order; presences are
    -- never written. Opaque rows round-trip as the evidence they are.
    for _, person in ipairs(self.people.roster) do
        state.npcs[#state.npcs + 1] = NPCPersonRoster.exportPersonRow(person)
    end
    for _, raw in ipairs(self.people.opaque) do
        state.opaquePeople[#state.opaquePeople + 1] = raw
    end

    -- RSF-F148: both favor arrays through the same flat record shape as XML.
    if favorLoadReady and self.favorSystem and self.favorSystem.exportFavorRecord then
        for _, favor in ipairs(self.favorSystem:getActiveFavors() or {}) do
            -- NPC-204 3.10: a companion's pending offer is not saved.
            if not (NPCCompanion ~= nil and NPCCompanion.isContributed(favor) and favor.status == "pending") then
                state.favors[#state.favors + 1] = self.favorSystem:exportFavorRecord(favor)
            end
        end
        state.nextFavorId = self.favorSystem._nextFavorId
        state.loanCooldowns = self.favorSystem:exportLoanCooldowns()
        state.recoveryFavors = {}
        for _, favor in ipairs(self.favorSystem:getRecoveryFavors() or {}) do
            state.recoveryFavors[#state.recoveryFavors + 1] = self.favorSystem:exportFavorRecord(favor)
        end
    end

    -- Ties in the pair graph are between durable people (only reconnected or
    -- newly made ties enter it) and carry the mark; legacy ties re-emit as
    -- they were.
    if self.relationshipManager and self.relationshipManager.npcRelationships then
        for key, rel in pairs(self.relationshipManager.npcRelationships) do
            state.relationships[#state.relationships + 1] = {
                key = key,
                value = rel.value or 50,
                lastInteraction = rel.lastInteraction or 0,
                interactionCount = rel.interactionCount or 0,
                endpointKind = NPCPersonRoster.REF_DURABLE,
            }
        end
    end
    for _, tie in ipairs(self.people.legacyTies or {}) do
        state.relationships[#state.relationships + 1] = {
            key = tie.key, value = tie.value, lastInteraction = tie.lastInteraction,
            interactionCount = tie.interactionCount, endpointKind = tie.endpointKind,
        }
    end

    return state
end

--- RSF-F357: the ledger route's apply. The delivered table is the selected
--- source; the same staged apply as the XML route runs once and never again
--- after READY or FAILED. Returns false when the load ended FAILED.
function NPCSystem:deserializeState(data)
    if type(data) ~= "table" then return false end

    -- RSF-F148: keep the delivered table separately from live reconstruction.
    if self._ledgerOriginalState == nil then
        self._ledgerOriginalState = data
    end

    if self.people ~= nil and self.people:isWaiting() then
        self:applySelectedSnapshot("ledger", data)
    end
    return not (self.people ~= nil and self.people:isFailed())
end

-- =========================================================
-- Dynamic Emergent Events (Step 9)
-- =========================================================
-- Event scheduler drives community-scale activities:
--   Friday night party, harvest gathering, morning market,
--   Sunday rest day, and rainy day shelter behavior.
-- Events are checked once per game hour and override normal
-- NPC AI decisions for participants. Non-participants and
-- player interactions are unaffected.
-- =========================================================

--- Initialize the event scheduler data structure.
-- Called from initializeNPCs() after building classification.
function NPCSystem:initEventScheduler()
    self.eventScheduler = {
        lastCheckHour = -1,
        activeEvent = nil,
        eventParticipants = {},
    }

    if self.settings.debugMode then
        print("[NPC Favor] Event scheduler initialized")
    end
end

--- Get current weather factor for event decisions.
-- Reads from g_currentMission.environment.weather and returns
-- a numeric factor: 1.0 = clear, 0.7 = rain, 0.3 = storm.
-- @return number  Weather factor (0.0 - 1.0)
function NPCSystem:getWeatherFactor()
    if not g_currentMission or not g_currentMission.environment then
        return 1.0
    end

    local weather = g_currentMission.environment.weather
    if not weather then
        return 1.0
    end

    local weatherType = nil
    pcall(function()
        weatherType = weather.currentWeather or weather.weatherType
    end)

    if not weatherType then
        return 1.0
    end

    local factors = {
        clear  = 1.0,
        sunny  = 1.0,
        cloudy = 0.9,
        rain   = 0.7,
        storm  = 0.3,
        snow   = 0.5,
        fog    = 0.8,
    }

    return factors[weatherType] or 1.0
end

--- Get terrain height at a world position, with safe fallback.
-- @param x  World X
-- @param z  World Z
-- @return number  Terrain Y height (0 if unavailable)
function NPCSystem:getTerrainHeight(x, z)
    if g_currentMission and g_currentMission.terrainRootNode then
        local ok, h = pcall(getTerrainHeightAtWorldPos,
            g_currentMission.terrainRootNode, x, 0, z)
        if ok and h then
            return h + 0.05
        end
    end
    return 0
end

--- Check if any NPC's assigned field has mature/ready-to-harvest crops.
-- Returns the NPC and field info if found.
-- @return npc, field  or nil, nil
function NPCSystem:findHarvestReadyNPC()
    for _, npc in ipairs(self.activeNPCs) do
        if npc.isActive and npc.assignedField then
            local cropInfo = npc.assignedField.cropInfo
            if cropInfo then
                -- Growth state patterns: look for harvest-ready indicators
                local gs = cropInfo.growthState
                if gs then
                    -- FS25 growth states: typically 4+ means mature/harvestable
                    if type(gs) == "number" and gs >= 4 then
                        return npc, npc.assignedField
                    elseif type(gs) == "string" then
                        local gsLower = gs:lower()
                        if gsLower == "harvest" or gsLower == "mature" or gsLower == "ready" then
                            return npc, npc.assignedField
                        end
                    end
                end
            end
        end
    end
    return nil, nil
end

--- Main event scheduler update. Called once per game hour from update().
-- Evaluates conditions and triggers at most one event at a time.
-- Active events are ended when their time window expires.
-- @param hour           Current game hour (0-23)
-- @param day            Current game day
-- @param weatherFactor  Weather factor from getWeatherFactor()
function NPCSystem:updateEventScheduler(hour, day, weatherFactor)
    -- Safety: need AI system and active NPCs
    if not self.aiSystem or #self.activeNPCs == 0 then
        return
    end

    local scheduler = self.eventScheduler

    -- -------------------------------------------------------
    -- End expired events first
    -- -------------------------------------------------------
    -- [RSF-F206] item 7: a MID-EVENT land refusal, not an end-of-event one. A parcel
    -- bought during a gathering would otherwise keep helpers on the farmer's crop for
    -- the rest of the event.
    if scheduler.activeEvent and self:reviewActiveEventLand() then
        scheduler.activeEvent = nil
        scheduler.eventParticipants = {}
        return
    end

    if scheduler.activeEvent then
        local ev = scheduler.activeEvent
        local shouldEnd = false

        if ev.type == "friday_party" and hour >= 22 then
            shouldEnd = true
        elseif ev.type == "harvest_gathering" then
            ev.hoursElapsed = (ev.hoursElapsed or 0) + 1
            if ev.hoursElapsed >= 2 then
                shouldEnd = true
            end
        elseif ev.type == "morning_market" and hour >= 10 then
            shouldEnd = true
        elseif ev.type == "sunday_rest" and hour >= 22 then
            shouldEnd = true
        elseif ev.type == "rainy_day" and weatherFactor >= 0.7 then
            shouldEnd = true
        end

        if shouldEnd then
            self:endEvent(scheduler.activeEvent)
            scheduler.activeEvent = nil
            scheduler.eventParticipants = {}
        else
            -- Event still active, skip new event evaluation
            return
        end
    end

    -- -------------------------------------------------------
    -- Rainy Day (highest priority -- overrides other events)
    -- -------------------------------------------------------
    if weatherFactor < 0.7 then
        self:startRainyDayEvent()
        return
    end

    -- -------------------------------------------------------
    -- Sunday Rest (day % 7 == 0)
    -- -------------------------------------------------------
    if day % 7 == 0 then
        if hour >= 7 and hour <= 21 then
            self:startSundayRestEvent(hour)
            return
        end
    end

    -- -------------------------------------------------------
    -- Friday Night Party (day % 7 == 5, hour 19-21)
    -- -------------------------------------------------------
    if day % 7 == 5 and hour >= 19 and hour < 22 then
        self:startFridayPartyEvent()
        return
    end

    -- -------------------------------------------------------
    -- Morning Market (hour 8-9, any day, needs shop building)
    -- -------------------------------------------------------
    if hour >= 8 and hour < 10 then
        self:startMorningMarketEvent()
        return
    end

    -- -------------------------------------------------------
    -- Harvest Gathering (any time during work hours, if crops ready)
    -- -------------------------------------------------------
    if hour >= 7 and hour <= 17 then
        self:startHarvestGatheringEvent()
        -- Note: may not start if no harvest-ready fields found
    end
end

--- Start Friday Night Party event.
-- The most sociable NPC hosts; 4-6 NPCs attend at host's home.
function NPCSystem:startFridayPartyEvent()
    -- Find host: NPC with highest sociability
    local host = nil
    local bestSociability = -1

    for _, npc in ipairs(self.activeNPCs) do
        if npc.isActive then
            local soc = (npc.aiPersonalityModifiers and npc.aiPersonalityModifiers.sociability) or 1.0
            if soc > bestSociability then
                bestSociability = soc
                host = npc
            end
        end
    end

    if not host or not host.homePosition then
        return
    end

    -- Select 4-6 attendees (excluding host)
    local candidates = {}
    for _, npc in ipairs(self.activeNPCs) do
        if npc.isActive and npc ~= host then
            table.insert(candidates, npc)
        end
    end

    -- Shuffle candidates
    for i = #candidates, 2, -1 do
        local j = math.random(1, i)
        candidates[i], candidates[j] = candidates[j], candidates[i]
    end

    local attendeeCount = math.min(math.random(4, 6), #candidates)
    local participants = {host}

    for i = 1, attendeeCount do
        local npc = candidates[i]
        table.insert(participants, npc)

        -- Send attendees to host's home
        local angle = (i / attendeeCount) * math.pi * 2
        local offset = 2 + math.random() * 3
        local targetX = host.homePosition.x + math.cos(angle) * offset
        local targetZ = host.homePosition.z + math.sin(angle) * offset

        self.aiSystem:startEventBehavior(npc, "party", {
            targetX = targetX,
            targetZ = targetZ,
            hostNPC = host,
        })
    end

    -- Host stays home and socializes
    host.currentAction = "partying"

    self.eventScheduler.activeEvent = {
        type = "friday_party",
        host = host,
        startHour = self.scheduler:getCurrentHour(),
    }
    self.eventScheduler.eventParticipants = participants

    if self.settings.debugMode then
        print(string.format("[NPC Favor] Friday party started at %s's home with %d guests",
            host.name, attendeeCount))
    end

    if self.settings.showNotifications then
        self:showNotification("Community Event",
            string.format("%s is hosting a Friday night party!", host.name))
    end
end

--- Start Harvest Gathering event.
-- Find an NPC with a harvest-ready field; 2-3 nearby NPCs join to help.
function NPCSystem:startHarvestGatheringEvent()
    local ownerNPC, field = self:findHarvestReadyNPC()
    if not ownerNPC or not field then
        return
    end

    -- [RSF-F206] item 6. This door selects a target through findHarvestReadyNPC and
    -- could enter WORKING and take a reservation with no ownership read at all. It must
    -- refuse BEFORE the pattern is taken, because the eviction sweep cannot reach these
    -- helpers: the sweep judges each NPC by that NPC's OWN assignedField, and a helper
    -- is walking the EVENT OWNER's field, so a helper on refused ground is never
    -- evicted for it and keeps working until the event ends.
    local status = self:admitFieldRecord(field)
    if status ~= NPCLandAdmission.ALLOW then
        self:_logLandRefusal(ownerNPC, "startHarvestGatheringEvent", status)
        return
    end

    -- Find 2-3 nearby NPCs to help
    local helpers = {}
    for _, npc in ipairs(self.activeNPCs) do
        if npc.isActive and npc ~= ownerNPC then
            local dx = npc.position.x - ownerNPC.position.x
            local dz = npc.position.z - ownerNPC.position.z
            local dist = math.sqrt(dx * dx + dz * dz)
            if dist < 200 then
                table.insert(helpers, {npc = npc, dist = dist})
            end
        end
    end

    -- Sort by distance, take closest 2-3
    table.sort(helpers, function(a, b) return a.dist < b.dist end)
    local helperCount = math.min(math.random(2, 3), #helpers)

    local participants = {ownerNPC}

    -- Send owner to their field for harvesting
    self.aiSystem:startEventBehavior(ownerNPC, "harvest", {
        field = field,
        rowIndex = 0,
    })

    for i = 1, helperCount do
        local helper = helpers[i].npc
        table.insert(participants, helper)
        self.aiSystem:startEventBehavior(helper, "harvest", {
            field = field,
            rowIndex = i,
        })
    end

    self.eventScheduler.activeEvent = {
        type = "harvest_gathering",
        owner = ownerNPC,
        field = field,
        hoursElapsed = 0,
    }
    self.eventScheduler.eventParticipants = participants

    if self.settings.debugMode then
        print(string.format("[NPC Favor] Harvest gathering started at %s's field #%d with %d helpers",
            ownerNPC.name, field.id or 0, helperCount))
    end

    if self.settings.showNotifications then
        self:showNotification("Community Event",
            string.format("%s's field is ready! Neighbors are helping with the harvest.", ownerNPC.name))
    end
end

--- Start Morning Market event.
-- NPCs gather near a shop building for casual shopping/socializing.
function NPCSystem:startMorningMarketEvent()
    -- Need classified shop buildings
    if not self.classifiedBuildings or not self.classifiedBuildings.shop then
        return
    end

    local shops = self.classifiedBuildings.shop
    if #shops == 0 then
        return
    end

    -- Pick a random shop
    local shop = shops[math.random(1, #shops)]

    -- Select 3-5 NPCs to attend
    local candidates = {}
    for _, npc in ipairs(self.activeNPCs) do
        if npc.isActive then
            table.insert(candidates, npc)
        end
    end

    -- Shuffle
    for i = #candidates, 2, -1 do
        local j = math.random(1, i)
        candidates[i], candidates[j] = candidates[j], candidates[i]
    end

    local attendeeCount = math.min(math.random(3, 5), #candidates)
    local participants = {}

    for i = 1, attendeeCount do
        local npc = candidates[i]
        table.insert(participants, npc)

        self.aiSystem:startEventBehavior(npc, "market", {
            centerX = shop.x,
            centerZ = shop.z,
            radius = 8,
        })
    end

    self.eventScheduler.activeEvent = {
        type = "morning_market",
        shop = shop,
    }
    self.eventScheduler.eventParticipants = participants

    if self.settings.debugMode then
        print(string.format("[NPC Favor] Morning market started near %s with %d NPCs",
            shop.name or "shop", attendeeCount))
    end
end

--- Start Sunday Rest event.
-- NPCs stay home in the morning, visit neighbors in the afternoon.
-- @param hour  Current hour (affects morning vs afternoon behavior)
function NPCSystem:startSundayRestEvent(hour)
    local participants = {}

    for _, npc in ipairs(self.activeNPCs) do
        if npc.isActive then
            table.insert(participants, npc)

            if hour < 12 then
                -- Morning: stay near home
                self.aiSystem:startEventBehavior(npc, "sunday_rest", {
                    phase = "morning",
                    homeX = npc.homePosition and npc.homePosition.x or npc.position.x,
                    homeZ = npc.homePosition and npc.homePosition.z or npc.position.z,
                })
            else
                -- Afternoon: visit 1-2 neighbors or form groups in town
                local neighbor = nil
                for _, other in ipairs(self.activeNPCs) do
                    if other.isActive and other ~= npc then
                        local dx = other.position.x - npc.position.x
                        local dz = other.position.z - npc.position.z
                        if math.sqrt(dx * dx + dz * dz) < 100 then
                            neighbor = other
                            break
                        end
                    end
                end

                if neighbor and neighbor.homePosition then
                    self.aiSystem:startEventBehavior(npc, "sunday_rest", {
                        phase = "visit",
                        targetX = neighbor.homePosition.x,
                        targetZ = neighbor.homePosition.z,
                    })
                else
                    self.aiSystem:startEventBehavior(npc, "sunday_rest", {
                        phase = "morning",
                        homeX = npc.homePosition and npc.homePosition.x or npc.position.x,
                        homeZ = npc.homePosition and npc.homePosition.z or npc.position.z,
                    })
                end
            end
        end
    end

    self.eventScheduler.activeEvent = {
        type = "sunday_rest",
        hour = hour,
    }
    self.eventScheduler.eventParticipants = participants

    if self.settings.debugMode then
        print(string.format("[NPC Favor] Sunday rest event active (%s) with %d NPCs",
            hour < 12 and "morning" or "afternoon", #participants))
    end
end

--- Start Rainy Day event.
-- All NPCs seek shelter at the nearest building and increase movement speed.
function NPCSystem:startRainyDayEvent()
    local participants = {}

    for _, npc in ipairs(self.activeNPCs) do
        if npc.isActive then
            table.insert(participants, npc)

            -- Find nearest building for shelter
            local buildings = self:findNearbyBuildings(npc.position.x, npc.position.z, 100)
            local shelterX, shelterZ = npc.position.x, npc.position.z

            if #buildings > 0 then
                local building = buildings[1]
                -- Stand right next to the building
                local angle = math.random() * math.pi * 2
                local offset = 1 + math.random() * 2
                shelterX = building.x + math.cos(angle) * offset
                shelterZ = building.z + math.sin(angle) * offset
            elseif npc.homePosition then
                shelterX = npc.homePosition.x
                shelterZ = npc.homePosition.z
            end

            self.aiSystem:startEventBehavior(npc, "rain_shelter", {
                targetX = shelterX,
                targetZ = shelterZ,
            })
        end
    end

    self.eventScheduler.activeEvent = {
        type = "rainy_day",
    }
    self.eventScheduler.eventParticipants = participants

    if self.settings.debugMode then
        print(string.format("[NPC Favor] Rainy day event: %d NPCs seeking shelter", #participants))
    end
end

--- End an active event: restore NPC states to idle.
-- @param event  The active event table to end
--- [RSF-F206] item 7. Re-admit the ground an ACTIVE event is working, and on a refusal
--- apply the terminal pair to every participant.
--- THE STATE TEST IS NOT `aiState == WORKING`. The harvest branch splits: when
--- getWorkPattern returns a pattern it sets WORKING with a reservation and a path, and
--- when it does not it calls walkFieldRows, which sets WALKING with a plain path and no
--- reservation. A leave that fired only on WORKING would miss every helper on the
--- second branch, which is the eviction sweep's own blindness reproduced one layer
--- down. endEvent already sets IDLE from any state, so the existing precedent is
--- state-agnostic and this matches it. The release helper is idempotent for the WALKING
--- half, which took no reservation, so applying the pair uniformly is safe and simpler
--- than branching on which half a helper landed on.
--- @return boolean  true when the event was refused and torn down
function NPCSystem:reviewActiveEventLand()
    local scheduler = self.eventScheduler
    local ev = scheduler and scheduler.activeEvent
    if ev == nil or ev.field == nil then return false end

    local status = self:admitFieldRecord(ev.field)
    if status == NPCLandAdmission.ALLOW then return false end

    for _, npc in ipairs(scheduler.eventParticipants or {}) do
        if npc ~= nil and npc.isActive then
            if npc._originalSpeed then
                npc.movementSpeed = npc._originalSpeed
                npc._originalSpeed = nil
            end
            npc.currentAction = "idle"
            self:endAttemptOnLandRefusal(npc, "event:" .. tostring(ev.type), status)
        end
    end

    if self.settings.debugMode then
        print(string.format("[NPC Favor] Event '%s' stopped: land refused (%s)",
            tostring(ev.type), tostring(status)))
    end

    return true
end

function NPCSystem:endEvent(event)
    if not event then
        return
    end

    for _, npc in ipairs(self.eventScheduler.eventParticipants or {}) do
        if npc.isActive then
            -- Restore normal movement speed if it was boosted
            if npc._originalSpeed then
                npc.movementSpeed = npc._originalSpeed
                npc._originalSpeed = nil
            end

            -- Clear event-specific action and return to idle
            npc.currentAction = "idle"
            self.aiSystem:setState(npc, self.aiSystem.STATES.IDLE)
        end
    end

    if self.settings.debugMode then
        print(string.format("[NPC Favor] Event '%s' ended, participants returned to idle",
            event.type or "unknown"))
    end
end

-- =========================================================
-- Cleanup
-- =========================================================

-- Detect companion mods via mission bridge properties.
-- Called once after the deferred init guards pass (mission fully started).
-- Stores references used by NPCInteractionUI for context-aware dialog.
function NPCSystem:detectOptionalMods()
    local rwe = g_currentMission and g_currentMission.randomWorldEvents
    if rwe then
        self.rweManager = rwe
        print("[NPC Favor] FS25_RandomWorldEvents detected — NPCs will reference active world events in conversation")
    end

    local md = g_currentMission and g_currentMission.MarketDynamics
    if md then
        self.marketDynamicsManager = md
        print("[NPC Favor] FS25_MarketDynamics detected — NPCs will reference market conditions in conversation")
    end
end

function NPCSystem:delete()
    print("[NPC Favor] Shutting down")

    -- Drop AI job and farm lifecycle message subscriptions
    if (self._aiJobMsgSubscribed or self._farmMsgSubscribed) and g_messageCenter then
        pcall(function() g_messageCenter:unsubscribeAll(self) end)
        self._aiJobMsgSubscribed = false
        self._farmMsgSubscribed = false
    end

    -- RSF-F148: tokens, request cache and the load state are mission-local.
    if self.favorSystem and self.favorSystem.resetFavorLoadState then
        pcall(function() self.favorSystem:resetFavorLoadState() end)
    end

    -- Restore any temporary field-ownership flips on shutdown.
    pcall(function() self:restoreAllOwnershipFlips() end)

    -- Clean up NPCs. RSF-F357: the population, its reservations, the session
    -- maps and the snapshot receive state are mission-local.
    self:teardownTown(false)
    self._ledgerOriginalState = nil
    self._personLoadFailedNotified = nil
    if self.clearDialogSession ~= nil then self:clearDialogSession(nil) end
    if self.clearPrivateViews ~= nil then self:clearPrivateViews() end

    -- Clean up subsystems
    if self.interactionUI and self.interactionUI.delete then
        self.interactionUI:delete()
    end
    if self.favorHUD and self.favorHUD.delete then
        self.favorHUD:delete()
    end
    if self.contractorBridge then
        self.contractorBridge:delete()
    end
    if self.settingsPanel then
        self.settingsPanel:delete()
        self.settingsPanel = nil
    end
end
