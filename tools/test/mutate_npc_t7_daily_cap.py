#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""NPC-T7: do the bars catch a daily cap keyed on anything but the game day?

Each mutation breaks one clause of the fix in shipped code and requires the entry-point bar
to go RED with named FAIL rows (a bar that dies on a Lua error is CRASH, not a kill). Every
target is restored in a finally and proved by sha256. Each anchor must apply exactly once.

Run from tools/test:  python3 mutate_npc_t7_daily_cap.py
"""
import hashlib, os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
FILES = {k: os.path.join(ROOT, *v.split("/")) for k, v in {'rm': 'src/scripts/NPCRelationshipManager.lua'}.items()}
BARS = ['NPC-T7-daily_cap_game_day_entry_point_test.lua']
TICK, CROSS = "✓", "✗"

# (id, file, [(old, new, count)], the clause it breaks)
MUTATIONS = [('canApply-uses-runtime-day',
  'rm',
  [('    local day = self:getCapDay()\n    \n    -- Initialize',
    '    local day = math.floor(g_currentMission.time / 86400000)\n    \n    -- Initialize',
    1)],
  'the interaction/gift cap day goes back to runtime ms'),
 ('giveGift-uses-runtime-day',
  'rm',
  [('    local day = self:getCapDay()\n    \n    if not self.giftTracker',
    '    local day = math.floor(g_currentMission.time / 86400000)\n    \n    if not self.giftTracker',
    1)],
  "the gift entry's own day check goes back to runtime ms"),
 ('capday-constant',
  'rm',
  [('        return TimeHelper.getGameDay()', '        return 1', 1)],
  'the cap day never changes'),
 ('capday-runtime',
  'rm',
  [('        return TimeHelper.getGameDay()',
    '        return math.floor(g_currentMission.time / 86400000)',
    1)],
  'getCapDay reads runtime'),
 ('interaction-never-resets',
  'rm',
  [('    if self.dailyInteractionTracker[npcId].day ~= day then', '    if false then', 1)],
  'the interaction tracker never resets on a new day'),
 ('gift-never-resets',
  'rm',
  [('    if self.giftTracker[npcId].day ~= day then', '    if false then', 2)],
  'the gift tracker never resets on a new day'),
 ('gift-resets-only-forward',
  'rm',
  [('    if self.giftTracker[npcId].day ~= day then', '    if self.giftTracker[npcId].day > day then', 2)],
  'wrong comparison: reset only when the stored day is later'),
 ('gift-reset-only-forward-2',
  'rm',
  [('    if self.giftTracker[npcId].day ~= day then', '    if self.giftTracker[npcId].day < day then', 2)],
  'a day that moved backwards does not reset'),
 ('interaction-cap-two',
  'rm',
  [('        if self.dailyInteractionTracker[npcId].count >= 1 then',
    '        if self.dailyInteractionTracker[npcId].count >= 2 then',
    1)],
  'two daily interactions allowed'),
 ('gift-cap-ten', 'rm', [('            maxPerDay = 3', '            maxPerDay = 30', 1)], 'gift cap widened'),
 ('interaction-reset-keeps-count',
  'rm',
  [('        self.dailyInteractionTracker[npcId] = {day = day, count = 0}\n'
    '    end\n'
    '    \n'
    '    if self.giftTracker',
    '        self.dailyInteractionTracker[npcId] = {day = day, count = 1}\n'
    '    end\n'
    '    \n'
    '    if self.giftTracker',
    1)],
  'the new-day reset keeps a used interaction'),
 ('gift-reset-keeps-count',
  'rm',
  [('        self.giftTracker[npcId] = {day = day, count = 0}\n    end\n    \n    local reasonData',
    '        self.giftTracker[npcId] = {day = day, count = 9}\n    end\n    \n    local reasonData',
    1)],
  "the gift entry's reset keeps a full count")
]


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
