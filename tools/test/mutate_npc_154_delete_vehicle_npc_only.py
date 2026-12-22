#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""npcDeleteVehicle deletes only the mod's own vehicles: does the bar catch the wrong versions?

Each mutant is a plausible wrong version of src/NPCSystem.lua and must send
NPC-154-delete_vehicle_npc_only_test.lua RED. Every edit asserts it landed by exact occurrence count. Restore is
proved by sha256 of the file touched. A mutant that does not apply aborts. A stale .bak means an earlier run
died mid-mutant: restore it by hand first.

Only the named bar can see these edits, so each mutant runs that one bar through a filtered copy of
run-tests.mjs (the testFiles line is replaced by the one-bar list; the copy is removed in `finally`), not the
whole suite.

Run from tools/test:  python3 mutate_npc_154_delete_vehicle_npc_only.py   (--list prints ids; --only M1,M3 runs some)
"""
import hashlib, os, re, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
BAR = "NPC-154-delete_vehicle_npc_only_test.lua"
BAR_RE = re.compile(re.escape(BAR) + r"([^\n(]*)\((\d+) passed, (\d+) failed")
SYS = os.path.join(ROOT, "src", "NPCSystem.lua")
FILES = (SYS,)
RUNNER = os.path.join(HERE, "run-tests.mjs")
FILTERED = os.path.join(HERE, "run-tests.npc154.mjs")
TEST_FILES_LINE = 'const testFiles = readdirSync(LUA_DIR).filter((f) => f.endsWith("_test.lua")).sort();'

GATE = "            if root ~= controlledRoot and NPCSystem.isNPCCombo(root) then"
ROOT_TAG = "    if root == nil or root.isNPCVehicle ~= true then return false end"
CHILD_TAG = "            if v.isNPCVehicle ~= true then return false end"
MESSAGE = 'return string.format("No NPC vehicle found within %.0fm of you", radius)'
CLAMP = "radius = math.max(1, math.min(200, radius))"
DEFAULT = "local radius = tonumber(radiusArg) or 30"
SERVER = ('    if g_currentMission.getIsServer and not g_currentMission:getIsServer() then\n'
          '        return "npcDeleteVehicle only works on the host / single player"')
NEAREST = "                    if dist <= radius and dist < nearestDist then"
CLEAR = "    for _, v in ipairs(combo) do\n        self:clearNPCVehicleReferences(v)\n    end\n"

M = [
 ("M1", "any vehicle of anyone is a candidate again",
  [(SYS, GATE, "            if root ~= controlledRoot then")]),
 ("M2", "the root need not carry the tag",
  [(SYS, ROOT_TAG, "    if root == nil then return false end")]),
 ("M3", "a part that is not the mod's does not stop the combination being deleted",
  [(SYS, CHILD_TAG, "            if false then return false end")]),
 ("M4", "the answer for nothing found loses the word NPC",
  [(SYS, MESSAGE, 'return string.format("No vehicle found within %.0fm of you", radius)')]),
 ("M5", "the radius is no longer clamped to 200",
  [(SYS, CLAMP, "radius = math.max(1, math.min(500, radius))")]),
 ("M6", "the default radius is 200 instead of 30",
  [(SYS, DEFAULT, "local radius = tonumber(radiusArg) or 200")]),
 ("M7", "the vehicle the player sits in can be deleted",
  [(SYS, GATE, "            if NPCSystem.isNPCCombo(root) then")]),
 ("M8", "a client can run the command",
  [(SYS, SERVER, '    if false then\n        return "npcDeleteVehicle only works on the host / single player"')]),
 ("M9", "the last vehicle in range is taken, not the nearest",
  [(SYS, NEAREST, "                    if dist <= radius then")]),
 ("M10", "the NPC references to the deleted vehicle are not cleared",
  [(SYS, CLEAR, "")]),
]

def sha(p):
    return hashlib.sha256(open(p, "rb").read()).hexdigest()

def make_filtered():
    src = open(RUNNER, encoding="utf-8", newline="").read()
    if src.count(TEST_FILES_LINE) != 1:
        print("the runner's testFiles line is not as expected, abort"); sys.exit(2)
    sel = 'const testFiles = ["%s"];' % BAR
    open(FILTERED, "w", encoding="utf-8", newline="").write(src.replace(TEST_FILES_LINE, sel))

def run():
    r = subprocess.run(["node", os.path.basename(FILTERED)], cwd=HERE, capture_output=True, text=True)
    out = r.stdout + r.stderr
    m = BAR_RE.search(out)
    return (int(m.group(3)) if m else None), out

def main():
    only = []
    if "--list" in sys.argv:
        for i, d, _ in M: print(i, d)
        return 0
    if "--only" in sys.argv:
        only = sys.argv[sys.argv.index("--only") + 1].split(",")
    for p in FILES:
        if os.path.exists(p + ".bak"):
            print("stale .bak next to", os.path.basename(p), ", restore by hand"); return 2
    base = {p: sha(p) for p in FILES}
    killed = survived = 0
    make_filtered()
    try:
        failed0, _ = run()
        if failed0 != 0:
            print("the bar is not green before mutating:", failed0); return 2
        for mid, desc, edits in M:
            if only and mid not in only: continue
            texts = {}
            for path, needle, rep in edits:
                src = texts.get(path)
                if src is None:
                    src = open(path, encoding="utf-8", newline="").read()
                nl = "\r\n" if "\r\n" in src else "\n"
                needle = needle.replace("\n", nl)
                rep = rep.replace("\n", nl)
                if src.count(needle) != 1:
                    print(mid, "ANCHOR APPLIES", src.count(needle), "TIMES in", os.path.basename(path), ", abort"); return 2
                texts[path] = src.replace(needle, rep)
                if texts[path] == src:
                    print(mid, "EDIT CHANGED NOTHING, abort"); return 2
            for p in texts:
                shutil.copy2(p, p + ".bak")
            try:
                for p, t in texts.items():
                    open(p, "w", encoding="utf-8", newline="").write(t)
                failed, out = run()
            finally:
                for p in texts:
                    shutil.move(p + ".bak", p)
            for p in base:
                if sha(p) != base[p]:
                    print("RESTORE FAILED", os.path.basename(p)); return 2
            red = failed is None or failed > 0
            print(("KILLED  " if red else "SURVIVED"), mid, desc, "(failed rows: %s)" % failed)
            killed += red; survived += (not red)
    finally:
        if os.path.exists(FILTERED):
            os.remove(FILTERED)
    print("%d killed, %d survived, of %d" % (killed, survived, killed + survived))
    return 0 if survived == 0 else 1

sys.exit(main())
