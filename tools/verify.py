#!/usr/bin/env python3
"""Portable Godot verification. Test saves use user://tests, never player slots."""
from pathlib import Path
import argparse, json, os, re, shutil, struct, subprocess, sys, tempfile, time

def isolated_environment(root):
    """Keep smoke tests and diagnostics away from real user data on all platforms."""
    env=os.environ.copy()
    root=Path(root)
    for key,folder in {"HOME":"home","USERPROFILE":"home","XDG_DATA_HOME":"data",
                       "XDG_CONFIG_HOME":"config","XDG_CACHE_HOME":"cache",
                       "APPDATA":"roaming","LOCALAPPDATA":"local"}.items():
        target=root/folder
        target.mkdir(parents=True,exist_ok=True)
        env[key]=str(target)
    return env

def static_checks(base):
    """Check tracked source formats and literal resource references without Godot."""
    problems=[]
    counts={"json":0,"python":0,"references":0}
    resources=re.compile(r"\b(?:preload|load|get_file_as_string)\s*\(\s*[\"']res://([^\"']+)[\"']\s*\)")
    config_paths=re.compile(r'\b(?:path|run/main_scene|config/icon)\s*=\s*"res://([^"]+)"')
    source_dirs=("scripts","tests","tools","data","licenses")
    files=[base/'project.godot',base/'main.tscn']
    for folder in source_dirs:
        files.extend(p for p in (base/folder).rglob('*') if p.is_file() and p.suffix in ('.gd','.json','.py'))
    for path in sorted(files):
        try:
            source=path.read_text(encoding='utf-8-sig')
            if path.suffix=='.json':
                json.loads(source);counts["json"]+=1
            elif path.suffix=='.py':
                compile(source,str(path),'exec');counts["python"]+=1
            elif path.suffix in ('.gd','.godot','.tscn'):
                for resource in (resources if path.suffix=='.gd' else config_paths).findall(source):
                    counts["references"]+=1
                    if not (base/resource).is_file():
                        problems.append(f"{path.relative_to(base)}: missing res://{resource}")
        except (OSError,ValueError,SyntaxError) as error:
            problems.append(f"{path.relative_to(base)}: {error}")
    print("STATIC "+json.dumps(counts),flush=True)
    for problem in problems:print("FAIL: "+problem,flush=True)
    return not problems

def visual_captures_valid(folder):
    """Require a PNG from each requested screen, language and viewport."""
    screens=("simple_title","simple_village","simple_character","simple_resident",
             "regional_zoom","crop_beds","fishing","simple_settings",
             "foreign_resident","foreign_chat","foreign_economy",
             "personal_farming","expedition_plan","expedition_shortfall","livestock_pen","hearth_depth","early_settlement_detail","native_chat","minimal_pause","minimal_more","minimal_ai_settings")
    for screen in screens:
        for locale in ("es","en"):
            for size in ("1360x850","720x1280","1280x720"):
                path=folder/f"{screen}_{locale}_{size}.png"
                try:
                    with path.open('rb') as image:header=image.read(24)
                    if len(header)!=24 or header[:8]!=b'\x89PNG\r\n\x1a\n' or header[12:16]!=b'IHDR':
                        return False
                    if min(struct.unpack(">II",header[16:24]))<=0:return False
                except OSError:return False
    return True

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--godot',default=shutil.which('godot') or shutil.which('godot4'))
    parser.add_argument('--long',action='store_true')
    parser.add_argument('--static-only',action='store_true',help='Check resources and source formats without Godot')
    parser.add_argument('--visual',action='store_true',help='Also render presentation screenshots using a graphical display')
    args=parser.parse_args()
    base=Path(__file__).resolve().parents[1]
    if not (base/'project.godot').is_file():
        parser.error('No se encuentra project.godot en la raíz del repositorio')
    if not static_checks(base):return 1
    if args.static_only:return 0
    if not args.godot:
        parser.error('Indica el ejecutable con --godot /ruta/a/godot')
    executable=shutil.which(args.godot) or args.godot
    args.godot=str(Path(executable).resolve())
    if not Path(args.godot).is_file():
        parser.error('No se encuentra el ejecutable de Godot')
    logs=base/'build'/'diagnostico'; logs.mkdir(parents=True,exist_ok=True)
    steps=[('import',['--editor','--import','--quit'],None)]
    steps += [(f'parse-{p.stem}',['--check-only','--script','res://'+p.relative_to(base).as_posix()],None) for folder in ('scripts','tests') for p in sorted((base/folder).glob('*.gd'))]
    steps += [(p.stem,['--script','res://tests/'+p.name],None) for p in sorted((base/'tests').glob('test_*.gd')) if p.name!='test_local_model.gd' and (args.long or p.name not in ('test_simulation.gd','test_soak.gd','test_calendar_soak.gd'))]
    steps += [('test_local_model',[],'TERRANTI_LOCAL_MODEL_DONE')]
    steps += [('smoke',['--','--smoke-ui'],'TERRANTI_UI_SMOKE_DONE')]
    if args.visual:
        captures=logs/'visual'
        captures.mkdir(exist_ok=True)
        for previous in captures.glob('*.png'):previous.unlink()
        steps += [('visual',['--script','res://tests/test_presentation.gd','--','--visual-output='+str(captures)],'TERRANTI_PRESENTATION_DONE')]
    with tempfile.TemporaryDirectory(prefix='terranti-verify-') as user_dir:
        return run_steps(args,base,logs,steps,isolated_environment(user_dir))

def run_steps(args,base,logs,steps,env):
    report=[]
    for name,flags,marker in steps:
        start=time.monotonic()
        try:
            command=[sys.executable,str(base/'tests/verify_local_model.py'),'--godot',args.godot] if name=='test_local_model' else [args.godot]+(['--audio-driver','Dummy'] if name=='visual' else ['--headless'])+['--path',str(base)]+flags
            timeout=600 if name in ('test_simulation','test_soak','test_calendar_soak','visual') else 180
            result=subprocess.run(command,capture_output=True,text=True,timeout=timeout,env=env)
            output=result.stdout+result.stderr
            passed=result.returncode==0 and not any(word in output for word in ('SCRIPT ERROR','Parse Error','Parser Error','Compile Error','ERROR:','FAIL:')) and (marker is None or marker in output)
            if name=='test_local_model':
                passed=passed and 'TERRANTI_LOCAL_PROTOCOL_DONE checks=1 failures=0' in output
            if name=='visual' and not visual_captures_valid(logs/'visual'):
                output+='\nFAIL: Missing or invalid visual captures\n';passed=False
        except subprocess.TimeoutExpired:
            output='TIMEOUT';passed=False
        except OSError as error:
            output=str(error);passed=False
        (logs/(name+'.log')).write_text(output,encoding='utf-8')
        record={'step':name,'passed':passed,'seconds':round(time.monotonic()-start,3)}
        # Keep structured benchmark output in the report, not only raw logs.
        for line in output.splitlines():
            if line.startswith("PERSON_LOOKUP_BENCHMARK "):
                record['lookup_benchmark']=json.loads(line.split(' ',1)[1])
            elif line.startswith("ATLAS_EDGE_BENCHMARK "):
                record['atlas_benchmark']={k:int(v) for k,v in (part.split('=',1) for part in line.split()[1:])}
            elif line.startswith('{'):
                try:metrics=json.loads(line)
                except ValueError:continue
                if isinstance(metrics,dict) and metrics.get('marker')=='TERRANTI_SOAK_DONE':
                    record['soak_metrics']=metrics
        report.append(record)
        for key in ('lookup_benchmark','atlas_benchmark','soak_metrics'):
            if key in record:print(key.upper()+" "+json.dumps(record[key]),flush=True)
        print(('OK ' if passed else 'FALLO ')+name,flush=True)
        if not passed:print(output[-6000:],flush=True)
    (logs/'results.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
    return 0 if all(item['passed'] for item in report) else 1
if __name__=='__main__':sys.exit(main())
