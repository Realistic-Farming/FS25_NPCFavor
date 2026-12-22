#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""The release gate is gone: does the bar catch the wrong versions of its removal?

Each mutant is a plausible wrong version of src/scripts/NPCCompanionContribution.lua or
src/settings/NPCSettings.lua and must send NPC-204-host_core_entry_point_test.lua RED (its P6 and S rows, and every
row that needs the surface open). Every edit asserts it landed by exact occurrence count. Restore is proved by
sha256 of every file touched. A mutant that does not apply aborts. A stale .bak means an earlier run died
mid-mutant: restore it by hand first.

Only the named bar can see these edits, so each mutant runs that one bar through a filtered copy of
run-tests.mjs (the testFiles line is replaced by the one-bar list; the copy is removed in `finally`), not the
whole suite.

Run from tools/test:  python3 mutate_npc_release_gate_removed.py   (--list prints ids; --only M1,M3 runs some)
"""
import hashlib, os, re, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
BAR = "NPC-204-host_core_entry_point_test.lua"
BAR_RE = re.compile(re.escape(BAR) + r"([^\n(]*)\((\d+) passed, (\d+) failed")
CC = os.path.join(ROOT, "src", "scripts", "NPCCompanionContribution.lua")
ST = os.path.join(ROOT, "src", "settings", "NPCSettings.lua")
FILES = (CC, ST)
RUNNER = os.path.join(HERE, "run-tests.mjs")
FILTERED = os.path.join(HERE, "run-tests.gate-removed.mjs")
TEST_FILES_LINE = 'const testFiles = readdirSync(LUA_DIR).filter((f) => f.endsWith("_test.lua")).sort();'

PREDICATE = "function NPCFavorSystem:isCompanionSurfaceOpen()\n    return true\nend"
DEFAULT = "    self.npcSocialFrequency = 1.0\n"
LOAD = '    self.npcSocialFrequency = getFloat("npcSocialFrequency", self.npcSocialFrequency)\n'
SAVE = '    setFloat("npcSocialFrequency", self.npcSocialFrequency)\n'

M = [
 ("M1", "the surface is closed again (the predicate answers false)",
  [(CC, PREDICATE, "function NPCFavorSystem:isCompanionSurfaceOpen()\n    return false\nend")]),
 ("M2", "the setting is back, default off",
  [(ST, DEFAULT, DEFAULT + "    self.experimentalSystems = false\n")]),
 ("M3", "an old save's stored toggle is read again",
  [(ST, LOAD, LOAD + '    self.experimentalSystems = xml:getBool("NPCSettings.experimentalSystems", false)\n')]),
 ("M4", "the setting is written to the settings file again",
  [(ST, SAVE, SAVE + '    xml:setBool("NPCSettings.experimentalSystems", false)\n')]),
 ("M5", "an old save's stored false still closes the surface",
  [(ST, LOAD, LOAD + '    self.experimentalSystems = xml:getBool("NPCSettings.experimentalSystems", true)\n'),
   (CC, PREDICATE, "function NPCFavorSystem:isCompanionSurfaceOpen()\n    local s = self.npcSystem and self.npcSystem.settings\n    return not (s ~= nil and s.experimentalSystems == false)\nend")]),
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
