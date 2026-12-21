-- NPC Favor: a save written during a field job must not keep the borrowed owner.
--!load: src/utils/NPCFarmIdentity.lua, src/utils/NPCLandAdmission.lua, src/scripts/NPCFavorSystem.lua, src/scripts/NPCFavorLoan.lua, src/scripts/NPCFavorRecovery.lua, src/events/NPCInteractionEvent.lua, src/NPCSystem.lua
--
-- The base game writes the farmland file inside FSCareerMissionInfo:saveToXMLFile
-- (FSCareerMissionInfo.lua:364, FarmlandManager:saveToXMLFile writes
-- farmlandMapping). This mod's save function is appended to that one and so runs
-- after the file is written. The bar models the base writer as a function that
-- copies farmlandMapping at the moment it is called (the "file"), and goes through
-- the mod's own flip (NPCSystem:_flipFarmlandOwnership) and restore
-- (restoreAllOwnershipFlips, saveToXMLFile) and the hook function main.lua installs
-- (writeFarmlandWithOriginalOwners). Not proved here: the real file on disk (the
-- in-game test reads it) and the main.lua hook wiring.

FarmlandManager = FarmlandManager or {}
FarmlandManager.NO_OWNER_FARM_ID = 0
FarmlandManager.NOT_BUYABLE_FARM_ID = 255
FarmManager = FarmManager or {}
FarmManager.SINGLEPLAYER_FARM_ID = 1

local published = 0
local fm = { farmlandMapping = { [10] = 0, [11] = 3, [12] = 1 } }
function fm:getFarmlandOwner(id) return self.farmlandMapping[id] or 0 end
function fm:setLandOwnership(id, farmId)
    self.farmlandMapping[id] = farmId
    published = published + 1
    return true
end
g_farmlandManager = fm

-- The base writer: the "file" is a copy of the mapping at the moment of the call.
local file, fileName
local function baseSave(self, name)
    fileName = name
    file = {}
    for k, v in pairs(self.farmlandMapping) do file[k] = v end
    return true
end

local function newSys()
    local s = setmetatable({}, { __index = NPCSystem })
    s.settings = { debugMode = false }
    s.activeNPCs = {}
    return s
end

local sys = newSys()
T.ok("A0 the flip is a real change of the live owner", sys:_flipFarmlandOwnership(10, 1) and fm:getFarmlandOwner(10) == 1)
T.ok("A1 a second flip on another parcel (owned by farm 3)", sys:_flipFarmlandOwnership(11, 1) and fm:getFarmlandOwner(11) == 1)
local before = published

local rv = sys:writeFarmlandWithOriginalOwners(fm, baseSave, "farmland.xml")
T.eq("B1 the written file holds the original owner of a free parcel", file[10], 0)
T.eq("B2 the written file holds the original owner of a parcel owned by another farm", file[11], 3)
T.eq("B3 a parcel that was never flipped is written as it is", file[12], 1)
T.eq("B4 the base return value is passed on", rv, true)
T.eq("B4b the file name argument reaches the base write", fileName, "farmland.xml")
T.eq("B5 the live owner is the borrowed one again after the write (the job keeps running)", fm:getFarmlandOwner(10), 1)
T.eq("B6 and for the second parcel", fm:getFarmlandOwner(11), 1)
T.eq("B7 the flip record is untouched, so the job end still restores", sys._ownershipFlips[10], 0)
T.eq("B8 no ownership message was published by the write", published, before)

-- The job ends after the save: the restore still returns the original owner.
sys:_restoreFarmlandOwnership(10)
sys:_restoreFarmlandOwnership(11)
T.eq("C1 job end restores the free parcel", fm:getFarmlandOwner(10), 0)
T.eq("C2 job end restores the parcel of the other farm", fm:getFarmlandOwner(11), 3)

-- The real save sequence: base writer (through the hook function) first, then this mod's
-- own appended save function. The appended one must not take the borrowed farm from a
-- job that is still running, and must not change the file that was already written.
local seqSys = newSys()
seqSys:_flipFarmlandOwnership(10, 1)
file = nil
seqSys:writeFarmlandWithOriginalOwners(fm, baseSave, "farmland.xml")
local seqFile10 = file[10]
seqSys:saveToXMLFile({})
T.eq("B9 the file written in the real save order holds the original owner", seqFile10, 0)
T.eq("B10 the appended save function leaves the running job its borrowed farm", fm:getFarmlandOwner(10), 1)
T.eq("B11 and keeps the flip record for the job end", seqSys._ownershipFlips[10], 0)
seqSys:_restoreFarmlandOwnership(10)
T.eq("B12 the job end restores the owner", fm:getFarmlandOwner(10), 0)

-- No flips: the base write is called and nothing is changed.
file = nil
sys:writeFarmlandWithOriginalOwners(fm, baseSave, "x")
T.eq("D1 with no flip the write is the plain base write", file[11], 3)

-- A write that raises: the borrowed owners are put back and the error is not swallowed.
sys:_flipFarmlandOwnership(10, 1)
local ok, err = pcall(sys.writeFarmlandWithOriginalOwners, sys, fm, function() error("disk full", 0) end, "x")
T.ok("E1 the error of the base write is raised", not ok and err == "disk full")
T.eq("E2 and the borrowed owner is back", fm:getFarmlandOwner(10), 1)
sys:_restoreFarmlandOwnership(10)

-- Several flips, one nil mapping entry (a parcel the manager has not mapped): no error.
local sys2 = newSys()
sys2._ownershipFlips = { [99] = 0 }
local ok2 = pcall(sys2.writeFarmlandWithOriginalOwners, sys2, fm, baseSave, "x")
T.ok("F1 a flip row for a parcel with no mapping entry does not raise", ok2)
T.ok("F2 and leaves the table without that entry", fm.farmlandMapping[99] == nil)

-- The old order, as the mod shipped it: write first, restore after. This is the bug.
local sys3 = newSys()
sys3:_flipFarmlandOwnership(10, 1)
baseSave(fm, "x")
local writtenOld = file[10]
sys3:restoreAllOwnershipFlips()
T.eq("G1 DIFFERENCE: written first and restored after, the file holds the borrowed owner", writtenOld, 1)
T.eq("G2 while memory is restored", fm:getFarmlandOwner(10), 0)

T.summary()
