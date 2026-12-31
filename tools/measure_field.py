"""Read Godot's per-actor colour masks, including props and weapons (T16)."""
import argparse
import json
from pathlib import Path
from statistics import median

from PIL import Image
import numpy as np

ROOT = Path(__file__).resolve().parents[1] / "qa-output" / "px15"
SCENES = {"crowd47": 34, "crowd85": 34, "crowd130": 34, "warning2": 13, "warning3": 18}


def measure(name, expected):
    masks = sorted((ROOT / ("1280-" + name)).glob("*.png"))
    if len(masks) != expected:
        raise ValueError(f"{name} expected {expected} actors, got {len(masks)}")
    coverage = np.zeros((720, 1280), dtype=np.uint8)
    bodies = np.zeros_like(coverage)
    heights, body_heights = [], []
    for path in masks:
        with Image.open(path) as image:
            rgb = np.asarray(image)
        body = rgb[:, :, 0] > 127
        unit = body | (rgb[:, :, 1] > 127)
        if not 8 < unit.sum() < 30000:
            raise ValueError(f"Unexpected size of mask {path}")
        if "-U" in path.name or "-E" in path.name:
            rows = np.flatnonzero(unit.any(axis=1))
            heights.append(int(rows[-1] - rows[0] + 1))
            rows = np.flatnonzero(body.any(axis=1))
            if rows.size == 0:
                raise ValueError(f"Missing body: {path}")
            body_heights.append(int(rows[-1] - rows[0] + 1))
        coverage += unit
        bodies += body
    counts = []
    for layer in (coverage, bodies):
        total = int(layer.sum())
        counts.extend((total, total - int(np.count_nonzero(layer))))
    return counts + [heights, body_heights]


def report(rows):
    full, overlap, body, overlap_body, heights, body_heights = (
        sum(x, [] if j >= 4 else 0) for j, x in enumerate(zip(*rows))
    )
    return dict(area=full, overlap=overlap, pct=round(100 * overlap / full, 2),
                body_pct=round(100 * overlap_body / body, 2), height=median(heights),
                body_height=median(body_heights))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--stage", choices=("px15", "px16"), default="px15")
    ROOT = ROOT.parent / parser.parse_args().stage
    data = {name: measure(name, count) for name, count in SCENES.items()}
    result = {name: report([row]) for name, row in data.items()}
    result["crowd"] = report([v for k, v in data.items() if k.startswith("crowd")])
    (ROOT / "metrics.json").write_text(json.dumps(result, indent=2), encoding="utf8")
    print(result)
