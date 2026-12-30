"""Summarize original and replayed journeys. Fails on missing or duplicate routes."""
import argparse
from collections import Counter
import json
from pathlib import Path
from statistics import median, mean

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("run", type=Path)
parser.add_argument("--compare", type=Path, help="Original 720 routes with prefix base-")
parser.add_argument("--unchanged", type=Path, help="Before optimization, with prefix release-")
opt = parser.parse_args()


def read(pattern, folder=opt.run):
    return [json.loads(line) for f in sorted(folder.glob(pattern))
            for line in f.read_text(encoding="utf-8").splitlines()]


def check(ok, reason):
    if not ok:
        raise ValueError(reason)


def rows(prefix, folder):
    runs = read(prefix + "-*.jsonl", folder)
    data = {(r["seed"], r["company"], r["route"]): r for r in runs}
    check(len(runs) == 720 and set(data) == {(n, c, d) for n in range(1, 61)
          for c in range(3) for d in range(4)}, "Expected 720 unique seed/company/route tuples")
    return data


def stats(sample):
    # (tick, win, revival, formal losses)
    ts = [line[0] for line in sample]
    return dict(n=len(ts), median_s=round(median(ts) / 20, 3) if ts else None,
                short=sum(t < 700 for t in ts), target=sum(700 <= t <= 1300 for t in ts),
                long=sum(t > 1300 for t in ts), timeout=ts.count(1500),
                lost=sum(not line[1] for line in sample), deaths=sum(line[3] for line in sample),
                third=sum(line[2] >= 3 for line in sample))


def campaign(data):
    games = list(data.values())
    battles = [b for g in games for b in g["battles"]]
    info = dict(runs=len(data), battles=len(battles), clears=sum(g["won"] for g in games),
                failed=[[*key, item["battles"][-1]["id"]] for key, item in data.items() if not item["won"]],
                first_loss_by_station=dict(Counter(b["id"] for b in battles if b["attempt"] == 1 and not b["won"])),
                bosses={}, variants=0)
    for act, variants in enumerate((("ranged", "hybrid"), ("split", "finish", "wings"), ("line", "space", "guard")), 1):
        raw = [b for b in battles if b["id"] == f"{act}-B"]
        def pack(items):
            return stats([(b["tick"], b["won"], b.get("revive", 0), b["lost"]) for b in items])
        entry = {"first": pack([b for b in raw if b["attempt"] == 1]),
                 "retry": pack([b for b in raw if b["attempt"] > 1])}
        for v in variants:
            entry[v] = pack([b[v] for b in raw if b["attempt"] == 1 and v in b])
            info["variants"] += sum(v in b for b in raw)
        info["bosses"][act] = entry
    return info


def bells(name, seed):
    items = read("study-" + name + "-*.lab")
    studies = read("study-" + name + "-*.jsonl")
    keys = {(n, c, b) for n in range(seed, seed + 30) for c in range(3) for b in (False, True)}
    check(len(studies) == 180 and keys == {(r["seed"], r["company"], r["extra"]) for r in studies}, name)
    present = {tuple(r[:3]) for r in items}
    out = dict(absent=sorted(keys - present), fireouts=sum(not r["won"] for r in studies),
               retries=sum(b["node"] == "2-B" and b["retry"] > 0 for r in studies for b in r["stations"]))
    for plan in ("original", "proposed"):
        pairs = [r for r in items if r[3] == plan]
        check(len(pairs) == len(present) == len({tuple(r[:3]) for r in pairs}), "Missing pair")
        check(all(r[4] == r[5] or r[4][2] >= 3 for r in pairs), "Changed before third revival")
        out[plan] = {"prior": stats([r[4] for r in pairs]), "current": stats([r[5] for r in pairs]),
                     "by_company": [stats([r[5] for r in pairs if r[1] == c]) for c in range(3)]}
    return out


def studies():
    out = {}
    branches = Counter()
    builds = dict(thorns=(["U01A", "U10B"], "R13", "reflect"),
                  guns=(["U08A", "U03A", "U01B"], "R16", "distant"),
                  bones=(["U11A", "U12B"], "R01", "derived_loss"))
    for policy in "control limit save pairs pivot thorns guns bones pets solo frost strike chain time heal invert".split():
        trials = read("study-final_" + policy + "-*.jsonl")
        size = 60 if policy in ("control", "limit", "save", "pairs", "pivot", *builds) else 30
        check(len(trials) == size == len({(g["seed"], g["company"], g["extra"]) for g in trials}), policy)
        rounds = [b for r in trials for b in r["stations"]]
        if policy in ("invert", *builds, "pets", "solo", "frost", "strike", "chain", "time", "heal"):
            check(all(b["policy"] == policy for b in rounds), "Unapplied strategy: " + policy)
        def per_game(key):
            return round(sum(b[key] for b in rounds) / size, 2)
        for r in trials:
            branches.update({m[0] for b in r["stations"] for m in b["members"] if m[1] >= 2})
        s = {"n": size, "clear": sum(r["won"] for r in trials),
             "failures": [[r["seed"], r["company"], r["extra"], r["stations"][-1]["node"]] for r in trials if not r["won"]],
             "rerolls": per_game("rerolls"), "paid": per_game("paid_rolls"), "spend": per_game("spend"),
             "interest": round(sum(b["interest"] for b in rounds if b["win"]) / size, 2),
             "deaths": per_game("dead"), "fights": len(rounds),
             "benched": round(mean(b["waiting"] for b in rounds), 2)}
        starts = [[b for b in r["stations"] if b["retry"] == 0] for r in trials]
        first = [next((i+1 for i,b in enumerate(route) if any(m[1] >= 2 for m in b["members"])), None)
                 for route in starts]
        promoted = [index for index in first if index is not None]
        s.update(first_star_median=median(promoted) if promoted else None,
                 without_star=len(first)-len(promoted),
                 free_unused=sum(b["win"] and b["free"] for b in rounds),
                 waiting_pairs=round(mean(sum(len(b["pairs"]) for b in route) for route in starts), 2),
                 policy_switches=sum(any(b["policy"] != r["stations"][0]["policy"] for b in r["stations"])
                                     for r in trials))
        if policy in builds:
            team, relic, effect = builds[policy]
            def formed(b):
                return set(team).issubset(m[0] for m in b["members"])
            core = [r for r in trials if any(formed(b) for b in r["stations"])]
            actual = [r for r in core if any(formed(b) and b[effect] > 0 for b in r["stations"])]
            no_item = [r for r in actual if r["won"] and relic not in r["relics"]]
            s.update(formed=len(core), triggered=len(actual), cleared_without=len(no_item),
                     without_seeds=sorted({r["seed"] for r in no_item}), missing=relic,
                     trigger=effect, total=sum(b[effect] for b in rounds if formed(b)))
            if policy == "bones":
                s["conversions"] = sum(b["summoned"] for b in rounds if formed(b))
        out[policy] = s
    return out, dict(sorted(branches.items()))


def rescue():
    tests = read("rescue_full.jsonl")
    check(len(tests) == 50, "Missing rescue trial")
    out = {}
    for seed in (11, 32, 43, 29, 55):
        group = [r for r in tests if r["n"] == seed and r["company"] == 1 and r["west"] == (seed in (11, 32, 43))]
        base = next(r for r in group if not r["intervention"])
        check(len(group) == 7 and not base["won"], "Expected the original fireout")
        attempts = {}
        for case in group:
            actions = [t["cases"][0] for t in case["trials"] if t["node"] == "X"]
            attempts[case["intervention"] or "original"] = dict(gold=actions[0]["gold"], first=actions[0]["win"],
                    tick=actions[0]["tick"], attempts=len(actions), won=case["won"])
        check(len({c["gold"] for c in attempts.values()}) == 1, "Different budgets")
        out[seed] = attempts
    return out


def extra():
    tests = read("branches-*.jsonl")
    out = {}
    for mode, size in (("star", 8), ("pivot", 48), ("control", 48)):
        group = [r for r in tests if r["kind"] == mode]
        check(len(group) == size, mode)
        out[mode] = dict(n=len(group), wins=sum(r["won"] for r in group),
                         stars=sum(any(u.endswith("3") for t in r["teams"] for u in t) for r in group))
    return out


def fork_study():
    runs = read("forks-*.jsonl")
    index = {(g["seed"], g["contract"], g["pivot"], g["fork"]): g for g in runs}
    check(len(runs) == len(index) == 120, "Second-act control")
    report = {}
    for pivot in (False, True):
        groups = [(index[n, c, pivot, "A"], index[n, c, pivot, "B"])
                  for n in range(61, 71) for c in range(3)]
        check(all(a["stops"]["2-N1"] == b["stops"]["2-N1"] for a,b in groups), "Changed opening")
        result = {"pairs": len(groups), "won": [sum(r[i]["won"] for r in groups) for i in range(2)],
                  "prize": sum(a["prize"] != b["prize"] for a,b in groups)}
        for i, route in enumerate("AB"):
            nodes = [pair[i]["stops"]["2-N2"+route] for pair in groups]
            result[route] = dict(barrel=sum(bool(n["barrels"]) for n in nodes),
                                 silence=sum(bool(n["silenced"]) for n in nodes),
                                 allies=sum(n["oil"][0] for n in nodes), enemies=sum(n["oil"][1] for n in nodes))
        for node in ("2-N3", "2-B", "3-B"):
            reached = [(a["stops"][node], b["stops"][node]) for a,b in groups
                       if node in a["stops"] and node in b["stops"]]
            result[node] = {"pairs": len(reached)}
            for key in ("actions", "policy", "team"):
                result[node][key] = sum(a[key] != b[key] for a,b in reached)
        report["pivot" if pivot else "fixed"] = result
    controls = [r for r in runs if not r["pivot"] and r["fork"] == "A"]
    for game in controls:
        plans = game["comparisons"]
        if plans.get("reserve"):
            check(plans["regular"]["gold"] == plans["reserve"]["gold"], "Unmatched budget")
    for mode in ("1-B", "auto", "flank", "3-B", "short", "reserve", "regular"):
        rows = [r["stops"].get(mode) or r["comparisons"].get(mode) for r in controls]
        cases = [r for r in rows if r]
        report[mode] = dict(n=len(cases), wins=sum(r["win"] for r in cases),
                            breath=sum(r["breath"] for r in cases), front=sum(r["front"] for r in cases),
                            deaths=sum(r["casualties"] for r in cases),
                            median_s=median(r["tick"] for r in cases)/20 if cases else None)
    return report


def paired():
    output = {}
    for index in range(1, 13):
        code = f"U{index:02d}"
        runs = read("paired-"+code+".jsonl")
        check(len(runs) == len({(g["seed"],g["contract"]) for g in runs}) and
              all(g["code"] == code for g in runs), code)
        output[code] = {"pairs": len(runs), "wins": [sum(r[k][0]=="win" for r in runs) for k in "AB"],
                        "different_outcome": sum(r["A"][0]!=r["B"][0] for r in runs)}
    return output


current = rows("release", opt.run)
report = {"current": campaign(current), "primary": bells("primary", 1), "held": bells("release", 71),
          "rescue": rescue(), "additional": extra()}
if opt.compare:
    report["base"] = campaign(rows("base", opt.compare))
if opt.unchanged:
    old = rows("release", opt.unchanged)
    changes = [key for key, row in old.items() if row != current[key]]
    check(not changes, f"Optimization changed recorded outcomes: {changes[:5]}")
    report["identical_before_optimization"] = len(old)
report["economy"], report["branches"] = studies()
check(set(report["branches"]) == {f"U{i:02d}{side}" for i in range(1, 13) for side in "AB"},
      "Not all advanced branches were fielded")
report["pairs"] = paired()
report["forks"] = fork_study()
path = opt.run / "metrics.json"
path.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
print("P6 REPORT", path)
