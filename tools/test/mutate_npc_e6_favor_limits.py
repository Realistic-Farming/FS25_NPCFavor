#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""NPC-E6 favor limits: do the bars catch a limit that is missing, off by one or counted wrong?

Each mutation breaks one clause of the fix in shipped code and requires the entry-point bar
to go RED with named FAIL rows (a bar that dies on a Lua error is CRASH, not a kill). Every
target is restored in a finally and proved by sha256. Each anchor must apply exactly once.

Run from tools/test:  python3 mutate_npc_e6_favor_limits.py
"""
import hashlib, os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
FILES = {k: os.path.join(ROOT, *v.split("/")) for k, v in {'ns': 'src/NPCSystem.lua'}.items()}
BARS = ['NPC-E6-favor_limits_entry_point_test.lua']
TICK, CROSS = "✓", "✗"

# (id, file, [(old, new, count)], the clause it breaks)
MUTATIONS = [('accept-gate-removed',
  'ns',
  [('    local limitKey = self:favorAcceptLimitKey(farmId)\n'
    '    if limitKey ~= nil then return false, limitKey end\n'
    '\n'
    '    local accepted',
    '    local accepted',
    1)],
  'the built-in accept is not limited'),
 ('companion-gate-removed',
  'ns',
  [('    local limitKey = self:favorAcceptLimitKey(farmId)\n'
    '    if limitKey ~= nil then return false, limitKey end\n'
    '    local ok, reason',
    '    local ok, reason',
    1)],
  'the companion accept is not limited'),
 ('limit-off-by-one',
  'ns',
  [('self:countActiveFavorsForFarm(farmId) >= limit then',
    'self:countActiveFavorsForFarm(farmId) > limit then',
    1)],
  'one more than the limit is allowed'),
 ('multiple-inverted',
  'ns',
  [('settings.allowMultipleFavors == false then limit = 1',
    'settings.allowMultipleFavors == true then limit = 1',
    1)],
  'one-at-a-time applies when multiple is ON'),
 ('multiple-means-two',
  'ns',
  [('settings.allowMultipleFavors == false then limit = 1',
    'settings.allowMultipleFavors == false then limit = 2',
    1)],
  'multiple off allows two'),
 ('count-ignores-farm',
  'ns',
  [(' and favor.ownerFarmId == farmId then\n            n = n + 1', ' then\n            n = n + 1', 1)],
  'favors of other farms count against this one'),
 ('count-includes-pending',
  'ns',
  [('if (favor.status == "active" or favor.status == "in_progress") and favor.ownerFarmId',
    'if favor.ownerFarmId',
    1)],
  'pending offers count'),
 ('count-only-in-progress',
  'ns',
  [('(favor.status == "active" or favor.status == "in_progress") and favor.ownerFarmId == farmId then\n'
    '            n',
    '(favor.status == "in_progress") and favor.ownerFarmId == farmId then\n            n',
    1)],
  'active favors do not count'),
 ('max-ignored',
  'ns',
  [('if type(maxActive) == "number" and maxActive >= 1 and',
    'if false and type(maxActive) == "number" and maxActive >= 1 and',
    1)],
  'Max Active Favors is not read'),
 ('min-becomes-max',
  'ns',
  [('(limit == nil or maxActive < limit)', '(limit == nil or maxActive > limit)', 1)],
  'the larger of the two limits wins'),
 ('zero-max-blocks-all',
  'ns',
  [('maxActive >= 1 and', 'maxActive >= 0 and', 1)],
  'a zero setting refuses every accept'),
 ('wrong-reason-key',
  'ns',
  [('        return "npc_dialog_refused_limit"\n', '        return "npc_dialog_refused_stale"\n', 1)],
  'the refusal reads as a stale offer'),
 ('setting-name-wrong',
  'ns',
  [('local maxActive = settings.maxActiveFavors', 'local maxActive = settings.maxNPCs', 1)],
  'reads a different setting')]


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
