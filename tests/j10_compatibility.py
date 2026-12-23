"""Offline/headless companion to j8_regression.py. Never starts a visible window.

python tests/j10_compatibility.py --godot PATH --project IMPORTED_WORKTREE --evidence NEW_OUTSIDE_PATH
The ordinary first-person/action videos and visually graded comparisons are separate gates.
The 40-domain suite remains unchanged; run it separately against the exact same source tree.
"""
from __future__ import annotations
import argparse, hashlib, json, os, re, subprocess, time
from pathlib import Path

# Run the frozen J9 compatibility contracts, not snapshots that declare every new feature complete.
CASES = {
    "first_person_walk": ("FIRST_PERSON_WALK", []),
    "farm_k17_yard_rest": ("YARD_REST_RESULT", []),
    "j9_landscape_walk": ("RESULT J9_LANDSCAPE_WALK", []),
    "j9_workshop_joinery": ("RESULT J9_JOINERY", []),
    "j9_jade_custody": ("J7_JADE_RESULT", []),
    "j8_weather_native": ("J8_WEATHER", ["--j8-weather-upgraded"]),
    "j9_art_direction": ("RESULT J9_ART_DIRECTION", []),
    "j9_cinematic": ("J9_CINEMATIC", ["--intro-test"]),
}
DIAGNOSTICS = re.compile(r"^(?:(?:SCRIPT|SHADER|USER) )?(?:ERROR|WARNING):|^Vulkan device lost|^Godot Engine has crashed", re.I)

def inside(child: Path, root: Path) -> bool:
    return child == root or root in child.parents

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True, type=Path)
    parser.add_argument("--project", required=True, type=Path)
    parser.add_argument("--evidence", required=True, type=Path)
    parser.add_argument("--only", nargs="+", choices=list(CASES))
    args=parser.parse_args()
    exe,project,out=(p.resolve() for p in (args.godot,args.project,args.evidence))
    if not exe.is_file() or not (project/"project.godot").is_file() or not (project/".godot").is_dir():
        parser.error("Select an installed engine and an imported project checkout.")
    if not args.evidence.is_absolute() or out.exists() or inside(out,project):
        parser.error("Use a new absolute evidence folder outside the project.")
    appdata=os.environ.get("APPDATA")
    if appdata and inside(out,Path(appdata).resolve()):
        parser.error("Refusing real profile paths. Choose a dedicated disposable evidence folder.")
    out.mkdir(parents=True, exist_ok=False)
    results=[]
    for name in args.only or CASES:
        mark,flags=CASES[name]
        source=project/"tests"/(name+".gd")
        folder=out/name; save=folder/"save"; save.mkdir(parents=True)
        logfile=folder/"engine.log"; console=folder/"console.txt"
        cmd=[str(exe),"--headless","--audio-driver","Dummy","--path",str(project),"--log-file",str(logfile),"--script","res://tests/"+name+".gd","--","--test","--j7-light","--save-dir="+str(save),*flags]
        started=time.monotonic(); timed_out=False
        with console.open("wb") as f:
            process=subprocess.Popen(cmd,stdout=f,stderr=subprocess.STDOUT,creationflags=getattr(subprocess,"CREATE_NO_WINDOW",0))
            try: rc=process.wait(240)
            except subprocess.TimeoutExpired:
                timed_out=True;process.terminate()
                try:rc=process.wait(5)
                except subprocess.TimeoutExpired:process.kill();rc=process.wait(5)
        # A Godot preload problem can print diagnostics and still exit 0. Scan both outputs.
        lines=[]
        for f in (logfile, console):
            if f.is_file(): lines+=f.read_text(encoding="utf-8-sig",errors="replace").splitlines()
        pattern=re.compile(r"^"+re.escape(mark)+r"\s+(\d+)\s*/\s*(\d+)(?:\s|$)")
        summaries=list(dict.fromkeys(line for line in lines if pattern.match(line)))
        pairs={tuple(map(int,pattern.match(line).groups())) for line in summaries}
        diag=list(dict.fromkeys(line for line in lines if DIAGNOSTICS.search(line)))
        passed=rc==0 and not timed_out and not diag and len(pairs)==1 and all(n==total and n>0 for n,total in pairs)
        row=dict(test=name,passed=passed,pid=process.pid,exit_code=rc,timed_out=timed_out,elapsed_s=round(time.monotonic()-started,2),result=summaries,diagnostics=diag,script_sha256=hashlib.sha256(source.read_bytes()).hexdigest())
        results.append(row)
        (out/"results.json").write_text(json.dumps(results,indent=2,ensure_ascii=False),encoding="utf-8")
        print(("PASS" if passed else "FAIL"),name,"pid",process.pid,"rc",rc,summaries,diag[:2],flush=True)
    return int(not all(row["passed"] for row in results))
if __name__=="__main__":raise SystemExit(main())