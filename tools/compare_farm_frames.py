"""Compare independent native desktop-farm J20 profiles. Only matched inputs are comparable.
Run: python tools/compare_farm_frames.py --before before1.json before2.json --after after1.json after2.json
Repeated interleaved A/B/A/B (or ABBA) on the same device is recommended. Results do not imply a
global FPS speed-up. Main viewport GPU/CPU need not equal the total post-draw wall interval.
"""
from __future__ import annotations
import argparse
import json
import math
import statistics
from pathlib import Path


def _read(path):
    report = json.loads(Path(path).read_text(encoding="utf-8-sig"))
    settings = report["settings"]
    if (not report.get("source") or report["errors"] or not report["views"] or settings["vsync"] != 0
            or settings["max_fps"] != 0 or settings["quality"] != 1 or settings["scale"] != 1
            or not settings["taa"] or settings["frames"] < 300):
        raise ValueError(f"invalid, capped or incomplete profile: {path}")
    copies = [r["view"] for r in report["views"]]
    if len(set(copies)) != len(copies):
        raise ValueError(f"duplicate viewpoints: {path}")
    expected = {"garden_sun", "fields_rain", "pond_rain"}
    if set(copies) != expected:
        raise ValueError(f"incomplete J20 suite: {path}")
    for r in report["views"]:
        for k in ("avg_fps", "slowest_1pct_fps", "frame_p50_ms", "frame_p95_ms", "frame_p99_ms",
                  "main_visible_draw_calls_p50", "main_visible_objects_p50"):
            v = r[k]
            if isinstance(v, bool) or not isinstance(v, (int, float)) or not math.isfinite(v) or v <= 0:
                raise ValueError(f"unavailable native metric {k} at {r['view']}: {path}")
    return report


def _signature(report):
    # PID and perf-counter availability can change. Inputs, projection and the
    # actual output eye must match; timings and rendered counts are allowed to differ.
    settings = {k: v for k, v in report["settings"].items() if k != "pid"}
    views = sorted((r["view"], r["weather"], r["clock"], r["eye"], r["direction"], r["fov"]) for r in report["views"])
    return settings, views


def compare(before, after):
    if not before or not after:
        raise ValueError("need at least one successful native run per build")
    if {r["source"] for r in before} & {r["source"] for r in after}:
        raise ValueError("baseline and candidate must identify different revisions")
    if len({r["source"] for r in before}) != 1 or len({r["source"] for r in after}) != 1:
        raise ValueError("each set must be one consistent revision")
    exemplar = _signature(before[0])
    if any(_signature(r) != exemplar for r in before + after):
        raise ValueError("quality/hardware/seed/geometry of camera/inputs differ; do not claim improvement")
    output = {}
    for name in [r["view"] for r in before[0]["views"]]:
        def rows(group):
            return [next(r for r in report["views"] if r["view"] == name) for report in group]
        a, b = rows(before), rows(after)
        output[name] = {}
        for metric in ("avg_fps", "slowest_1pct_fps", "frame_p50_ms", "frame_p95_ms", "frame_p99_ms",
                       "draw_calls_all_p50", "draw_calls_all_p95", "main_render_cpu_p50_ms", "main_render_gpu_p50_ms"):
            av = [r.get(metric) for r in a]; bv = [r.get(metric) for r in b]
            if None in av or None in bv:
                output[name][metric] = None
                continue
            am, bm = statistics.median(av), statistics.median(bv)
            output[name][metric] = {"before": am, "after": bm, "delta_percent": (bm / am - 1) * 100 if am else None,
                                    "before_range": [min(av), max(av)], "after_range": [min(bv), max(bv)]}
    return {"before": before[0]["source"], "after": after[0]["source"], "runs_before_after": [len(before), len(after)],
            "preliminary_single_run": min(len(before), len(after)) < 2, "per_view": output}


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--before", nargs="+", required=True, metavar="PROFILE")
    cli.add_argument("--after", nargs="+", required=True, metavar="PROFILE")
    args = cli.parse_args()
    try:
        reports = compare([_read(f) for f in args.before], [_read(f) for f in args.after])
    except (OSError, KeyError, ValueError) as err:
        cli.exit(2, str(err) + "\n")
    print(json.dumps(reports, indent=2, allow_nan=False))
