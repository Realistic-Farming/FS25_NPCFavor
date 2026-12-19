-- =========================================================
-- FS25 NPC Favor Mod - Favor recovery (RSF-F148)
-- =========================================================
-- Extends NPCFavorSystem with the second lifecycle collection
-- (recoveryFavors), the one-status record contract, the load-once seam,
-- the farm-identity orphaning transition, session selection tokens and the
-- server-validated recovery view and command.
--
-- A favour belongs to the farm that accepted it, and only to that farm.
-- An unanswered request stays unanswered across a reload. A record whose
-- meaning an old save cannot establish is paused, kept, and shown; it is
-- never quietly attached to a farm, and no money moves until a person
-- explicitly resumes it.
--
-- Loaded directly after NPCFavorSystem.lua; every function here is a method
-- on NPCFavorSystem or a helper in the NPCFavorRecovery namespace.
-- =========================================================

NPCFavorRecovery = NPCFavorRecovery or {}

NPCFavorRecovery.SCHEMA = 1
NPCFavorRecovery.STATUS_PAUSED = "paused_recovery"
NPCFavorRecovery.PAGE_SIZE = 20

-- The four persisted recovery reason tokens. Saved ASCII, never UI copy.
NPCFavorRecovery.REASON_LEGACY_ACCEPTANCE_UNKNOWN = "legacy_acceptance_unknown"
NPCFavorRecovery.REASON_OWNER_UNRESOLVED          = "owner_unresolved"
NPCFavorRecovery.REASON_INVALID_RECORD            = "invalid_record"
NPCFavorRecovery.REASON_OWNER_FARM_DELETED        = "owner_farm_deleted"
-- RSF-F357: two more. New durable work whose person is saved but not live
-- waits (its owning farm may resume it once she is); a row that cannot be
-- linked to the same person is unproven evidence, inspect-only permanently.
NPCFavorRecovery.REASON_NEIGHBOUR_UNAVAILABLE     = "neighbour_unavailable"
NPCFavorRecovery.REASON_PERSON_UNPROVEN           = "person_unproven"

-- RSF-F357: the mark a favour saves beside npcId once its person is a durable
-- number. Missing, malformed or unsupported marks read as unproven.
NPCFavorRecovery.REF_DURABLE = "durable"

NPCFavorRecovery.KNOWN_REASONS = {
    legacy_acceptance_unknown = true,
    owner_unresolved = true,
    invalid_record = true,
    owner_farm_deleted = true,
    neighbour_unavailable = true,
    person_unproven = true,
}

-- Only an orphaned row may be assigned to a new farm by a verified host or
-- administrator. Every other reason, and every unknown token, is inspect-only.
NPCFavorRecovery.ASSIGNABLE_REASONS = {
    owner_farm_deleted = true,
}

NPCFavorRecovery.OP_RESUME            = 1
NPCFavorRecovery.OP_ASSIGN_AND_RESUME = 2
NPCFavorRecovery.OP_COMPLETE          = 3
NPCFavorRecovery.OP_ABANDON           = 4
-- NPC-204 3.8: the owning farm's no-fault exit from held companion work.
-- Never an alias of OP_ABANDON. The command event's whitelist reads OP_MAX.
NPCFavorRecovery.OP_LET_GO            = 5
NPCFavorRecovery.OP_MIN = 1
NPCFavorRecovery.OP_MAX = 5

NPCFavorRecovery.RESULT_OK               = 1
NPCFavorRecovery.RESULT_REFUSED          = 2
NPCFavorRecovery.RESULT_NO_LONGER_PAUSED = 3
NPCFavorRecovery.RESULT_UNAVAILABLE      = 4

NPCFavorRecovery.LOAD_WAITING  = "WAITING"
NPCFavorRecovery.LOAD_APPLYING = "APPLYING"
NPCFavorRecovery.LOAD_READY    = "READY"
NPCFavorRecovery.LOAD_FAILED   = "FAILED"

-- Why a load is FAILED. A refused record (unsupported schema) means the
-- delivered table was read in full and only the favor blocks are untrusted;
-- an abort (a throw while loading or applying) means the apply stopped at an
-- unknown point, so nothing reconstructed from the delivery is trusted.
NPCFavorRecovery.FAIL_ORIGIN_RECORD = "record"
NPCFavorRecovery.FAIL_ORIGIN_ABORT  = "abort"

local ACTIVE_STATUS = { active = true, in_progress = true }
local TERMINAL_STATUS = { completed = true, failed = true, abandoned = true }

local function isFiniteNumber(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function knownBool(value, present)
    return present == true and type(value) == "boolean"
end

local function removeIdentity(list, record)
    for i, candidate in ipairs(list) do
        if candidate == record then
            table.remove(list, i)
            return true
        end
    end
    return false
end

local function nowMs()
    if TimeHelper ~= nil and TimeHelper.getGameTimeMs ~= nil then
        return TimeHelper.getGameTimeMs()
    end
    return (g_currentMission and g_currentMission.time) or 0
end

-- =========================================================
-- State owned by the favor system
-- =========================================================

function NPCFavorSystem:initRecoveryState()
    self.recoveryFavors = {}
    self._favorLoadState = NPCFavorRecovery.LOAD_WAITING
    self._favorLoadFailOrigin = nil
    self._loadStaging = nil
    self._ledgerOriginalState = nil
    self._nextFavorId = 1
    self._recoveryTokens = { byToken = {}, next = 1 }
    self._recoveryCollectionRevision = 0
    self._recoveryRequests = {}
    self._recoveryRequestOrder = {}
    self._recoveryRequestSeq = 0
    self._recoveryViews = {}
    self._recoveryCounterExhausted = false
end

--- Private monotonic favor id allocator. Initialised above the largest saved
--- id at the selected initial load; never reset by a repeated startup call.
function NPCFavorSystem:allocateFavorId()
    local id = self._nextFavorId or 1
    self._nextFavorId = id + 1
    return id
end

function NPCFavorSystem:noteAssignedFavorId(id)
    if NPCFarmIdentity.isInteger(id) and id >= (self._nextFavorId or 1) then
        self._nextFavorId = id + 1
    end
end

--- NPCFavor #149: the loan cooldowns as a saveable list of whole-ms end times.
function NPCFavorSystem:exportLoanCooldowns()
    local list = {}
    local now = nowMs()
    for key, untilTime in pairs(self.loanCooldowns or {}) do
        local farmId, npcId = tostring(key):match("^(%d+):(%d+)$")
        if farmId ~= nil and isFiniteNumber(untilTime) and untilTime > now then
            list[#list + 1] = { farmId = tonumber(farmId), npcId = tonumber(npcId), untilTime = math.floor(untilTime) }
        end
    end
    table.sort(list, function(a, b)
        if a.farmId ~= b.farmId then return a.farmId < b.farmId end
        return a.npcId < b.npcId
    end)
    return list
end

function NPCFavorSystem:importLoanCooldowns(list)
    self.loanCooldowns = {}
    if type(list) ~= "table" then return end
    for _, e in ipairs(list) do
        if type(e) == "table" and isFiniteNumber(e.farmId) and isFiniteNumber(e.npcId) and isFiniteNumber(e.untilTime) then
            self.loanCooldowns[NPCFavorSystem.loanCooldownKey(e.farmId, e.npcId)] = e.untilTime
        end
    end
end

function NPCFavorSystem:getFavorTypeById(typeId)
    if typeId == nil then return nil end
    for _, ft in ipairs(self.favorTypes or {}) do
        if ft.id == typeId then return ft end
    end
    return nil
end

function NPCFavorSystem:getRecoveryFavors()
    return self.recoveryFavors or {}
end

-- =========================================================
-- Record facts
-- =========================================================

--- Type-sensitive required payment facts. A loan needs a known finite
--- positive amount and known booleans for the debit and the repayment; every
--- row needs a known rewardPaid boolean. Presence and value must agree.
function NPCFavorRecovery.paymentFactsKnown(favor)
    if type(favor) ~= "table" then return false end
    if not knownBool(favor.rewardPaid, favor.rewardPaidPresent) then return false end
    if favor.type == "loan_money" then
        if not knownBool(favor.repaymentCollected, favor.repaymentCollectedPresent) then return false end
        local td = favor.taskData or {}
        local amount = td.loanAmount
        if favor.loanAmountPresent ~= true or not isFiniteNumber(amount) or amount <= 0 then
            return false
        end
        if not knownBool(td.loanAmountDeducted, favor.loanAmountDeductedPresent) then return false end
    end
    return true
end

function NPCFavorRecovery.isPaused(favor)
    return type(favor) == "table" and favor.status == NPCFavorRecovery.STATUS_PAUSED
end

--- True when the record's neighbour is the unique retained person of that
--- number AND is live. By number only (RSF-F357): a name is never a witness.
function NPCFavorSystem:favorNPCExists(favor)
    if type(favor) ~= "table" then return false end
    local npc = self:resolveRestoredNPC({ npcId = favor.npcId })
    return npc ~= nil and npc.live ~= false and npc.isActive ~= false
end


--- True when a paused row is structurally actionable: its neighbour and type
--- resolve, its time is known, its required payment facts are complete, and
--- it has a route back (known-owner resume or administrative assignment). The
--- reservation test uses this and never the resumable flag alone.
function NPCFavorSystem:isRecoveryRecordActionable(favor)
    if not NPCFavorRecovery.isPaused(favor) then return false end
    -- RSF-F357: a row that could not be linked to the same person never acts.
    if favor.personUnproven == true then return false end
    if self:getFavorTypeById(favor.type) == nil then return false end
    if favor.timeRemainingRaw ~= nil or not isFiniteNumber(favor.timeRemaining) then return false end
    if not self:favorNPCExists(favor) then return false end
    if not NPCFavorRecovery.paymentFactsKnown(favor) then return false end
    if NPCFavorRecovery.ASSIGNABLE_REASONS[favor.recoveryReason] == true then
        -- Assignment is only a route back while no valid owner exists.
        return not NPCFarmIdentity.isOrdinaryFarmId(favor.ownerFarmId)
    end
    if favor.resumable == true and NPCFavorRecovery.KNOWN_REASONS[favor.recoveryReason] == true
        and favor.recoveryReason ~= NPCFavorRecovery.REASON_INVALID_RECORD
        and favor.recoveryReason ~= NPCFavorRecovery.REASON_OWNER_UNRESOLVED then
        return true
    end
    return false
end

function NPCFavorSystem:isRecoveryRecordInspectOnly(favor)
    return NPCFavorRecovery.isPaused(favor) and not self:isRecoveryRecordActionable(favor)
end

--- Reason a paused row cannot be acted on, as a localisation key, or nil.
function NPCFavorSystem:getRecoveryUnavailableKey(favor)
    if not NPCFavorRecovery.isPaused(favor) then return nil end
    if favor.personUnproven == true then return "npc_recovery_unavail_person" end
    if self:getFavorTypeById(favor.type) == nil then return "npc_recovery_unavail_type" end
    if favor.timeRemainingRaw ~= nil or not isFiniteNumber(favor.timeRemaining) then return "npc_recovery_unavail_time" end
    if not self:favorNPCExists(favor) then
        local retained = self:resolveRestoredNPC({ npcId = favor.npcId })
        if retained ~= nil then return "npc_recovery_unavail_waiting" end
        return "npc_recovery_unavail_npc"
    end
    if not NPCFavorRecovery.paymentFactsKnown(favor) then return "npc_recovery_unavail_facts" end
    if NPCFavorRecovery.KNOWN_REASONS[favor.recoveryReason] ~= true then return "npc_recovery_unavail_reason" end
    if favor.recoveryReason == NPCFavorRecovery.REASON_INVALID_RECORD then return "npc_recovery_unavail_reason" end
    if favor.recoveryReason == NPCFavorRecovery.REASON_OWNER_UNRESOLVED then return "npc_recovery_unavail_owner" end
    if favor.recoveryReason == NPCFavorRecovery.REASON_OWNER_FARM_DELETED then return nil end
    if favor.resumable ~= true then return "npc_recovery_unavail_owner" end
    return nil
end

--- A structurally actionable recovery row reserves its neighbour against all
--- new ordinary generation until it is explicitly resolved.
function NPCFavorSystem:isNPCReservedByRecovery(npcId)
    if npcId == nil then return false end
    for _, favor in ipairs(self.recoveryFavors or {}) do
        if favor.npcId == npcId and self:isRecoveryRecordActionable(favor) then
            return true
        end
    end
    return false
end

--- Rows in recoveryFavors or at paused status are never progressed,
--- completed, failed, abandoned, penalised or paid, regardless of caller.
function NPCFavorSystem:isFavorInRecovery(favor)
    if type(favor) ~= "table" then return false end
    if favor.status == NPCFavorRecovery.STATUS_PAUSED then return true end
    for _, candidate in ipairs(self.recoveryFavors or {}) do
        if candidate == favor then return true end
    end
    return false
end

-- =========================================================
-- Load-once seam
-- =========================================================

function NPCFavorSystem:getFavorLoadState()
    return self._favorLoadState or NPCFavorRecovery.LOAD_WAITING
end

--- FAIL_ORIGIN_RECORD or FAIL_ORIGIN_ABORT while FAILED, nil otherwise.
function NPCFavorSystem:getFavorLoadFailOrigin()
    if self._favorLoadState ~= NPCFavorRecovery.LOAD_FAILED then return nil end
    return self._favorLoadFailOrigin or NPCFavorRecovery.FAIL_ORIGIN_RECORD
end

function NPCFavorSystem:isFavorLoadReady()
    return self._favorLoadState == NPCFavorRecovery.LOAD_READY
end

--- Begin the one initial application. Returns a staging table to restore
--- into, or nil when the selected snapshot is already installed or the
--- load has FAILED: both are terminal for the session, so a second load
--- call (init and onStartMission both reach loadFromXMLFile) can never
--- install a fresh or empty snapshot over an untouched save. Only
--- resetFavorLoadState (a new mission) starts over.
function NPCFavorSystem:beginFavorLoad()
    if self._favorLoadState == NPCFavorRecovery.LOAD_READY
        or self._favorLoadState == NPCFavorRecovery.LOAD_FAILED then
        return nil
    end
    self._favorLoadState = NPCFavorRecovery.LOAD_APPLYING
    self._loadStaging = { active = {}, recovery = {}, maxId = 0, unnumbered = {}, failed = false }
    return self._loadStaging
end

--- Unreadable or unsupported saved data: keep the bytes, install nothing.
--- @param origin  FAIL_ORIGIN_RECORD (default) or FAIL_ORIGIN_ABORT
function NPCFavorSystem:failFavorLoad(reason, origin)
    if origin ~= NPCFavorRecovery.FAIL_ORIGIN_ABORT then
        origin = NPCFavorRecovery.FAIL_ORIGIN_RECORD
    end
    print(string.format("[NPC Favor] Favor load FAILED (%s, %s); saved favors left untouched and not rewritten",
        tostring(reason), origin))
    self._loadStaging = nil
    self._favorLoadState = NPCFavorRecovery.LOAD_FAILED
    self._favorLoadFailOrigin = origin
end

--- Swap the staged collections in once and mark READY.
function NPCFavorSystem:installFavorSnapshot(staging)
    if staging == nil or staging ~= self._loadStaging
        or self._favorLoadState ~= NPCFavorRecovery.LOAD_APPLYING then
        return false
    end
    if staging.failed then
        self:failFavorLoad(staging.failReason or "unsupported record", staging.failOrigin)
        return false
    end

    -- NPC-204 3.10: the saved favour-number high-water too, so a number a
    -- completed or unsaved job used is never issued again after a reload.
    local nextId = math.max(self._nextFavorId or 1, (staging.maxId or 0) + 1, staging.savedNextId or 1)
    for _, record in ipairs(staging.unnumbered) do
        record.id = nextId
        nextId = nextId + 1
    end
    self._nextFavorId = nextId

    self.activeFavors = staging.active
    self.recoveryFavors = staging.recovery
    self:importLoanCooldowns(staging.savedLoanCooldowns)
    self._loadStaging = nil
    self._favorLoadState = NPCFavorRecovery.LOAD_READY
    self:rebuildRecoveryTokens()
    -- NPC-204 3.8 at restore: read the surface and bind restored companion
    -- work to any provider already registered and declared.
    if self.readCompanionSurface ~= nil then
        self:readCompanionSurface()
        self:reevaluateContributedWork(nil)
    end
    return true
end

--- A new mission with no saved favor data is a valid empty snapshot.
function NPCFavorSystem:installEmptyFavorSnapshot()
    local staging = self:beginFavorLoad()
    if staging ~= nil then
        self:installFavorSnapshot(staging)
    end
end

function NPCFavorSystem:resetFavorLoadState()
    self:initRecoveryState()
end

-- =========================================================
-- Persistence contract: one flat record shape for both writers
-- =========================================================

--- Export a favor as a flat table of primitives. Both the XML writer and the
--- StateLedger writer serialize exactly this table.
function NPCFavorSystem:exportFavorRecord(favor)
    -- NPC-204 3.10: a row with an unsupported contribution schema is written
    -- back with its saved fields unchanged; it was never decoded.
    if favor.contributionInert == true and type(favor.inertSavedRow) == "table" and NPCCompanion ~= nil then
        return NPCCompanion.copyRow(favor.inertSavedRow)
    end
    local td = favor.taskData or {}
    local reward = favor.reward
    local flat = {
        f148Schema = NPCFavorRecovery.SCHEMA,
        favorId = favor.id,
        npcId = favor.npcId or 0,
        npcName = favor.npcName or "",
        type = favor.type or "",
        description = favor.description or "",
        status = favor.status or "pending",
        -- An unknown time is written as absent, never as a made-up 0.
        timeRemainingPresent = favor.timeRemainingRaw == nil and isFiniteNumber(favor.timeRemaining),
        timeRemaining = (favor.timeRemainingRaw == nil and isFiniteNumber(favor.timeRemaining)) and favor.timeRemaining or nil,
        progress = favor.progress or 0,
        awaitingConfirmation = favor.awaitingConfirmation == true,

        ownerFarmIdPresent = favor.ownerFarmId ~= nil,
        ownerFarmId = favor.ownerFarmId,
        rewardPaidPresent = type(favor.rewardPaid) == "boolean",
        rewardPaid = favor.rewardPaid,
        repaymentCollectedPresent = type(favor.repaymentCollected) == "boolean",
        repaymentCollected = favor.repaymentCollected,
        loanAmountDeductedPresent = type(td.loanAmountDeducted) == "boolean",
        loanAmountDeducted = td.loanAmountDeducted,
        loanAmountPresent = isFiniteNumber(td.loanAmount),
        loanAmount = td.loanAmount,
        -- NPCFavor #149: whole-ms game times, written exactly (see writeFavorRecordXML).
        loanHandoverTime = isFiniteNumber(td.loanHandoverTime) and td.loanHandoverTime or nil,
        loanDueTime = isFiniteNumber(td.loanDueTime) and td.loanDueTime or nil,
        taskFieldIdPresent = td.fieldId ~= nil,
        taskFieldId = td.fieldId,

        rewardRelationship = (type(reward) == "table" and (reward.relationship or 0)) or 0,
        rewardMoney = (type(reward) == "table" and (reward.money or 0)) or (tonumber(reward) or 0),
        rewardXp = (type(reward) == "table" and (reward.xp or 0)) or 0,

        recoveredFromLegacy = favor.recoveredFromLegacy == true,
        recoveryReason = favor.recoveryReason,
        resumable = favor.resumable,
        originalStatus = favor.originalStatus,
        originalOwnerFarmIdPresent = favor.originalOwnerFarmId ~= nil,
        originalOwnerFarmId = favor.originalOwnerFarmId,

        -- RSF-F357: the durable mark rides beside npcId; absent stays absent.
        personRefKind = (favor.personRefKind == NPCFavorRecovery.REF_DURABLE) and NPCFavorRecovery.REF_DURABLE or nil,
    }
    -- Keep raw inspect-only values a legacy row carried but could not use.
    if favor.taskFieldIdRaw ~= nil and td.fieldId == nil then
        flat.taskFieldIdPresent = true
        flat.taskFieldId = favor.taskFieldIdRaw
    end
    -- RSF-F221: the remaining destinations and completion flags, one named-key
    -- row per step in array order, copied by value out of the live location
    -- table (never a reference: seventeen of the builder's locations alias
    -- the neighbour's own home or field centre). A step with no location
    -- writes locPresent false and no coordinate. The percent progress field
    -- above stays as it is for legacy readers.
    if type(favor.steps) == "table" then
        local rows = {}
        for i, step in ipairs(favor.steps) do
            local loc = type(step) == "table" and step.location or nil
            local present = type(loc) == "table"
                and isFiniteNumber(loc.x) and isFiniteNumber(loc.y) and isFiniteNumber(loc.z)
            rows[i] = {
                completed = type(step) == "table" and step.completed == true,
                locPresent = present == true,
                x = present and loc.x or nil,
                y = present and loc.y or nil,
                z = present and loc.z or nil,
            }
        end
        flat.stepCount = #rows
        flat.steps = rows
    end
    -- NPC-204 3.10: the contribution block, a separate schema beside F148's.
    if NPCCompanion ~= nil and NPCCompanion.isContributed(favor) then
        flat.contribution = NPCCompanion.exportBlock(favor)
    end
    return flat
end

--- RSF-F221: read a saved step set out of a flat row (either writer). Returns
--- {stepCount, steps = {{completed, locPresent, x, y, z}...}} or nil when the
--- row carries no usable set. The three partial shapes all read as decided:
--- a declared count with a missing child is no set at all (regenerate); a
--- present-location flag with any coordinate missing or non-finite is an
--- absent location on that step (nil, never zero: zero is a real place on
--- the map); an absent-location flag restores nil and invents nothing.
function NPCFavorRecovery.decodeSavedSteps(saved)
    if type(saved) ~= "table" then return nil end
    local count = saved.stepCount
    if not NPCFarmIdentity.isInteger(count) or count < 0 then return nil end
    local rows = saved.steps
    if type(rows) ~= "table" then return nil end
    local out = {}
    for i = 1, count do
        local child = rows[i]
        if type(child) ~= "table" then return nil end
        local present = child.locPresent == true
        local x, y, z = child.x, child.y, child.z
        if present and not (isFiniteNumber(x) and isFiniteNumber(y) and isFiniteNumber(z)) then
            present = false
        end
        out[i] = {
            completed = child.completed == true,
            locPresent = present,
            x = present and x or nil,
            y = present and y or nil,
            z = present and z or nil,
        }
    end
    return {stepCount = count, steps = out}
end

--- Usable field id: finite positive integer. Anything else stays unavailable.
function NPCFavorRecovery.decodeFieldId(present, raw)
    if present ~= true then return nil end
    if not NPCFarmIdentity.isInteger(raw) or raw <= 0 then return nil end
    return raw
end

--- Resolve the neighbour for a saved row by durable number ONLY (RSF-F357).
--- The persistence owner asks the host's retained-person lookup, which knows
--- waiting people and refuses a number two saved rows carried; a plain host
--- (the offline bench) is scanned by number. There is no name fallback: a
--- namesake is never a witness.
function NPCFavorSystem:resolveRestoredNPC(saved)
    if type(saved) ~= "table" then return nil end
    local id = saved.npcId
    if not NPCFarmIdentity.isInteger(id) or id <= 0 then return nil end
    local sys = self.npcSystem
    if sys == nil then return nil end
    if sys.resolveRetainedPerson ~= nil then
        return sys:resolveRetainedPerson(id)
    end
    for _, candidate in ipairs(sys.activeNPCs or {}) do
        if candidate.id == id then return candidate end
    end
    return nil
end

--- RSF-F357: what a saved row's person reference proves. "proved" needs the
--- durable mark, a valid number and the unique retained person live; "waiting"
--- is the same person saved but not live, or absent; a missing mark or a
--- number two saved rows carried is "unproven".
function NPCFavorSystem:personProofFor(saved)
    if type(saved) ~= "table" then return "unproven" end
    if saved.personRefKind ~= NPCFavorRecovery.REF_DURABLE then return "unproven" end
    local id = saved.npcId
    if not NPCFarmIdentity.isInteger(id) or id <= 0 then return "unproven" end
    local person, why = self:resolveRestoredNPC({ npcId = id })
    if person == nil then
        -- A number two saved rows carried proves nothing; a number no retained
        -- person has is the same person absent: the work waits for her.
        if why == "unproven" then return "unproven" end
        return "waiting"
    end
    if person.live == false or person.isActive == false then return "waiting" end
    return "proved"
end

--- RSF-F357: after the F148 classification, apply the person proof. A proved
--- row keeps its F148 collection. Otherwise: a positively clean unaccepted
--- offer is withdrawn; accepted work of a waiting person pauses as
--- neighbour_unavailable (its owning farm may resume it once she is live);
--- everything else is unproven evidence: paused, its existing reason and
--- original status kept, the timer frozen, never paid, penalised or resumed.
function NPCFavorSystem:applyPersonProof(record, saved, collection)
    local proof = self:personProofFor(saved)
    record.personRefKind = (saved.personRefKind == NPCFavorRecovery.REF_DURABLE) and NPCFavorRecovery.REF_DURABLE or nil
    record.personProof = proof
    if proof == "proved" then return collection end

    if collection == "active" and record.status == "pending" then
        return "withdrawn"
    end
    local wasLive = collection == "active"
    if proof == "waiting" then
        if wasLive then
            record.originalStatus = record.status
            record.status = NPCFavorRecovery.STATUS_PAUSED
            record.recoveryReason = NPCFavorRecovery.REASON_NEIGHBOUR_UNAVAILABLE
            record.resumable = NPCFarmIdentity.isOrdinaryFarmId(record.ownerFarmId)
            record.expirationGameTime = nil
        end
        return "recovery"
    end
    record.personUnproven = true
    record.resumable = false
    if wasLive then
        record.originalStatus = record.status
        record.status = NPCFavorRecovery.STATUS_PAUSED
        record.recoveryReason = NPCFavorRecovery.REASON_PERSON_UNPROVEN
        record.expirationGameTime = nil
    end
    return "recovery"
end

--- RSF-F357: a live person went waiting. Her durable accepted work pauses as
--- neighbour_unavailable with its status and remaining time preserved; her
--- unaccepted offers are withdrawn. Nothing is paid or penalised.
function NPCFavorSystem:pauseWorkForPerson(personId)
    local paused = 0
    for i = #(self.activeFavors or {}), 1, -1 do
        local favor = self.activeFavors[i]
        if favor.npcId == personId then
            if favor.status == "pending" and NPCCompanion ~= nil and NPCCompanion.isContributed(favor) then
                -- NPC-204 3.8: the provider sees its offer closed (token retired,
                -- revision bumped); nothing is paid or penalised.
                self:closeContributionNoFault(favor, "person_waiting")
            elseif favor.status == "pending" then
                table.remove(self.activeFavors, i)
            elseif ACTIVE_STATUS[favor.status] then
                table.remove(self.activeFavors, i)
                favor.originalStatus = favor.status
                favor.originalOwnerFarmId = favor.originalOwnerFarmId or favor.ownerFarmId
                if favor.expirationGameTime ~= nil then
                    favor.timeRemaining = favor.expirationGameTime - nowMs()
                end
                favor.expirationGameTime = nil
                favor.status = NPCFavorRecovery.STATUS_PAUSED
                favor.recoveryReason = NPCFavorRecovery.REASON_NEIGHBOUR_UNAVAILABLE
                favor.resumable = NPCFarmIdentity.isOrdinaryFarmId(favor.ownerFarmId)
                self:bumpRecordRevision(favor)
                table.insert(self.recoveryFavors, favor)
                self:assignRecoveryToken(favor)
                paused = paused + 1
            end
        end
    end
    if paused > 0 and self.npcSystem ~= nil then self.npcSystem.syncDirty = true end
    return paused
end

--- Build the in-memory record from a flat saved row. Presence and value are
--- preserved separately; nothing here decides which collection it enters.
function NPCFavorSystem:buildRestoredRecord(saved, schema)
    local favorType = self:getFavorTypeById(saved.type)
    local npc = self:resolveRestoredNPC(saved)
    local npcResolved = (npc ~= nil)

    -- RSF-F221: the destinations the row promised at acceptance, when the
    -- save carries a usable set. A legacy row (no set) takes today's path.
    local savedSteps = NPCFavorRecovery.decodeSavedSteps(saved)

    -- Build the type's step list once from the definition (ids, text and the
    -- dialog / loan flags come from the builder); the save does not persist
    -- the step list, only its destinations and flags.
    local steps
    if favorType then
        if not npc then
            print(string.format(
                "[NPC Favor] restoreFavor: NPC id=%s name=%s missing; regenerating steps with fallback",
                tostring(saved.npcId), tostring(saved.npcName)))
            npc = { id = saved.npcId or 0, name = saved.npcName or "", homePosition = nil, assignedField = nil }
        end
        local builderNPC = npc
        if npc.homePosition == nil and savedSteps ~= nil then
            -- RSF-F221: a nil home does not degrade the builder, it collapses
            -- it to a single nil-location step, so a saved multi-step set
            -- could never match and every saved destination would be thrown
            -- away in exactly the missing-neighbour case this repair covers.
            -- Hand the builder a call-local placeholder home (the map origin;
            -- any finite point would do, since every location it yields is
            -- replaced by the saved one below). It is a proxy over the live
            -- record and is never written onto npc.homePosition, which both
            -- writers persist.
            builderNPC = setmetatable({homePosition = {x = 0, y = 0, z = 0}}, {__index = npc})
        end
        steps = self:generateFavorSteps(favorType, builderNPC)
        if builderNPC ~= npc and #steps ~= savedSteps.stepCount then
            -- The placeholder only earns its keep when the saved set can apply.
            -- On a count mismatch (a row saved from the one-step nil-home
            -- shape, or a changed type definition) the placeholder's origin-
            -- based destinations would fall through as real places and be
            -- saved as such next time. Rebuild with the real record instead,
            -- which is today's one-step, nil-location list.
            steps = self:generateFavorSteps(favorType, npc)
        end
    else
        print(string.format("[NPC Favor] restoreFavor: unknown favor type '%s'; record kept for inspection",
            tostring(saved.type)))
        steps = {{id = 1, description = "Complete the task", completed = false, location = nil}}
    end

    local n = #steps
    local savedProgress = tonumber(saved.progress) or 0
    if savedSteps ~= nil and n > 0 and savedSteps.stepCount == n then
        -- RSF-F221: a matching saved set wins. Every location is REPLACED with
        -- a new table (or nil), never written through: the builder aliases
        -- step locations to npc.homePosition and npc.assignedField.center by
        -- reference, and one home table can sit at two indices of the same
        -- list. Flags come from the saved flags directly and percent is
        -- derived from them with the live formula, so the bar and the arrow
        -- cannot disagree; the saved percent is not consulted.
        local done = 0
        for i = 1, n do
            local r = savedSteps.steps[i]
            if r.locPresent then
                steps[i].location = {x = r.x, y = r.y, z = r.z}
            else
                steps[i].location = nil
            end
            steps[i].completed = r.completed
            if r.completed then done = done + 1 end
        end
        savedProgress = (done / n) * 100
    elseif n > 0 then
        -- Legacy row or a count mismatch (a type definition changed): today's
        -- regenerated steps and positional percent mapping, unchanged.
        local done = math.floor((savedProgress / 100) * n + 0.5)
        if done < 0 then done = 0 elseif done > n then done = n end
        for i = 1, done do steps[i].completed = true end
    end
    local currentStep = 1
    if n > 0 then
        currentStep = steps[n].id or n
        for i, step in ipairs(steps) do
            if not step.completed then
                currentStep = step.id or i
                break
            end
        end
    end

    local legacy = (schema == nil)
    local function presentFlag(flagName, valueName)
        if legacy then
            return saved[flagName] == true or (saved[flagName] == nil and saved[valueName] ~= nil)
        end
        return saved[flagName] == true
    end

    local ownerPresent = presentFlag("ownerFarmIdPresent", "ownerFarmId")
    local rewardPaidPresent = presentFlag("rewardPaidPresent", "rewardPaid")
    local repaymentPresent = presentFlag("repaymentCollectedPresent", "repaymentCollected")
    local deductedPresent = presentFlag("loanAmountDeductedPresent", "loanAmountDeducted")
    local loanAmountPresent = presentFlag("loanAmountPresent", "loanAmount")
    local fieldPresent = presentFlag("taskFieldIdPresent", "taskFieldId")

    local timePresent = presentFlag("timeRemainingPresent", "timeRemaining")
    local timeRemaining = timePresent and saved.timeRemaining or nil
    local fieldId = NPCFavorRecovery.decodeFieldId(fieldPresent, saved.taskFieldId)

    -- Known booleans are copied with explicit ifs: the `cond and value or nil`
    -- idiom turns a known false into nil, which is exactly the false/unknown
    -- confusion this record contract exists to prevent.
    local function knownBoolValue(present, value)
        if present and type(value) == "boolean" then
            return value, true
        end
        return nil, false
    end
    local rewardPaidValue, rewardPaidKnown = knownBoolValue(rewardPaidPresent, saved.rewardPaid)
    local repaymentValue, repaymentKnown = knownBoolValue(repaymentPresent, saved.repaymentCollected)
    local deductedValue, deductedKnown = knownBoolValue(deductedPresent, saved.loanAmountDeducted)
    local loanAmountValue = nil
    if loanAmountPresent and isFiniteNumber(saved.loanAmount) then
        loanAmountValue = saved.loanAmount
    end

    local reward
    if favorType then
        reward = NPCFavorSystem.copyReward(favorType.reward)
    elseif type(saved.reward) == "table" then
        reward = saved.reward
    else
        reward = {
            relationship = tonumber(saved.rewardRelationship) or 0,
            money = tonumber(saved.rewardMoney) or tonumber(saved.reward) or 0,
            xp = tonumber(saved.rewardXp) or 0,
        }
    end

    -- NPCFavor #149: a loan's money reward is its interest. A loan with a
    -- saved due time keeps the saved interest; a loan with none (the offer, or
    -- a save from before the due time existed) takes the interest of the
    -- current calendar. A loan that is out with no due time is due one term
    -- after this load (ensureLoanTerms, below).
    if favorType and favorType.id == "loan_money" and type(reward) == "table" then
        if isFiniteNumber(saved.loanDueTime) and tonumber(saved.rewardMoney) ~= nil then
            reward.money = tonumber(saved.rewardMoney)
        elseif loanAmountValue ~= nil then
            reward.money = NPCFavorSystem.loanInterest(loanAmountValue)
        end
    end

    local record = {
        id = nil,
        npcId = saved.npcId or 0,
        npcName = saved.npcName or "",
        type = saved.type,
        name = favorType and favorType.name or saved.type,
        description = saved.description or (favorType and favorType.description or ""),
        difficulty = favorType and favorType.difficulty or 1,
        category = favorType and favorType.category or "misc",

        status = "pending",
        progress = savedProgress,
        progressDetails = {},

        createdTime = nowMs(),
        expirationGameTime = nil,
        timeRemaining = isFiniteNumber(timeRemaining) and timeRemaining or 0,
        timeRemainingRaw = (not isFiniteNumber(timeRemaining)) and tostring(saved.timeRemaining) or nil,
        npcResolved = npcResolved,
        estimatedCompletionTime = nil,

        requirements = favorType and favorType.requirements or {},
        reward = reward,
        penalty = favorType and favorType.penalty or { relationship = -5, reputation = -10 },

        location = nil,
        taskData = {
            loanAmount = loanAmountValue,
            loanAmountDeducted = deductedValue,
            loanHandoverTime = isFiniteNumber(saved.loanHandoverTime) and saved.loanHandoverTime or nil,
            loanDueTime = isFiniteNumber(saved.loanDueTime) and saved.loanDueTime or nil,
            fieldId = fieldId,
        },
        taskFieldIdRaw = (fieldPresent and fieldId == nil) and saved.taskFieldId or nil,

        ownerFarmId = ownerPresent and saved.ownerFarmId or nil,
        ownerFarmIdPresent = ownerPresent and saved.ownerFarmId ~= nil,
        rewardPaid = rewardPaidValue,
        rewardPaidPresent = rewardPaidKnown,
        repaymentCollected = repaymentValue,
        repaymentCollectedPresent = repaymentKnown,
        loanAmountDeductedPresent = deductedKnown,
        loanAmountPresent = loanAmountValue ~= nil,
        awaitingConfirmation = saved.awaitingConfirmation == true,

        recoveredFromLegacy = saved.recoveredFromLegacy == true,
        personRefKind = nil,
        personUnproven = false,
        recoveryReason = nil,
        resumable = nil,
        originalStatus = nil,
        originalOwnerFarmId = nil,
        recordRevision = 0,

        startTime = nil,
        completionTime = nil,
        completionDuration = nil,
        playerNotes = "",
        priority = 1,
        currentStep = currentStep,
        totalSteps = n > 0 and n or 1,
        steps = steps,
        f148Schema = NPCFavorRecovery.SCHEMA,
    }
    NPCFavorSystem.ensureLoanTerms(record, nowMs())
    return record
end

--- Decide the collection for a restored record. Returns "active" or "recovery".
function NPCFavorSystem:classifyRestoredRecord(record, saved, schema)
    local typeKnown = self:getFavorTypeById(record.type) ~= nil
    local timeOk = record.timeRemainingRaw == nil
    local ownerOrdinary = record.ownerFarmIdPresent and NPCFarmIdentity.isOrdinaryFarmId(record.ownerFarmId)

    local function pause(reason, resumable)
        record.status = NPCFavorRecovery.STATUS_PAUSED
        record.recoveryReason = reason
        record.resumable = (resumable == true)
        record.expirationGameTime = nil
        return "recovery"
    end

    -- A saved paused row keeps its saved reason and original fields exactly.
    -- Type, time or neighbour trouble only makes it inspect-only at read time
    -- (isRecoveryRecordActionable); nothing is normalized on load.
    if schema ~= nil and saved.status == NPCFavorRecovery.STATUS_PAUSED then
        local reason = saved.recoveryReason
        if type(reason) ~= "string" or reason == "" then
            reason = NPCFavorRecovery.REASON_INVALID_RECORD
        end
        record.status = NPCFavorRecovery.STATUS_PAUSED
        record.recoveryReason = reason   -- unknown tokens round-trip unchanged
        record.resumable = (saved.resumable == true)
        if saved.originalStatus == "active" or saved.originalStatus == "in_progress" then
            record.originalStatus = saved.originalStatus
        end
        if saved.originalOwnerFarmIdPresent == true then
            record.originalOwnerFarmId = saved.originalOwnerFarmId
        end
        record.expirationGameTime = nil
        if (reason ~= NPCFavorRecovery.REASON_LEGACY_ACCEPTANCE_UNKNOWN
            and reason ~= NPCFavorRecovery.REASON_NEIGHBOUR_UNAVAILABLE) or not ownerOrdinary then
            -- resumable is the known-owner gate and nothing else.
            record.resumable = false
        end
        return "recovery"
    end

    if not typeKnown or not timeOk then
        return pause(NPCFavorRecovery.REASON_INVALID_RECORD, false)
    end

    if schema == nil then
        -- Legacy row: status was never saved, so acceptance cannot be proven.
        -- A present ordinary owner may resume explicitly; anything else waits
        -- for inspection. Owner presence alone never proves acceptance.
        if ownerOrdinary then
            return pause(NPCFavorRecovery.REASON_LEGACY_ACCEPTANCE_UNKNOWN, true)
        end
        return pause(NPCFavorRecovery.REASON_OWNER_UNRESOLVED, false)
    end

    local st = saved.status
    if st == "pending" then
        local td = record.taskData or {}
        if record.ownerFarmIdPresent or saved.ownerFarmIdPresent == true
            or record.rewardPaid == true or record.repaymentCollected == true
            or td.loanAmountDeducted == true or (record.progress or 0) > 0 or record.awaitingConfirmation then
            return pause(NPCFavorRecovery.REASON_INVALID_RECORD, false)
        end
        record.status = "pending"
        record.ownerFarmId = nil
        record.expirationGameTime = record.createdTime + record.timeRemaining
        return "active"
    end

    if ACTIVE_STATUS[st] then
        if not ownerOrdinary then
            record.originalStatus = st
            record.originalOwnerFarmId = record.ownerFarmId
            return pause(NPCFavorRecovery.REASON_OWNER_UNRESOLVED, false)
        end
        record.status = st
        record.startTime = record.createdTime
        record.expirationGameTime = record.createdTime + record.timeRemaining
        return "active"
    end

    -- Terminal or unknown status in a saved row: inspect-only, never promoted.
    return pause(NPCFavorRecovery.REASON_INVALID_RECORD, false)
end

--- Restore one saved favor row. With a staging table (the initial load) the
--- record is placed in staging; without one it enters the live collections
--- directly. Returns the record and its collection name, or nil plus a reason.
function NPCFavorSystem:restoreFavor(saved, staging)
    if type(saved) ~= "table" then
        return nil, "empty"
    end
    -- A row with no usable type is still evidence: it is kept as an
    -- invalid_record rather than dropped and lost at the next save. The
    -- delivered row is never mutated (the ledger copies it back on a FAILED
    -- load), so the repair goes on a shallow copy.
    if type(saved.type) ~= "string" then
        local copy = {}
        for k, v in pairs(saved) do copy[k] = v end
        copy.type = ""
        saved = copy
    end

    local schema = saved.f148Schema
    if schema ~= nil and (not NPCFarmIdentity.isInteger(schema) or schema ~= NPCFavorRecovery.SCHEMA) then
        if staging ~= nil then
            staging.failed = true
            staging.failReason = "unsupported favor schema " .. tostring(schema)
        end
        print(string.format("[NPC Favor] restoreFavor: unsupported favor schema %s; refusing load", tostring(schema)))
        return nil, "unsupported_schema"
    end

    -- NPC-204 3.10: a row carrying a contribution block is read from that
    -- block first; the built-in builder would rebuild its steps from
    -- favorTypes and the classifier would call its kind an invalid record.
    local record, collection
    if saved.contribution ~= nil and self.restoreContributedFavor ~= nil then
        record, collection = self:restoreContributedFavor(saved)
        if record == nil then
            return nil, collection
        end
    else
        record = self:buildRestoredRecord(saved, schema)
        collection = self:classifyRestoredRecord(record, saved, schema)
    end
    -- RSF-F357: the person proof decides last. A withdrawn offer is not staged.
    collection = self:applyPersonProof(record, saved, collection)
    if collection == "withdrawn" then
        return nil, "withdrawn"
    end
    if record.contribution ~= nil and self.finishRestoredContribution ~= nil then
        self:finishRestoredContribution(record)
    end

    local savedId = saved.favorId
    if NPCFarmIdentity.isInteger(savedId) and savedId > 0 then
        record.id = savedId
    end

    if staging ~= nil then
        staging.seenIds = staging.seenIds or {}
        if record.id ~= nil and staging.seenIds[record.id] then
            -- Duplicate saved id: the second row gets a fresh id at install.
            record.id = nil
        end
        if record.id ~= nil then
            staging.seenIds[record.id] = true
            if record.id > (staging.maxId or 0) then staging.maxId = record.id end
        else
            staging.unnumbered[#staging.unnumbered + 1] = record
        end
        table.insert(staging[collection], record)
    else
        -- Direct (non-staged) restore, used by the offline bench. It honours the
        -- same classification; schema failure returned above.
        if record.id ~= nil then
            self:noteAssignedFavorId(record.id)
        else
            record.id = self:allocateFavorId()
        end
        if collection == "active" then
            table.insert(self.activeFavors, record)
        else
            table.insert(self.recoveryFavors, record)
        end
        self:assignRecoveryToken(record)
    end
    return record, collection
end

-- =========================================================
-- Farm identity: orphaning on the engine's farm lifecycle messages
-- =========================================================

--- The orphaning transition. One state change: sentinel owner, paused status,
--- owner_farm_deleted reason, not resumable by the known-owner route, moved out
--- of the live list. Money and clock paths key on those facts.
function NPCFavorSystem:orphanFavorRecord(favor)
    local wasActive = removeIdentity(self.activeFavors, favor)
    local wasLive = wasActive or ACTIVE_STATUS[favor.status] == true
    if wasLive then
        favor.originalStatus = ACTIVE_STATUS[favor.status] and favor.status or favor.originalStatus
        if favor.expirationGameTime ~= nil then
            favor.timeRemaining = favor.expirationGameTime - nowMs()
        end
    end
    -- The first orphaning records the owner; a later notice for a row that
    -- already remembers one keeps the earlier fact.
    if favor.originalOwnerFarmId == nil then
        favor.originalOwnerFarmId = favor.ownerFarmId
    end
    favor.ownerFarmId = NPCFarmIdentity.invalidFarmId()
    favor.ownerFarmIdPresent = true
    favor.status = NPCFavorRecovery.STATUS_PAUSED
    -- The owner_farm_deleted reason (and with it assignability) applies only
    -- to a job that was live or whose only doubt was legacy acceptance. Every
    -- other paused row keeps its own reason, including an unknown token, so
    -- deleting a farm never promotes an inspect-only record.
    if wasLive or favor.recoveryReason == NPCFavorRecovery.REASON_LEGACY_ACCEPTANCE_UNKNOWN then
        favor.recoveryReason = NPCFavorRecovery.REASON_OWNER_FARM_DELETED
    end
    favor.resumable = false
    favor.expirationGameTime = nil
    favor.recoveredFromLegacy = false
    self:bumpRecordRevision(favor)
    local inRecovery = false
    for _, candidate in ipairs(self.recoveryFavors) do
        if candidate == favor then inRecovery = true break end
    end
    if not inRecovery then
        table.insert(self.recoveryFavors, favor)
    end
    self:assignRecoveryToken(favor)
    if self.npcSystem then self.npcSystem.syncDirty = true end
end

local function orphanRowsOwnedBy(self, farmId)
    local touched = 0
    local lists = { self.activeFavors, self.recoveryFavors }
    for _, list in ipairs(lists) do
        for i = #list, 1, -1 do
            local favor = list[i]
            if favor.ownerFarmId == farmId then
                self:orphanFavorRecord(favor)
                touched = touched + 1
            end
        end
    end
    if touched > 0 then
        print(string.format("[NPC Favor] Farm %d lifecycle: %d accepted favor(s) moved to recovery (owner_farm_deleted)",
            farmId, touched))
    end
    return touched
end

--- FARM_DELETED. If a live farm still holds the number the notice is stale
--- and nothing happens; that is what protects a new farm's new job from an
--- old notification. Idempotent by construction.
function NPCFavorSystem:onFarmDeleted(farmId)
    if not NPCFarmIdentity.isOrdinaryFarmIdShape(farmId) then return 0 end
    if NPCFarmIdentity.getLiveFarm(farmId) ~= nil then return 0 end
    -- NPC-204 3.9: companion work owned by or addressed to the farm closes
    -- without fault; it is never orphaned as owner_farm_deleted.
    if self.closeContributionsForFarm ~= nil then self:closeContributionsForFarm(farmId) end
    return orphanRowsOwnedBy(self, farmId)
end

--- FARM_CREATED (server only, gated by the caller). No staleness check: any
--- accepted job already carrying this number predates the farm, because the
--- farm did not exist to accept anything.
function NPCFavorSystem:onFarmCreated(farmId)
    if not NPCFarmIdentity.isOrdinaryFarmIdShape(farmId) then return 0 end
    -- NPC-204 3.9: a reused number never inherits or receives companion work.
    if self.closeContributionsForFarm ~= nil then self:closeContributionsForFarm(farmId) end
    return orphanRowsOwnedBy(self, farmId)
end

--- USER_REMOVED: drop the retained requests and view of the departed actor.
function NPCFavorSystem:onActorDisconnected(connectionId)
    if connectionId == nil then return end
    self._recoveryViews[connectionId] = nil
    local prefix = connectionId .. ":"
    for key in pairs(self._recoveryRequests) do
        if key:sub(1, #prefix) == prefix then
            self._recoveryRequests[key] = nil
        end
    end
end

-- =========================================================
-- Session selection tokens
-- =========================================================

function NPCFavorSystem:bumpRecordRevision(favor)
    favor.recordRevision = (favor.recordRevision or 0) + 1
end

function NPCFavorSystem:assignRecoveryToken(favor)
    local tokens = self._recoveryTokens
    if favor.recoveryToken ~= nil and tokens.byToken[favor.recoveryToken] == favor then
        return favor.recoveryToken
    end
    local t = tokens.next
    if t >= NPCFarmIdentity.WIRE_MAX then
        self._recoveryCounterExhausted = true
        return nil
    end
    tokens.next = t + 1
    tokens.byToken[t] = favor
    favor.recoveryToken = t
    return t
end

function NPCFavorSystem:retireRecoveryToken(favor)
    if favor.recoveryToken ~= nil and self._recoveryTokens.byToken[favor.recoveryToken] == favor then
        self._recoveryTokens.byToken[favor.recoveryToken] = nil
    end
end

--- Rebuild after the authoritative collection is loaded or replaced. The
--- ordinal keeps climbing so a retired token is never reused in a session.
function NPCFavorSystem:rebuildRecoveryTokens()
    local nextOrdinal = (self._recoveryTokens and self._recoveryTokens.next) or 1
    self._recoveryTokens = { byToken = {}, next = nextOrdinal }
    for _, favor in ipairs(self.recoveryFavors or {}) do
        favor.recoveryToken = nil
        self:assignRecoveryToken(favor)
    end
    -- RSF-F357: every live row carries a session token, so a dialog's accept,
    -- complete or abandon can name the exact record it showed.
    for _, favor in ipairs(self.activeFavors or {}) do
        favor.recoveryToken = nil
        self:assignRecoveryToken(favor)
    end
    self._recoveryCollectionRevision = (self._recoveryCollectionRevision or 0) + 1
    self._recoveryRequests = {}
    self._recoveryRequestOrder = {}
    self._recoveryViews = {}
end

function NPCFavorSystem:getRecoveryRecordByToken(tokenNumber)
    if tokenNumber == nil then return nil end
    return self._recoveryTokens.byToken[tokenNumber]
end

-- =========================================================
-- Resume
-- =========================================================

--- Move a paused record back to the live list once. No money moves here.
function NPCFavorSystem:resumeRecoveryRecord(favor, targetFarmId)
    -- RSF-F357: only the same unique live person's proved work resumes; an
    -- unproven row never does, whoever calls.
    if type(favor) ~= "table" or favor.personUnproven == true then
        return false
    end
    if not self:favorNPCExists(favor) then
        return false
    end
    if not removeIdentity(self.recoveryFavors, favor) then
        return false
    end
    local now = nowMs()
    -- Only a row whose acceptance or steps cannot be proven keeps the legacy
    -- path. A row paused for another reason (a person who went waiting) with a
    -- real step list resumes as ordinary work: its steps still decide completion.
    local stepsKnown = type(favor.steps) == "table" and #favor.steps > 0
    local legacyRow = favor.recoveryReason == NPCFavorRecovery.REASON_LEGACY_ACCEPTANCE_UNKNOWN
        or not stepsKnown
        or favor.originalOwnerFarmId == nil or favor.originalOwnerFarmId ~= targetFarmId
    favor.status = (favor.originalStatus == "in_progress") and "in_progress" or "active"
    favor.ownerFarmId = targetFarmId
    favor.ownerFarmIdPresent = true
    favor.recoveredFromLegacy = legacyRow
    favor.recoveryReason = nil
    favor.resumable = nil
    favor.originalStatus = nil
    favor.originalOwnerFarmId = nil
    favor.startTime = now
    favor.createdTime = favor.createdTime or now
    favor.expirationGameTime = now + (isFiniteNumber(favor.timeRemaining) and favor.timeRemaining or 0)
    self:bumpRecordRevision(favor)
    table.insert(self.activeFavors, favor)
    self:assignRecoveryToken(favor)
    return true
end

-- =========================================================
-- Eligible farms for administrative assignment
-- =========================================================

function NPCFavorSystem:getEligibleFarms()
    local list, byId = {}, {}
    if g_farmManager ~= nil and type(g_farmManager.getFarms) == "function" then
        for _, farm in ipairs(g_farmManager:getFarms() or {}) do
            local id = farm.farmId
            if type(farm.getId) == "function" then
                id = farm:getId()
            end
            if NPCFarmIdentity.isOrdinaryFarmId(id)
                and g_farmManager:getFarmById(id) == farm
                and farm.isSpectator ~= true
                and farm.showInFarmScreen ~= false then
                list[#list + 1] = { farmId = id, name = tostring(farm.name or "") }
                byId[id] = farm
            end
        end
    end
    table.sort(list, function(a, b) return a.farmId < b.farmId end)
    return list, byId
end

-- =========================================================
-- Server-validated recovery view
-- =========================================================

local function rowVisibleTo(favor, actor)
    -- NPC-204 3.11: companion work (and an inert companion row) is private to
    -- its owning farm, masters included.
    if (NPCCompanion ~= nil and NPCCompanion.isContributed(favor)) or favor.contributionInert == true then
        return actor.farmId ~= nil and favor.ownerFarmId == actor.farmId
            and NPCFarmIdentity.isOrdinaryFarmId(favor.ownerFarmId)
    end
    if actor.isMaster then return true end
    if actor.farmId == nil then return false end
    return favor.ownerFarmId == actor.farmId and NPCFarmIdentity.isOrdinaryFarmId(favor.ownerFarmId)
end

function NPCFavorSystem:collectRecoveryRows(actor)
    local rows = {}
    for _, favor in ipairs(self.recoveryFavors or {}) do
        if favor.recoveryToken ~= nil and rowVisibleTo(favor, actor) then
            rows[#rows + 1] = favor
        end
    end
    for _, favor in ipairs(self.activeFavors or {}) do
        if favor.recoveredFromLegacy and favor.recoveryToken ~= nil and rowVisibleTo(favor, actor) then
            rows[#rows + 1] = favor
        end
    end
    table.sort(rows, function(a, b) return a.recoveryToken < b.recoveryToken end)
    return rows
end

local function triBool(value, present)
    if present ~= true or type(value) ~= "boolean" then return 2 end
    return value and 1 or 0
end

--- Authoritative description of one row for the private view.
function NPCFavorSystem:describeRecoveryRow(favor)
    local td = favor.taskData or {}
    local paused = NPCFavorRecovery.isPaused(favor)
    local ownerOrdinary = NPCFarmIdentity.isOrdinaryFarmId(favor.ownerFarmId)
    local actionable = self:isRecoveryRecordActionable(favor)
    local liveRecovered = favor.recoveredFromLegacy == true and ACTIVE_STATUS[favor.status] == true
    local row = {
        token = NPCFarmIdentity.encodeWireNumber(favor.recoveryToken) or "",
        recordRevision = NPCFarmIdentity.encodeWireNumber(favor.recordRevision or 0) or "0",
        npcId = favor.npcId or 0,
        npcName = favor.npcName or "",
        type = favor.type or "",
        description = favor.description or "",
        status = favor.status or "",
        progress = favor.progress or 0,
        timeRemaining = isFiniteNumber(favor.timeRemaining) and favor.timeRemaining or 0,
        timeKnown = favor.timeRemainingRaw == nil,
        ownerFarmId = favor.ownerFarmId or -1,
        ownerKnown = ownerOrdinary,
        recoveryReason = favor.recoveryReason or "",
        resumable = favor.resumable == true,
        knownOwnerResumable = paused and actionable and favor.resumable == true and ownerOrdinary,
        assignable = paused and actionable and NPCFavorRecovery.ASSIGNABLE_REASONS[favor.recoveryReason] == true
            and not ownerOrdinary,
        inspectOnly = paused and not actionable,
        unavailableKey = self:getRecoveryUnavailableKey(favor) or "",
        loanAmount = (favor.loanAmountPresent and isFiniteNumber(td.loanAmount)) and td.loanAmount or -1,
        loanAmountDeducted = triBool(td.loanAmountDeducted, favor.loanAmountDeductedPresent),
        rewardPaid = triBool(favor.rewardPaid, favor.rewardPaidPresent),
        repaymentCollected = triBool(favor.repaymentCollected, favor.repaymentCollectedPresent),
        fieldKnown = td.fieldId ~= nil,
        recoveredFromLegacy = favor.recoveredFromLegacy == true,
        canComplete = liveRecovered,
        canAbandon = liveRecovered,
        -- NPC-204 3.11: the pause and hold facts, for every row.
        pauseReason = favor.recoveryReason or "",
        contributionHeld = favor.contributionHeld == true,
        contributionHoldReason = favor.contributionHoldReason or "",
        canLetGo = false,
    }
    if NPCCompanion ~= nil and NPCCompanion.isContributed(favor) then
        self:describeContributedRecoveryRow(favor, row)
    end
    return row
end

--- Build the page reply for a verified actor. Never broadcast.
--- @return table|nil reply
function NPCFavorSystem:serverRecoveryView(actor, requestId, cursor)
    if actor == nil or not NPCFarmIdentity.validWireNumber(requestId) then
        return nil
    end
    cursor = cursor or ""
    if cursor ~= "" and not NPCFarmIdentity.validToken(cursor) then
        return nil
    end
    local reply = {
        requestId = requestId,
        collectionRevision = NPCFarmIdentity.encodeWireNumber(self._recoveryCollectionRevision or 0) or "0",
        nextCursor = "",
        unavailable = false,
        rows = {},
        eligibleFarms = {},
        totalRows = 0,
    }
    if not self:isFavorLoadReady() or self._recoveryCounterExhausted then
        reply.unavailable = true
        return reply
    end

    local after = (cursor ~= "") and tonumber(cursor) or 0
    local rows = self:collectRecoveryRows(actor)
    reply.totalRows = #rows
    local count = 0
    for _, favor in ipairs(rows) do
        if favor.recoveryToken > after then
            if count >= NPCFavorRecovery.PAGE_SIZE then
                reply.nextCursor = reply.rows[#reply.rows].token
                break
            end
            reply.rows[#reply.rows + 1] = self:describeRecoveryRow(favor)
            count = count + 1
        end
    end

    local viewFarms = {}
    if actor.isMaster then
        local list, byId = self:getEligibleFarms()
        reply.eligibleFarms = list
        viewFarms = byId
    end
    self._recoveryViews[actor.connectionId] = {
        requestId = requestId,
        eligibleFarms = viewFarms,
        isMaster = actor.isMaster,
    }
    return reply
end

-- =========================================================
-- Server-validated recovery command
-- =========================================================

local function hasLiveJobForNPC(self, npcId)
    for _, live in ipairs(self.activeFavors or {}) do
        if live.npcId == npcId then return true end
    end
    return false
end

--- Apply one confirmed command for a verified actor.
--- cmd = { requestId, collectionRevision, recordRevision, token, op,
---         targetFarmId (number or nil), originatingViewRequestId }
--- @return table|nil reply { requestId, op, result, messageKey }
function NPCFavorSystem:serverRecoveryCommand(actor, cmd)
    if actor == nil or type(cmd) ~= "table" then return nil end
    local op = cmd.op
    local function reply(result, key)
        return { requestId = cmd.requestId, op = op or 0, result = result, messageKey = key or "" }
    end
    if not NPCFarmIdentity.validWireNumber(cmd.requestId) then return nil end
    if not NPCFarmIdentity.isInteger(op) or op < NPCFavorRecovery.OP_MIN or op > NPCFavorRecovery.OP_MAX then
        return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_operation")
    end
    if not self:isFavorLoadReady() or self._recoveryCounterExhausted then
        return reply(NPCFavorRecovery.RESULT_UNAVAILABLE, "npc_recovery_unavailable")
    end
    if not NPCFarmIdentity.validWireNumber(cmd.collectionRevision)
        or not NPCFarmIdentity.validWireNumber(cmd.recordRevision)
        or not NPCFarmIdentity.validToken(cmd.token) then
        return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_stale")
    end
    local targetFarmId = cmd.targetFarmId
    if targetFarmId ~= nil and not NPCFarmIdentity.isOrdinaryFarmId(targetFarmId) then
        return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_target")
    end

    -- Retained result: same connection, same request id and identical payload
    -- returns the retained result, but only after the actor's current rights
    -- are re-resolved and still match the rights the result was earned with;
    -- changed rights fall through to a fresh validation. A different payload
    -- under the same id is refused.
    local requestKey = actor.connectionId .. ":" .. cmd.requestId
    local fingerprint = table.concat({
        cmd.token, cmd.collectionRevision, cmd.recordRevision, tostring(op),
        tostring(targetFarmId or ""), tostring(cmd.originatingViewRequestId or ""),
    }, "|")
    local rights = tostring(actor.farmId or "nil") .. "|" .. (actor.isMaster and "ADMIN" or "MEMBER")
    local prior = self._recoveryRequests[requestKey]
    if prior ~= nil then
        if prior.fingerprint ~= fingerprint then
            return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_request_reuse")
        end
        if prior.rights == rights then
            return { requestId = cmd.requestId, op = op, result = prior.result, messageKey = prior.messageKey or "" }
        end
        self._recoveryRequests[requestKey] = nil
    end

    if tonumber(cmd.collectionRevision) ~= (self._recoveryCollectionRevision or 0) then
        return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_stale")
    end
    local record = self:getRecoveryRecordByToken(tonumber(cmd.token))
    if record == nil then
        return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_stale")
    end
    if tonumber(cmd.recordRevision) ~= (record.recordRevision or 0) then
        return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_stale")
    end

    -- NPC-204 3.8: companion work has its own Resume and LET_GO and is never
    -- assigned, completed or abandoned by a recovery command. LET_GO is for
    -- companion work only.
    if NPCCompanion ~= nil and NPCCompanion.isContributed(record) then
        local cResult, cKey = self:contributedRecoveryCommand(actor, op, record)
        if cResult == NPCFavorRecovery.RESULT_OK then
            self:retainRecoveryRequest(requestKey, { fingerprint = fingerprint, rights = rights, result = cResult, messageKey = cKey })
        end
        return reply(cResult, cKey)
    end
    if op == NPCFavorRecovery.OP_LET_GO then
        return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_operation")
    end

    local result, key

    if op == NPCFavorRecovery.OP_RESUME or op == NPCFavorRecovery.OP_ASSIGN_AND_RESUME then
        local inRecovery = false
        for _, candidate in ipairs(self.recoveryFavors) do
            if candidate == record then inRecovery = true break end
        end
        if not inRecovery or not NPCFavorRecovery.isPaused(record) then
            return reply(NPCFavorRecovery.RESULT_NO_LONGER_PAUSED, "npc_recovery_no_longer_paused")
        end
        if self:getFavorTypeById(record.type) == nil then
            return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_unavail_type")
        end
        if record.timeRemainingRaw ~= nil or not isFiniteNumber(record.timeRemaining) then
            return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_unavail_time")
        end
        if not self:favorNPCExists(record) then
            return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_unavail_npc")
        end
        if not NPCFavorRecovery.paymentFactsKnown(record) then
            return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_unavail_facts")
        end

        local target
        if op == NPCFavorRecovery.OP_RESUME then
            -- Known-owner route: the one thing resumable gates.
            if record.resumable ~= true then
                return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_not_resumable")
            end
            if not NPCFarmIdentity.isOrdinaryFarmId(record.ownerFarmId) then
                return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_unavail_owner")
            end
            if actor.farmId == nil or actor.farmId ~= record.ownerFarmId then
                return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_not_owner")
            end
            target = record.ownerFarmId
        else
            -- Administrative assignment never reads resumable. It needs a
            -- verified host/admin, the owner_farm_deleted reason, no valid
            -- existing owner, and an explicit revalidated target from the
            -- originating view.
            if not actor.isMaster then
                return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_not_admin")
            end
            if NPCFavorRecovery.ASSIGNABLE_REASONS[record.recoveryReason] ~= true then
                return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_not_assignable")
            end
            if NPCFarmIdentity.isOrdinaryFarmId(record.ownerFarmId) then
                return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_owner_valid")
            end
            if targetFarmId == nil then
                return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_target")
            end
            local view = self._recoveryViews[actor.connectionId]
            if view == nil or view.requestId ~= cmd.originatingViewRequestId or not view.isMaster then
                return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_view")
            end
            local listed = view.eligibleFarms[targetFarmId]
            if listed == nil or NPCFarmIdentity.getLiveFarm(targetFarmId) ~= listed then
                return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_target")
            end
            target = targetFarmId
        end

        if hasLiveJobForNPC(self, record.npcId) then
            return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_live_job")
        end
        if not self:resumeRecoveryRecord(record, target) then
            return reply(NPCFavorRecovery.RESULT_NO_LONGER_PAUSED, "npc_recovery_no_longer_paused")
        end
        result, key = NPCFavorRecovery.RESULT_OK, "npc_recovery_ok_resumed"
        if self.npcSystem then self.npcSystem.syncDirty = true end

    else
        -- COMPLETE / ABANDON on a live recoveredFromLegacy row, exact owner.
        local inActive = false
        for _, candidate in ipairs(self.activeFavors) do
            if candidate == record then inActive = true break end
        end
        if not inActive or record.recoveredFromLegacy ~= true or not ACTIVE_STATUS[record.status] then
            return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_not_live")
        end
        if not NPCFarmIdentity.isOrdinaryFarmId(record.ownerFarmId)
            or actor.farmId == nil or actor.farmId ~= record.ownerFarmId then
            return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_not_owner")
        end
        local ok
        if op == NPCFavorRecovery.OP_COMPLETE then
            -- A recovered row completes by the same rule as ordinary work: every
            -- step done. Only a row with no step list at all has nothing to check.
            local markedStep, clearedConfirmation = nil, false
            if type(record.steps) == "table" and #record.steps > 0 then
                local eligible, step = NPCPersonDialog.completionEligible(record)
                local allDone = true
                for _, s in ipairs(record.steps) do
                    if type(s) == "table" and not s.completed then allDone = false break end
                end
                if not eligible and not allDone then
                    return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_dialog_refused_not_ready")
                end
                if record.awaitingConfirmation == true then
                    record.awaitingConfirmation = false
                    clearedConfirmation = true
                elseif step ~= nil then
                    step.completed = true
                    markedStep = step
                end
            end
            ok = self:completeFavor(record.id)
            if not ok then
                if clearedConfirmation then record.awaitingConfirmation = true end
                if markedStep ~= nil then markedStep.completed = false end
            end
            key = "npc_recovery_ok_completed"
        else
            ok = self:abandonFavor(record.id)
            key = "npc_recovery_ok_abandoned"
        end
        if not ok then
            return reply(NPCFavorRecovery.RESULT_REFUSED, "npc_recovery_refused_not_live")
        end
        self:bumpRecordRevision(record)
        self:retireRecoveryToken(record)
        result = NPCFavorRecovery.RESULT_OK
        if self.npcSystem then self.npcSystem.syncDirty = true end
    end

    self:retainRecoveryRequest(requestKey, { fingerprint = fingerprint, rights = rights, result = result, messageKey = key })
    return reply(result, key)
end

--- Retain a successful command result, capped so the table cannot grow
--- without bound in a long session (oldest entries are evicted first).
NPCFavorRecovery.MAX_RETAINED_REQUESTS = 256
function NPCFavorSystem:retainRecoveryRequest(requestKey, entry)
    self._recoveryRequestOrder = self._recoveryRequestOrder or {}
    local order = self._recoveryRequestOrder
    entry.seq = (self._recoveryRequestSeq or 0) + 1
    self._recoveryRequestSeq = entry.seq
    -- Re-retaining a key (a fresh validation under the same request id)
    -- moves it to the newest position instead of leaving a stale duplicate
    -- whose eviction would drop the live entry early.
    if self._recoveryRequests[requestKey] ~= nil then
        for i = #order, 1, -1 do
            if order[i] == requestKey then table.remove(order, i) end
        end
    end
    self._recoveryRequests[requestKey] = entry
    order[#order + 1] = requestKey
    while #order > NPCFavorRecovery.MAX_RETAINED_REQUESTS do
        local oldest = table.remove(order, 1)
        if self._recoveryRequests[oldest] ~= nil then
            self._recoveryRequests[oldest] = nil
        end
    end
end

print("[NPC Favor] NPCFavorRecovery loaded")
