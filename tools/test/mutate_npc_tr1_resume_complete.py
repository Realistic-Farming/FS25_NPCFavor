#!/usr/bin/env python3
"""NPC-TR1: does the resume/complete bar catch wrong versions of the fix?
Each mutation edits src once (anchor must apply exactly once) and requires the bar
NPC-TR1-resume_complete_entry_point_test.lua to go RED with named FAIL rows (a Lua crash is not a kill).
Every target is restored in a finally and proved by sha256. Run from tools/test: python3 mutate_npc_tr1_resume_complete.py"""
import hashlib, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
FS = os.path.join(ROOT, "src", "scripts", "NPCFavorSystem.lua")
FR = os.path.join(ROOT, "src", "scripts", "NPCFavorRecovery.lua")
BAR = "NPC-TR1-resume_complete_entry_point_test.lua"

MUTATIONS = [
    ("resume-always-legacy", FR, "favor.recoveredFromLegacy = legacyRow", "favor.recoveredFromLegacy = true"),
    ("resume-never-legacy", FR, "favor.recoveredFromLegacy = legacyRow", "favor.recoveredFromLegacy = false"),
    ("legacy-unknown-clause-dropped", FR, "local legacyRow = favor.recoveryReason == NPCFavorRecovery.REASON_LEGACY_ACCEPTANCE_UNKNOWN\n        or not stepsKnown", "local legacyRow = false\n        or not stepsKnown"),
    ("steps-known-clause-dropped", FR, "        or not stepsKnown\n", "        or false\n"),
    ("owner-change-clause-dropped", FR, "        or favor.originalOwnerFarmId == nil or favor.originalOwnerFarmId ~= targetFarmId\n", ""),
    ("owner-nil-clause-dropped", FR, "or favor.originalOwnerFarmId == nil or favor.originalOwnerFarmId ~= targetFarmId", "or favor.originalOwnerFarmId ~= nil and favor.originalOwnerFarmId ~= targetFarmId"),
    ("all-done-not-allowed", FR, "if not eligible and not allDone then", "if not eligible then"),
    ("all-done-always-allowed", FR, "if not eligible and not allDone then", "if false then"),
    ("steps-known-inverted", FR, "local stepsKnown = type(favor.steps) == \"table\" and #favor.steps > 0", "local stepsKnown = not (type(favor.steps) == \"table\" and #favor.steps > 0)"),
    ("complete-check-skipped-by-count", FR, "if type(record.steps) == \"table\" and #record.steps > 0 then\n                local eligible", "if type(record.steps) == \"table\" and #record.steps > 99 then\n                local eligible"),
    ("complete-eligibility-ignored", FR, "                if not eligible and not allDone then\n                    return reply(NPCFavorRecovery.RESULT_REFUSED, \"npc_dialog_refused_not_ready\")", "                if false then\n                    return reply(NPCFavorRecovery.RESULT_REFUSED, \"npc_dialog_refused_not_ready\")"),
    ("complete-eligibility-inverted", FR, "                if not eligible and not allDone then\n                    return reply(NPCFavorRecovery.RESULT_REFUSED, \"npc_dialog_refused_not_ready\")", "                if eligible and not allDone then\n                    return reply(NPCFavorRecovery.RESULT_REFUSED, \"npc_dialog_refused_not_ready\")"),
    ("complete-refusal-answers-ok", FR, "                    return reply(NPCFavorRecovery.RESULT_REFUSED, \"npc_dialog_refused_not_ready\")", "                    return reply(NPCFavorRecovery.RESULT_OK, \"npc_recovery_ok_completed\")"),
    ("complete-step-not-marked", FR, "                elseif step ~= nil then\n                    step.completed = true", "                elseif false then\n                    step.completed = true"),
    ("complete-always-pays-loan", FS, " and favor.taskData and favor.taskData.loanAmountDeducted == true then", " then"),
    ("loan-guard-nil-counts-as-lent", FS, "and favor.taskData and favor.taskData.loanAmountDeducted == true then", "and favor.taskData and favor.taskData.loanAmountDeducted ~= false then"),
    ("loan-guard-inverted", FS, "and favor.taskData and favor.taskData.loanAmountDeducted == true then", "and favor.taskData and favor.taskData.loanAmountDeducted ~= true then"),
    ("loan-never-repaid", FS, "and favor.taskData and favor.taskData.loanAmountDeducted == true then", "and false then"),
]

def sha(p): return hashlib.sha256(open(p, "rb").read()).hexdigest()
def run():
    r = subprocess.run(["node", "run-tests.mjs"], cwd=HERE, capture_output=True, text=True)
    out = r.stdout + r.stderr
    lines = [l for l in out.splitlines() if BAR in l or "FAIL TR1" in l]
    crash = any("Lua error" in l for l in lines)
    fails = [l for l in lines if "FAIL TR1" in l]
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
print("battery killed %d/%d" % (killed, len(MUTATIONS)))
sys.exit(0 if killed == len(MUTATIONS) else 1)
