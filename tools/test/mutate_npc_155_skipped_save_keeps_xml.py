#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""A skipped save carries npc_favor.xml over: does the bar catch the wrong versions?

Each mutant is a plausible wrong version of src/NPCSystem.lua and must send
NPC-155-skipped_save_keeps_xml_test.lua RED. Every edit asserts it landed by exact occurrence count. Restore is
proved by sha256 of the file touched. A mutant that does not apply aborts. A stale .bak means an earlier run
died mid-mutant: restore it by hand first.

Only the named bar can see these edits, so each mutant runs that one bar through a filtered copy of
run-tests.mjs (the testFiles line is replaced by the one-bar list; the copy is removed in `finally`), not the
whole suite.

Run from tools/test:  python3 mutate_npc_155_skipped_save_keeps_xml.py   (--list prints ids; --only M1,M3 runs some)
"""
import hashlib, os, re, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
BAR = "NPC-155-skipped_save_keeps_xml_test.lua"
BAR_RE = re.compile(re.escape(BAR) + r"([^\n(]*)\((\d+) passed, (\d+) failed")
SYS = os.path.join(ROOT, "src", "NPCSystem.lua")
FILES = (SYS,)
RUNNER = os.path.join(HERE, "run-tests.mjs")
FILTERED = os.path.join(HERE, "run-tests.npc155.mjs")
TEST_FILES_LINE = 'const testFiles = readdirSync(LUA_DIR).filter((f) => f.endsWith("_test.lua")).sort();'

PERSON_KEEP = "tostring(self.people and self.people:getLoadState()), self:_keepSavedXml(savegameDirectory)))"
FAVOR_KEEP = "tostring(self.favorSystem:getFavorLoadState()), self:_keepSavedXml(savegameDirectory)))"
REMEMBER = "if self._savedXmlPath == nil and missionInfo ~= nil and missionInfo.savegameDirectory ~= nil then"
SAME = '    if source == target then\n        return "is already in this save"\n    end\n'
OVERWRITE = "copyFile(source, target, true)"
VERIFY = '        if not fileExists(target) then\n            return "could not be carried over (the copy is not in the save folder)"\n        end\n'
SOURCE_THERE = '        if not fileExists(source) then\n            return "was not found at load, so there is nothing to carry over"\n        end\n'
PCALL = "    local ok, result = pcall(function()\n        if type(fileExists)"
TARGET = '    local target = savegameDirectory .. "/" .. NPC_SAVE_FILE\n    if source == nil then'
PATH = 'self._savedXmlPath = missionInfo.savegameDirectory .. "/" .. NPC_SAVE_FILE'

M = [
 ("M1", "a skipped person load does not carry the file",
  [(SYS, PERSON_KEEP, 'tostring(self.people and self.people:getLoadState()), "left untouched"))')]),
 ("M2", "a skipped favour load does not carry the file",
  [(SYS, FAVOR_KEEP, 'tostring(self.favorSystem:getFavorLoadState()), "left untouched"))')]),
 ("M3", "the path is not remembered at all",
  [(SYS, REMEMBER, "if false then")]),
 ("M4", "the path is overwritten by every later load call",
  [(SYS, REMEMBER, "if missionInfo ~= nil and missionInfo.savegameDirectory ~= nil then")]),
 ("M5", "a save into the folder the file was read from copies the file onto itself",
  [(SYS, SAME, "")]),
 ("M6", "the copy does not overwrite a file already in the save folder",
  [(SYS, OVERWRITE, "copyFile(source, target, false)")]),
 ("M7", "the copy is reported as done without checking it landed",
  [(SYS, VERIFY, "")]),
 ("M8", "the copy is made without checking the file is there",
  [(SYS, SOURCE_THERE, "")]),
 ("M9", "a copy that raises is not caught",
  [(SYS, PCALL, "    local ok, result = (function(f) return true, f() end)(function()\n        if type(fileExists)")]),
 ("M10", "the file is copied to the wrong place",
  [(SYS, TARGET, '    local target = savegameDirectory .. NPC_SAVE_FILE\n    if source == nil then')]),
 ("M11", "the remembered path is not in the folder the game was loaded from",
  [(SYS, PATH, 'self._savedXmlPath = "/" .. NPC_SAVE_FILE')]),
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
