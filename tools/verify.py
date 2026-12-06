#!/usr/bin/env python3
"""Portable Godot verification. Test saves use user://tests, never player slots."""
from pathlib import Path
import argparse, json, os, shutil, subprocess, sys, tempfile, time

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

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--godot',default=shutil.which('godot') or shutil.which('godot4'))
    parser.add_argument('--long',action='store_true')
    args=parser.parse_args()
    if not args.godot:
        parser.error('Indica el ejecutable con --godot /ruta/a/godot')
    executable=shutil.which(args.godot) or args.godot
    args.godot=str(Path(executable).resolve())
    if not Path(args.godot).is_file():
        parser.error('No se encuentra el ejecutable de Godot')
    base=Path(__file__).resolve().parents[1]
    if not (base/'project.godot').is_file():
        parser.error('No se encuentra project.godot en la raíz del repositorio')
    logs=base/'build'/'diagnostico'; logs.mkdir(parents=True,exist_ok=True)
    steps=[('import',['--editor','--import','--quit'],None)]
    steps += [(f'parse-{p.stem}',['--check-only','--script','res://'+p.relative_to(base).as_posix()],None) for folder in ('scripts','tests') for p in sorted((base/folder).glob('*.gd'))]
    steps += [(p.stem,['--script','res://tests/'+p.name],None) for p in sorted((base/'tests').glob('test_*.gd')) if p.name!='test_local_model.gd' and (args.long or p.name not in ('test_simulation.gd','test_soak.gd','test_calendar_soak.gd'))]
    steps += [('test_local_model',[],'TERRANTI_LOCAL_MODEL_DONE')]
    steps += [('smoke',['--','--smoke-ui'],'TERRANTI_UI_SMOKE_DONE')]
    with tempfile.TemporaryDirectory(prefix='terranti-verify-') as user_dir:
        return run_steps(args,base,logs,steps,isolated_environment(user_dir))

def run_steps(args,base,logs,steps,env):
    report=[]
    for name,flags,marker in steps:
        start=time.monotonic()
        try:
            command=[sys.executable,str(base/'tests/verify_local_model.py'),'--godot',args.godot] if name=='test_local_model' else [args.godot,'--headless','--path',str(base)]+flags
            timeout=600 if name in ('test_simulation','test_soak') else 180
            result=subprocess.run(command,capture_output=True,text=True,timeout=timeout,env=env)
            output=result.stdout+result.stderr
            passed=result.returncode==0 and not any(word in output for word in ('SCRIPT ERROR','Parse Error','Parser Error','Compile Error','ERROR:','FAIL:')) and (marker is None or marker in output)
            if name=='test_local_model':
                passed=passed and 'TERRANTI_LOCAL_PROTOCOL_DONE checks=1 failures=0' in output
        except subprocess.TimeoutExpired:
            output='TIMEOUT';passed=False
        except OSError as error:
            output=str(error);passed=False
        (logs/(name+'.log')).write_text(output,encoding='utf-8')
        report.append({'step':name,'passed':passed,'seconds':round(time.monotonic()-start,3)})
        print(('OK ' if passed else 'FALLO ')+name,flush=True)
        if not passed:print(output[-6000:],flush=True)
    (logs/'results.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
    return 0 if all(item['passed'] for item in report) else 1
if __name__=='__main__':sys.exit(main())
