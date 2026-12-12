#!/usr/bin/env python3
"""Mutation battery for the save-flip owner fix: every wrong version of
NPCSystem:writeFarmlandWithOriginalOwners must make tools/test/run-tests.mjs fail.
Run from the repo root: python3 tools/test/mutate_save_flip_owner.py
Anchors must apply exactly once. The hook wiring in main.lua is not reachable offline (the in-game test covers it)."""
import subprocess, sys, pathlib
ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / "src/NPCSystem.lua"
M = [
 ("no swap at all", "    local flips = self._ownershipFlips\r\n    local mapping = farmlandManager and farmlandManager.farmlandMapping\r\n", "    local flips = nil\r\n    local mapping = farmlandManager and farmlandManager.farmlandMapping\r\n"),
 ("borrowed owner not put back", "        mapping[farmlandId] = borrowed[farmlandId]\r\n", "        mapping[farmlandId] = mapping[farmlandId]\r\n"),
 ("put back the original instead of the borrowed owner", "        mapping[farmlandId] = borrowed[farmlandId]\r\n", "        mapping[farmlandId] = flips[farmlandId]\r\n"),
 ("write the no-owner id for every flip", "        mapping[farmlandId] = original\r\n    end\r\n    -- Lua 5.1", "        mapping[farmlandId] = 0\r\n    end\r\n    -- Lua 5.1"),
 ("error of the write swallowed", "    if not ok then error(result, 0) end\r\n", "    if not ok then return false end\r\n"),
 ("error rethrown with a position", "    if not ok then error(result, 0) end\r\n", "    if not ok then error(result) end\r\n"),
 ("no put back when the write raises", "    local ok, result = pcall(superFunc, farmlandManager, ...)\r\n", "    local ok, result = true, superFunc(farmlandManager, ...)\r\n"),
 ("only the first flip is swapped", "        mapping[farmlandId] = original\r\n    end\r\n    -- Lua 5.1", "        mapping[farmlandId] = original\r\n        break\r\n    end\r\n    -- Lua 5.1"),
 ("flip record cleared by the write", "    local ok, result = pcall(superFunc, farmlandManager, ...)\r\n", "    self._ownershipFlips = {}\r\n    local ok, result = pcall(superFunc, farmlandManager, ...)\r\n"),
 ("base return value dropped", "    if not ok then error(result, 0) end\r\n    return result", "    if not ok then error(result, 0) end\r\n    return nil"),
 ("arguments not passed on", "    local ok, result = pcall(superFunc, farmlandManager, ...)\r\n", "    local ok, result = pcall(superFunc, farmlandManager)\r\n"),
 ("unmapped parcel left with the original owner", "        borrowed[farmlandId] = mapping[farmlandId]   -- nil is kept: an unmapped parcel is put back unmapped\r\n", "        borrowed[farmlandId] = mapping[farmlandId] or original\r\n"),
 ("restore back in the appended save function", "    -- No flip restore here. This function is appended", "    pcall(function() self:restoreAllOwnershipFlips() end)\r\n    -- No flip restore here. This function is appended"),
 ("publishes through setLandOwnership", "        mapping[farmlandId] = original\r\n    end\r\n    -- Lua 5.1", "        farmlandManager:setLandOwnership(farmlandId, original)\r\n    end\r\n    -- Lua 5.1"),
]
orig = open(SRC, newline="").read()
bad = 0
for name, a, b in M:
    n = orig.count(a)
    if n != 1:
        print(f"ANCHOR  {name}: applies {n} times"); bad += 1; continue
    open(SRC, "w", newline="").write(orig.replace(a, b))
    try:
        r = subprocess.run(["node", "tools/test/run-tests.mjs"], cwd=ROOT, capture_output=True, text=True)
    finally:
        open(SRC, "w", newline="").write(orig)
    killed = r.returncode != 0
    print(("KILLED  " if killed else "SURVIVED ") + name)
    bad += 0 if killed else 1
print("battery:", len(M) - bad, "/", len(M), "killed")
sys.exit(1 if bad else 0)
