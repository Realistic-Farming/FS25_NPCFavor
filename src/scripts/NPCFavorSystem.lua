-- =========================================================
-- TODO / FUTURE VISION
-- =========================================================
-- FAVOR TYPES:
-- [x] Seven favor types across vehicle, fieldwork, transport, repair, delivery, financial, security
-- [x] Difficulty-scaled rewards and penalties per favor type
-- [x] Equipment and relationship requirements for favor eligibility
-- [x] Seasonal favors (snow clearing in winter, irrigation in summer)
-- [ ] Chain favors that unlock follow-up quests from the same NPC
-- [ ] Community favors involving multiple NPCs cooperating
--
-- GENERATION & TRACKING:
-- [x] Weighted random NPC selection based on relationship and personality
-- [x] Time-of-day probability scaling for favor generation
-- [x] Multi-step favor progression with location-based checkpoints
-- [x] Notification queue system with cooldown between messages
-- [ ] Favor journal UI showing active, completed, and failed history
-- [ ] Map markers for favor objectives and delivery destinations
--
-- COMPLETION & REWARDS:
-- [x] Favor completion with relationship and money rewards
-- [x] Failure and abandonment penalty system with reputation impact
-- [x] Statistics tracking (fastest completion, total earnings, etc.)
-- [x] Save/restore of active favors across game sessions
-- [x] Bonus rewards for completing favors ahead of deadline
-- [ ] Reputation system affecting all NPC interactions globally
-- [ ] Tiered reward multipliers for consecutive favor streaks
-- =========================================================

-- =========================================================
-- FS25 NPC Favor Mod - Favor System
-- =========================================================
-- Manages favor requests, tracking, and completion
-- =========================================================

NPCFavorSystem = NPCFavorSystem or {}
NPCFavorSystem_mt = Class(NPCFavorSystem)

-- Per-personality category weight multipliers for favor type selection.
-- Higher = that personality generates this category more often.
NPCFavorSystem.PERSONALITY_CATEGORY_WEIGHTS = {
    generous    = {animal_care = 2.0, repair = 1.5, fieldwork = 1.2},
    greedy      = {financial = 2.5, security = 1.8, delivery = 1.2},
    friendly    = {fieldwork = 1.8, delivery = 1.4, animal_care = 1.5, transport = 1.2},
    grumpy      = {repair = 1.6, security = 1.4, financial = 1.2},
    hardworking = {fieldwork = 2.0, delivery = 1.8, transport = 1.5, repair = 1.2},
}

-- Per-role category weight multipliers — layered on top of personality weights.
-- Shopkeepers skew toward delivery/social; farmhands toward fieldwork/equipment.
NPCFavorSystem.ROLE_CATEGORY_WEIGHTS = {
    farmer     = {fieldwork = 1.6, harvest = 1.5, equipment = 1.2, delivery = 1.0, repair = 1.1},
    farmhand   = {fieldwork = 1.9, harvest = 1.7, equipment = 1.5, delivery = 1.2, repair = 1.3},
    shopkeeper = {delivery = 1.8, financial = 1.6, social = 1.4, transport = 1.3, fieldwork = 0.5},
    worker     = {repair = 1.7, equipment = 1.5, delivery = 1.3, fieldwork = 0.9, financial = 1.1},
}

function NPCFavorSystem.new(npcSystem)
    local self = setmetatable({}, NPCFavorSystem_mt)
    
    self.npcSystem = npcSystem
    
    -- Favor definitions with expanded types
    self.favorTypes = {
        {
            id = "borrow_tractor",
            name = "npc_favor_borrow_tractor",
            description = "Borrow my tractor for a day",
            difficulty = 1,
            duration = 24, -- hours
            reward = {relationship = 15, money = 500, xp = 50},
            penalty = {relationship = -5, reputation = -10},
            requirements = {hasTractor = true, minRelationship = 20},
            category = "vehicle"
        },
        {
            id = "help_harvest",
            name = "npc_favor_help_harvest",
            description = "Help with harvesting my field",
            difficulty = 2,
            duration = 48,
            reward = {relationship = 20, money = 1000, xp = 100},
            penalty = {relationship = -10, reputation = -20},
            requirements = {hasHarvester = true, minRelationship = 30},
            category = "fieldwork"
        },
        {
            id = "transport_goods",
            name = "npc_favor_transport_goods",
            description = "Transport goods to market for me",
            difficulty = 1,
            duration = 12,
            reward = {relationship = 10, money = 300, xp = 30},
            penalty = {relationship = -3, reputation = -5},
            requirements = {hasTrailer = true, minRelationship = 10},
            category = "transport"
        },
        {
            id = "fix_fence",
            name = "npc_favor_fix_fence",
            description = "Fix my broken fence",
            difficulty = 1,
            duration = 6,
            reward = {relationship = 10, money = 200, xp = 25},
            penalty = {relationship = -2, reputation = -5},
            requirements = {minRelationship = 5},
            category = "repair"
        },
        {
            id = "deliver_seeds",
            name = "npc_favor_deliver_seeds",
            description = "Deliver seeds to my farm",
            difficulty = 2,
            duration = 36,
            reward = {relationship = 15, money = 700, xp = 60},
            penalty = {relationship = -7, reputation = -15},
            requirements = {hasTruck = true, minRelationship = 25},
            category = "delivery"
        },
        {
            id = "loan_money",
            name = "npc_favor_loan_money",
            description = "Loan me some money until next harvest",
            difficulty = 3,
            duration = 168, -- 7 days
            reward = {relationship = 25, money = 1500, xp = 150},
            penalty = {relationship = -25, reputation = -50},
            requirements = {minRelationship = 50, playerMoney = 5000},
            category = "financial"
        },
        {
            id = "watch_property",
            name = "npc_favor_watch_property",
            description = "Watch my property while I'm away",
            difficulty = 2,
            duration = 72,
            reward = {relationship = 18, money = 800, xp = 80},
            penalty = {relationship = -15, reputation = -30},
            requirements = {minRelationship = 40},
            category = "security"
        },
        {
            id = "water_animals",
            name = "npc_favor_water_animals",
            description = "Water my animals while I'm away",
            difficulty = 1,
            duration = 4,
            reward = {relationship = 8, money = 150, xp = 20},
            penalty = {relationship = -2, reputation = -5},
            requirements = {minRelationship = 10},
            category = "animal_care"
        },
        {
            id = "retrieve_equipment",
            name = "npc_favor_retrieve_equipment",
            description = "Retrieve my stuck equipment from the field",
            difficulty = 2,
            duration = 12,
            reward = {relationship = 15, money = 400, xp = 45},
            penalty = {relationship = -5, reputation = -10},
            requirements = {minRelationship = 20},
            category = "fieldwork"
        },
        {
            id = "pick_up_supplies",
            name = "npc_favor_pick_up_supplies",
            description = "Pick up supplies from the co-op for me",
            difficulty = 1,
            duration = 10,
            reward = {relationship = 12, money = 350, xp = 35},
            penalty = {relationship = -3, reputation = -8},
            requirements = {minRelationship = 15},
            category = "delivery"
        }
    }
    
    -- Active favors
    self.activeFavors = {} -- Ordinary pending / active / in_progress jobs

    -- NPCFavor #149: (farm, neighbour) -> game time before which the farm may
    -- not take another loan from that neighbour. Saved with the favors.
    self.loanCooldowns = {}

    -- Player's favor history
    self.completedFavors = {}
    self.failedFavors = {}
    self.abandonedFavors = {}

    -- RSF-F148: recoveryFavors (paused / inspect-only records), the load-once
    -- seam, the favor id allocator and the recovery token index live in
    -- NPCFavorRecovery.lua. A record belongs to exactly one collection.
    if self.initRecoveryState ~= nil then
        self:initRecoveryState()
    else
        self.recoveryFavors = {}
    end
    
    -- Statistics
    self.stats = {
        totalFavorsCompleted = 0,
        totalFavorsFailed = 0,
        totalRelationshipEarned = 0,
        totalMoneyEarned = 0,
        totalXPEarned = 0,
        fastestCompletion = nil,
        longestFavor = nil
    }
    
    -- Flash notifications route through favorHUD (no more messageCenter)
    
    return self
end

--- RSF-F357: the host's actionability predicate when the host has one; a
--- plain host (the offline bench) falls back to the row's own active flag.
function NPCFavorSystem:isPersonActionable(npc)
    if type(npc) ~= "table" then return false end
    local sys = self.npcSystem
    if sys ~= nil and sys.isPersonActionable ~= nil then
        return sys:isPersonActionable(npc)
    end
    return npc.isActive ~= false
end

--- RSF-F357: the unique live durable person a favour names, or nil.
function NPCFavorSystem:resolveFavorPerson(favor)
    if type(favor) ~= "table" then return nil end
    local sys = self.npcSystem
    if sys == nil then return nil end
    local npc = nil
    if sys.getNPCById ~= nil then
        npc = sys:getNPCById(favor.npcId)
    else
        for _, candidate in ipairs(sys.activeNPCs or {}) do
            if candidate.id == favor.npcId then npc = candidate break end
        end
    end
    if npc ~= nil and self:isPersonActionable(npc) then return npc end
    return nil
end

function NPCFavorSystem:update(dt)
    -- RSF-F148: before the selected initial snapshot is installed, nothing
    -- may tick, expire, progress or generate against an invented empty state.
    if self.isFavorLoadReady ~= nil and not self:isFavorLoadReady() then
        return
    end

    -- NPC-204 3.7: the companion work surface is read every tick; a change
    -- withdraws or holds contributed work, or returns lock-held work.
    if self.readCompanionSurface ~= nil then
        self:readCompanionSurface()
    end

    local currentGameTime = TimeHelper.getGameTimeMs()

    -- Update active favors using in-game clock (scales with game speed).
    -- recoveryFavors is deliberately not walked: a paused record keeps its
    -- frozen timeRemaining and never expires, progresses or fails.
    for i = #self.activeFavors, 1, -1 do
        local favor = self.activeFavors[i]

        if favor.expirationGameTime then
            favor.timeRemaining = favor.expirationGameTime - currentGameTime
        end

        local contributed = NPCCompanion ~= nil and NPCCompanion.isContributed(favor)
        if favor.timeRemaining and favor.timeRemaining <= 0 then
            if contributed and favor.status == "pending" then
                -- NPC-204 3.7: an unanswered companion offer lapses without fault.
                self:closeContributionNoFault(favor, "lapsed")
            else
                -- failFavor owns the removal from activeFavors (RSF-F220). A second
                -- table.remove here deleted whichever favor had shifted into slot i.
                self:failFavor(favor.id, "time_expired")
            end
        elseif not contributed then
            -- Check progress conditions. Contributed work has no auto-progress
            -- and no loan debit; its REPORT comes from the companion.
            self:checkFavorProgress(favor, dt)
        end
    end
    
    -- Random favor requests (with time-based probability)
    if self.npcSystem.settings.enableFavors then
        self:tryGenerateFavorRequest(dt)
    end
end

function NPCFavorSystem:tryGenerateFavorRequest(dt)
    -- Only try every few seconds for performance
    if not self.lastFavorAttemptTime then
        self.lastFavorAttemptTime = 0
    end
    
    local currentTime = g_currentMission and g_currentMission.time or 0
    if currentTime - self.lastFavorAttemptTime < 10000 then -- 10 seconds cooldown
        return
    end
    
    self.lastFavorAttemptTime = currentTime
    
    -- Check if we should generate a favor request
    if not self.npcSystem or not self.npcSystem.settings.enableFavors then
        return
    end
    
    -- Calculate probability based on time of day and number of active favors
    local hour = self.npcSystem.scheduler:getCurrentHour()
    local activeFavorCount = #self.activeFavors
    local maxActiveFavors = self.npcSystem.settings.maxNPCs * 2 -- Allow up to 2 favors per NPC

    -- Base probability scaled by favorFrequency setting (higher = less frequent)
    local freq = (self.npcSystem.settings and self.npcSystem.settings.favorFrequency) or 3
    local baseProbability = 0.05 / math.max(1, freq)
    local timeFactor = 1.0
    
    if hour >= 8 and hour <= 18 then
        timeFactor = 2.0 -- Double chance during work hours
    elseif hour >= 6 and hour <= 20 then
        timeFactor = 1.5
    end
    
    -- Reduce probability if we have many active favors
    local favorFactor = math.max(0.1, 1.0 - (activeFavorCount / maxActiveFavors))
    
    -- Note: dt is already in seconds (NPCSystem divides by 1000)
    -- This function gates on a 10-second cooldown (line 170), so no dt scaling needed
    local probability = baseProbability * timeFactor * favorFactor
    
    if math.random() < probability then
        self:generateFavorRequest()
    end
end

function NPCFavorSystem:generateFavorLocation(npc, favorType)
    -- Generate location data for the favor
    local location = {
        type = "point",
        x = npc.homePosition.x,
        y = npc.homePosition.y,
        z = npc.homePosition.z,
        radius = 50
    }
    
    -- Customize based on favor type
    if favorType.category == "transport" then
        location.type = "transport"
        location.start = {
            x = npc.homePosition.x,
            y = npc.homePosition.y,
            z = npc.homePosition.z
        }
        location.destination = self:findNearestSellPoint(npc.homePosition.x, npc.homePosition.z)
    elseif favorType.category == "fieldwork" and npc.assignedField and npc.assignedField.center then
        location.type = "field"
        location.x = npc.assignedField.center.x
        location.z = npc.assignedField.center.z
        location.fieldId = npc.assignedField.id
    end
    
    return location
end

function NPCFavorSystem:generateTaskData(favorType, npc)
    local taskData = {
        favorType = favorType.id,
        npcId = npc.id,
        createdTime = g_currentMission.time
    }
    
    if favorType.id == "borrow_tractor" then
        taskData.vehicleId = nil -- Will be assigned when NPC lends vehicle
        taskData.returnTime = g_currentMission.time + (24 * 60 * 60 * 1000)
    elseif favorType.id == "loan_money" then
        taskData.loanAmount = 5000
        taskData.loanAmountDeducted = false
    elseif favorType.id == "help_harvest" then
        taskData.fieldId = npc.assignedField and npc.assignedField.id
        taskData.requiredAmount = math.random(1000, 5000) -- liters
    elseif favorType.id == "transport_goods" then
        taskData.goodsType = "grain"
        taskData.amount = math.random(100, 500)
        taskData.startLocation = {
            x = npc.homePosition.x,
            y = npc.homePosition.y,
            z = npc.homePosition.z
        }
        taskData.destination = self:findNearestSellPoint(npc.homePosition.x, npc.homePosition.z)
    end
    
    return taskData
end

function NPCFavorSystem:findNearestSellPoint(x, z)
    -- Find the nearest sell/unloading point using FS25 storageSystem API
    if not g_currentMission or not g_currentMission.storageSystem then
        return {x = x + 500, y = 0, z = z + 500} -- Default far location
    end

    local sellPoints = {}

    -- Use FS25's unloading stations API (sell points are unloading stations)
    local ok, unloadingStations = pcall(function()
        return g_currentMission.storageSystem:getUnloadingStations()
    end)

    if ok and unloadingStations then
        for _, station in pairs(unloadingStations) do
            if station then
                local nodeId = station.rootNode or station.nodeId
                if nodeId then
                    local okPos, sx, sy, sz = pcall(getWorldTranslation, nodeId)
                    if okPos and sx then
                        table.insert(sellPoints, {
                            x = sx,
                            y = sy,
                            z = sz,
                            name = station:getName() or "Sell Point"
                        })
                    end
                end
            end
        end
    end

    -- Find nearest
    local nearest = nil
    local nearestDist = math.huge

    for _, point in ipairs(sellPoints) do
        local dist = VectorHelper.distance2D(x, z, point.x, point.z)
        if dist < nearestDist then
            nearestDist = dist
            nearest = point
        end
    end

    if nearest then
        return nearest
    end

    -- Fallback: random direction from NPC home
    local angle = math.random() * math.pi * 2
    return {x = x + math.cos(angle) * 500, y = 0, z = z + math.sin(angle) * 500}
end

function NPCFavorSystem:generateFavorRequest()
    if not self.npcSystem or #self.npcSystem.activeNPCs == 0 then
        return false
    end
    
    -- Find NPC who can ask for favor
    local candidateNPCs = {}
    local candidateWeights = {}
    
    for _, npc in ipairs(self.npcSystem.activeNPCs) do
        if npc.isActive and self:canNPCRequestFavor(npc) then
            table.insert(candidateNPCs, npc)
            
            -- Weight based on relationship (higher relationship = more likely to ask)
            local weight = 10 + (npc.relationship * 0.5)
            
            -- Personality modifiers
            if npc.personality == "generous" then
                weight = weight * 0.7
            elseif npc.personality == "greedy" then
                weight = weight * 1.5
            elseif npc.personality == "friendly" then
                weight = weight * 1.2
            elseif npc.personality == "grumpy" then
                weight = weight * 0.8
            end
            
            -- Time since last favor
            local timeSinceLastFavor = g_currentMission.time - (npc.lastFavorTime or 0)
            if timeSinceLastFavor > (24 * 60 * 60 * 1000) then -- More than 1 day
                weight = weight * 1.5
            end

            local npcMemory = self:analyzeEncounterHistory(npc)
            local memoryMod = npcMemory.memoryScore * 3
            weight = math.max(1, weight + memoryMod)

            candidateWeights[npc.id] = weight
        end
    end
    
    if #candidateNPCs == 0 then
        return false
    end
    
    -- Weighted random selection
    local totalWeight = 0
    for _, weight in pairs(candidateWeights) do
        totalWeight = totalWeight + weight
    end
    
    local randomValue = math.random() * totalWeight
    local currentWeight = 0
    local selectedNPC = nil
    
    for _, npc in ipairs(candidateNPCs) do
        currentWeight = currentWeight + candidateWeights[npc.id]
        if randomValue <= currentWeight then
            selectedNPC = npc
            break
        end
    end
    
    if not selectedNPC then
        selectedNPC = candidateNPCs[1] -- Fallback
    end

    local selectedMemory = self:analyzeEncounterHistory(selectedNPC)
    local declineChance = 0.0
    if selectedMemory.memoryScore < -0.5 then
        declineChance = 0.15
    elseif selectedMemory.memoryScore > 0.5 then
        declineChance = -0.10
    end
    if declineChance > 0 and math.random() < declineChance then
        return false
    end

    -- Select favor type based on NPC and player capabilities
    local availableFavors = {}
    for _, favorType in ipairs(self.favorTypes) do
        if self:checkFavorRequirements(selectedNPC, favorType) then
            table.insert(availableFavors, favorType)
        end
    end
    
    if #availableFavors == 0 then
        return false
    end
    
    -- Weight favor selection by difficulty and relationship
    local favorWeights = {}
    for _, favorType in ipairs(availableFavors) do
        local weight = 10 - favorType.difficulty -- Easier favors more likely
        
        -- Higher relationship allows for more difficult favors
        if selectedNPC.relationship > 50 then
            weight = weight + (favorType.difficulty * 0.5)
        end
        
        -- Personality-preferred favor categories
        local categoryBoost = NPCFavorSystem.PERSONALITY_CATEGORY_WEIGHTS[selectedNPC.personality]
        if categoryBoost then
            local boost = categoryBoost[favorType.category]
            if boost then weight = weight * boost end
        end

        -- Role-preferred favor categories (stacked on top of personality)
        local roleBoost = NPCFavorSystem.ROLE_CATEGORY_WEIGHTS[selectedNPC.role]
        if roleBoost then
            local boost = roleBoost[favorType.category]
            if boost then weight = weight * boost end
        end

        -- 4j: Seasonal favor weighting
        local season = nil
        if self.npcSystem.scheduler and self.npcSystem.scheduler.getCurrentSeason then
            season = self.npcSystem.scheduler:getCurrentSeason()
        end
        if season then
            local category = favorType.category or ""
            if season == "autumn" and (category == "harvest" or category == "delivery" or category == "field") then
                weight = weight * 2.0  -- Harvest season: more field/delivery requests
            elseif season == "spring" and (category == "field" or category == "planting") then
                weight = weight * 1.8  -- Spring: more planting/field prep requests
            elseif season == "winter" and (category == "repair" or category == "maintenance" or category == "social") then
                weight = weight * 1.5  -- Winter: more indoor/repair requests
            elseif season == "summer" and (category == "delivery" or category == "social") then
                weight = weight * 1.3  -- Summer: more social/delivery requests
            end
        end

        local favorMemoryMod = selectedMemory.memoryScore * 3
        weight = math.max(1, weight + favorMemoryMod)

        favorWeights[favorType.id] = weight
    end
    
    -- Weighted random selection for favor type
    totalWeight = 0
    for _, weight in pairs(favorWeights) do
        totalWeight = totalWeight + weight
    end
    
    randomValue = math.random() * totalWeight
    currentWeight = 0
    local selectedFavorType = nil
    
    for _, favorType in ipairs(availableFavors) do
        currentWeight = currentWeight + favorWeights[favorType.id]
        if randomValue <= currentWeight then
            selectedFavorType = favorType
            break
        end
    end
    
    if not selectedFavorType then
        selectedFavorType = availableFavors[1] -- Fallback
    end
    
    -- Create and request favor
    local favor = self:createFavor(selectedNPC, selectedFavorType.id)
    if favor then
        -- Add to player's active favors
        table.insert(self.activeFavors, favor)
        if self.assignRecoveryToken ~= nil then self:assignRecoveryToken(favor) end
        
        -- Set NPC cooldown
        local cooldownDays = self.npcSystem.settings.favorFrequency
        if selectedNPC.personality == "greedy" then
            cooldownDays = math.max(1, cooldownDays - 1) -- Greedy NPCs ask more often
        elseif selectedNPC.personality == "generous" then
            cooldownDays = cooldownDays + 1 -- Generous NPCs ask less often
        end
        
        selectedNPC.favorCooldown = cooldownDays * 300  -- 5 real-seconds per "day" (dt is real seconds)
        selectedNPC.lastFavorTime = g_currentMission.time
        
        -- Flash notification on HUD
        self:raiseFavorFlash(favor, NPCFavorFlashEvent.KIND.NEW_FAVOR, 0, selectedNPC.name)
        
        -- Log for debugging
        if self.npcSystem.settings.debugMode then
            print(string.format("Favor requested: %s asks for %s (Difficulty: %d)",
                selectedNPC.name, selectedFavorType.description, selectedFavorType.difficulty))
        end
        
        return true
    end
    
    return false
end

function NPCFavorSystem:canNPCRequestFavor(npc)
    -- Check basic conditions
    if not npc.isActive then
        return false
    end
    -- RSF-F357: only a unique live durable person offers work.
    if self.isPersonActionable ~= nil and not self:isPersonActionable(npc) then
        return false
    end

    -- Check cooldown
    if npc.favorCooldown > 0 then
        return false
    end
    
    -- Check relationship threshold
    if npc.relationship < 10 then -- Minimum relationship to ask for favors
        return false
    end
    
    -- Check if NPC has asked too many favors recently
    local recentFavorCount = 0
    for _, favor in ipairs(self.activeFavors) do
        if favor.npcId == npc.id then
            recentFavorCount = recentFavorCount + 1
        end
    end
    
    if recentFavorCount >= 2 then
        return false -- NPC already has 2 active favors with player
    end

    -- RSF-F148: a structurally resumable recovery record reserves this
    -- neighbour against all new ordinary generation until explicit resume.
    if self.isNPCReservedByRecovery ~= nil and self:isNPCReservedByRecovery(npc.id) then
        return false
    end

    -- NPC-204: one open obligation per neighbour. An open companion job, active
    -- or held in Recovery, closes the random roll, the contextual trigger and
    -- npcForceFavor, which all pass through here.
    if self.isPersonHeldByContribution ~= nil and self:isPersonHeldByContribution(npc.id) then
        return false
    end

    -- Personality-based checks
    if npc.personality == "grumpy" and npc.relationship < 40 then
        return false -- Grumpy NPCs need higher relationship
    end
    
    return true
end

--- A favor owns its reward table; the favor type's table is shared by every favor of the type.
function NPCFavorSystem.copyReward(reward)
    if type(reward) ~= "table" then return reward end
    local copy = {}
    for k, v in pairs(reward) do copy[k] = v end
    return copy
end

-- =========================================================
-- Loan terms (NPCFavor #149, decided 2026-12-15 as R-178 and R-179)
-- =========================================================
-- The "Loan me some money" favour is a loan: a 7 game day term counted from
-- the handover, interest at the USDA Farm Service Agency direct Farm Operating
-- rate for November 2026 (5.625 percent a year; fsa.usda.gov, "USDA Announces
-- November 2026 Lending Rates for Agricultural Producers", 11-02-2026), and a
-- debt the neighbour fails to pay is repaid or forgiven, never the player's loss.
NPCFavorSystem.LOAN_TERM_DAYS = 7
NPCFavorSystem.LOAN_ANNUAL_RATE = 0.05625
NPCFavorSystem.LOAN_PERIODS_PER_YEAR = 12
NPCFavorSystem.LOAN_DAY_MS = 24 * 60 * 60 * 1000

--- Game days in one period (month) of the running calendar, never below 1.
function NPCFavorSystem.loanDaysPerPeriod()
    local env = g_currentMission and g_currentMission.environment
    local dpp = env and tonumber(env.daysPerPeriod) or 1
    if dpp ~= dpp or dpp < 1 then dpp = 1 end
    return dpp
end

function NPCFavorSystem.loanTermMs()
    return NPCFavorSystem.LOAN_TERM_DAYS * NPCFavorSystem.LOAN_DAY_MS
end

--- One period of game time, in ms: the cooldown and the grace after the due time.
function NPCFavorSystem.loanPeriodMs()
    return NPCFavorSystem.loanDaysPerPeriod() * NPCFavorSystem.LOAN_DAY_MS
end

--- Interest on a loan held for the term: principal x rate x periods / 12,
--- where the term is LOAN_TERM_DAYS / daysPerPeriod periods. Rounded to whole
--- money units (the game shows whole units).
function NPCFavorSystem.loanInterest(principal, daysPerPeriod)
    local amount = tonumber(principal)
    if amount == nil or amount ~= amount or amount <= 0 then return 0 end
    local dpp = tonumber(daysPerPeriod) or NPCFavorSystem.loanDaysPerPeriod()
    if dpp ~= dpp or dpp < 1 then dpp = 1 end
    local periods = NPCFavorSystem.LOAN_TERM_DAYS / dpp
    return math.floor(amount * NPCFavorSystem.LOAN_ANNUAL_RATE * periods
        / NPCFavorSystem.LOAN_PERIODS_PER_YEAR + 0.5)
end

function NPCFavorSystem.isLoanFavor(favor)
    return type(favor) == "table" and favor.type == "loan_money"
end

--- True once the money has left the farm for this loan and has not come back.
--- A loan with an outcome (repaid on expiry, forgiven) is settled and not out.
function NPCFavorSystem.loanIsOut(favor)
    return NPCFavorSystem.isLoanFavor(favor) and favor.repaymentCollected ~= true
        and favor.loanOutcome == nil
        and type(favor.taskData) == "table" and favor.taskData.loanAmountDeducted == true
end

--- A loan that is out but has no due time (a save from before the due time
--- existed) is due one term after now. Idempotent.
function NPCFavorSystem.ensureLoanTerms(favor, now)
    if not NPCFavorSystem.loanIsOut(favor) then return end
    local td = favor.taskData
    if type(td.loanDueTime) ~= "number" or td.loanDueTime ~= td.loanDueTime then
        local t = now or TimeHelper.getGameTimeMs()
        td.loanHandoverTime = t
        td.loanDueTime = t + NPCFavorSystem.loanTermMs()
        favor.reward = favor.reward or {}
        favor.reward.money = NPCFavorSystem.loanInterest(td.loanAmount)
    end
end

--- True when the repayment of a loan that is out cannot be collected yet.
function NPCFavorSystem.loanCollectionRefused(favor, now)
    if not NPCFavorSystem.loanIsOut(favor) then return false end
    local t = now or TimeHelper.getGameTimeMs()
    NPCFavorSystem.ensureLoanTerms(favor, t)
    return t < favor.taskData.loanDueTime
end

--- The game day (an integer) the repayment falls due, or nil when not known.
function NPCFavorSystem.loanDueDay(favor)
    if not NPCFavorSystem.loanIsOut(favor) then return nil end
    local due = favor.taskData.loanDueTime
    if type(due) ~= "number" or due ~= due then return nil end
    return math.floor(due / NPCFavorSystem.LOAN_DAY_MS)
end

function NPCFavorSystem:createFavor(npc, favorTypeId)
    local favorType = nil
    for _, ft in ipairs(self.favorTypes) do
        if ft.id == favorTypeId then
            favorType = ft
            break
        end
    end
    
    if not favorType then
        return nil
    end
    
    -- Generate unique ID from the private monotonic allocator (RSF-F148). The
    -- old list-count id collided with abandoned rows and reloaded rows.
    local favorId
    if self.allocateFavorId ~= nil then
        favorId = self:allocateFavorId()
    else
        favorId = #self.activeFavors + #self.completedFavors + #self.failedFavors + 1
    end

    local favor = {
        id = favorId,
        npcId = npc.id,
        npcName = npc.name,
        type = favorType.id,
        name = favorType.name,
        description = favorType.description,
        difficulty = favorType.difficulty,
        category = favorType.category,
        
        -- Status
        status = "pending", -- pending, active, in_progress, completed, failed, abandoned
        progress = 0,
        progressDetails = {},
        
        -- Time management (uses in-game clock so timers scale with game speed)
        createdTime = TimeHelper.getGameTimeMs(),
        expirationGameTime = TimeHelper.getGameTimeMs() + (favorType.duration * 60 * 60 * 1000),
        timeRemaining = favorType.duration * 60 * 60 * 1000,
        estimatedCompletionTime = nil,
        
        -- Requirements
        requirements = favorType.requirements,
        
        -- Rewards and penalties
        -- A copy: the playerInitiated bonus below edits it, and favorType.reward is shared.
        reward = NPCFavorSystem.copyReward(favorType.reward),
        penalty = favorType.penalty,
        
        -- Location info (where favor needs to be done)
        location = self:generateFavorLocation(npc, favorType),
        
        -- Specific task data
        taskData = self:generateTaskData(favorType, npc),
        
        -- Tracking
        startTime = nil,
        completionTime = nil,
        completionDuration = nil,
        
        -- Player notes
        playerNotes = "",
        priority = 1, -- 1-5 priority level

        -- Multi-step favors
        currentStep = 1,
        totalSteps = 1,
        steps = self:generateFavorSteps(favorType, npc),

        -- RSF-F148 record contract: payment facts are known from creation, and
        -- their presence is explicit so a reload can tell false from unknown.
        rewardPaid = false,
        rewardPaidPresent = true,
        repaymentCollected = false,
        repaymentCollectedPresent = true,
        loanAmountPresent = false,
        loanAmountDeductedPresent = false,
        ownerFarmIdPresent = false,
        recordRevision = 0,
        f148Schema = 1,

        -- RSF-F357: a new favour names its person by durable number.
        personRefKind = "durable",
    }

    if favor.taskData and favor.taskData.loanAmount ~= nil then
        favor.loanAmountPresent = true
        favor.loanAmountDeductedPresent = (type(favor.taskData.loanAmountDeducted) == "boolean")
    end

    -- A loan pays interest, not the flat reward of the favor type: the offer
    -- shows the interest the term earns.
    if favor.type == "loan_money" and favor.reward ~= nil then
        favor.reward.money = NPCFavorSystem.loanInterest(favor.taskData.loanAmount)
    end

    return favor
end

function NPCFavorSystem.loanCooldownKey(farmId, npcId)
    return tostring(farmId) .. ":" .. tostring(npcId)
end

--- Why a farm may not take a loan from this neighbour now: "open" (the farm
--- already has an accepted loan, handed over or not) or "cooldown" (less than
--- one period since its last loan from this neighbour ended), else nil. The
--- key is (farm, neighbour): per neighbour alone lets one farm block another,
--- per farm alone lets a farm hop neighbours.
function NPCFavorSystem:loanBlockReason(farmId, npcId)
    if farmId == nil then return nil end
    for _, list in ipairs({ self.activeFavors or {}, self.recoveryFavors or {} }) do
        for _, favor in ipairs(list) do
            if favor.type == "loan_money" and favor.status ~= "pending"
                and (favor.ownerFarmId == farmId or favor.originalOwnerFarmId == farmId) then
                return "open"
            end
        end
    end
    local untilTime = (self.loanCooldowns or {})[NPCFavorSystem.loanCooldownKey(farmId, npcId)]
    if untilTime ~= nil and TimeHelper.getGameTimeMs() < untilTime then
        return "cooldown"
    end
    return nil
end

--- A loan that was handed over has ended: the farm waits one period before it
--- may take another from the same neighbour. Expired entries are dropped.
function NPCFavorSystem:startLoanCooldown(favor)
    if not NPCFarmIdentity.isOrdinaryFarmId(favor.ownerFarmId) or favor.npcId == nil then return end
    local now = TimeHelper.getGameTimeMs()
    self.loanCooldowns = self.loanCooldowns or {}
    for key, untilTime in pairs(self.loanCooldowns) do
        if untilTime <= now then self.loanCooldowns[key] = nil end
    end
    self.loanCooldowns[NPCFavorSystem.loanCooldownKey(favor.ownerFarmId, favor.npcId)] =
        now + NPCFavorSystem.loanPeriodMs()
    if self.npcSystem ~= nil then self.npcSystem.syncDirty = true end
end

function NPCFavorSystem:checkFavorRequirements(npc, favorType, actingFarmId)
    -- One open loan per farm and a one-period cooldown per neighbour. Only a
    -- request that names its farm can be judged here (offer help); an offer
    -- made to nobody is judged again when a farm accepts it.
    if favorType.id == "loan_money" and actingFarmId ~= nil
        and self:loanBlockReason(actingFarmId, npc.id) ~= nil then
        return false
    end

    -- Check relationship requirement
    if favorType.requirements.minRelationship and npc.relationship < favorType.requirements.minRelationship then
        return false
    end

    -- Check player money requirement. RSF-F357: a request names its verified
    -- acting farm and its current balance is what counts, never
    -- g_currentMission.player (nil on a dedicated server).
    if favorType.requirements.playerMoney then
        local money = nil
        if actingFarmId ~= nil then
            local farm = NPCFarmIdentity.getLiveFarm(actingFarmId)
            money = farm and farm.money or nil
        elseif g_currentMission and g_currentMission.player then
            money = g_currentMission.player.money or 0
        end
        if money == nil or money < favorType.requirements.playerMoney then
            return false
        end
    end
    
    -- Check equipment requirements
    -- Note: hasTractor / hasHarvester / hasTrailer / hasTruck requirements are intentionally
    -- not enforced here. NPC vehicle props are not functional yet (see roadmap), so
    -- npc.assignedVehicles is always empty and those checks would silently block three
    -- favor types from ever generating. The relationship gate is sufficient for now.

    return true
end

function NPCFavorSystem:generateFavorSteps(favorType, npc)
    local steps = {}
    local home = npc.homePosition

    if not home then
        return {{id = 1, description = "Complete the task", completed = false, location = nil}}
    end

    if favorType.id == "borrow_tractor" then
        local fieldPos = (npc.assignedField and npc.assignedField.center) or {
            x = home.x + math.random(60, 120) * (math.random(2) == 1 and 1 or -1),
            y = home.y,
            z = home.z + math.random(60, 120) * (math.random(2) == 1 and 1 or -1)
        }
        steps = {
            {id = 1, description = "Pick up tractor keys at NPC's farm",   completed = false, location = home},
            {id = 2, description = "Drive tractor out to the field",        completed = false, location = fieldPos},
            {id = 3, description = "Return tractor to NPC's farm",          completed = false, location = home}
        }

    elseif favorType.id == "fix_fence" then
        -- Materials are ~50-80m away; fence is ~18m off from the farm entrance
        local angle1 = math.random() * math.pi * 2
        local dist1  = 50 + math.random() * 30
        local materialsPos = {
            x = home.x + math.cos(angle1) * dist1,
            y = home.y,
            z = home.z + math.sin(angle1) * dist1
        }
        local angle2 = angle1 + (math.pi * 0.5)
        local fencePos = {
            x = home.x + math.cos(angle2) * 18,
            y = home.y,
            z = home.z + math.sin(angle2) * 18
        }
        steps = {
            {id = 1, description = "Meet at NPC's farm to assess the damage", completed = false, location = home},
            {id = 2, description = "Collect repair materials nearby",          completed = false, location = materialsPos},
            {id = 3, description = "Repair the fence",                         completed = false, location = fencePos}
        }

    elseif favorType.id == "help_harvest" then
        local fieldPos = (npc.assignedField and npc.assignedField.center) or {
            x = home.x + math.random(40, 100) * (math.random(2) == 1 and 1 or -1),
            y = home.y,
            z = home.z + math.random(40, 100) * (math.random(2) == 1 and 1 or -1)
        }
        steps = {
            {id = 1, description = "Go to the field",                     completed = false, location = fieldPos},
            {id = 2, description = "Transport harvest back to storage",    completed = false, location = home}
        }

    elseif favorType.id == "transport_goods" then
        local sellPoint = self:findNearestSellPoint(home.x, home.z)
        if VectorHelper.distance2D(home.x, home.z, sellPoint.x, sellPoint.z) > 1000 then
            local a = math.random() * math.pi * 2
            sellPoint = {x = home.x + math.cos(a) * 500, y = 0, z = home.z + math.sin(a) * 500}
        end
        steps = {
            {id = 1, description = "Load goods at NPC's farm",  completed = false, location = home},
            {id = 2, description = "Deliver to market",          completed = false, location = sellPoint}
        }

    elseif favorType.id == "deliver_seeds" then
        local sellPoint = self:findNearestSellPoint(home.x, home.z)
        if VectorHelper.distance2D(home.x, home.z, sellPoint.x, sellPoint.z) > 1000 then
            local a = math.random() * math.pi * 2
            sellPoint = {x = home.x + math.cos(a) * 500, y = 0, z = home.z + math.sin(a) * 500}
        end
        steps = {
            {id = 1, description = "Pick up seeds at the co-op",     completed = false, location = sellPoint},
            {id = 2, description = "Deliver seeds to NPC's farm",    completed = false, location = home}
        }

    elseif favorType.id == "water_animals" then
        local angle = math.random() * math.pi * 2
        local waterPos = {
            x = home.x + math.cos(angle) * 20,
            y = home.y,
            z = home.z + math.sin(angle) * 20
        }
        steps = {
            {id = 1, description = "Go to NPC's farm",    completed = false, location = home},
            {id = 2, description = "Water the animals",   completed = false, location = waterPos}
        }

    elseif favorType.id == "retrieve_equipment" then
        local equipPos = (npc.assignedField and npc.assignedField.center) or {
            x = home.x + math.random(80, 130) * (math.random(2) == 1 and 1 or -1),
            y = home.y,
            z = home.z + math.random(80, 130) * (math.random(2) == 1 and 1 or -1)
        }
        steps = {
            {id = 1, description = "Find the stuck equipment in the field", completed = false, location = equipPos},
            {id = 2, description = "Bring it back to NPC's farm",           completed = false, location = home}
        }

    elseif favorType.id == "pick_up_supplies" then
        local sellPoint = self:findNearestSellPoint(home.x, home.z)
        if VectorHelper.distance2D(home.x, home.z, sellPoint.x, sellPoint.z) > 1000 then
            local a = math.random() * math.pi * 2
            sellPoint = {x = home.x + math.cos(a) * 400, y = 0, z = home.z + math.sin(a) * 400}
        end
        steps = {
            {id = 1, description = "Pick up supplies at the co-op",     completed = false, location = sellPoint},
            {id = 2, description = "Deliver supplies to NPC's farm",    completed = false, location = home}
        }

    elseif favorType.id == "watch_property" then
        steps = {
            {id = 1, description = "Go to NPC's property",              completed = false, location = home},
            {id = 2, description = "Talk to NPC to complete the watch", completed = false, location = home, isDialogStep = true}
        }

    elseif favorType.id == "loan_money" then
        steps = {
            {id = 1, description = "Meet NPC at their farm to hand over the money", completed = false, location = home},
            {id = 2, description = "Wait for NPC to repay the loan",                completed = false, location = home,
                isLoanRepayStep = true}
        }

    else
        steps = {
            {id = 1, description = "Complete the task at NPC's farm", completed = false, location = home}
        }
    end

    return steps
end

--- The positions that may complete this favour's steps: every player of the
--- owning farm, where that player is standing now. The server runs this sim
--- for everyone, and on a dedicated server it has no local player at all, so
--- the machine's own position (npcSystem.playerPosition, which only ever
--- reads local sources) cannot say where a joined player is. The engine's
--- player list can, and it also holds the local player of a single player or
--- listen host, so one rule covers every host. With no player system to ask
--- (an offline bench) the machine's own position is used, as it always was.
function NPCFavorSystem:getStepPositions(favor)
    local players = NPCFarmIdentity.playersOfFarm(favor.ownerFarmId)
    if players == nil then
        local sys = self.npcSystem
        if sys ~= nil and sys.playerPosition ~= nil and sys.playerPositionValid then
            return { sys.playerPosition }
        end
        return {}
    end
    local positions = {}
    for _, player in ipairs(players) do
        local x, _, z = NPCFarmIdentity.playerPosition(player)
        if x ~= nil then
            positions[#positions + 1] = { x = x, z = z }
        end
    end
    return positions
end

--- The handover has happened: store its time and the due time, set the
--- interest the term earns, and move the offer deadline to the due time plus
--- one period of grace so the loan cannot expire before it can be collected.
function NPCFavorSystem:stampLoanTerms(favor)
    local td = favor.taskData
    local now = TimeHelper.getGameTimeMs()
    td.loanHandoverTime = now
    td.loanDueTime = now + NPCFavorSystem.loanTermMs()
    favor.reward = favor.reward or {}
    favor.reward.money = NPCFavorSystem.loanInterest(td.loanAmount)
    favor.expirationGameTime = td.loanDueTime + NPCFavorSystem.loanPeriodMs()
    favor.timeRemaining = favor.expirationGameTime - now
end

function NPCFavorSystem:checkFavorProgress(favor, dt)
    if not favor or not self.npcSystem then
        return
    end

    -- Don't auto-complete pending favors — player must accept them first
    if favor.status == "pending" then
        return
    end

    -- RSF-F148: paused / recovery records never progress.
    if self.isFavorInRecovery ~= nil and self:isFavorInRecovery(favor) then
        return
    end

    -- RSF-F357: no progress unless the same person is live and unique.
    if self.resolveFavorPerson ~= nil and self:resolveFavorPerson(favor) == nil then
        return
    end

    -- Where the owning farm's players are. Nobody of the farm in reach of a
    -- position means no step can complete this tick.
    local positions = self:getStepPositions(favor)
    if #positions == 0 then
        return
    end

    -- Multi-step favor progress
    if favor.steps and #favor.steps > 0 then
        local completedSteps = 0

        for _, step in ipairs(favor.steps) do
            if not step.completed and not step.isDialogStep and not step.isLoanRepayStep and step.location then
                -- Ground distance (XZ) so completion matches what the player reads on the
                -- HUD arrow, which is XZ only (NPCFavorHUD:getDistanceInfo). A 3D check
                -- also counted the Y delta, so a bad step.location.y (reload, y=0 sell
                -- point fallback) could hold a step open at HUD 0m and stall the favor.
                local distance = math.huge
                for _, pos in ipairs(positions) do
                    local d = VectorHelper.distance2D(
                        pos.x, pos.z,
                        step.location.x or 0, step.location.z or 0)
                    if d < distance then distance = d end
                end

                if distance < 30 then
                    if favor.type == "loan_money" and step.id == 1
                        and not (favor.taskData and favor.taskData.loanAmountDeducted) then
                        local loanAmount = (favor.taskData and favor.taskData.loanAmount) or 5000
                        -- This sim loop runs only under `if self.isServer`, so this is
                        -- already server-authoritative. Pay the owning farm (stamped at
                        -- accept), not the local player, which is nil on a dedicated
                        -- server. Guarded by loanAmountDeducted so it disburses once.
                        -- RSF-F148: the owner must be an ordinary live farm. The invalid
                        -- sentinel (15) is nobody, and no default farm is ever resolved
                        -- or written back onto the record here.
                        local farmId = favor.ownerFarmId
                        if NPCFarmIdentity.isOrdinaryFarmId(farmId) then
                            -- #149 D6: the balance is checked again at the handover (it was
                            -- only checked when the offer was made). A short farm waits;
                            -- the offer keeps its own deadline and nothing moves.
                            local farm = NPCFarmIdentity.getLiveFarm(farmId)
                            if farm == nil or (tonumber(farm.money) or 0) < loanAmount then
                                return
                            end
                            g_currentMission:addMoney(-loanAmount, farmId, MoneyType.OTHER, true)
                            if favor.taskData then
                                favor.taskData.loanAmountDeducted = true
                                self:stampLoanTerms(favor)
                            end
                        else
                            print(string.format("[NPC Favor] Loan debit skipped: favor %s has no ordinary owner farm (%s)",
                                tostring(favor.id), tostring(farmId)))
                            return
                        end
                    end

                    step.completed = true
                    if self.bumpRecordRevision ~= nil then self:bumpRecordRevision(favor) end

                    -- Pop-up for the owning farm's players (queueNotification never
                    -- existed; every favor pop-up goes through raiseFavorFlash)
                    self:raiseFavorFlash(favor, NPCFavorFlashEvent.KIND.STEP_DONE, step.id, step.description or "")
                end
            end

            if step.completed then
                completedSteps = completedSteps + 1
            end
        end

        -- Update overall progress
        local newProgress = (completedSteps / #favor.steps) * 100
        if newProgress > favor.progress then
            favor.progress = newProgress
        end

        if completedSteps == #favor.steps then
            favor.progress = 100
            self:completeFavor(favor.id)
        end
    end
end



function NPCFavorSystem:completeFavor(favorId)
    local favor = self:getFavorById(favorId)
    if not favor or favor.status == "completed" then
        return false
    end

    -- NPC-204: companion work completes and pays only through its TALK
    -- adapter; no other caller of completeFavor can finish it.
    if NPCCompanion ~= nil and NPCCompanion.isContributed(favor) then
        return false
    end

    -- RSF-F148: a paused / recovery record cannot be completed by any caller,
    -- and a job with no ordinary owner farm cannot complete either: refusing
    -- here, before any status change, means a row is never marked complete
    -- with its money unpaid.
    if self.isFavorInRecovery ~= nil and self:isFavorInRecovery(favor) then
        return false
    end
    if not NPCFarmIdentity.isOrdinaryFarmId(favor.ownerFarmId) then
        -- Only the server holds authoritative owner facts; a client's local
        -- copy refusing here is expected and not worth a log line.
        if g_server ~= nil then
            print(string.format("[NPC Favor] Complete refused: favor %s has no ordinary owner farm (%s)",
                tostring(favor.id), tostring(favor.ownerFarmId)))
        end
        return false
    end
    -- RSF-F357: completion needs the same person, live and unique.
    if self.resolveFavorPerson ~= nil and self:resolveFavorPerson(favor) == nil then
        if g_server ~= nil then
            print(string.format("[NPC Favor] Complete refused: favor %s names no live unique person (%s)",
                tostring(favor.id), tostring(favor.npcId)))
        end
        return false
    end

    -- Server-authoritative: the status flip and all money happen only on the
    -- server/host. Clients reach completion by sending intent through
    -- NPCInteractionEvent, never by flipping status or paying money locally. In
    -- single-player the host is the server, so this never blocks SP.
    if g_server == nil then
        return false
    end

    -- #149 D1: the repayment of a loan cannot be collected before its due
    -- time. The gate sits here so the dialog, the recovery Complete and the
    -- step loop all obey it; the refusal happens before any status change.
    if NPCFavorSystem.loanCollectionRefused(favor) then
        return false
    end
    -- A loan already settled (repaid on expiry, forgiven) pays nothing more.
    if favor.loanOutcome ~= nil then
        return false
    end
    local loanWasOut = NPCFavorSystem.loanIsOut(favor)

    -- Calculate completion time
    favor.completionTime = g_currentMission.time
    if favor.startTime then
        favor.completionDuration = favor.completionTime - favor.startTime
    end
    
    -- Update status
    favor.status = "completed"
    favor.progress = 100
    if self.retireRecoveryToken ~= nil then self:retireRecoveryToken(favor) end
    
    -- Move to completed list
    table.insert(self.completedFavors, favor)
    
    -- Remove from active list
    for i, f in ipairs(self.activeFavors) do
        if f.id == favorId then
            table.remove(self.activeFavors, i)
            break
        end
    end
    
    -- Apply rewards
    self:applyFavorRewards(favor)
    if loanWasOut then self:startLoanCooldown(favor) end
    
    -- Update statistics
    self:updateStats(favor)
    
    -- Update UI
    if self.npcSystem.interactionUI then
        self.npcSystem.interactionUI:updateFavorList()
    end
    
    -- Flash notification on HUD
    self:raiseFavorFlash(favor, NPCFavorFlashEvent.KIND.COMPLETED, 0, favor.description or favor.npcName)

    return true
end

function NPCFavorSystem:failFavor(favorId, reason)
    local favor = self:getFavorById(favorId)
    if not favor then
        return false
    end

    -- RSF-F148: a paused / recovery record never fails or takes a penalty.
    if self.isFavorInRecovery ~= nil and self:isFavorInRecovery(favor) then
        return false
    end

    -- #149 D4: a loan that ends after the handover is the neighbour's debt: the
    -- principal comes back, with no interest and no penalty. A loan that ends
    -- before the handover moved nothing and costs no trust.
    local isLoan = NPCFavorSystem.isLoanFavor(favor)
    local loanWasOut = NPCFavorSystem.loanIsOut(favor)
    if loanWasOut then
        if NPCFarmIdentity.isOrdinaryFarmId(favor.ownerFarmId) then
            g_currentMission:addMoney(tonumber(favor.taskData.loanAmount) or 0, favor.ownerFarmId, MoneyType.OTHER, true)
            favor.repaymentCollected = true
            favor.loanOutcome = "repaid_on_expiry"
        end
    end

    -- Update status
    favor.status = "failed"
    favor.failureTime = g_currentMission.time
    favor.failureReason = reason or "unknown"
    if self.retireRecoveryToken ~= nil then self:retireRecoveryToken(favor) end
    
    -- Move to failed list
    table.insert(self.failedFavors, favor)
    
    -- Remove from active list
    for i, f in ipairs(self.activeFavors) do
        if f.id == favorId then
            table.remove(self.activeFavors, i)
            break
        end
    end
    
    -- Apply penalties
    if not isLoan then
        self:applyFavorPenalties(favor)
    end
    if loanWasOut then self:startLoanCooldown(favor) end
    
    -- Update NPC stats
    local npc = self:getNPCFromFavor(favorId)
    if npc then
        npc.totalFavorsFailed = (npc.totalFavorsFailed or 0) + 1
    end
    
    -- Update UI
    if self.npcSystem.interactionUI then
        self.npcSystem.interactionUI:updateFavorList()
    end
    
    -- Flash notification on HUD
    self:raiseFavorFlash(favor, NPCFavorFlashEvent.KIND.FAILED, 0, favor.description or favor.npcName)
    
    return true
end

function NPCFavorSystem:abandonFavor(favorId)
    local favor = self:getFavorById(favorId)
    if not favor then
        return false
    end

    -- RSF-F148: a paused / recovery record cannot be abandoned by any caller.
    if self.isFavorInRecovery ~= nil and self:isFavorInRecovery(favor) then
        return false
    end
    -- RSF-F357: the same person must be live and unique.
    if self.resolveFavorPerson ~= nil and self:resolveFavorPerson(favor) == nil then
        return false
    end

    -- #149 D4: abandoning a loan after the handover forgives the debt (no
    -- refund); abandoning it before moved nothing. Neither costs trust.
    local isLoan = NPCFavorSystem.isLoanFavor(favor)
    local loanWasOut = NPCFavorSystem.loanIsOut(favor)
    if loanWasOut then favor.loanOutcome = "forgiven" end

    -- Update status
    favor.status = "abandoned"
    favor.abandonTime = g_currentMission.time
    if self.retireRecoveryToken ~= nil then self:retireRecoveryToken(favor) end
    
    -- Move to abandoned list
    table.insert(self.abandonedFavors, favor)
    
    -- Remove from active list
    for i, f in ipairs(self.activeFavors) do
        if f.id == favorId then
            table.remove(self.activeFavors, i)
            break
        end
    end
    
    if loanWasOut then self:startLoanCooldown(favor) end

    -- Apply penalties (smaller than for failure)
    if favor.penalty and not isLoan then
        local npc = self:getNPCFromFavor(favorId)
        if npc and favor.penalty.relationship then
            self.npcSystem.relationshipManager:updateRelationship(
                npc.id, 
                math.floor(favor.penalty.relationship * 0.5), -- Half penalty for abandonment
                "favor_abandoned"
            )
        end
    end
    
    -- Update NPC stats
    local npc = self:getNPCFromFavor(favorId)
    if npc then
        npc.totalFavorsFailed = (npc.totalFavorsFailed or 0) + 1
    end
    
    -- Update UI
    if self.npcSystem.interactionUI then
        self.npcSystem.interactionUI:updateFavorList()
    end
    
    -- Flash notification on HUD
    self:raiseFavorFlash(favor, NPCFavorFlashEvent.KIND.CANCELLED, 0, favor.description or favor.npcName)
    
    return true
end

function NPCFavorSystem:applyFavorRewards(favor)
    if not favor.reward then
        return
    end

    -- RSF-F148 function-level guards: no reward for a paused / recovery
    -- record, and none without an ordinary owner farm, checked before the
    -- relationship change so nothing is half-applied.
    if self.isFavorInRecovery ~= nil and self:isFavorInRecovery(favor) then
        return
    end
    if not NPCFarmIdentity.isOrdinaryFarmId(favor.ownerFarmId) then
        print(string.format("[NPC Favor] Reward skipped: favor %s has no ordinary owner farm (%s)",
            tostring(favor.id), tostring(favor.ownerFarmId)))
        return
    end

    -- Find NPC. RSF-F357: only the same live unique person is rewarded.
    local npc = self:resolveFavorPerson(favor)
    if npc == nil then
        print(string.format("[NPC Favor] Reward skipped: favor %s names no live unique person (%s)",
            tostring(favor.id), tostring(favor.npcId)))
        return
    end

    -- NPC-204 contributed mode: the declared reward is paid once, relationship
    -- and money alike under rewardPaid, with no loan return and no perfect
    -- bonus. It adds no money write of its own.
    local contributed = NPCCompanion ~= nil and NPCCompanion.isContributed(favor)
    if contributed and favor.rewardPaid ~= false then
        return
    end
    
    if npc then
        -- Update relationship
        if favor.reward.relationship then
            self.npcSystem.relationshipManager:updateRelationship(
                npc.id, 
                favor.reward.relationship,
                "favor_completed"
            )
        end
        
        -- Every payout targets the owning farm (stamped at accept), never the local
        -- player, so rewards land correctly on a dedicated server. RSF-F148: the
        -- owner was verified as an ordinary live farm at the top of this function
        -- (the invalid sentinel 15 is nobody); no default farm is resolved and
        -- nothing is written back onto the record.
        local farmId = favor.ownerFarmId
        local payMoney = not favor.rewardPaid

        -- #149 D2: a loan's money reward is the interest on the principal that
        -- was lent, nothing when none was lent. The perfect bonus below never
        -- applies to a loan.
        local isLoan = NPCFavorSystem.isLoanFavor(favor)
        if isLoan and not (favor.taskData and favor.taskData.loanAmountDeducted == true) then
            favor.reward.money = 0
        end

        -- Return the loan principal to the owning farm when a loan favor completes
        -- (the NPC pays you back). Guarded by repaymentCollected so a reconnect or a
        -- double-complete cannot collect it twice. Replaces the old inline dialog payout.
        -- Only a loan that was actually lent (loanAmountDeducted) is repaid; a loan
        -- never debited has nothing to give back.
        if not contributed and favor.type == "loan_money" and not favor.repaymentCollected
            and favor.taskData and favor.taskData.loanAmountDeducted == true then
            local loanAmount = (favor.taskData and favor.taskData.loanAmount) or 5000
            g_currentMission:addMoney(loanAmount, farmId, MoneyType.OTHER, true)
            favor.repaymentCollected = true
        end

        -- Give money reward (guarded by rewardPaid; the perfect bonus below shares the
        -- same guard so the whole reward payout is one idempotent unit).
        if favor.reward.money and payMoney then
            g_currentMission:addMoney(favor.reward.money, farmId, MoneyType.OTHER, true)
        end

        -- Give XP (if XP system exists)
        if favor.reward.xp then
            -- Implementation depends on game's XP system
            -- Example: if g_currentMission.player.addXP then
            --     g_currentMission.player:addXP(favor.reward.xp)
            -- end
        end
        
        -- Update NPC stats
        npc.totalFavorsCompleted = (npc.totalFavorsCompleted or 0) + 1

        -- 4m: Bonus rewards for perfect completion
        -- Perfect = completed well before deadline (>50% time remaining)
        local isPerfect = false
        if not contributed and not isLoan and favor.completionDuration and favor.expirationTime and favor.createdTime then
            local totalTime = favor.expirationTime - favor.createdTime
            local timeUsed = favor.completionDuration
            if totalTime > 0 and timeUsed < totalTime * 0.5 then
                isPerfect = true
            end
        end

        if isPerfect then
            local bonusRel = math.ceil((favor.reward.relationship or 0) * 0.5)
            local bonusMoney = math.ceil((favor.reward.money or 0) * 0.25)

            if bonusRel > 0 then
                self.npcSystem.relationshipManager:updateRelationship(
                    npc.id, bonusRel, "perfect_completion"
                )
            end
            if bonusMoney > 0 and payMoney then
                g_currentMission:addMoney(bonusMoney, farmId, MoneyType.OTHER, true)
            end

            -- Flash notification for perfect completion
            self:raiseFavorFlash(favor, NPCFavorFlashEvent.KIND.PERFECT, 0,
                string.format("+%d rel, +$%d", bonusRel, bonusMoney))

            if self.npcSystem.settings.debugMode then
                print(string.format("PERFECT favor completion bonus: +%d rel, +%d money for %s",
                    bonusRel, bonusMoney, npc.name))
            end
        end

        -- Mark the reward payout done once (covers both the reward and the perfect
        -- bonus), so a replayed completion cannot pay either a second time.
        if payMoney then
            favor.rewardPaid = true
        end
        if self.bumpRecordRevision ~= nil then self:bumpRecordRevision(favor) end

        -- Log for debugging
        if self.npcSystem.settings.debugMode then
            print(string.format("Favor rewards applied: +%d relationship, +%d money for %s%s",
                favor.reward.relationship or 0, favor.reward.money or 0, npc.name,
                isPerfect and " (PERFECT)" or ""))
        end
    end
end

function NPCFavorSystem:applyFavorPenalties(favor)
    if not favor.penalty then
        return
    end

    -- RSF-F148: no penalty for a paused / recovery record.
    if self.isFavorInRecovery ~= nil and self:isFavorInRecovery(favor) then
        return
    end

    -- Find NPC. RSF-F357: only the same live unique person takes a penalty.
    local npc = self:resolveFavorPerson(favor)

    if npc then
        -- Update relationship
        if favor.penalty.relationship then
            self.npcSystem.relationshipManager:updateRelationship(
                npc.id, 
                favor.penalty.relationship,
                "favor_failed"
            )
        end
        
        -- Apply reputation penalty (if reputation system exists)
        if favor.penalty.reputation then
            -- Implementation depends on game's reputation system
        end
        
        -- Log for debugging
        if self.npcSystem.settings.debugMode then
            print(string.format("Favor penalties applied: %d relationship for %s",
                favor.penalty.relationship or 0, npc.name))
        end
    end
end

function NPCFavorSystem:updateStats(favor)
    -- Update statistics
    self.stats.totalFavorsCompleted = self.stats.totalFavorsCompleted + 1
    
    if favor.reward then
        self.stats.totalRelationshipEarned = self.stats.totalRelationshipEarned + (favor.reward.relationship or 0)
        self.stats.totalMoneyEarned = self.stats.totalMoneyEarned + (favor.reward.money or 0)
        self.stats.totalXPEarned = self.stats.totalXPEarned + (favor.reward.xp or 0)
    end
    
    -- Update fastest completion
    if favor.completionDuration then
        if not self.stats.fastestCompletion or favor.completionDuration < self.stats.fastestCompletion.duration then
            self.stats.fastestCompletion = {
                favorId = favor.id,
                npcName = favor.npcName,
                duration = favor.completionDuration,
                type = favor.type
            }
        end
        
        -- Update longest favor
        if not self.stats.longestFavor or favor.completionDuration > self.stats.longestFavor.duration then
            self.stats.longestFavor = {
                favorId = favor.id,
                npcName = favor.npcName,
                duration = favor.completionDuration,
                type = favor.type
            }
        end
    end
end

function NPCFavorSystem:getFailureReasonText(reason)
    local reasons = {
        time_expired = "Time expired",
        player_cancelled = "Cancelled by player",
        npc_unavailable = "NPC became unavailable",
        requirements_not_met = "Requirements no longer met",
        unknown = "Unknown reason"
    }
    
    return reasons[reason] or reasons.unknown
end

function NPCFavorSystem:getActiveFavors()
    return self.activeFavors
end

--- Return the pending (unaccepted) favor for a specific NPC, or nil.
function NPCFavorSystem:getPendingFavorForNPC(npcId)
    for _, favor in ipairs(self.activeFavors) do
        if favor.npcId == npcId and favor.status == "pending" then
            return favor
        end
    end
    return nil
end

--- Return the active/in-progress favor for a specific NPC, or nil.
function NPCFavorSystem:getActiveFavorForNPC(npcId)
    for _, favor in ipairs(self.activeFavors) do
        if favor.npcId == npcId and (favor.status == "active" or favor.status == "in_progress") then
            return favor
        end
    end
    return nil
end

--- Resolve the LOCAL acting farm as a claim (RSF-F148). The former version
-- defaulted to the first farm and then to farm 1, which is how a reloaded
-- record could quietly attach to whoever was around. It now answers only with
-- the current local farm from g_currentMission:getFarmId() when that is an
-- ordinary farm, and nil otherwise. Nil means unavailable, never farm 0 or 1.
-- The server never trusts this value; NPCInteractionEvent:run re-resolves the
-- acting farm from the requesting connection.
function NPCFavorSystem:resolveOwnerFarmId(favor)
    local farmId = NPCFarmIdentity.localClaimFarmId()
    if farmId == nil then
        print(string.format("[NPC Favor] Favor '%s' (npc %s): no ordinary local farm available; owner left unset",
            tostring(favor and favor.type or "?"), tostring(favor and favor.npcId or "?")))
    end
    return farmId
end

--- Transition the pending favor for npcId to active (player has accepted it).
-- @param npcId  the NPC whose pending favor is being accepted
-- @param farmId the acting farm. On the server this is the value already
--        validated by NPCInteractionEvent:run; on a client it is a claim that the
--        server re-resolves. It must be an ordinary live farm or the accept is
--        refused; no default farm is ever stamped (RSF-F148).
-- @param record optional (RSF-F357 dialog path): the exact pending offer to accept. When
--        given, only that record is accepted, so a person who holds two pending offers
--        accepts the one the player was shown. When nil, the person's first pending
--        offer is accepted, as before.
-- @return the favor table if accepted, nil otherwise
function NPCFavorSystem:acceptFavorForNPC(npcId, farmId, record)
    if self.isFavorLoadReady ~= nil and not self:isFavorLoadReady() then
        return nil
    end
    -- A nil farm is refused outright: the server never falls back to the
    -- host's local farm for a request that arrived without one.
    if not NPCFarmIdentity.isOrdinaryFarmId(farmId) then
        print(string.format("[NPC Favor] Accept refused for npc %s: acting farm %s is not an ordinary farm",
            tostring(npcId), tostring(farmId)))
        return nil
    end
    -- RSF-F357: the offer's person must be the same live unique person.
    if self.resolveFavorPerson ~= nil and self:resolveFavorPerson({ npcId = npcId }) == nil then
        print(string.format("[NPC Favor] Accept refused for npc %s: no live unique person", tostring(npcId)))
        return nil
    end
    for _, favor in ipairs(self.activeFavors) do
        if favor.npcId == npcId and favor.status == "pending"
            and (record == nil or favor == record)
            and not (NPCCompanion ~= nil and NPCCompanion.isContributed(favor)) then
            if favor.type == "loan_money" then
                local why = self:loanBlockReason(farmId, npcId)
                if why ~= nil then
                    return nil, (why == "open") and "npc_dialog_refused_loan_open" or "npc_dialog_refused_loan_cooldown"
                end
            end
            favor.status = "active"
            favor.startTime = TimeHelper.getGameTimeMs()
            favor.ownerFarmId = farmId
            favor.ownerFarmIdPresent = true
            if self.bumpRecordRevision ~= nil then self:bumpRecordRevision(favor) end
            self:raiseFavorFlash(favor, NPCFavorFlashEvent.KIND.ACCEPTED, 0, favor.description or favor.name or "")
            return favor
        end
    end
    return nil
end

--- Force-generate a favor specifically for a given NPC (used from the dialog).
-- Skips weighted NPC-selection and cooldown checks (player is talking to this NPC directly).
-- @param npc  NPC data table
-- @return favor table if created, nil if no eligible favor types
-- Generates a favor for a specific NPC.
-- playerInitiated: if true, the player offered help — applies personality decline chance,
-- marks the favor, and adds a 15% reward bonus.
-- Returns the created favor, or nil if the NPC already has one, has nothing eligible,
-- or (when playerInitiated) the NPC declines.
function NPCFavorSystem:generateFavorForNPC(npc, playerInitiated, actingFarmId)
    if not npc or not npc.isActive then return nil end
    if self.isFavorLoadReady ~= nil and not self:isFavorLoadReady() then return nil end
    -- RSF-F357: only a unique live durable person can be offered help.
    if self.isPersonActionable ~= nil and not self:isPersonActionable(npc) then return nil end

    -- If this NPC already has any favor (pending or active), don't create another
    for _, favor in ipairs(self.activeFavors) do
        if favor.npcId == npc.id then return nil end
    end

    -- RSF-F148: a structurally resumable recovery record holds this slot.
    if self.isNPCReservedByRecovery ~= nil and self:isNPCReservedByRecovery(npc.id) then
        return nil
    end
    -- NPC-204: so does an open companion job, active or held in Recovery.
    if self.isPersonHeldByContribution ~= nil and self:isPersonHeldByContribution(npc.id) then
        return nil
    end

    -- Personality-based decline when player proactively offers
    if playerInitiated then
        local declineChance = 0
        if npc.personality == "grumpy" then declineChance = 0.35
        elseif npc.personality == "greedy" then declineChance = 0.10
        elseif npc.personality == "generous" then declineChance = 0.05
        end
        if math.random() < declineChance then
            return "declined"  -- sentinel: caller shows personality-flavored refusal
        end
    end

    local available = {}
    for _, favorType in ipairs(self.favorTypes) do
        if self:checkFavorRequirements(npc, favorType, actingFarmId) then
            table.insert(available, favorType)
        end
    end
    if #available == 0 then return nil end

    -- Personality + role weighted selection
    local weights = {}
    local totalWeight = 0
    local categoryBoost = NPCFavorSystem.PERSONALITY_CATEGORY_WEIGHTS[npc.personality] or {}
    local roleBoost = NPCFavorSystem.ROLE_CATEGORY_WEIGHTS[npc.role] or {}
    for _, ft in ipairs(available) do
        local w = 10 - ft.difficulty
        local pBoost = categoryBoost[ft.category]
        if pBoost then w = w * pBoost end
        local rBoost = roleBoost[ft.category]
        if rBoost then w = w * rBoost end
        weights[ft.id] = math.max(0.1, w)
        totalWeight = totalWeight + weights[ft.id]
    end

    local roll = math.random() * totalWeight
    local cum = 0
    local selectedType = available[1]
    for _, ft in ipairs(available) do
        cum = cum + weights[ft.id]
        if roll <= cum then selectedType = ft; break end
    end

    local favor = self:createFavor(npc, selectedType.id)
    if favor then
        if playerInitiated then
            favor.playerInitiated = true
            -- 15% reward bonus for player proactively offering help
            if favor.reward then
                favor.reward.relationship = math.ceil((favor.reward.relationship or 0) * 1.15)
                -- A loan's money is interest at the decided rate; the bonus never raises it.
                if favor.type ~= "loan_money" then
                    favor.reward.money    = math.ceil((favor.reward.money or 0) * 1.15)
                end
            end
        end
        table.insert(self.activeFavors, favor)
        if self.assignRecoveryToken ~= nil then self:assignRecoveryToken(favor) end
        local cooldownDays = (self.npcSystem.settings and self.npcSystem.settings.favorFrequency) or 3
        npc.favorCooldown = cooldownDays * 300
    end
    return favor
end

--- restoreFavor(savedFavor, staging) lives in NPCFavorRecovery.lua (RSF-F148).
-- It classifies a saved row into activeFavors or recoveryFavors, never forces a
-- status, never resolves a default owner, and does its NPC/step work once.


function NPCFavorSystem:getCompletedFavors()
    return self.completedFavors
end

function NPCFavorSystem:getFailedFavors()
    return self.failedFavors
end


function NPCFavorSystem:getFavorById(favorId)
    -- Check active favors
    for _, favor in ipairs(self.activeFavors) do
        if favor.id == favorId then
            return favor
        end
    end
    
    -- Check completed favors
    for _, favor in ipairs(self.completedFavors) do
        if favor.id == favorId then
            return favor
        end
    end
    
    -- Check failed favors
    for _, favor in ipairs(self.failedFavors) do
        if favor.id == favorId then
            return favor
        end
    end
    
    -- Check abandoned favors
    for _, favor in ipairs(self.abandonedFavors) do
        if favor.id == favorId then
            return favor
        end
    end
    
    return nil
end

function NPCFavorSystem:getNPCFromFavor(favorId)
    local favor = self:getFavorById(favorId)
    if not favor then
        return nil
    end

    for _, npc in ipairs(self.npcSystem.activeNPCs) do
        if npc.id == favor.npcId then
            return npc
        end
    end

    return nil
end

function NPCFavorSystem:analyzeEncounterHistory(npc)
    local result = {
        recentInteractionCount = 0,
        giftCount = 0,
        ignoredCount = 0,
        completedFavorCount = 0,
        failedFavorCount = 0,
        averageTone = 0,
        memoryScore = 0,
    }

    if not npc or not npc.encounters or #npc.encounters == 0 then
        return result
    end

    local currentTime = (g_currentMission and g_currentMission.time) or 0
    local sevenDaysMs = 7 * 24 * 60 * 60 * 1000
    local totalTone = 0
    local toneCount = 0
    local weightedScore = 0
    local totalWeight = 0

    for i, enc in ipairs(npc.encounters) do
        local age = currentTime - (enc.time or 0)
        local recencyWeight = 1.0 / i

        if age <= sevenDaysMs then
            result.recentInteractionCount = result.recentInteractionCount + 1
        end

        local encType = enc.type or ""
        if encType == "gift_given" then
            result.giftCount = result.giftCount + 1
        elseif encType == "favor_completed" then
            result.completedFavorCount = result.completedFavorCount + 1
        elseif encType == "favor_failed" then
            result.failedFavorCount = result.failedFavorCount + 1
        elseif encType == "ignored" then
            result.ignoredCount = result.ignoredCount + 1
        end

        local sentiment = enc.sentiment or "neutral"
        local toneValue = 0
        if sentiment == "positive" then
            toneValue = 1
        elseif sentiment == "negative" then
            toneValue = -1
        end
        totalTone = totalTone + toneValue
        toneCount = toneCount + 1

        local contribution = toneValue * recencyWeight
        if encType == "gift_given" or encType == "favor_completed" then
            contribution = contribution + (0.3 * recencyWeight)
        elseif encType == "favor_failed" or encType == "ignored" then
            contribution = contribution - (0.3 * recencyWeight)
        end

        weightedScore = weightedScore + contribution
        totalWeight = totalWeight + recencyWeight
    end

    if toneCount > 0 then
        result.averageTone = totalTone / toneCount
    end

    if totalWeight > 0 then
        local raw = weightedScore / totalWeight
        result.memoryScore = math.max(-1, math.min(1, raw))
    end

    return result
end

--- Fire a context-driven favor request for a specific NPC, biased toward a category.
-- Called by NPCScheduler on severe weather or other world events.
-- @param npc      Target NPC (must be active and not already have a favor)
-- @param context  String hint: "weather_emergency", "missed_delivery", or "equipment_failure"
-- @return favor table or nil
function NPCFavorSystem:triggerContextualFavor(npc, context)
    if not npc or not npc.isActive then return nil end
    if self.isFavorLoadReady ~= nil and not self:isFavorLoadReady() then return nil end
    if not self:canNPCRequestFavor(npc) then return nil end

    -- Category bias by context
    local urgentCategories = {
        weather_emergency  = {"repair", "fieldwork", "animal_care"},
        missed_delivery    = {"delivery", "transport"},
        equipment_failure  = {"repair", "equipment"},
    }
    local biasCategories = urgentCategories[context] or {"repair"}

    -- Build candidate list restricted to biased categories where possible
    local preferred, fallback = {}, {}
    for _, ft in ipairs(self.favorTypes) do
        if self:checkFavorRequirements(npc, ft) then
            local isPreferred = false
            for _, cat in ipairs(biasCategories) do
                if ft.category == cat then isPreferred = true; break end
            end
            if isPreferred then
                table.insert(preferred, ft)
            else
                table.insert(fallback, ft)
            end
        end
    end

    local pool = #preferred > 0 and preferred or fallback
    if #pool == 0 then return nil end

    local selectedType = pool[math.random(#pool)]
    local favor = self:createFavor(npc, selectedType.id)
    if favor then
        favor.isUrgent = true
        favor.urgentContext = context
        table.insert(self.activeFavors, favor)
        local cooldownDays = (self.npcSystem.settings and self.npcSystem.settings.favorFrequency) or 3
        npc.favorCooldown = cooldownDays * 300

        if self.npcSystem.settings and self.npcSystem.settings.debugMode then
            print(string.format("[NPC Favor] Contextual favor '%s' triggered for %s (context: %s)",
                selectedType.id, npc.name, context))
        end
    end
    return favor
end


-- =========================================================
-- [SF-27] NPC SOIL DESIGNATION SURFACE
-- The two read surfaces the soil bridge (SF) pulls through the mission handle.
-- Pull-only, pcall-safe, neutral-absent (nil = not NPC-managed). Derived from
-- each NPC's assignedFarmland. Never persisted; proximity re-derives at load.
-- =========================================================

--- Which NPC (if any) manages a farmland? Derived from the active NPCs' assigned
--- farmland records.
---@param farmlandId number
---@return number|nil npcId
function NPCFavorSystem:getNPCForFarmland(farmlandId)
    local npcs = self.npcSystem and self.npcSystem.activeNPCs
    if not npcs then return nil end
    for _, npc in ipairs(npcs) do
        local af = npc.assignedFarmland
        if af and af.farmlandId == farmlandId then
            return npc.id
        end
    end
    return nil
end

--- Is this farmland designated NPC-managed?
---@param farmlandId number
---@return boolean managed
---@return number|nil npcId
function NPCFavorSystem:isNPCManaged(farmlandId)
    local npcId = self:getNPCForFarmland(farmlandId)
    if npcId then return true, npcId end
    return false, nil
end

--- Who is working this farmland right now (the working-state window)?
---@param farmlandId number
---@return number|nil npcId
function NPCFavorSystem:getWorkingState(farmlandId)
    local npcs = self.npcSystem and self.npcSystem.activeNPCs
    if not npcs then return nil end
    for _, npc in ipairs(npcs) do
        local af = npc.assignedFarmland
        if af and af.farmlandId == farmlandId and npc.isWorking then
            return npc.id
        end
    end
    return nil
end
