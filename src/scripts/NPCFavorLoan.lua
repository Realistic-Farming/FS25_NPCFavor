-- NPCFavorLoan.lua
-- The loan favour as a loan (NPCFavor #149, decided 2026-12-15 as R-178 and R-179): terms, interest,
-- the due-time gate, the one-open-loan and cooldown limits, and the saved cooldown list. Split out of
-- NPCFavorSystem.lua (File Size Rule); it adds functions to the NPCFavorSystem table, so it loads after
-- NPCFavorSystem.lua. The money moves stay in NPCFavorSystem.lua (handover, completeFavor, failFavor,
-- abandonFavor, applyFavorRewards), which call these.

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
        NPCFavorSystem.alignLoanDeadline(favor)
    end
end

--- A loan that is out cannot expire before it can be collected: its deadline is
--- at least the due time plus one period. Only ever moves a deadline later (an
--- old save keeps its saved time left, which can be shorter than the new term).
function NPCFavorSystem.alignLoanDeadline(favor)
    if not NPCFavorSystem.loanIsOut(favor) then return end
    local due = favor.taskData.loanDueTime
    if type(due) ~= "number" or due ~= due then return end
    local least = due + NPCFavorSystem.loanPeriodMs()
    if favor.expirationGameTime ~= nil and favor.expirationGameTime < least then
        favor.expirationGameTime = least
        favor.timeRemaining = least - TimeHelper.getGameTimeMs()
    end
end

--- True when the repayment of a loan that is out cannot be collected yet.
function NPCFavorSystem.loanCollectionRefused(favor, now)
    if not NPCFavorSystem.loanIsOut(favor) then return false end
    local t = now or TimeHelper.getGameTimeMs()
    NPCFavorSystem.ensureLoanTerms(favor, t)
    return t < favor.taskData.loanDueTime
end

--- The game day and hour (whole numbers) from which the repayment can be
--- collected, or nil when not known. The hour is rounded up, so the player is
--- never told an hour that is too early.
function NPCFavorSystem.loanDueDay(favor)
    if not NPCFavorSystem.loanIsOut(favor) then return nil end
    local due = favor.taskData.loanDueTime
    if type(due) ~= "number" or due ~= due then return nil end
    local hours = math.ceil(due / (NPCFavorSystem.LOAN_DAY_MS / 24))
    return math.floor(hours / 24), hours % 24
end

--- Drop the cooldowns of a farm (the farm was deleted, or its number is new).
function NPCFavorSystem:dropLoanCooldownsForFarm(farmId)
    local prefix = tostring(farmId) .. ":"
    for key in pairs(self.loanCooldowns or {}) do
        if key:sub(1, #prefix) == prefix then self.loanCooldowns[key] = nil end
    end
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
            -- A row orphaned by a deleted farm belongs to the old farm, not to a new farm that reuses the number.
            if favor.type == "loan_money" and favor.status ~= "pending"
                and favor.recoveryReason ~= "owner_farm_deleted"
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

do
local function isFiniteNumber(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

--- NPCFavor #149: the loan cooldowns as a saveable list of whole-ms end times.
function NPCFavorSystem:exportLoanCooldowns()
    local list = {}
    local now = TimeHelper.getGameTimeMs()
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
end
