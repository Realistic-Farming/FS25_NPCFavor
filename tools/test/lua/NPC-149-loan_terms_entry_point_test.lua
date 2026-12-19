-- NPC-149: the loan favour is a loan (R-178, R-179). A 7 game day term stored at the handover with the
-- collection refused before it, interest at 5.625 percent a year with no perfect bonus, one open loan per farm
-- plus a one-period cooldown per neighbour, expiry after the handover repays the principal with no penalty,
-- abandon after the handover forgives, a balance recheck at the handover, and the due time kept through a save.
-- Entries: the real createFavor / acceptFavorForNPC / generateFavorForNPC, checkFavorProgress (the handover),
-- NPCSystem.serverCompleteFavor (the F6 dialog Collect), serverRecoveryCommand COMPLETE, update (expiry),
-- abandonFavor, exportFavorRecord + the XML writer and reader + restoreFavor. Money is read from addMoney.
--!load: src/utils/NPCFarmIdentity.lua, src/scripts/NPCPersonRoster.lua, src/scripts/NPCFavorSystem.lua, src/scripts/NPCFavorLoan.lua, src/scripts/NPCFavorRecovery.lua, src/events/NPCFavorFlashEvent.lua, src/scripts/NPCFavorFlash.lua, src/events/NPCInteractionEvent.lua, src/NPCSystem.lua, src/scripts/NPCPersonDialog.lua, src/integrations/NPCStateLedgerBridge.lua

-- The offline Lua here has 32-bit integers; game clocks past day 24 need floats (the game uses doubles).
local DAY = 24.0 * 60 * 60 * 1000
local HOUR = 60.0 * 60 * 1000
local NOW = 100 * DAY
TimeHelper = {getGameTimeMs = function() return NOW end}
VectorHelper = VectorHelper or {distance2D = function(x1, z1, x2, z2) local dx, dz = x1 - x2, z1 - z2 return math.sqrt(dx * dx + dz * dz) end}
g_currentMission = {time = 1000, player = {farmId = 1}, environment = {daysPerPeriod = 1}}
FarmManager = FarmManager or {SPECTATOR_FARM_ID = 0, SINGLEPLAYER_FARM_ID = 1, MAX_FARM_ID = 8,
    GUIDED_TOUR_FARM_ID = 14, INVALID_FARM_ID = 15}
FarmManager.MAX_FARM_ID = FarmManager.MAX_FARM_ID or 8
FarmManager.GUIDED_TOUR_FARM_ID = FarmManager.GUIDED_TOUR_FARM_ID or 14
FarmManager.INVALID_FARM_ID = FarmManager.INVALID_FARM_ID or 15
local LIVE = {}
for _, id in ipairs({1, 2, 3}) do LIVE[id] = {farmId = id, name = "Farm " .. id, showInFarmScreen = true, isSpectator = false, money = 20000} end
g_farmManager = {
    getFarmById = function(_, id) return LIVE[id] end,
    getFarms = function(_) return {LIVE[1], LIVE[2], LIVE[3]} end,
}
local moneyCalls = {}
g_currentMission.addMoney = function(_, amount, farmId)
    moneyCalls[#moneyCalls + 1] = {amount = amount, farmId = farmId}
    if LIVE[farmId] then LIVE[farmId].money = LIVE[farmId].money + amount end
end
g_currentMission.getFarmId = function(_, connection) return connection and connection.__farmId or 1 end
MoneyType = MoneyType or { OTHER = 3 }
g_server = {}
math.random = function() return 0.99 end


-- The loan helpers are new; a missing one answers with a marker so the bar reports FAIL rows on the base
-- instead of dying on its first call.
local function missing() return "missing" end
local L_interest = NPCFavorSystem.loanInterest or missing
local L_dueDay = NPCFavorSystem.loanDueDay or missing
local L_isOut = NPCFavorSystem.loanIsOut or missing
local L_refused = NPCFavorSystem.loanCollectionRefused or missing
local function L_block(s, farmId, npcId) if s.loanBlockReason then return s:loanBlockReason(farmId, npcId) end return "missing" end
local function L_export(s) if s.exportLoanCooldowns then return s:exportLoanCooldowns() end return {} end
local function L_import(s, list) if s.importLoanCooldowns then s:importLoanCooldowns(list) end end

local relCalls = {}
local npcs = {}
for id = 11, 13 do
    npcs[#npcs + 1] = {id = id, name = "NPC" .. id, homePosition = {x = 0, y = 0, z = 0}, isActive = true,
        favorCooldown = 0, relationship = 60, personality = "friendly", role = "farmer"}
end
local function newSystem(only)
    local rel = {updateRelationship = function(_, id, amount, why) relCalls[#relCalls + 1] = {id = id, amount = amount, why = why} end}
    local s = NPCFavorSystem.new({activeNPCs = npcs, settings = {enableFavors = false, debugMode = false, favorFrequency = 3},
        relationshipManager = rel, playerPosition = {x = 0, y = 0, z = 0}, playerPositionValid = true})
    if only then
        for _, ft in ipairs(s.favorTypes) do if ft.id == only then s.favorTypes = {ft} break end end
    end
    s:installEmptyFavorSnapshot()
    return s
end
local function credited()
    local total = 0
    for _, m in ipairs(moneyCalls) do total = total + m.amount end
    moneyCalls = {}
    return total
end
local function relTotal(why)
    local t, n = 0, 0
    for _, r in ipairs(relCalls) do if why == nil or r.why == why then t = t + r.amount n = n + 1 end end
    relCalls = {}
    return t, n
end
local sys = newSystem()
local function offer(npc, typeId)
    local f = sys:createFavor(npc, typeId or "loan_money")
    table.insert(sys.activeFavors, f)
    sys:assignRecoveryToken(f)
    return f
end
local function acceptLoan(npc, farmId)
    local f = offer(npc)
    local accepted, why = sys:acceptFavorForNPC(npc.id, farmId, f)
    return f, accepted, why
end
local function resetFarms() for _, id in ipairs({1, 2, 3}) do LIVE[id].money = 20000 end end
local function handover(f) sys:checkFavorProgress(f, 0) end

-- A. Interest: principal x 5.625 percent x periods / 12, the term in periods of the running calendar.
T.eq("149 A1: 5000 over 7 days at 1 day a period (7 periods) is 164", L_interest(5000, 1), 164)
T.eq("149 A2: 5000 over 7 days at 28 days a period is 6", L_interest(5000, 28), 6)
T.eq("149 A3: 5000 at 30 days a period is 5", L_interest(5000, 30), 5)
T.eq("149 A4: a zero or missing principal earns nothing", tostring(L_interest(0, 1)) .. "/" .. tostring(L_interest(nil, 1)), "0/0")
local o1 = sys:createFavor(npcs[1], "loan_money")
T.eq("149 A5: a new loan offer shows the interest, not the flat 1500", o1.reward.money, 164)
g_currentMission.environment.daysPerPeriod = 28.0
T.eq("149 A6: the offer follows the calendar (28 days a period)", sys:createFavor(npcs[1], "loan_money").reward.money, 6)
g_currentMission.environment.daysPerPeriod = 1
do
    local only = newSystem("loan_money")
    local f = only:generateFavorForNPC(npcs[2], true, 2)
    T.ok("149 A7: offer help can make a loan", type(f) == "table" and f.type == "loan_money")
    T.eq("149 A8: the 15 percent offer bonus never raises the interest", f and f.reward.money, 164)
    T.eq("149 A9: the offer bonus still raises the relationship reward", f and f.reward.relationship, math.ceil(25 * 1.15))
end

-- B. The handover: balance rechecked, times stored, interest and offer deadline set.
resetFarms()
local loanB, accB = acceptLoan(npcs[1], 3)
T.eq("149 B1: the loan is accepted", accB ~= nil, true)
NOW = NOW + 2 * HOUR + 17 * 60 * 1000   -- the walk to the neighbour's farm: the term counts from the handover, not the accept
LIVE[3].money = 4999
handover(loanB)
T.eq("149 B2: a farm short of the principal at the handover is not charged", credited(), 0)
T.eq("149 B3: and no loan is out", loanB.taskData.loanAmountDeducted, false)
T.eq("149 B4: and the handover step stays open", loanB.steps[1].completed, false)
T.eq("149 B5: no due time exists before the handover", loanB.taskData.loanDueTime, nil)
LIVE[3].money = 20000
local t0 = NOW
handover(loanB)
T.eq("149 B6: with the money the principal leaves the farm", credited(), -5000)
T.eq("149 B7: the handover time is stored", loanB.taskData.loanHandoverTime, t0)
T.eq("149 B8: the due time is the handover plus 7 game days", loanB.taskData.loanDueTime, t0 + 7 * DAY)
T.eq("149 B9: the offer deadline moves to the due time plus one period", loanB.expirationGameTime, t0 + 7 * DAY + DAY)
T.eq("149 B10: the money reward is the interest", loanB.reward.money, 164)
do
    local hours = math.ceil((t0 + 7 * DAY) / HOUR)
    local d, h = L_dueDay(loanB)
    T.eq("149 B11: the due day and hour (rounded up) are given for the client row", tostring(d) .. "/" .. tostring(h),
        math.floor(hours / 24) .. "/" .. (hours % 24))
    local row = NPCSystem.describeWorkRow(setmetatable({favorSystem = sys}, {__index = NPCSystem}), loanB, {farmId = 3})
    T.eq("149 B11b: the work row carries them", tostring(row.loanDueDay) .. "/" .. tostring(row.loanDueHour), tostring(d) .. "/" .. tostring(h))
end
T.eq("149 B12: the handover step is done", loanB.steps[1].completed, true)
handover(loanB)
T.eq("149 B13: the handover pays out once", credited(), 0)

-- B2. The interest and the grace follow the calendar at the handover, not the one the offer was made under.
do
    resetFarms(); moneyCalls = {}
    NOW = 150 * DAY
    local lb = acceptLoan(npcs[2], 1)
    T.eq("149 B14: the offer was made at 1 day a period and shows 164", lb.reward.money, 164)
    g_currentMission.environment.daysPerPeriod = 28.0
    handover(lb); credited()
    T.eq("149 B15: at the handover the interest is the 28 day a period interest", lb.reward.money, 6)
    T.eq("149 B16: and the grace is one 28 day period", lb.expirationGameTime, NOW + 7 * DAY + 28 * DAY)
    g_currentMission.environment.daysPerPeriod = 1
    sys:abandonFavor(lb.id)
    moneyCalls = {}; relCalls = {}
end

-- C. Collection: refused before the due time by every path, allowed at it, interest only, no perfect bonus.
local owner = {connectionId = "user:c", farmId = 3, isMaster = false}
local function stubSelf()
    return {isPersonActionable = function() return true end, favorSystem = sys, syncDirty = false,
        _selectedWorkRecord = NPCSystem._selectedWorkRecord}
end
local function dialogCollect(f)
    local self = stubSelf()
    return NPCSystem.serverCompleteFavor(self, npcs[1], 3, {token = f.recoveryToken, recordRevision = f.recordRevision or 0})
end
NOW = t0 + 7 * DAY - HOUR
T.eq("149 C1: one game hour before the due time the row cannot complete", NPCPersonDialog.completionEligible(loanB), false)
local okC2, keyC2 = dialogCollect(loanB)
T.eq("149 C2: the dialog Collect is refused before the due time", okC2, false)
T.eq("149 C3: with the not-ready answer", keyC2, "npc_dialog_refused_not_ready")
T.eq("149 C4: completeFavor itself refuses", sys:completeFavor(loanB.id), false)
T.eq("149 C5: no money moved", credited(), 0)
T.eq("149 C6: the loan is still open and the repay step undone", loanB.status .. tostring(loanB.steps[2].completed), "activefalse")
-- the recovery Complete path (a resumed row marked legacy), same gate
do
    local legacy = loanB
    legacy.recoveredFromLegacy = true
    local view = sys:serverRecoveryView(owner, "1", "")
    local r = sys:serverRecoveryCommand(owner, {requestId = "2", collectionRevision = view.collectionRevision,
        recordRevision = tostring(legacy.recordRevision or 0), token = tostring(legacy.recoveryToken),
        op = NPCFavorRecovery.OP_COMPLETE, targetFarmId = nil, originatingViewRequestId = "1"})
    T.ok("149 C7: the recovery Complete is refused before the due time", r ~= nil and r.result ~= NPCFavorRecovery.RESULT_OK)
    T.eq("149 C8: it moved no money", credited(), 0)
    T.eq("149 C9: the refusal leaves the repay step undone", loanB.steps[2].completed, false)
    legacy.awaitingConfirmation = true
    local view3 = sys:serverRecoveryView(owner, "3", "")
    local r3 = sys:serverRecoveryCommand(owner, {requestId = "4", collectionRevision = view3.collectionRevision,
        recordRevision = tostring(legacy.recordRevision or 0), token = tostring(legacy.recoveryToken),
        op = NPCFavorRecovery.OP_COMPLETE, targetFarmId = nil, originatingViewRequestId = "3"})
    T.eq("149 C20: the recovery Complete through awaiting confirmation is refused with the not-ready answer before the due time",
        tostring(r3 and r3.result) .. "/" .. tostring(r3 and r3.messageKey), NPCFavorRecovery.RESULT_REFUSED .. "/npc_dialog_refused_not_ready")
    T.eq("149 C21: and it moved no money", credited(), 0)
    legacy.awaitingConfirmation = false
    legacy.recoveredFromLegacy = false
end
NOW = t0 + 7 * DAY
loanB.expirationTime = loanB.createdTime + 10 * DAY   -- would make any non-loan completion "perfect"
loanB.completionDuration = 1
T.eq("149 C10: at the due time the row can complete", NPCPersonDialog.completionEligible(loanB), true)
relCalls = {}
local okC11 = dialogCollect(loanB)
T.eq("149 C11: the dialog Collect works at the due time", okC11, true)
T.eq("149 C12: principal plus interest, nothing else", credited(), 5000 + 164)
local relSum, relN = relTotal()
T.eq("149 C13: one trust gain of +25 and no perfect-bonus gain", relSum .. "/" .. relN, "25/1")
T.eq("149 C14: the repayment is marked collected", loanB.repaymentCollected, true)
T.eq("149 C15: the favour is completed", loanB.status, "completed")

-- C2. A late collection pays the same fixed interest.
resetFarms(); relCalls = {}; moneyCalls = {}
NOW = 200 * DAY
local loanL = acceptLoan(npcs[3], 1)
handover(loanL); credited()
NOW = NOW + 10 * DAY
T.eq("149 C16: ten days after the handover (3 past due) the loan can be collected", sys:completeFavor(loanL.id), true)
T.eq("149 C17: late collection pays the same 164 interest", credited(), 5000 + 164)

-- D. Expiry. After the handover the neighbour repays the principal and nothing is lost; before it nothing moves.
resetFarms(); relCalls = {}; moneyCalls = {}
NOW = 300 * DAY
local loanD = acceptLoan(npcs[1], 3)
handover(loanD); credited()
NOW = NOW + 7 * DAY + DAY + 1   -- past the due time plus one period of grace
sys:update(0)
T.eq("149 D1: expiry after the handover repays the principal, no interest", credited(), 5000)
T.eq("149 D2: with no trust penalty", select(2, relTotal()), 0)
T.eq("149 D3: the loan is failed and gone from the open list", loanD.status .. "/" .. #sys.activeFavors, "failed/0")
T.eq("149 D4: the repayment is marked collected", loanD.repaymentCollected, true)
-- before the handover
NOW = 400 * DAY
local loanE = acceptLoan(npcs[1], 3)
LIVE[3].money = 100   -- cannot fund it, so no handover
handover(loanE)
NOW = NOW + 7 * DAY   -- past the 168 h offer deadline, no handover ever happened
sys:update(0)
T.eq("149 D5: expiry before the handover moves no money", credited(), 0)
T.eq("149 D6: and costs no trust", select(2, relTotal()), 0)
T.eq("149 D7: the loan is failed", loanE.status, "failed")
resetFarms()
-- an offer nobody accepted
NOW = 500 * DAY
local loanP = offer(npcs[2])
NOW = NOW + 8 * DAY
sys:update(0)
T.eq("149 D8: a loan offer nobody accepted lapses with no trust penalty", select(2, relTotal()), 0)
-- control: an ordinary favour that expires still takes its penalty (the harness does see penalties)
NOW = 600 * DAY
local fence = offer(npcs[2], "fix_fence")
NOW = NOW + 2 * DAY
sys:update(0)
T.eq("149 D9: control, a fence favour that expires still costs trust", relTotal("favor_failed"), -2)

-- D10. A loan out whose owner farm is gone is not failed and not lost: nothing moves, the row stays.
do
    resetFarms(); moneyCalls = {}
    NOW = 650 * DAY
    local lo = acceptLoan(npcs[3], 3)
    handover(lo); credited()
    lo.ownerFarmId = FarmManager.INVALID_FARM_ID
    T.eq("149 D10: failing a loan whose owner farm is invalid is refused", sys:failFavor(lo.id, "time_expired"), false)
    T.eq("149 D11: no money moved and the row is still open", credited() .. "/" .. lo.status .. "/" .. tostring(lo.repaymentCollected), "0/active/false")
    lo.ownerFarmId = 3
    sys:abandonFavor(lo.id)
    credited(); relTotal()
end

-- C3. A loan that says it is awaiting confirmation is still not collectable before its due time.
do
    resetFarms(); moneyCalls = {}
    NOW = 660 * DAY
    local la = acceptLoan(npcs[1], 3)
    handover(la); credited()
    la.awaitingConfirmation = true
    local ok1, key1 = dialogCollect(la)
    T.eq("149 C18: Collect through the awaiting-confirmation condition is refused before the due time", tostring(ok1) .. "/" .. tostring(key1), "false/npc_dialog_refused_not_ready")
    T.eq("149 C19: it leaves the flag and the money alone", tostring(la.awaitingConfirmation) .. "/" .. credited() .. "/" .. la.status, "true/0/active")
    la.awaitingConfirmation = false
    sys:abandonFavor(la.id)
    credited(); relTotal()
end

-- E. Abandon.
resetFarms(); moneyCalls = {}; relCalls = {}
NOW = 700 * DAY
local loanF = acceptLoan(npcs[1], 3)
handover(loanF); credited()
T.eq("149 E1: abandon after the handover succeeds", sys:abandonFavor(loanF.id), true)
T.eq("149 E2: the debt is forgiven, nothing is refunded", credited(), 0)
T.eq("149 E3: no trust penalty", select(2, relTotal()), 0)
T.eq("149 E4: the outcome says forgiven and the repayment is not collected", tostring(loanF.loanOutcome) .. "/" .. tostring(loanF.repaymentCollected), "forgiven/false")
NOW = NOW + 20 * DAY
T.eq("149 E3b: a forgiven loan cannot be completed afterwards for money", (function() sys:completeFavor(loanF.id) return credited() end)(), 0)
NOW = 800 * DAY
local loanG = acceptLoan(npcs[2], 3)
T.eq("149 E5: abandon before the handover succeeds", sys:abandonFavor(loanG.id), true)
T.eq("149 E6: it moves nothing and costs no trust", credited() .. "/" .. select(2, relTotal()), "0/0")
NOW = 900 * DAY
local fence2 = offer(npcs[2], "fix_fence")
sys:acceptFavorForNPC(12, 3, fence2)
sys:abandonFavor(fence2.id)
T.eq("149 E7: control, abandoning a fence favour still costs half its penalty", relTotal("favor_abandoned"), -1)

-- F. One open loan per farm and a one-period cooldown per (farm, neighbour).
sys = newSystem(); resetFarms(); moneyCalls = {}; relCalls = {}
NOW = 1000 * DAY
local loanType = sys:getFavorTypeById("loan_money")
local first = acceptLoan(npcs[1], 3)
T.eq("149 F1: farm 3 takes a loan from neighbour 11", first.status, "active")
local second, acc2, why2 = acceptLoan(npcs[2], 3)
T.eq("149 F2: a second loan for the same farm is refused", acc2, nil)
T.eq("149 F3: with the open-loan answer", why2, "npc_dialog_refused_loan_open")
T.eq("149 F4: the refused offer stays pending", second.status, "pending")
T.eq("149 F5: offer help for farm 3 sees the open loan", sys:checkFavorRequirements(npcs[2], loanType, 3), false)
T.eq("149 F6: another farm is not blocked by it", sys:checkFavorRequirements(npcs[2], loanType, 2), true)
local third, acc3 = acceptLoan(npcs[2], 2)
T.eq("149 F7: another farm takes a loan from the same kind of neighbour", acc3 ~= nil, true)
handover(first); handover(third); credited()
NOW = NOW + 7 * DAY
local closedAt = NOW
T.eq("149 F8: farm 3 repays at the due time", sys:completeFavor(first.id), true)
T.eq("149 F9: the open loan is gone, a different neighbour is allowed at once", sys:checkFavorRequirements(npcs[2], loanType, 3), true)
T.eq("149 F10: the same neighbour is blocked for one period", sys:checkFavorRequirements(npcs[1], loanType, 3), false)
local again, accA, whyA = acceptLoan(npcs[1], 3)
T.eq("149 F11: accepting again from the same neighbour is refused for the cooldown", tostring(accA) .. "/" .. tostring(whyA), "nil/npc_dialog_refused_loan_cooldown")
do
    local only = newSystem("loan_money")
    only.loanCooldowns = sys.loanCooldowns
    T.eq("149 F12: offer help through the same cooldown makes nothing", only:generateFavorForNPC(npcs[1], true, 3), nil)
end
NOW = closedAt + DAY - 1
T.eq("149 F13: one ms before the period ends it still holds", sys:checkFavorRequirements(npcs[1], loanType, 3), false)
NOW = closedAt + DAY
T.eq("149 F13b: another farm is not held by farm 3's cooldown with the same neighbour", (function()
    NOW = closedAt + HOUR
    local r = sys:checkFavorRequirements(npcs[1], loanType, 1)
    NOW = closedAt + DAY
    return r
end)(), true)
T.eq("149 F14: at the period end it is allowed", sys:checkFavorRequirements(npcs[1], loanType, 3), true)
g_currentMission.environment.daysPerPeriod = 28.0
NOW = closedAt + 7 * DAY   -- a different calendar changes the next cooldown, not the stored end of this one
T.eq("149 F15: the stored end time does not move with the calendar", sys:checkFavorRequirements(npcs[1], loanType, 3), true)
g_currentMission.environment.daysPerPeriod = 1
-- the cooldown also follows an expiry and an abandon, and is saved
do
    local s2 = newSystem(); NOW = 1100 * DAY; resetFarms()
    local old = sys; sys = s2
    local a = acceptLoan(npcs[1], 3); handover(a)
    sys:failFavor(a.id, "time_expired")
    T.eq("149 F16: an expired loan that was handed over starts the cooldown", L_block(sys, 3, 11), "cooldown")
    local b = acceptLoan(npcs[3], 3)
    T.eq("149 F17: the other neighbour is not blocked by that cooldown", b.status, "active")
    handover(b)
    sys:abandonFavor(b.id)
    T.eq("149 F18: an abandoned loan that was handed over starts the cooldown", L_block(sys, 3, 13), "cooldown")
    local c = acceptLoan(npcs[2], 3)
    sys:abandonFavor(c.id)   -- accepted, never handed over
    T.eq("149 F19: a loan abandoned before the handover starts no cooldown", L_block(sys, 3, 12), nil)
    local list = L_export(sys)
    T.eq("149 F20: the saved cooldown list has the two ended loans", #list, 2)
    local s3 = newSystem(); L_import(s3, list)
    sys = s3
    T.eq("149 F21: a reloaded system keeps the cooldown", tostring(L_block(sys, 3, 11)) .. "/" .. tostring(L_block(sys, 3, 13)), "cooldown/cooldown")
    NOW = NOW + DAY
    T.eq("149 F22: and releases it at the period end", tostring(L_block(sys, 3, 11)), "nil")
    sys = old
end

-- H. A loan that was never handed over pays no interest when it is completed (nothing was lent).
sys = newSystem(); resetFarms(); moneyCalls = {}; relCalls = {}
NOW = 1200 * DAY
local loanN = acceptLoan(npcs[1], 1)
T.eq("149 H1: completing a loan never handed over pays nothing (no principal, no interest)", (function()
    credited()
    sys:completeFavor(loanN.id)
    return credited()
end)(), 0)

-- F2. A deleted farm's cooldown goes with it, so a new farm with the same number does not inherit it.
do
    sys = newSystem(); resetFarms(); moneyCalls = {}
    NOW = 1300 * DAY
    local a = acceptLoan(npcs[1], 3); handover(a)
    sys:completeFavor(a.id)   -- not due yet: refused
    NOW = NOW + 7 * DAY
    sys:completeFavor(a.id)
    T.eq("149 F23: farm 3 has a cooldown with neighbour 11", L_block(sys, 3, 11), "cooldown")
    local live3 = LIVE[3]
    LIVE[3] = nil   -- the farm is deleted
    sys:onFarmDeleted(3)
    T.eq("149 F24: the deleted farm's cooldown is dropped", tostring(L_block(sys, 3, 11)), "nil")
    LIVE[3] = live3
    local b = acceptLoan(npcs[2], 3); handover(b)
    b.status = "paused_recovery"; b.recoveryReason = "owner_farm_deleted"; b.originalOwnerFarmId = 3
    b.ownerFarmId = FarmManager.INVALID_FARM_ID
    for i, f in ipairs(sys.activeFavors) do if f == b then table.remove(sys.activeFavors, i) break end end
    table.insert(sys.recoveryFavors, b)
    T.eq("149 F25: an orphaned loan of a deleted farm does not block a new farm with the same number", tostring(L_block(sys, 3, 12)), "nil")
end

-- G. The due time survives a save and a reload (the XML writer and reader, restoreFavor), exactly.
local function newXmlMock()
    local store = {}
    local m = {store = store}
    m.setInt = function(_, k, v) store[k] = v end
    m.setFloat = function(_, k, v) store[k] = (type(v) == "number") and string.unpack and v or v end
    m.setString = function(_, k, v) store[k] = v end
    m.setBool = function(_, k, v) store[k] = v end
    local function get(_, k, default) if store[k] ~= nil then return store[k] end return default end
    m.getInt, m.getFloat, m.getString, m.getBool = get, get, get, get
    m.hasProperty = function(_, k) return store[k] ~= nil end
    return m
end
sys = newSystem(); resetFarms(); moneyCalls = {}; relCalls = {}
NOW = 1000 * DAY + 12345   -- an odd millisecond far past what a float32 can hold exactly
local g = acceptLoan(npcs[1], 3)
handover(g); credited()
local dueG = NOW + 7 * DAY
local handoverG = NOW
local flat = sys:exportFavorRecord(g)
local xml = newXmlMock()
NPCSystem.writeFavorRecordXML(xml, "r", flat)
local back = NPCSystem.readFavorRecordXML(xml, "r")
T.eq("149 G1: the due time round-trips through the XML exactly", back.loanDueTime, dueG)
T.eq("149 G2: the handover time round-trips exactly", back.loanHandoverTime, handoverG)
T.eq("149 G3: the interest rides in the saved reward", back.rewardMoney, 164)
NOW = NOW + 2 * DAY   -- the reload happens two days after the handover
local fresh = newSystem()
local rec = fresh:restoreFavor(back)
T.ok("149 G4: the favour is restored", type(rec) == "table")
T.eq("149 G5: the restored due time is the saved one, not one term after the reload", rec and rec.taskData.loanDueTime, dueG)
T.eq("149 G6: the restored loan is still out", rec and L_isOut(rec), true)
T.eq("149 G7: the restored interest is the saved one", rec and rec.reward.money, 164)
T.eq("149 G8: a reload does not make it collectable early", rec and L_refused(rec, dueG - 1), true)
T.eq("149 G9: and it is collectable at the due time", rec and L_refused(rec, dueG), false)
-- an old save: a loan handed over, no due time (and the old flat 1500 reward)
do
    local old = {npcId = 11, npcName = "NPC11", type = "loan_money", description = "Loan", timeRemaining = 80000,
        progress = 50, awaitingConfirmation = false, ownerFarmId = 3, rewardPaid = false, repaymentCollected = false,
        loanAmount = 5000, loanAmountDeducted = true, rewardMoney = 1500, rewardRelationship = 25}
    local s4 = newSystem()
    local r4 = s4:restoreFavor(old)
    T.ok("149 G10: an old save with a loan out restores", type(r4) == "table")
    T.eq("149 G11: its due time defaults to one term after the load", r4 and r4.taskData.loanDueTime, NOW + 7 * DAY)
    T.eq("149 G12: and its interest is the new rate, not the old flat 1500", r4 and r4.reward.money, 164)
    T.eq("149 G13: it cannot be collected on the day it loads", r4 and L_refused(r4, NOW), true)
    local never = {npcId = 11, npcName = "NPC11", type = "loan_money", description = "Loan", timeRemaining = 80000,
        progress = 0, ownerFarmId = 3, rewardPaid = false, repaymentCollected = false,
        loanAmount = 5000, loanAmountDeducted = false, rewardMoney = 1500}
    local r5 = s4:restoreFavor(never)
    T.eq("149 G14: a restored loan that was never handed over has no due time", r5 and r5.taskData.loanDueTime, nil)
    T.eq("149 G14b: and still shows the interest as its offer, not the old flat 1500", r5 and r5.reward.money, 164)
end
-- the save written just before this change: schema 1, active, a loan out, no due time and a short time left
do
    local old = sys:exportFavorRecord(g)
    old.loanDueTime, old.loanHandoverTime = nil, nil
    old.rewardMoney = 1500
    old.timeRemaining = 2 * DAY
    local s6 = newSystem()
    local r6 = s6:restoreFavor(old)
    T.eq("149 G19: the schema 1 row of an older build restores active", r6 and r6.status, "active")
    T.eq("149 G20: its due time is one term after the load", r6 and r6.taskData.loanDueTime, NOW + 7 * DAY)
    T.ok("149 G21: its deadline (2 days left in the save) is moved to the due time plus one period",
        r6 ~= nil and r6.expirationGameTime ~= nil and r6.taskData.loanDueTime ~= nil and r6.expirationGameTime >= r6.taskData.loanDueTime + DAY)
    NOW = NOW + 3 * DAY
    s6:update(0)
    T.eq("149 G22: three days later the loan has not expired before its due time", r6 and r6.status, "active")
    NOW = NOW - 3 * DAY
end
-- an older build's paused loan (schema 1, paused for a waiting neighbour, no due time): resuming it must not leave
-- the deadline before the due time
do
    local sp = newSystem(); resetFarms(); moneyCalls = {}
    local lp = sp:createFavor(npcs[1], "loan_money")
    table.insert(sp.activeFavors, lp); sp:assignRecoveryToken(lp)
    sp:acceptFavorForNPC(11, 3, lp)
    sp:checkFavorProgress(lp, 0); credited()
    sp:pauseWorkForPerson(11)
    local flat = sp:exportFavorRecord(lp)
    flat.loanDueTime, flat.loanHandoverTime, flat.rewardMoney, flat.timeRemaining = nil, nil, 1500, 2 * DAY
    local s7 = newSystem()
    local r7 = s7:restoreFavor(flat)
    T.eq("149 G23: the old paused loan restores paused", r7 and r7.status, "paused_recovery")
    T.eq("149 G24: and it can resume", r7 ~= nil and s7:resumeRecoveryRecord(r7, 3), true)
    T.ok("149 G25: after the resume its deadline is not before the due time plus one period",
        r7 ~= nil and r7.expirationGameTime ~= nil and r7.taskData.loanDueTime ~= nil and r7.expirationGameTime >= r7.taskData.loanDueTime + DAY)
end
-- a pause and resume keep the due time and never put the deadline before it
do
    local dueBefore = g.taskData.loanDueTime
    T.eq("149 G15: the person going waiting pauses the loan", sys:pauseWorkForPerson(11), 1)
    NOW = NOW + 3 * DAY
    local resumed = sys:resumeRecoveryRecord(g, 3)
    T.eq("149 G16: it resumes", resumed, true)
    T.eq("149 G17: the due time is unchanged by the pause", g.taskData.loanDueTime, dueBefore)
    T.ok("149 G18: the deadline after the resume is not before the due time", dueBefore ~= nil and g.expirationGameTime >= dueBefore)
end
