"""Reconcile the deterministic Godot batches and write compact anonymous evidence."""
from collections import Counter
from pathlib import Path
from statistics import median
from math import ceil
import csv
import json

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "qa-output" / "p5"


def lines(path):
    return [json.loads(s) for s in path.read_text(encoding="utf-8").splitlines()]


def battles(rows):
    return [b for r in rows for b in r["battles"]]


def group(rows, key):
    return [r for r in rows if r["mode"] == key]


def entries(rows, act):
    return [b for b in battles(rows) if b["id"] == f"{act}-B"]


def timings(seq, boss=True):
    if not seq:
        return {"n": 0}
    ticks = sorted(b["tick"] for b in seq)
    low, high = (700, 1300) if boss else (300, 700)
    result = dict(n=len(seq), wins=sum(b["won"] for b in seq),
                  median=median(ticks)/20, p90=ticks[ceil(len(seq)*.9)-1]/20,
                  short=sum(t < low for t in ticks), long=sum(t > high for t in ticks),
                  time_limit=sum(t == 1500 for t in ticks),
                  inside=sum(low <= t <= high for t in ticks),
                  deaths=sum(b["lost"] for b in seq))
    if "revive" in seq[0]:
        result["revivals"] = sum(x["revive"] for x in seq)
    return result


def overall(rows):
    all_b = battles(rows)
    failed = [x for x in all_b if not x["won"]]
    return dict(n=len(rows), wins=sum(r["won"] for r in rows), fights=len(all_b),
                defeats=len(failed), defeat_nodes=Counter(x["id"] for x in failed),
                failed_contracts=Counter(r["company"] for r in rows if not r["won"]),
                fire_at_end=Counter(r["battles"][-1]["fire"]-int(not r["won"]) for r in rows),
                interest=median(r["interest"] for r in rows),
                first_defeat=Counter(next((b["id"] for b in r["battles"] if not b["won"]), "none") for r in rows),
                retries=len(all_b) - sum(len({b["id"] for b in r["battles"]}) for r in rows),
                combat_seconds=median(sum(b["tick"] for b in r["battles"])/20 for r in rows if r["won"]) if any(r["won"] for r in rows) else None,
                normal=timings([b for b in all_b if not b["id"].endswith("-B")], False),
                bosses=[timings(entries(rows, n)) for n in (1, 2, 3)])


def pressure(seq):
    sprays = [d for x in seq for d in x["breaths"] if d["due"]]
    return dict(fights=len(seq), warnings=sum(len(x["breaths"]) for x in seq), resolved=len(sprays),
                exposed=sum(len(s["exposed"]) for s in sprays),
                safe=sum(len(s["safe"]) for s in sprays), stuck=sum(len(s["trapped"]) for s in sprays),
                hit_fights=sum(any(d["hit"] for d in x["breaths"]) for x in seq),
                hits=sum(d["hit"] for d in sprays), pet=sum(d["pet"] for d in sprays),
                hp=sum(d["lost"] for d in sprays), absorbed=sum(d["absorb"] for d in sprays),
                walking=round(sum(d["walk"] for d in sprays)/20/len(seq), 3),
                shared=sum(bool(d.get("shared", [])) for d in sprays),
                recorded_exits=sum("exits" in d for d in sprays))


def orders(rows):
    data = {}
    for i, names in enumerate([["ranged", "hybrid"], ["split", "finish", "wings"], ["line", "space", "guard"]], 1):
        seq = entries(rows, i)
        for name in ["original"+str(i)] + names:
            sample = seq if name.startswith("original") else [x[name] for x in seq]
            data[name] = timings(sample)
            if i == 3:
                data[name]["exposure"] = pressure(sample)
    # One counterfactual per long/failed encounter, unconditional substitution,
    # no picking the better of the two attempts. Never count this as an actual clear.
    seq = entries(rows, 2)
    corrected = [x["split"] if x["tick"] > 1300 or not x["won"] else x for x in seq]
    data["retry"] = timings(corrected)
    data["retry"]["applied"] = sum(x["tick"] > 1300 or not x["won"] for x in seq)
    return data


def compare_baseline(actual):
    files = sorted(OUT.parent.glob("p4-seeds-*.jsonl"))
    if not files:
        return "missing P4 samples"
    refs = [r for p in files for r in lines(p)]
    baselines = {(r["seed"], r["company"], r["route"]): r for r in actual}
    assert len(refs) == len(baselines) == 180
    for ref in refs:
        row = baselines[(ref["seed"], ref["contract"], 3 if ref["extra"] else 0)]
        assert len(ref["battles"]) == len(row["battles"])
        assert row["won"] == (ref["result"] == "won")
        for previous, now in zip(ref["battles"], row["battles"]):
            assert (previous["node"], previous["tick"], previous["gold"], previous["result"] == "win",
                    previous["fire_before"], previous["casualties"]) == (
                    now["id"], now["tick"], now["after"], now["won"], now["fire"], now["lost"]), (row["seed"], now["id"])
    return len(battles(actual))


def builds(rows):
    results = {}
    for key, core, relic in [
        ("thorns", {"U01A","U10B"}, "R13"), ("guns", {"U08A","U03A","U01B"}, "R16"),
        ("bones", {"U11A","U12B"}, "R01")]:
        all_r = group(rows, key)
        good = [r for r in all_r if r["won"] and core.issubset(r["team"])]
        fallback = [r for r in good if relic not in r["relics"]]
        assert len({r["seed"] for r in good}) >= 3 and len({r["company"] for r in good}) >= 2 and fallback
        picks = []
        for c in sorted({r["company"] for r in good}):
            picks.append(next(r for r in good if r["company"]==c and r["seed"] not in {p["seed"] for p in picks}))
        picks += [fallback[0]]
        results[key] = dict(cleared_with_core=len(good), no_preferred=len(fallback),
                            seeds=len({r["seed"] for r in good}), companies=Counter(r["company"] for r in good),
                            sample=[{k:r[k] for k in ("seed","company","route","team","relics","reflect","bones","altar","ranged")} for r in picks])
    return results


def lab(rows):
    result = {}
    for name in ("star", "pivot", "control"):
        seq = [r for r in rows if r["kind"] == name]
        result[name] = dict(n=len(seq), wins=sum(r["won"] for r in seq))
    pivot = [r for r in rows if r["kind"] == "pivot" and r["won"] and
             {"U01A2","U10B2"}.issubset(r["teams"][0]) and {"U11A2","U12B2"}.issubset(r["teams"][-1])]
    stars = [r for r in rows if r["kind"] == "star" and any("U01A3" in t for t in r["teams"])]
    result["pivot"]["done"] = len(pivot)
    result["pivot"]["example"] = pivot[:1]
    result["star"]["done"] = len(stars)
    result["star"]["example"] = stars[:1]
    items = [r for r in rows if r["kind"] == "gear"]
    result["items"] = dict(distinct=sorted(set(r["code"] for r in items)), pairs=len(items),
                           different_winner=sum(r["base"]["win"] != r["empty"]["win"] for r in items),
                           alternatives=sum("swap" in r for r in items))
    for k in ("line","space","line_wall","space_wall"):
        seq = [r[k] for r in rows if r["kind"] == "dragon"]
        result[k] = pressure(seq)
        result[k].update(wins=sum(x["win"] for x in seq), median=median(x["tick"] for x in seq)/20)
    return result


def supplements(rows):
    equipment = lines(OUT/"equipment.jsonl")
    assert len(equipment)==20 and {r["item"] for r in equipment}=={f"I{i:02d}" for i in range(1,21)}
    result = {"equipment": {}}
    for kind in ("empty","worn","swap","reforged"):
        result["equipment"][kind] = dict(n=len(equipment), wins=sum(r[kind]["won"] for r in equipment),
            median=median(r[kind]["ticks"] for r in equipment)/20,
            changed=sum(r[kind]!=r["worn"] for r in equipment),
            different_result=sum(r[kind]["won"]!=r["worn"]["won"] for r in equipment))
    separate = [r for n in range(4) for r in lines(OUT/f"branches-{n}.jsonl")]
    assert len(separate)==len({(r["change"],r["seed"],r["company"],r["route"]) for r in separate})==720
    result["branch_fights"]=len(battles(separate))
    result["branches"]={}
    baseline={(x["seed"],x["company"],x["route"]):entries([x],2)[0] for x in group(rows,"base")
              if x["seed"]<31 and x["seed"]%3==1 and x["route"] in (0,3)}
    for i in range(1,13):
        code=f"U{i:02d}"
        matches=[r for r in separate if r["change"]==code]
        assert len(matches)==60
        pairs=[]
        for r in matches:
            base=baseline[(r["seed"],r["company"],r["route"])]
            bells=entries([r],2)
            if bells and bells[0]["start"]:
                pairs.append((base,bells[0]))
        assert pairs
        result["branches"][code]=dict(alternative=matches[0]["branch"],present=len(pairs),
          wins=sum(r["won"] for r in matches), failures=sum(not b["won"] for b in battles(matches)),
          losses_at_bells=sum(not b["won"] for a,b in pairs),
          faster=sum(a["tick"]>b["tick"] for a,b in pairs),
          paired_delta=median(b["tick"]-a["tick"] for a,b in pairs)/20,
          changes_to_gold=sum(a["gold"]!=b["gold"] for a,b in pairs))
    return result


def profile_results():
    rows=[r for n in range(4) for r in lines(OUT/f"profiles-{n}.jsonl")]
    result={}
    assert len(rows)==len(set((r["mode"],r["seed"],r["company"],r["extra"]) for r in rows))==240
    for key in sorted({r["mode"] for r in rows}):
        cases=group(rows,key)
        assert len(cases)==24
        effects=Counter()
        for r in cases:
            effects.update(r["effects"])
        pairs=[b for b in battles(cases) if "full" in b]
        result[key]=dict(n=len(cases),wins=sum(r["won"] for r in cases),
            with_core=sum(r["won"] and r["formed"] for r in cases),fights=len(battles(cases)),
            defeats=sum(not b["won"] for b in battles(cases)),effects=effects,
            pairs=len(pairs),full=sum(b["full"]["won"] for b in pairs),short=sum(b["won"] for b in pairs))
    return result


def failure_log(rows):
    # One line per failed real attempt. Tactical forks, training and lab fixtures are separate.
    branches=[r for n in range(4) for r in lines(OUT/f"branches-{n}.jsonl")]
    profiles=[r for n in range(4) for r in lines(OUT/f"profiles-{n}.jsonl")]
    with (OUT/"failures.csv").open("w",encoding="utf-8-sig",newline="") as stream:
        dest=csv.writer(stream)
        dest.writerow(["批次","策略","种子","委托序号","路线序号","节点","第几次","战前金币","秒","战败判定","本局通关"])
        for batch,samples in [("矩阵",rows),("进阶",branches),("构筑补测",profiles)]:
            for r in samples:
                attempts=Counter()
                for b in r["battles"]:
                    attempts[b["id"]]+=1
                    if b["won"]:continue
                    reason=b.get("reason","到达判定上限" if b["tick"]==1500 else "我方全灭")
                    dest.writerow([batch,r.get("mode",r.get("change","")+r.get("branch","")),r["seed"],
                        r["company"],r.get("route",3 if r.get("extra") else 0),b["id"],attempts[b["id"]],
                        b["gold"],b["tick"]/20,reason,int(r["won"])])


def breakdown(rows):
    by_node={}
    for act in range(1,4):
        for key in ("N1","N2A","N2B","N3","X","B"):
            node=f"{act}-{key}"
            subset=[b for b in battles(rows) if b["id"]==node]
            by_node[node]=timings(subset,key=="B")
            for attr in ("n","gold","stars","fire","roll"):
                by_node[node][attr+"_median"]=median(b[attr] for b in subset)
    return dict(nodes=by_node,companies=[overall([r for r in rows if r["company"]==n]) for n in range(3)])


def make_view(rows):
    def pack(r):
        return [r["won"],[[b[k] for k in ("id","tick","won","n","stars","gold")] for b in r["battles"]]]
    controls = [sorted(group(rows,key),key=lambda r:(r["seed"],r["company"],r["route"])) for key in ("base","caps")]
    matrix=[]
    for a,b in zip(*controls):
        assert (a["seed"],a["company"],a["route"])==(b["seed"],b["company"],b["route"])
        first=entries([a],2)[0]
        tactics=[]
        if "split" in first:
            for test in (first,first["split"],first["wings"],first["finish"]):
                tactics.append([test[k] for k in ("tick","won","revive","lost")])
        matrix.append([pack(a),pack(b),tactics])
    assert len(matrix)==720
    template=(ROOT/"tools"/"p5_view.html").read_text(encoding="utf8")
    payload=json.dumps(matrix,separators=(",",":")).replace("<",r"\\u003c")
    (OUT/"P5战局对照.html").write_text(template.replace("__COHORT__",payload),encoding="utf8")


def main():
    rows = [r for n in [1,6,11,16,21,26,31,39,47,54] for r in lines(OUT/f"matrix-{n:03d}.jsonl")]
    ids = {(x["mode"], x["seed"], x["company"], x["route"]) for x in rows}
    assert len(ids) == len(rows) == 2040
    report = {}
    for name in ["base","caps"]:
        cohort = group(rows, name)
        assert {(r["seed"], r["company"], r["route"]) for r in cohort} == {
            (i,c,p) for i in range(1,61) for c in range(3) for p in range(4)}
        halves = [[r for r in cohort if (r["seed"]>30)==hold] for hold in (False,True)]
        report[name] = [overall(h) for h in halves]
        report[name+"_details"] = [breakdown(h) for h in halves]
        report[name+"_all"] = overall(cohort)
        report[name+"_routes"] = [overall([r for r in cohort if r["route"] == i]) for i in range(4)]
        standard = [[r for r in h if r["route"] in (0,3)] for h in halves]
        report[name+"_old_routes"] = [overall(h) for h in standard]
        if name=="base":
            report["paired"] = compare_baseline(standard[0])
            report["orders"] = [orders(h) for h in standard]
    report["variants"] = {}
    for k in ["base","neutral","skip6","skip11","starter","invert","natural","thorns","guns","bones","mixed"]:
        seq = [r for r in group(rows,k) if r["seed"]<=30 and r["seed"]%3==1 and r["route"] in (0,3)]
        assert len(seq)==60
        first = [entries([r],2)[0] for r in seq]
        report["variants"][k] = overall(seq)
        report["variants"][k]["initial"] = timings(first)
        report["variants"][k]["gold"] = median(x["gold"] for x in first)
        report["variants"][k]["stars"] = median(x["stars"] for x in first)
        report["variants"][k]["wins_by_company"] = [sum(r["won"] for r in seq if r["company"]==i) for i in range(3)]
    report["builds"] = builds(rows)
    report["paths"] = sorted({key for r in rows for key in r["branches"]})
    assert len(report["paths"]) == 24
    report["routes"] = len(rows)
    report["fights"] = len(battles(rows))
    report["probes"] = sum(k in b for b in battles(rows) for k in ["ranged","hybrid","split","finish","wings","line","space","guard"])
    experiments = [r for n in range(4) for r in lines(OUT/f"lab-{n}.jsonl")]
    report["lab"] = lab(experiments)
    assert report["lab"]["pivot"]["done"] and report["lab"]["star"]["done"]
    report.update(supplements(rows))
    report["profiles"]=profile_results()
    failure_log(rows)
    make_view(rows)
    (OUT/"summary.json").write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding="utf-8")
    print("P5 campaigns",report["routes"],"battles",report["fights"],"probes",report["probes"],"matched P4",report["paired"])
    for k in ("base","caps"):
        print(k,[(r["wins"],r["defeats"],r["failed_contracts"]) for r in report[k]])
    print("Tactical replays",[d["retry"] for d in report["orders"]])
    print("Paths",len(report["paths"]),"gear",report["equipment"]["worn"]["n"],"report",OUT/"summary.json")


if __name__=="__main__":
    main()
