#!/usr/bin/env python3
"""NPC-149: does the loan-terms bar catch wrong versions of the loan?
Each mutation edits src once (the anchor must apply exactly once) and requires the bar
NPC-149-loan_terms_entry_point_test.lua to go RED with named FAIL rows (a Lua crash is not a kill).
Every target is restored in a finally and proved by sha256. Run from tools/test: python3 mutate_npc_149_loan_terms.py"""
import hashlib, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
FS = os.path.join(ROOT, "src", "scripts", "NPCFavorSystem.lua")
FR = os.path.join(ROOT, "src", "scripts", "NPCFavorRecovery.lua")
FP = os.path.join(ROOT, "src", "scripts", "NPCPersonDialog.lua")
FL = os.path.join(ROOT, "src", "scripts", "NPCFavorLoan.lua")
FN = os.path.join(ROOT, "src", "NPCSystem.lua")
BAR = "NPC-149-loan_terms_entry_point_test.lua"

MUTATIONS = [
    ("term-six-days", FL, "NPCFavorSystem.LOAN_TERM_DAYS = 7", "NPCFavorSystem.LOAN_TERM_DAYS = 6"),
    ("rate-wrong", FL, "NPCFavorSystem.LOAN_ANNUAL_RATE = 0.05625", "NPCFavorSystem.LOAN_ANNUAL_RATE = 0.0625"),
    ("periods-per-year-wrong", FL, "NPCFavorSystem.LOAN_PERIODS_PER_YEAR = 12", "NPCFavorSystem.LOAN_PERIODS_PER_YEAR = 1"),
    ("interest-ignores-calendar", FL, "local periods = NPCFavorSystem.LOAN_TERM_DAYS / dpp", "local periods = NPCFavorSystem.LOAN_TERM_DAYS"),
    ("collect-gate-off", FL, "return t < favor.taskData.loanDueTime", "return false"),
    ("collect-gate-off-by-one", FL, "return t < favor.taskData.loanDueTime", "return t <= favor.taskData.loanDueTime"),
    ("complete-gate-removed", FS, "    if NPCFavorSystem.loanCollectionRefused(favor) then\n        return false\n    end\n    -- A loan already settled", "    if false then\n        return false\n    end\n    -- A loan already settled"),
    ("dialog-eligibility-ungated", FP, "if priorDone and step.isLoanRepayStep and NPCFavorSystem ~= nil", "if false and step.isLoanRepayStep and NPCFavorSystem ~= nil"),
    ("due-counted-from-accept", FL, "td.loanDueTime = now + NPCFavorSystem.loanTermMs()\n    favor.reward = favor.reward or {}\n    favor.reward.money = NPCFavorSystem.loanInterest(td.loanAmount)", "td.loanDueTime = (favor.startTime or now) + NPCFavorSystem.loanTermMs()\n    favor.reward = favor.reward or {}\n    favor.reward.money = NPCFavorSystem.loanInterest(td.loanAmount)"),
    ("deadline-not-moved", FL, "    favor.expirationGameTime = td.loanDueTime + NPCFavorSystem.loanPeriodMs()", "    favor.expirationGameTime = favor.expirationGameTime"),
    ("grace-missing", FL, "favor.expirationGameTime = td.loanDueTime + NPCFavorSystem.loanPeriodMs()", "favor.expirationGameTime = td.loanDueTime"),
    ("handover-balance-not-rechecked", FS, "if farm == nil or (tonumber(farm.money) or 0) < loanAmount then", "if false then"),
    ("handover-interest-not-set", FL, "    favor.reward = favor.reward or {}\n    favor.reward.money = NPCFavorSystem.loanInterest(td.loanAmount)\n    favor.expirationGameTime", "    favor.reward = favor.reward or {}\n    favor.expirationGameTime"),
    ("expiry-does-not-repay", FS, "g_currentMission:addMoney(tonumber(favor.taskData.loanAmount) or 5000, favor.ownerFarmId, MoneyType.OTHER, true)", "g_currentMission:addMoney(0, favor.ownerFarmId, MoneyType.OTHER, true)"),
    ("expiry-repays-even-unlent", FS, "    if loanWasOut then\n        -- Like completeFavor: no ordinary owner farm", "    if isLoan then\n        -- Like completeFavor: no ordinary owner farm"),
    ("expiry-keeps-penalty", FS, "    if not isLoan then\n        self:applyFavorPenalties(favor)", "    if true then\n        self:applyFavorPenalties(favor)"),
    ("abandon-keeps-penalty", FS, "    if favor.penalty and not isLoan then", "    if favor.penalty then"),
    ("abandon-refunds", FS, "if loanWasOut then favor.loanOutcome = \"forgiven\" end", "if loanWasOut then favor.loanOutcome = \"forgiven\" g_currentMission:addMoney(tonumber(favor.taskData.loanAmount) or 0, favor.ownerFarmId, MoneyType.OTHER, true) end"),
    ("perfect-bonus-applies-to-loans", FS, "if not contributed and not isLoan and favor.completionDuration", "if not contributed and favor.completionDuration"),
    ("offer-bonus-raises-interest", FS, "                if favor.type ~= \"loan_money\" then\n                    favor.reward.money    =", "                if true then\n                    favor.reward.money    ="),
    ("unlent-loan-pays-interest", FS, "            favor.reward.money = 0\n", "            favor.reward.money = favor.reward.money\n"),
    ("settled-loan-completable", FS, "    if favor.loanOutcome ~= nil then\n        return false\n    end\n    local loanWasOut", "    if false then\n        return false\n    end\n    local loanWasOut"),
    ("open-loan-not-checked", FL, "and (favor.ownerFarmId == farmId or favor.originalOwnerFarmId == farmId) then\n                return \"open\"", "and false then\n                return \"open\""),
    ("accept-skips-loan-check", FS, "            if favor.type == \"loan_money\" then\n                local why = self:loanBlockReason(farmId, npcId)", "            if false then\n                local why = self:loanBlockReason(farmId, npcId)"),
    ("offer-help-skips-loan-check", FS, "    if favorType.id == \"loan_money\" and actingFarmId ~= nil\n        and self:loanBlockReason", "    if false and actingFarmId ~= nil\n        and self:loanBlockReason"),
    ("cooldown-length-zero", FL, "        now + NPCFavorSystem.loanPeriodMs()\n    if self.npcSystem", "        now\n    if self.npcSystem"),
    ("cooldown-keyed-per-neighbour", FL, "return tostring(farmId) .. \":\" .. tostring(npcId)", "return \"0:\" .. tostring(npcId)"),
    ("cooldown-keyed-per-farm", FL, "return tostring(farmId) .. \":\" .. tostring(npcId)", "return tostring(farmId) .. \":0\""),
    ("cooldown-after-unlent-abandon", FS, "    if loanWasOut then self:startLoanCooldown(favor) end\n\n    -- Apply penalties (smaller than for failure)", "    self:startLoanCooldown(favor)\n\n    -- Apply penalties (smaller than for failure)"),
    ("due-time-not-saved", FR, "loanDueTime = isFiniteNumber(td.loanDueTime) and td.loanDueTime or nil,", "loanDueTime = nil,"),
    ("due-time-not-written", FN, "    if xmlIsNumber(flat.loanDueTime) then", "    if false then"),
    ("due-time-not-restored", FR, "loanDueTime = isFiniteNumber(saved.loanDueTime) and saved.loanDueTime or nil,", "loanDueTime = nil,"),
    ("old-save-due-immediately", FL, "td.loanDueTime = t + NPCFavorSystem.loanTermMs()", "td.loanDueTime = t"),
    ("restore-keeps-old-flat-reward", FR, "        elseif loanAmountValue ~= nil then\n            reward.money = NPCFavorSystem.loanInterest(loanAmountValue)\n", "        elseif loanAmountValue ~= nil then\n"),
    ("cooldown-not-saved", FL, "if farmId ~= nil and isFiniteNumber(untilTime) and untilTime > now then", "if false then"),
    ("cooldown-not-restored", FL, "            self.loanCooldowns[NPCFavorSystem.loanCooldownKey(e.farmId, e.npcId)] = e.untilTime", "            self.loanCooldowns[NPCFavorSystem.loanCooldownKey(e.farmId, e.npcId)] = nil"),
    ("old-active-loan-deadline-not-aligned", FR, "        NPCFavorSystem.alignLoanDeadline(record)\n        return \"active\"", "        return \"active\""),
    ("old-paused-loan-deadline-not-aligned", FR, "    NPCFavorSystem.alignLoanDeadline(favor)\n    self:bumpRecordRevision(favor)", "    self:bumpRecordRevision(favor)"),
    ("deleted-farm-cooldown-kept", FR, "    if self.dropLoanCooldownsForFarm ~= nil then self:dropLoanCooldownsForFarm(farmId) end\n    return orphanRowsOwnedBy(self, farmId)\nend\n\n--- FARM_CREATED", "    return orphanRowsOwnedBy(self, farmId)\nend\n\n--- FARM_CREATED"),
    ("dialog-confirmation-bypasses-due-gate", FN, "        and NPCFavorSystem.loanCollectionRefused(record) then\n        return false, \"npc_dialog_refused_not_ready\"", "        and false then\n        return false, \"npc_dialog_refused_not_ready\""),
    ("recovery-confirmation-bypasses-due-gate", FR, "            if NPCFavorSystem.loanCollectionRefused(record) then\n                return reply", "            if false then\n                return reply"),
    ("expiry-without-owner-loses-principal", FS, "        if not NPCFarmIdentity.isOrdinaryFarmId(favor.ownerFarmId) then\n            return false\n        end\n        g_currentMission:addMoney(tonumber(favor.taskData.loanAmount)", "        if false then\n            return false\n        end\n        g_currentMission:addMoney(tonumber(favor.taskData.loanAmount)"),
    ("orphan-loan-blocks-new-farm", FL, '                and favor.recoveryReason ~= "owner_farm_deleted"\n', ''),
    ("due-hour-rounded-down", FL, "local hours = math.ceil(due / (NPCFavorSystem.LOAN_DAY_MS / 24))", "local hours = math.floor(due / (NPCFavorSystem.LOAN_DAY_MS / 24))"),
]

def sha(p): return hashlib.sha256(open(p, "rb").read()).hexdigest()
def run():
    r = subprocess.run(["node", "run-tests.mjs"], cwd=HERE, capture_output=True, text=True)
    out = r.stdout + r.stderr
    lines = [l for l in out.splitlines() if BAR in l or "FAIL 149" in l]
    crash = any("Lua error" in l for l in lines)
    fails = [l for l in lines if "FAIL 149" in l]
    return crash, fails

killed = 0
for name, path, old, new in MUTATIONS:
    orig = open(path, newline="").read()
    nl = "\r\n" if "\r\n" in orig else "\n"
    o, n = old.replace("\n", nl), new.replace("\n", nl)
    h = sha(path)
    if orig.count(o) != 1:
        print("ANCHOR-FAIL", name, orig.count(o)); sys.exit(2)
    try:
        open(path, "w", newline="").write(orig.replace(o, n))
        crash, fails = run()
    finally:
        open(path, "w", newline="").write(orig)
        assert sha(path) == h, "not restored: " + path
    ok = bool(fails) and not crash
    killed += ok
    print(("KILLED  " if ok else "SURVIVED" if not crash else "CRASH   "), name, len(fails), "rows")
print("killed %d/%d" % (killed, len(MUTATIONS)))
sys.exit(0 if killed == len(MUTATIONS) else 1)
