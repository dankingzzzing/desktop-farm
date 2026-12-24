"""Offline Godot cross-domain smoke, terminal only. No player profiles or live repository writes.

Usage: python tests/j8_regression.py --godot PATH --evidence NEW_ABSOLUTE_DIR
       [--only save_recovery pickup_contact ...]
Requires an imported disposable project checkout. Each test gets a fresh isolated save.
"""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import time

TESTS = {
    'save_recovery': 'SAVE_RECOVERY',
    'organic_road': 'ORGANIC_ROAD',
    'farm_pipe_grid': 'GRID_RESULT',
    'first_person_water': 'WATER_VIEW',
    'building_moves': 'BUILDING MOVES',
    'ranch_roundtrip': 'RANCH_ROUNDTRIP',
    'farm_field_harvest_bee': 'FARM_HARVEST_BEE_RESULT',
    'farm_field_care_bee': 'FARM_CARE_BEE_RESULT',
    'farm_pipe_editor_input': 'FARM_PIPE_EDITOR_RESULT',
    'field_watering': 'WATER checks',
    'free_farm_economy': 'FREE_FARM_RESULT',
    'yard_economy': 'YARD_ECONOMY',
    'k25_fishing_interface': 'K25_FISHING_INTERFACE',
    'k22_mortar_art': 'K22_MORTAR',
    'kitchen_shell_tiers': 'KITCHEN_SHELL_RESULT',
    'forge_interior': 'FORGE_INTERIOR',
    'warehouse_supplies': 'WAREHOUSE_SUPPLIES',
    'field_friends': 'FIELD_FRIENDS',
    'k34_shelter_entry': 'K34_ENTRY_RESULT',
    'homestead_route': 'UPGRADE ROUTE',
    'k33_integrated_visit': 'K33_INTEGRATION_RESULT',
    'j8_service_roads': 'RESULT J82_ROADS',
    'pickup_contact': 'PICKUP_CONTACT',
    'j8_pump_route': 'J84_WATER_RESULT',
    'j8_water_balance': 'J84_WATER_BALANCE_RESULT',
    'j8_pump_atomic_review': 'J84_ATOMIC_RESULT',
    'farm_pipe_network': 'FARM_PIPE_NETWORK_RESULT',
    'j8_compact_yard_review': 'PICKUP_CONTACT',
    'j12_no_workshop': 'J12_RETIREMENT_RESULT',
}
RETIRED = {
    'lapidary_j7_jade_field': 'retired workshop or combined workshop-specific contract; old result marker RESULT J7_JADE_FIELD',
    'lapidary_j6_custody': 'retired workshop or combined workshop-specific contract; old result marker J6_CUSTODY_RESULT',
    'j8_entrance_access_review': 'retired workshop or combined workshop-specific contract; old result marker RESULT J82_ACCESS',
    'j8_pickup_clearance_review': 'retired workshop or combined workshop-specific contract; old result marker RESULT J82_SWEEP',
    'lapidary_street_native': 'retired workshop or combined workshop-specific contract; old result marker RESULT J8_STREET',
    'j8_roof_receiver_review': 'retired workshop or combined workshop-specific contract; old result marker RESULT J85_RUNOFF',
    'lapidary_craft_hall_art': 'retired workshop or combined workshop-specific contract; old result marker J8_HALL_MODEL_RESULT',
    'lapidary_j87_jade': 'retired workshop or combined workshop-specific contract; old result marker J7_JADE_RESULT',
    'lapidary_j7_jade_geometry': 'retired workshop or combined workshop-specific contract; old result marker J7_JADE_RESULT',
    'lapidary_j3_free_cut': 'retired workshop or combined workshop-specific contract; old result marker J3_CUT_RESULT',
    'lapidary_j4_finish_transactions': 'retired workshop or combined workshop-specific contract; old result marker J4_FINISH_LEDGER_RESULT',
    'lapidary_j6_exchange_transactions': 'retired workshop or combined workshop-specific contract; old result marker J6_EXCHANGE_LEDGER_RESULT',
}
DIAGNOSTIC = re.compile(r"^(?:(?:SCRIPT|SHADER) )?(?:ERROR|WARNING):|^Vulkan device lost", re.I)
def summarize(name, rc, lines, elapsed):
    marker = TESTS[name]
    result = next((s for s in reversed(lines) if s.startswith(marker)), "")
    numbers = re.search(r"\b(\d+)\s*/\s*(\d+)\b", result)
    pair = re.search(r"\bchecks=(\d+).*?\bfailures=(\d+)", result)
    if numbers:
        green = int(numbers[1]) == int(numbers[2]) and int(numbers[2]) > 0
    else:
        green = bool(pair and int(pair[1]) > 0 and int(pair[2]) == 0)
    diagnostics = list(dict.fromkeys(s for s in lines if DIAGNOSTIC.search(s)))
    status = "PASS" if rc == 0 and green and not diagnostics else "FAIL"
    return dict(test=name, status=status, exit_code=rc, seconds=round(elapsed, 2),
                summary=result, diagnostics=diagnostics)

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot",type=Path,required=True)
    parser.add_argument("--evidence",type=Path,required=True)
    parser.add_argument("--only",nargs="+",choices=sorted(TESTS))
    opts=parser.parse_args()
    project=Path(__file__).resolve().parents[1]
    engine=opts.godot.resolve()
    if not engine.is_file() or not (project/".godot").is_dir():
        parser.error("Use an existing engine executable and an already imported test checkout.")
    evidence=opts.evidence
    if not evidence.is_absolute() or evidence.exists():
        parser.error("Evidence path must be a new absolute directory. Existing paths are refused.")
    evidence=evidence.resolve()
    if evidence.is_relative_to(project):
        parser.error("Choose a separate evidence directory: saves and logs must not enter source control.")
    evidence.mkdir(parents=True); status=[]
    (evidence/"retired.json").write_text(json.dumps(RETIRED,indent=2,ensure_ascii=False),encoding="utf-8")
    for name in opts.only or TESTS:
        directory=evidence/name
        slot=directory/"save";slot.mkdir(parents=True)
        log=directory/"engine.log"; start=time.monotonic()
        args=[str(engine),"--headless","--path",str(project),"--log-file",str(log),"--script",
              f"res://tests/{name}.gd","--","--test",f"--save-dir={slot}"]
        with (directory/"console.txt").open("wb") as stream:
            proc=subprocess.Popen(args,stdout=stream,stderr=subprocess.STDOUT,
                                  creationflags=getattr(subprocess,"CREATE_NO_WINDOW",0))
            try: code=proc.wait(timeout=240)
            except subprocess.TimeoutExpired:
                proc.terminate()
                try:proc.wait(8)
                except subprocess.TimeoutExpired:proc.kill();proc.wait()
                code=124
        lines=log.read_text(encoding="utf-8-sig",errors="replace").splitlines() if log.exists() else []
        item=summarize(name,code,lines,time.monotonic()-start);item["pid"]=proc.pid
        status.append(item)
        (evidence/"results.json").write_text(json.dumps(status,indent=2,ensure_ascii=False),encoding="utf-8")
        print(f"{item['status']} {name} PID={proc.pid} {item['summary']} diagnostics={len(item['diagnostics'])}",flush=True)
    return int(any(s["status"]!="PASS" for s in status))
if __name__=="__main__": raise SystemExit(main())
