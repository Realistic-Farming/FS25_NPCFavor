-- NPC-T2: a neighbour never works, flips or treats a field that holds a contract.
--!load: src/utils/NPCFarmIdentity.lua, src/utils/NPCLandAdmission.lua, src/scripts/NPCTreatment.lua, src/scripts/NPCFavorSystem.lua, src/scripts/NPCFavorLoan.lua, src/scripts/NPCFavorRecovery.lua, src/events/NPCInteractionEvent.lua, src/NPCSystem.lua
--
-- FS25 places field contracts only on parcels with no owner (AbstractFieldMission:validate
-- returns `not field:getHasOwner()`), and MissionManager:updateMissions deletes every
-- offered contract on a field the moment it has an owner. The mod used to admit every
-- unowned parcel and then flipped it to farm 1 for the AI job, which deleted the contract.
--
-- THE ENTRY-POINT BAR: through NPCSystem:admitFarmlandId / admitPosition / findNearestField,
-- NPCSystem:startNPCFieldWorkOwned (the door that flips), reviewLandAdmission (the morning
-- review) and NPCTreatment:breakfastRoll (the treatment roll), against a mock mission manager.
--
-- Groups: A admission by parcel and position, B the flip door, C the morning review keeps
-- the parcel, D the treatment roll, E the field picker, F edge cases.

local A = NPCLandAdmission

FarmlandManager = FarmlandManager or {}
FarmlandManager.NO_OWNER_FARM_ID = 0
FarmlandManager.NOT_BUYABLE_FARM_ID = 255
FarmManager = FarmManager or {}
FarmManager.SPECTATOR_FARM_ID = 0
FarmManager.SINGLEPLAYER_FARM_ID = 1
FarmManager.MAX_FARM_ID = 8
FarmManager.GUIDED_TOUR_FARM_ID = 14
FarmManager.INVALID_FARM_ID = 15

local W = { owners = {}, samples = {}, flips = {}, jobsCreated = 0 }
local function key(x, z) return tostring(x) .. ":" .. tostring(z) end

g_farmlandManager = { localMap = "map" }
g_farmlandManager.getFarmlandIdAtWorldPosition = function(_, x, z) return W.samples[key(x, z)] or 0 end
g_farmlandManager.getFarmlandOwner = function(_, id) return W.owners[id] or 0 end
g_farmlandManager.setLandOwnership = function(_, id, farm)
    W.flips[#W.flips + 1] = { id = id, farm = farm }
    W.owners[id] = farm
    return true
end
g_farmManager = { getFarmById = function(_, id) if id == 1 then return { farmId = 1, players = {}, userIdToPlayer = {}, activeUsers = {} } end return nil end }
g_currentMission = g_currentMission or {}
g_currentMission.getFarmId = function() return 1 end
g_currentMission.aiSystem = {
    getAILimitedReached = function() return false end,
    startJob = function() end,
}
AIJobType = { FIELDWORK = 1, GOTO = 2 }
g_currentMission.aiJobTypeManager = {
    createJob = function()
        W.jobsCreated = W.jobsCreated + 1
        local params = { vehicle = { setVehicle = function() end }, positionAngle = { setPosition = function() end, setAngle = function() end } }
        return { getNamedParameter = function(_, n) return params[n] end, setValues = function() end,
                 validate = function() return true end }
    end,
}

-- The mock mission manager. A mission is { field = { farmland = { id = P } }, status = S }.
local MISSIONS = {}
g_missionManager = { getMissions = function() return MISSIONS end }
-- MissionStatus: CREATED 1, PREPARING 2, RUNNING 3, FINISHED 4, DISMISSED 5.
local function contract(parcel, status)
    MISSIONS[#MISSIONS + 1] = { field = { farmland = { id = parcel } }, status = status or 1,
        getFarmlandId = function() return parcel end }   -- as the engine: a field's id is its parcel id
end
local function nonFieldContract(parcel, status)   -- deadwood, tree transport, rock: no field
    MISSIONS[#MISSIONS + 1] = { farmlandId = parcel, status = status or 1 }
end

W.owners[10] = 0; W.owners[11] = 0; W.owners[12] = 0; W.owners[13] = 1
W.samples[key(100, 100)] = 10
W.samples[key(200, 200)] = 11
W.samples[key(300, 300)] = 12
W.samples[key(400, 400)] = 13

local function newSys()
    local s = setmetatable({}, { __index = NPCSystem })
    s.settings = { debugMode = false }
    s.activeNPCs = {}
    return s
end
local sys = newSys()

-- ===== A: admission =====
T.eq("A1 unowned parcel, no mission at all: ALLOW", (sys:admitFarmlandId(10)), A.ALLOW)
contract(11, 1)   -- CREATED (offered)
local st, why = sys:admitFarmlandId(11)
T.eq("A2 unowned parcel with an offered contract: UNAVAILABLE", st, A.UNAVAILABLE)
T.eq("A3 with the reason MISSION", why, "MISSION")
MISSIONS = {}; contract(11, 3)   -- RUNNING
T.eq("A4 a running contract: UNAVAILABLE", (sys:admitFarmlandId(11)), A.UNAVAILABLE)
MISSIONS = {}; contract(11, 2)   -- PREPARING
T.eq("A5 a preparing contract: UNAVAILABLE", (sys:admitFarmlandId(11)), A.UNAVAILABLE)
MISSIONS = {}; contract(11, 4)   -- FINISHED, never dismissed
T.eq("A5b a FINISHED contract no longer holds the parcel (the engine never deletes it)", (sys:admitFarmlandId(11)), A.ALLOW)
MISSIONS = {}; contract(11, 5)
T.eq("A5c a DISMISSED contract does not hold it", (sys:admitFarmlandId(11)), A.ALLOW)
MISSIONS = {}; nonFieldContract(11, 1)
T.eq("A5d a deadwood or rock contract (mission.farmlandId, no field) holds the parcel", (sys:admitFarmlandId(11)), A.UNAVAILABLE)
MISSIONS = {}; nonFieldContract(11, 4)
T.eq("A5e and a finished one does not", (sys:admitFarmlandId(11)), A.ALLOW)
MISSIONS = {}; contract(11, 1)
T.eq("A6 the same by world position", (sys:admitPosition(200, 200)), A.UNAVAILABLE)
T.eq("A7 a contract on another parcel does not block parcel 10", (sys:admitFarmlandId(10)), A.ALLOW)
MISSIONS = { { status = 1 }, { status = 1, field = nil } }   -- transport missions, no field
T.eq("A8 a mission with no field is ignored", (sys:admitFarmlandId(11)), A.ALLOW)
MISSIONS = {}; contract(13, 1)
T.eq("A9 the farmer's own parcel stays DENY_PLAYER", (sys:admitFarmlandId(13)), A.DENY_PLAYER)
MISSIONS = {}; contract(10, 1); contract(12, 1); contract(11, 1)
T.eq("A9b the contract is found behind other contracts (the last of three)", (sys:admitFarmlandId(11)), A.UNAVAILABLE)
MISSIONS = {}; contract(11, 1)
T.eq("A10 a contract on parcel 11 does not hold parcel 12", (sys:admitFarmlandId(12)), A.ALLOW)
MISSIONS = {}
T.eq("A11 the refusal ends when the contract is gone", (sys:admitFarmlandId(11)), A.ALLOW)
local saved = g_missionManager
g_missionManager = nil
T.eq("A12 no mission manager (nil): ALLOW", (sys:admitFarmlandId(11)), A.ALLOW)
g_missionManager = { getMissions = function() error("boom") end }
T.eq("A13 a failing mission manager reads as no contract", (sys:admitFarmlandId(11)), A.ALLOW)
g_missionManager = { getMissions = function() return nil end }
T.eq("A14 a nil mission list reads as no contract", (sys:admitFarmlandId(11)), A.ALLOW)
g_missionManager = saved

-- ===== B: the flip door =====
local function workNPC(x, z, parcel)
    return { id = 1, name = "Otto", jobRole = "till",
        realTractor = { isNPCVehicle = true, getCanStartFieldWork = function() return true end },
        assignedField = { farmlandId = parcel, id = parcel, center = { x = x, y = 0, z = z } } }
end
MISSIONS = {}; contract(11, 1)
W.flips, W.jobsCreated = {}, 0
local npcB = workNPC(200, 200, 11)
local startedB = sys:startNPCFieldWorkOwned(npcB)
T.eq("B1 a parcel with an offered contract starts no job", startedB, false)
T.eq("B2 and the parcel is never flipped (no setLandOwnership call)", #W.flips, 0)
T.eq("B3 and no AI job was created", W.jobsCreated, 0)
T.eq("B4 the parcel keeps its owner (nobody)", W.owners[11], 0)
MISSIONS = {}
W.flips = {}
local npcB2 = workNPC(200, 200, 11)
T.ok("B5 the same field with no contract still starts the job", sys:startNPCFieldWorkOwned(npcB2))
T.eq("B6 and flips it as before (this step does not change the flip)", #W.flips, 1)
W.owners[11] = 0; sys._ownershipFlips = {}

-- ===== C: the morning review =====
local function holder()
    return { id = 2, name = "Ida", isActive = true, farmName = "Smith Farm",
        assignedFarmland = { farmlandId = 11, name = "F" },
        assignedFields = { { fieldId = 1, farmlandId = 11, id = 11, center = { x = 200, y = 0, z = 200 } } },
        assignedField = { farmlandId = 11, id = 11, center = { x = 200, y = 0, z = 200 } } }
end
MISSIONS = {}; contract(11, 1)
local npcC = holder()
T.eq("C1 the review clears nothing for a contract", sys:reviewLandAdmission(npcC), 0)
T.ok("C2 the parcel stays assigned", npcC.assignedFarmland ~= nil and #npcC.assignedFields == 1)
T.eq("C3 and so does the farm name", npcC.farmName, "Smith Farm")
MISSIONS = {}
T.ok("C4 once the contract is gone the neighbour works it again",
    sys:startNPCFieldWorkOwned(workNPC(200, 200, 11)))
W.owners[11] = 0; sys._ownershipFlips = {}
W.owners[11] = 1   -- the farmer buys it
local npcC2 = holder()
T.eq("C5 a real denial (the farmer bought it) is still cleared", sys:reviewLandAdmission(npcC2), 1)
W.owners[11] = 0

-- ===== D: the treatment roll =====
NPCTreatment.ENABLED = true
local rolled = 0
NPCTreatment.rollTreatToday = function() rolled = rolled + 1; return true, "AZOXYSTROBIN" end
local function rollFor(npc)
    sys.activeNPCs = { npc }
    npc._pendingTreat = nil
    NPCTreatment:breakfastRoll(sys)
    return npc._pendingTreat
end
MISSIONS = {}; contract(11, 1)
rolled = 0
T.eq("D1 no treatment is queued on a parcel under a contract", rollFor(holder()), nil)
T.eq("D2 and the roll was not even asked", rolled, 0)
MISSIONS = {}
T.ok("D3 with no contract the roll runs and queues", rollFor(holder()) ~= nil)

-- a treatment queued before a contract appears is re-checked when it runs
local applied = 0
g_currentMission.soilFertilityManager = { soilSystem = { applyNamedFungicide = function(_, _, _, _)
    applied = applied + 1; return true end } }
local npcRun = holder()
npcRun._pendingTreat = { fieldId = 11, chemId = "AZOXYSTROBIN" }
MISSIONS = {}; contract(11, 1)
T.eq("D4 a treatment queued before a contract appeared is refused when it runs",
    NPCTreatment:runPendingTreatment(npcRun, sys), false)
T.eq("D5 and nothing was applied", applied, 0)
MISSIONS = {}
npcRun._pendingTreat = { fieldId = 11, chemId = "AZOXYSTROBIN" }
T.ok("D6 with no contract the queued treatment runs", NPCTreatment:runPendingTreatment(npcRun, sys))
T.eq("D7 applied once", applied, 1)
g_currentMission.soilFertilityManager = nil

-- ===== E: the field picker =====
g_fieldManager = { fields = {
    { posX = 200, posZ = 200, farmland = { id = 11 } },
    { posX = 100, posZ = 100, farmland = { id = 10 } },
} }
MISSIONS = {}; contract(11, 1)
local pick = sys:findNearestField(200, 200, 1)
T.ok("E1 the picker skips the contract field and takes the other", pick ~= nil and pick.farmlandId == 10)
MISSIONS = {}
pick = sys:findNearestField(200, 200, 1)
T.ok("E2 with no contract the nearest field is taken", pick ~= nil and pick.farmlandId == 11)

-- ===== F: synthetic records are not parcel claims =====
MISSIONS = {}; contract(11, 1)
T.eq("F1 a synthetic record on that ground is still judged by position only",
    sys:admitFieldRecord({ isSynthetic = true, id = 0, center = { x = 200, y = 0, z = 200 } }), A.ALLOW)

-- ===== G: the producer (assignFarmlands runs once a session and never gives a parcel back) =====
MISSIONS = {}; contract(11, 1)
g_fieldManager = { fields = {} }
g_farmlandManager.getFarmlands = function() return { { id = 11, posX = 5, posZ = 5 } } end
local farmer = { id = 77, name = "Gus", role = "farmer", isActive = true, homePosition = { x = 6, y = 0, z = 6 } }
sys.activeNPCs = { farmer }
sys:assignFarmlands()
T.ok("G1 a parcel under a contract at load is still assigned to the neighbour (for the session)",
    farmer.assignedFarmland ~= nil and farmer.assignedFarmland.farmlandId == 11)
g_farmlandManager.getFarmlands = nil

T.summary()
