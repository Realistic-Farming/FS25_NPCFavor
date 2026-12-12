#!/usr/bin/env python3
"""NPC-E1: does the reward-copy bar catch wrong versions of the fix?
Each mutation edits src once (anchor must apply exactly once) and requires the bar
NPC-E1-reward_copy_entry_point_test.lua to go RED with named FAIL rows (a Lua crash is not a kill).
Every target is restored in a finally and proved by sha256. Run from tools/test: python3 mutate_npc_e1_reward_copy.py"""
import hashlib, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
FS = os.path.join(ROOT, "src", "scripts", "NPCFavorSystem.lua")
FR = os.path.join(ROOT, "src", "scripts", "NPCFavorRecovery.lua")
BAR = "NPC-E1-reward_copy_entry_point_test.lua"

MUTATIONS = [
    ("create-alias-restored", FS, "reward = NPCFavorSystem.copyReward(favorType.reward),", "reward = favorType.reward,"),
    ("copy-is-identity", FS, "    if type(reward) ~= \"table\" then return reward end\n    local copy = {}", "    if type(reward) ~= \"table\" or true then return reward end\n    local copy = {}"),
    ("copy-drops-money", FS, "for k, v in pairs(reward) do copy[k] = v end", "for k, v in pairs(reward) do if k ~= \"money\" then copy[k] = v end end"),
    ("copy-drops-xp", FS, "for k, v in pairs(reward) do copy[k] = v end", "for k, v in pairs(reward) do if k ~= \"xp\" then copy[k] = v end end"),
    ("copy-drops-relationship", FS, "for k, v in pairs(reward) do copy[k] = v end", "for k, v in pairs(reward) do if k ~= \"relationship\" then copy[k] = v end end"),
    ("copy-returns-empty", FS, "    return copy\nend\n\nfunction NPCFavorSystem:createFavor", "    return {}\nend\n\nfunction NPCFavorSystem:createFavor"),
    ("bonus-removed-money", FS, "favor.reward.money        = math.ceil((favor.reward.money or 0) * 1.15)", "favor.reward.money        = favor.reward.money"),
    ("bonus-removed-relationship", FS, "favor.reward.relationship = math.ceil((favor.reward.relationship or 0) * 1.15)", "favor.reward.relationship = favor.reward.relationship"),
    ("bonus-twice-money", FS, "favor.reward.money        = math.ceil((favor.reward.money or 0) * 1.15)", "favor.reward.money        = math.ceil(math.ceil((favor.reward.money or 0) * 1.15) * 1.15)"),
    ("bonus-on-ordinary-favors", FS, "        if playerInitiated then\n            favor.playerInitiated = true", "        if true then\n            favor.playerInitiated = true"),
    ("bonus-rounds-down", FS, "favor.reward.relationship = math.ceil((favor.reward.relationship or 0) * 1.15)", "favor.reward.relationship = math.floor((favor.reward.relationship or 0) * 1.15)"),
    ("bonus-on-xp", FS, "favor.reward.money        = math.ceil((favor.reward.money or 0) * 1.15)", "favor.reward.money        = math.ceil((favor.reward.money or 0) * 1.15); favor.reward.xp = math.ceil((favor.reward.xp or 0) * 1.15)"),
    ("restore-alias", FR, "reward = NPCFavorSystem.copyReward(favorType.reward)", "reward = favorType.reward"),
    ("restore-copy-empty", FR, "reward = NPCFavorSystem.copyReward(favorType.reward)", "reward = {}"),
]

def sha(p): return hashlib.sha256(open(p, "rb").read()).hexdigest()
def run():
    r = subprocess.run(["node", "run-tests.mjs"], cwd=HERE, capture_output=True, text=True)
    out = r.stdout + r.stderr
    lines = [l for l in out.splitlines() if BAR in l or "FAIL E1" in l]
    crash = any("Lua error" in l for l in lines)
    fails = [l for l in lines if "FAIL E1" in l]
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
