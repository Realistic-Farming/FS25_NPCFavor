-- NPC-TR1: a paused favour that is resumed cannot be completed with no step done, and a loan that was never lent is never repaid.
-- Entry: the real pauseWorkForPerson, then serverRecoveryCommand RESUME and COMPLETE as the
-- F6 dialog sends them. Money is read from addMoney. Fails on development (state rows).
--!load: src/utils/NPCFarmIdentity.lua, src/scripts/NPCPersonRoster.lua, src/scripts/NPCFavorSystem.lua, src/scripts/NPCFavorLoan.lua, src/scripts/NPCFavorRecovery.lua, src/events/NPCFavorFlashEvent.lua, src/scripts/NPCFavorFlash.lua, src/events/NPCInteractionEvent.lua, src/NPCSystem.lua, src/scripts/NPCPersonDialog.lua, src/integrations/NPCStateLedgerBridge.lua

TimeHelper = {getGameTimeMs = function() return 1000 end}
VectorHelper = VectorHelper or {distance2D = function(x1, z1, x2, z2) local dx, dz = x1 - x2, z1 - z2 return math.sqrt(dx * dx + dz * dz) end}
g_currentMission = {time = 1000, player = {farmId = 1}}
FarmManager = FarmManager or {SPECTATOR_FARM_ID = 0, SINGLEPLAYER_FARM_ID = 1, MAX_FARM_ID = 8,
    GUIDED_TOUR_FARM_ID = 14, INVALID_FARM_ID = 15}
FarmManager.MAX_FARM_ID = FarmManager.MAX_FARM_ID or 8
FarmManager.GUIDED_TOUR_FARM_ID = FarmManager.GUIDED_TOUR_FARM_ID or 14
FarmManager.INVALID_FARM_ID = FarmManager.INVALID_FARM_ID or 15
local LIVE_FARMS = {[1] = {farmId = 1, name = "Farm 1", showInFarmScreen = true, isSpectator = false},
                    [3] = {farmId = 3, name = "Farm 3", showInFarmScreen = true, isSpectator = false}}
g_farmManager = {
    getFarmById = function(_, id) return LIVE_FARMS[id] end,
    getFarms = function(_) return {LIVE_FARMS[1], LIVE_FARMS[3]} end,
}
local moneyCalls = {}
g_currentMission.addMoney = function(_, amount, farmId) moneyCalls[#moneyCalls + 1] = {amount = amount, farmId = farmId} end
g_currentMission.getFarmId = function(_, connection) return connection and connection.__farmId or 1 end
MoneyType = MoneyType or { OTHER = 3 }
g_server = {}

local npcs = {{id = 11, name = "NPC11", homePosition = {x = 0, y = 0, z = 0}, isActive = true,
    favorCooldown = 0, relationship = 60, personality = "friendly"}}
local rel = {updateRelationship = function() end}
local sys = NPCFavorSystem.new({activeNPCs = npcs, settings = {enableFavors = false, debugMode = false},
    relationshipManager = rel, playerPosition = {x = 0, y = 0, z = 0}, playerPositionValid = true})
sys.generateFavorSteps = function() return {{id = 1, description = "Step", completed = false, location = {x = 0, y = 0, z = 0}}} end
sys:installEmptyFavorSnapshot()


local function newLoan(deducted, step1Done, extra)
    local favorId = sys:allocateFavorId()
    local f = {id = favorId, npcId = 11, npcName = "NPC11", type = "loan_money", personRefKind = "durable",
        description = "Loan", status = "active", progress = 0, timeRemaining = 60000, expirationGameTime = 61000,
        ownerFarmId = 3, ownerFarmIdPresent = true,
        rewardPaid = false, rewardPaidPresent = true, repaymentCollected = false, repaymentCollectedPresent = true,
        loanAmountPresent = true, loanAmountDeductedPresent = true,
        reward = {relationship = 25, money = 1500, xp = 0}, penalty = {relationship = -25},
        taskData = {loanAmount = 5000, loanAmountDeducted = deducted, loanHandoverTime = 0, loanDueTime = 1000},
        steps = {{id = 1, description = "Hand over", completed = step1Done, location = {x = 900, y = 0, z = 900}},
                 {id = 2, description = "Collect", completed = false, isLoanRepayStep = true, location = {x = 900, y = 0, z = 900}}},
        recordRevision = 0}
    for k, v in pairs(extra or {}) do f[k] = v end
    table.insert(sys.activeFavors, f)
    return f
end

local owner = {connectionId = "user:c", farmId = 3, isMaster = false}
local rid = 0
local function cmd(favor, op)
    rid = rid + 1
    local view = sys:serverRecoveryView(owner, tostring(rid), "")
    rid = rid + 1
    return sys:serverRecoveryCommand(owner, {requestId = tostring(rid), collectionRevision = view.collectionRevision,
        recordRevision = tostring(favor.recordRevision or 0), token = tostring(favor.recoveryToken),
        op = op, targetFarmId = nil, originatingViewRequestId = tostring(rid - 1)})
end
local function credited()
    local total = 0
    for _, m in ipairs(moneyCalls) do total = total + m.amount end
    moneyCalls = {}
    return total
end
local function pauseAndResume(f)
    sys:pauseWorkForPerson(11)
    return cmd(f, NPCFavorRecovery.OP_RESUME)
end

-- A. Pause, resume, complete at once: nothing done, nothing paid.
local loan = newLoan(false, false)
T.eq("TR1 A1: the person going waiting pauses her accepted loan", sys:pauseWorkForPerson(11), 1)
T.eq("TR1 A2: paused as neighbour_unavailable and resumable", loan.recoveryReason .. "/" .. tostring(loan.resumable), "neighbour_unavailable/true")
T.eq("TR1 A3: owner RESUME succeeds", cmd(loan, NPCFavorRecovery.OP_RESUME).result, NPCFavorRecovery.RESULT_OK)
T.eq("TR1 A4: resume of work with known steps does not stamp it legacy", loan.recoveredFromLegacy, false)
moneyCalls = {}
local done = cmd(loan, NPCFavorRecovery.OP_COMPLETE)
T.ok("TR1 A5: Complete with no step done is not accepted", done == nil or done.result ~= NPCFavorRecovery.RESULT_OK)
T.eq("TR1 A6: no money moved", credited(), 0)
T.eq("TR1 A7: the favour is still open", loan.status, "active")
T.eq("TR1 A8: no step was marked done by the refusal", loan.steps[1].completed or loan.steps[2].completed, false)

-- B. A record that is legacy (any way it got the flag) with steps open is refused too.
local legacy = newLoan(false, false, {recoveredFromLegacy = true, recoveryToken = nil})
sys:assignRecoveryToken(legacy)
moneyCalls = {}
local r = cmd(legacy, NPCFavorRecovery.OP_COMPLETE)
T.ok("TR1 B1: legacy Complete with steps open is refused", r ~= nil and r.result == NPCFavorRecovery.RESULT_REFUSED)
T.eq("TR1 B2: legacy refusal moved no money", credited(), 0)
T.eq("TR1 B3: legacy refusal leaves the favour open", legacy.status, "active")

-- C. The work really done: loan debited, first step done, repay step open: completes and pays principal + reward once.
local honest = newLoan(true, true, {recoveredFromLegacy = true})
sys:assignRecoveryToken(honest)
moneyCalls = {}
local ok = cmd(honest, NPCFavorRecovery.OP_COMPLETE)
T.eq("TR1 C1: Complete with the work done succeeds", ok and ok.result, NPCFavorRecovery.RESULT_OK)
T.eq("TR1 C2: a lent loan is repaid once with the reward", credited(), 5000 + 1500)
T.eq("TR1 C3: repayment is marked collected", honest.repaymentCollected, true)
T.eq("TR1 C4: the open repay step is marked done by the completion", honest.steps[2].completed, true)

-- D. An old save: a legacy row with no step list still completes.
local old = newLoan(true, true, {recoveredFromLegacy = true, steps = false})
old.steps = nil
sys:assignRecoveryToken(old)
moneyCalls = {}
local oldOk = cmd(old, NPCFavorRecovery.OP_COMPLETE)
T.eq("TR1 D1: an old legacy row with no steps still completes", oldOk and oldOk.result, NPCFavorRecovery.RESULT_OK)
T.eq("TR1 D2: it pays principal and reward (loan was debited)", credited(), 6500)

-- E. Loan never debited: completion never pays the principal back.
local never = newLoan(false, true, {recoveredFromLegacy = true})
never.steps[2].completed = false
sys:assignRecoveryToken(never)
moneyCalls = {}
local nOk = cmd(never, NPCFavorRecovery.OP_COMPLETE)
T.eq("TR1 E1: the step check passes (repay step open, prior done)", nOk and nOk.result, NPCFavorRecovery.RESULT_OK)
T.eq("TR1 E2: nothing is paid for a loan never lent (no principal, no interest; #149)", credited(), 0)
T.eq("TR1 E3: repayment stays uncollected", never.repaymentCollected, false)

-- F. No loan debit fact at all (nil taskData flag): no principal.
local nofact = newLoan(nil, true, {recoveredFromLegacy = true})
nofact.taskData.loanAmountDeducted = nil
sys:assignRecoveryToken(nofact)
moneyCalls = {}
sys:completeFavor(nofact.id)
T.eq("TR1 F1: unknown debit state repays nothing and pays no interest (#149)", credited(), 0)

-- G. Old-save rows whose acceptance is unknown stay on the legacy path.
local unknown = newLoan(true, false, {status = "active"})
sys:pauseWorkForPerson(11)
unknown.recoveryReason = NPCFavorRecovery.REASON_LEGACY_ACCEPTANCE_UNKNOWN
unknown.resumable = true
T.eq("TR1 G1: resume of a legacy_acceptance_unknown row", cmd(unknown, NPCFavorRecovery.OP_RESUME).result, NPCFavorRecovery.RESULT_OK)
T.eq("TR1 G2: it keeps the legacy mark", unknown.recoveredFromLegacy, true)

-- H. A paused row with no step list cannot prove its steps: it keeps the legacy path.
local bare = newLoan(true, true)
bare.steps = nil
sys:pauseWorkForPerson(11)
T.eq("TR1 H1: resume of a row with no step list", cmd(bare, NPCFavorRecovery.OP_RESUME).result, NPCFavorRecovery.RESULT_OK)
T.eq("TR1 H2: it keeps the legacy mark", bare.recoveredFromLegacy, true)

-- I. A row handed to another farm (the first owner is gone) keeps the legacy path.
local moved = newLoan(true, true)
sys:pauseWorkForPerson(11)
T.eq("TR1 I1: the paused row remembers its first owner", moved.originalOwnerFarmId, 3)
T.eq("TR1 I2: it resumes for a different farm", sys:resumeRecoveryRecord(moved, 1), true)
T.eq("TR1 I3: a changed owner keeps the legacy mark", moved.recoveredFromLegacy, true)

-- J. Every step already done (saved before the final write): Complete still finishes it.
local finished = newLoan(true, true, {recoveredFromLegacy = true})
finished.steps[2].completed = true
sys:assignRecoveryToken(finished)
moneyCalls = {}
local fOk = cmd(finished, NPCFavorRecovery.OP_COMPLETE)
T.eq("TR1 J1: a row with every step done completes", fOk and fOk.result, NPCFavorRecovery.RESULT_OK)
T.eq("TR1 J2: it pays principal and reward", credited(), 6500)

-- K. A paused row with no recorded first owner is not trusted as ordinary work.
local anon = newLoan(true, true)
sys:pauseWorkForPerson(11)
anon.originalOwnerFarmId = nil
T.eq("TR1 K1: resume of a row with no first owner", sys:resumeRecoveryRecord(anon, 3), true)
T.eq("TR1 K2: it keeps the legacy mark", anon.recoveredFromLegacy, true)
