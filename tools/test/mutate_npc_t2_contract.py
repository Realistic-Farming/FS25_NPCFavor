# NPC-T2 mutation battery: contract fields are never worked, flipped or treated.
# Bar: tools/test/lua/NPC-T2-contract_fields_entry_point_test.lua
# Each mutant must be KILLED (the suite fails). Every anchor must apply exactly once.
# A battery edits production files in place and restores them byte for byte (sha256 check).
# Usage: python3 tools/test/mutate_npc_t2_contract.py
import hashlib, os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def p(rel): return os.path.join(ROOT, rel)

SYS = "src/NPCSystem.lua"
ADM = "src/utils/NPCLandAdmission.lua"
TRT = "src/scripts/NPCTreatment.lua"

MUTATIONS = [
 ("M01-no-contract-check", ADM,
  [('if A.contractOnParcel(farmlandId) ~= nil then return A.UNAVAILABLE, "MISSION" end', '', 1)],
  "the rule is gone (development behaviour)"),
 ("M02-inverted-check", ADM,
  [('if A.contractOnParcel(farmlandId) ~= nil then', 'if A.contractOnParcel(farmlandId) == nil then', 1)],
  "the test is inverted"),
 ("M03-wrong-reason", ADM,
  [('return A.UNAVAILABLE, "MISSION" end', 'return A.UNAVAILABLE, "NOT_FARMLAND" end', 1)],
  "refusal carries a long-term reason, so the review clears the parcel"),
 ("M04-deny-player-instead", ADM,
  [('return A.UNAVAILABLE, "MISSION" end', 'return A.DENY_PLAYER, "MISSION" end', 1)],
  "refusal is DENY_PLAYER"),
 ("M06-only-created-status", ADM,
  [('and mission.status >= firstOpen and mission.status <= lastOpen then', 'and mission.status == firstOpen then', 1)],
  "only offered contracts count"),
 ("M06b-finished-counts", ADM,
  [('mission.status <= lastOpen then', 'mission.status <= 4 then', 1)],
  "a finished, undismissed contract blocks the parcel for ever"),
 ("M06c-no-non-field-missions", ADM,
  [('            if mission.farmlandId ~= nil and mission.farmlandId == farmlandId then return mission end\n', '', 1)],
  "deadwood, tree transport and rock contracts are missed"),
 ("M06d-producer-drops-contract-parcel", SYS,
  [('if admitStatus == NPCLandAdmission.ALLOW or admitReason == "MISSION" then', 'if admitStatus == NPCLandAdmission.ALLOW then', 1)],
  "the producer drops a contract parcel for the whole session"),
 ("M07-first-mission-only", ADM,
  [('if okP and parcel ~= nil and parcel == farmlandId then return mission end', 'if okP and parcel ~= nil and parcel == farmlandId then return mission end\n            break', 1)],
  "only the first open mission is read"),
 ("M09-no-pcall-on-manager", ADM,
  [('local ok, missions = pcall(function() return g_missionManager:getMissions() end)', 'local ok, missions = true, g_missionManager:getMissions()', 1)],
  "a failing mission manager raises"),
 ("M10-review-clears-mission", SYS,
  [('if status ~= NPCLandAdmission.ALLOW and reason ~= "MISSION" then', 'if status ~= NPCLandAdmission.ALLOW then', 1)],
  "the morning review drops a contract parcel for the session"),
 ("M11-review-ignores-everything", SYS,
  [('if status ~= NPCLandAdmission.ALLOW and reason ~= "MISSION" then', 'if status ~= NPCLandAdmission.ALLOW and reason == "OWNER_UNREADABLE" then', 1)],
  "the review no longer clears a real denial"),
 ("M12-treatment-no-admission", TRT,
  [('if selfNpcSystem:admitFarmlandId(fid) == NPCLandAdmission.ALLOW then', 'if true then', 1)],
  "the treatment roll ignores admission"),
 ("M13-treatment-never-rolls", TRT,
  [('if selfNpcSystem:admitFarmlandId(fid) == NPCLandAdmission.ALLOW then', 'if false then', 1)],
  "the treatment roll never runs"),
 ("M15-contract-also-blocks-owned", ADM,
  [('if NPCFarmIdentity.isOrdinaryFarmId(owner) then return A.DENY_PLAYER end',
    'if NPCFarmIdentity.isOrdinaryFarmId(owner) then return A.ALLOW end', 1)],
  "an owned parcel is admitted (control: the existing rule)"),
 ("M16-run-treatment-not-rechecked", TRT,
  [('    if npcSystem ~= nil and type(npcSystem.admitFarmlandId) == "function"\n        and npcSystem:admitFarmlandId(pending.fieldId) ~= NPCLandAdmission.ALLOW then', '    if false then', 1)],
  "a treatment queued before a contract appeared runs anyway"),
]

def sha(b): return hashlib.sha256(b).hexdigest()

def run_suite():
    r = subprocess.run(["node", "tools/test/run-tests.mjs"], cwd=ROOT, capture_output=True, text=True)
    return r.returncode, r.stdout

def main():
    killed = 0; bad = []
    orig = {}
    for _, f, _, _ in MUTATIONS:
        if f not in orig: orig[f] = open(p(f), "rb").read()
    for mid, f, edits, why in MUTATIONS:
        raw = orig[f]
        crlf = b"\r\n" in raw
        text = raw.decode("utf-8")
        if crlf: text = text.replace("\r\n", "\n")
        ok = True
        for a, b, n in edits:
            if text.count(a) != n:
                print(f"{mid}: ANCHOR COUNT {text.count(a)} != {n}"); ok = False; break
            text = text.replace(a, b)
        if not ok: bad.append(mid); continue
        if crlf: text = text.replace("\n", "\r\n")
        open(p(f), "wb").write(text.encode("utf-8"))
        try:
            rc, out = run_suite()
        finally:
            open(p(f), "wb").write(raw)
        if rc != 0:
            killed += 1; print(f"{mid}: KILLED  ({why})")
        else:
            bad.append(mid); print(f"{mid}: SURVIVED ({why})")
    for f, raw in orig.items():
        assert sha(open(p(f), "rb").read()) == sha(raw), f"{f} not restored"
    print(f"\n{killed} of {len(MUTATIONS)} killed; sources restored byte-identical")
    sys.exit(0 if not bad else 1)

main()
