#!/usr/bin/env python3
"""NPC-149 (settings half): does the bar NPC-149-relationship_switches_entry_point_test.lua catch wrong versions?
Each mutation edits src once (the anchor must apply exactly once) and requires the bar to go RED with named FAIL rows
(a Lua crash is not a kill). Every target is restored in a finally and proved by sha256. Run from tools/test."""
import hashlib, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
RM = os.path.join(ROOT, "src", "scripts", "NPCRelationshipManager.lua")
ST = os.path.join(ROOT, "src", "settings", "NPCSettings.lua")
EV = os.path.join(ROOT, "src", "events", "NPCSettingsSyncEvent.lua")
BAR = "NPC-149-relationship_switches_entry_point_test.lua"

MUTATIONS = [
    ("update-ignores-system-switch", RM, "    if not self:isRelationshipSystemOn() then\n        return false\n    end\n    local npc = self:getNPCById(npcId)", "    local npc = self:getNPCById(npcId)"),
    ("system-off-reads-wrong-way", RM, "return not (s ~= nil and s.enableRelationshipSystem == false)", "return not (s ~= nil and s.enableRelationshipSystem == true)"),
    ("missing-setting-counts-as-off", RM, "return not (s ~= nil and s.enableRelationshipSystem == false)", "return s ~= nil and s.enableRelationshipSystem == true"),
    ("decay-ignores-decay-switch", RM, "    if not self:isRelationshipSystemOn() then return false end\n    local s = self.npcSystem and self.npcSystem.settings\n    return not (s ~= nil and s.relationshipDecay == false)", "    return true"),
    ("decay-runs-with-system-off", RM, "    if not self:isRelationshipSystemOn() then return false end\n    local s = self.npcSystem and self.npcSystem.settings\n    return not (s ~= nil and s.relationshipDecay == false)", "    local s = self.npcSystem and self.npcSystem.settings\n    return not (s ~= nil and s.relationshipDecay == false)"),
    ("player-decay-not-gated", RM, "ipairs(decayOn and self.npcSystem.activeNPCs or {})", "ipairs(self.npcSystem.activeNPCs)"),
    ("pair-decay-not-gated", RM, "if self.npcRelationships and decayOn then", "if self.npcRelationships then"),
    ("neighbour-gift-not-gated", RM, "    if not self:isRelationshipSystemOn() then return end\n    self._giftCheckDay", "    self._giftCheckDay"),
    ("decay-default-off", ST, "    self.relationshipDecay = true\n", "    self.relationshipDecay = false\n"),
    ("migration-missing", ST, "self.relationshipDecay = resetDecay and true or getBool(", "self.relationshipDecay = getBool("),
    ("migration-every-load", ST, "local resetDecay = NPCSettings.schemaIsBefore(savedSchemaVersion, \"1.2.5\")", "local resetDecay = true"),
    ("migration-string-compare", ST, "        if x ~= y then return x < y end", "        if x ~= y then return tostring(x) < tostring(y) end"),
    ("migration-resets-system-switch", ST, "    self.enableRelationshipSystem = getBool(\"enableRelationshipSystem\", self.enableRelationshipSystem)", "    self.enableRelationshipSystem = resetDecay and true or getBool(\"enableRelationshipSystem\", self.enableRelationshipSystem)"),
    ("pair-chat-not-gated", RM, "    if not self:isRelationshipSystemOn() then return end\n    if not npc1 or not npc2 then return end", "    if not npc1 or not npc2 then return end"),
    ("sync-single-drops-system-switch", EV, '        elseif self.key == "enableRelationshipSystem" then\n            settings.enableRelationshipSystem = (self.value == true)\n', ""),
    ("sync-single-drops-decay-switch", EV, '        elseif self.key == "relationshipDecay" then\n            settings.relationshipDecay = (self.value == true)\n', ""),
    ("sync-bulk-not-written", EV, "        streamWriteBool(streamId, settings.enableRelationshipSystem ~= false)\n        streamWriteBool(streamId, settings.relationshipDecay ~= false)\n", "        streamWriteBool(streamId, true)\n        streamWriteBool(streamId, true)\n"),
    ("sync-bulk-not-applied", EV, "            settings.enableRelationshipSystem = self.bulkSettings.enableRelationshipSystem ~= false\n            settings.relationshipDecay = self.bulkSettings.relationshipDecay ~= false\n", ""),
    ("sync-bulk-not-sent-on-join", EV, "        enableRelationshipSystem = settings.enableRelationshipSystem,\n        relationshipDecay = settings.relationshipDecay\n", "        enableRelationshipSystem = true,\n        relationshipDecay = true\n"),
    ("schema-version-not-bumped", ST, "local SETTINGS_SCHEMA_VERSION = \"1.2.5\"", "local SETTINGS_SCHEMA_VERSION = \"1.2.4\""),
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
