#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""NPC-E6 enableGifts: do the bars catch a gate that is missing, inverted or misplaced?

Each mutation breaks one clause of the fix in shipped code and requires the entry-point bar
to go RED with named FAIL rows (a bar that dies on a Lua error is CRASH, not a kill). Every
target is restored in a finally and proved by sha256. Each anchor must apply exactly once.

Run from tools/test:  python3 mutate_npc_e6_enable_gifts.py
"""
import hashlib, os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
FILES = {k: os.path.join(ROOT, *v.split("/")) for k, v in {'rm': 'src/scripts/NPCRelationshipManager.lua'}.items()}
BARS = ['NPC-E6-enable_gifts_entry_point_test.lua']
TICK, CROSS = "✓", "✗"

# (id, file, [(old, new, count)], the clause it breaks)
MUTATIONS = [('gate-removed',
  'rm',
  [('    if settings ~= nil and settings.enableGifts == false then\n        return false\n    end\n', '', 1)],
  'Enable Gifts is not read'),
 ('gate-inverted',
  'rm',
  [('settings.enableGifts == false then', 'settings.enableGifts == true then', 1)],
  'gifts refused when ON'),
 ('gate-absent-is-off',
  'rm',
  [('settings.enableGifts == false then', 'settings.enableGifts ~= true then', 1)],
  'an old save without the key refuses gifts'),
 ('gate-falsy-is-off',
  'rm',
  [('settings.enableGifts == false then', 'not settings.enableGifts then', 1)],
  'nil counts as off'),
 ('gate-returns-true',
  'rm',
  [('settings.enableGifts == false then\n        return false',
    'settings.enableGifts == false then\n        return true',
    1)],
  'off reports success so the caller charges the farm'),
 ('gate-money-only',
  'rm',
  [('settings.enableGifts == false then', 'settings.enableGifts == false and giftType == "money" then', 1)],
  'only money gifts are refused'),
 ('gate-wrong-key',
  'rm',
  [('settings.enableGifts == false then', 'settings.enableFavors == false then', 1)],
  'reads another setting'),
 ('gate-after-effects',
  'rm',
  [('    if settings ~= nil and settings.enableGifts == false then\n        return false\n    end\n', '', 1),
   ('    -- Calculate relationship change based on gift\n',
    '    if self.npcSystem.settings.enableGifts == false then self.giftTracker[npcId].count = 0 return false '
    'end\n'
    '    -- Calculate relationship change based on gift\n',
    1)],
  'refused only after the tracker was created (late gate)'),
 ('gate-also-blocks-interaction',
  'rm',
  [('function NPCRelationshipManager:updateRelationship(npcId, change, reason)\n',
    'function NPCRelationshipManager:updateRelationship(npcId, change, reason)\n'
    '    if self.npcSystem.settings.enableGifts == false then return false end\n',
    1)],
  'the setting also kills daily trust'),
 ('gate-needs-showNotifications',
  'rm',
  [('settings.enableGifts == false then',
    'settings.enableGifts == false and settings.showNotifications then',
    1)],
  'refusal depends on an unrelated setting'),
 ('gate-only-when-settings-nil',
  'rm',
  [('if settings ~= nil and settings.enableGifts == false then', 'if settings == nil and false then', 1)],
  'dead gate')]


def read_bytes(p):
    with open(p, "rb") as fh:
        return fh.read()


def run_suite():
    proc = subprocess.run([os.environ.get("NODE", "node"), "run-tests.mjs"], cwd=HERE,
                          capture_output=True, text=True, encoding="utf-8", errors="replace")
    return proc.stdout + proc.stderr


def bar_results(out):
    """bar file -> [symbol, [FAIL rows], crashed]"""
    res, cur = {}, None
    for line in out.splitlines():
        s = line.strip()
        m = re.match(r"^(✓|✗)\s+(\S+\.lua)\s+\((\d+) passed, (\d+) failed", s)
        if m:
            cur = m.group(2)
            res[cur] = [m.group(1), [], False]
        elif m is None and re.match(r"^(✓|✗)\s+(\S+\.lua)", s):
            m2 = re.match(r"^(✓|✗)\s+(\S+\.lua)", s)
            cur = m2.group(2)
            res[cur] = [m2.group(1), [], True]
        elif cur and s.startswith("FAIL "):
            res[cur][1].append(s)
    return res


def pattern(old):
    return "\r?\n".join(re.escape(part) for part in old.split("\n"))


def main():
    originals = {k: read_bytes(p) for k, p in FILES.items()}
    digests = {k: hashlib.sha256(b).hexdigest() for k, b in originals.items()}
    texts = {k: b.decode("utf-8") for k, b in originals.items()}
    base = bar_results(run_suite())
    for bar in BARS:
        if base.get(bar, (None,))[0] != TICK:
            print("bar not green before mutating: %s" % bar)
            return 2
    print("BASELINE bars green\n")
    results = []
    try:
        for mid, fkey, edits, clause in MUTATIONS:
            mutated, landed = texts[fkey], True
            for old, new, want in edits:
                pat = pattern(old)
                found = len(re.findall(pat, mutated))
                if found != want:
                    print("%s: EDIT DID NOT LAND, anchor found %d, wanted %d" % (mid, found, want))
                    landed = False
                    break
                mutated = re.sub(pat, lambda _m, r=new: r, mutated, count=want)
            if not landed or mutated == texts[fkey]:
                results.append((mid, "NOT APPLIED"))
                continue
            with open(FILES[fkey], "w", encoding="utf-8", newline="") as fh:
                fh.write(mutated)
            res = bar_results(run_suite())
            red = [(b, r) for b, r in res.items() if r[0] == CROSS and b in BARS]
            rows = [row for _, r in red for row in r[1]]
            verdict = "KILLED" if rows else ("CRASH" if red else "SURVIVED")
            results.append((mid, verdict))
            print("%-8s %s\n    clause : %s" % (verdict, mid, clause))
            for row in rows[:3]:
                print("    " + row)
            with open(FILES[fkey], "wb") as fh:
                fh.write(originals[fkey])
    finally:
        bad = False
        for k, p in FILES.items():
            with open(p, "wb") as fh:
                fh.write(originals[k])
            ok = hashlib.sha256(read_bytes(p)).hexdigest() == digests[k]
            bad = bad or not ok
            print("restore: %-44s sha256 %s" % (os.path.relpath(p, ROOT), "MATCHES" if ok else "DOES NOT MATCH"))
        if bad:
            return 3
    after = bar_results(run_suite())
    green = all(after.get(b, (None,))[0] == TICK for b in BARS)
    print("after restore: %s\n" % ("bars green" if green else "NOT GREEN"))
    killed = sum(1 for _, v in results if v == "KILLED")
    for m, v in results:
        print("  %-12s %s" % (v, m))
    print("\n%d of %d mutations killed with named rows" % (killed, len(results)))
    return 0 if killed == len(results) and green else 1


if __name__ == "__main__":
    sys.exit(main())
