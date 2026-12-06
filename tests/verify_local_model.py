#!/usr/bin/env python3
"""Protocol integration with a local mock; never downloads or calls a real model."""
from pathlib import Path
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import argparse, json, subprocess, threading, time, shutil
parser=argparse.ArgumentParser();parser.add_argument('--godot',default=shutil.which('godot'));args=parser.parse_args()
received=[]
redirect_hits=[]
class Handler(BaseHTTPRequestHandler):
 def log_message(self,*args):pass
 def do_GET(self):
  if self.path=='/redirect-target':
   redirect_hits.append(self.path);self.send_response(200);self.end_headers();return
  body=b'{"models":[{"name":"local-test"}]}'
  self.send_response(200);self.send_header('Content-Length',str(len(body)));self.end_headers();self.wfile.write(body)
 def do_POST(self):
  value=json.loads(self.rfile.read(int(self.headers['Content-Length'])));received.append(value)
  model=value.get('model');status=200
  if self.path=='/redirect-target':
   redirect_hits.append(self.path);self.send_response(200);self.end_headers();return
  if model=='redirect':
   self.send_response(307);self.send_header('Location','http://127.0.0.1:'+str(self.server.server_port)+'/redirect-target');self.send_header('Content-Length','0');self.end_headers();return
  if model=='timeout':time.sleep(0.5)
  if model=='failure':status=404
  if model=='broken':body=b'not json'
  elif model=='wrong_type':body=b'{"message":{"content":123}}'
  elif model=='oversize':body=json.dumps({'message':{'content':'x'*300000}}).encode()
  elif model=='unfinished':body=json.dumps({'message':{'content':json.dumps({'reply':'I can walk with you.','intent':'neutral','action':{'type':'follow','job':''}})},'done':False}).encode()
  elif model in ('structured','qwen3:1.7b'):body=json.dumps({'message':{'content':json.dumps({'reply':'I can walk with you.','intent':'neutral','action':{'type':'follow','job':''}})},'done_reason':'stop','total_duration':3000000000,'load_duration':1000000000,'eval_duration':1000000000,'eval_count':50,'prompt_eval_count':20,'prompt_eval_duration':250000000}).encode()
  else:body=json.dumps({'message':{'content':'Estoy preparando mi jornada, Aren.'}}).encode()
  try:
   self.send_response(status);self.send_header('Content-Length',str(len(body)));self.end_headers();self.wfile.write(body)
  except (BrokenPipeError,ConnectionResetError):pass
server=ThreadingHTTPServer(('127.0.0.1',0),Handler);thread=threading.Thread(target=server.serve_forever,daemon=True);thread.start()
try:
 base=Path(__file__).resolve().parents[1]
 result=subprocess.run([args.godot,'--headless','--path',str(base),'--script','res://tests/test_local_model.gd','--','--mock-port='+str(server.server_port)],capture_output=True,text=True,timeout=45)
 output=result.stdout+result.stderr;print(output,end='')
 valid=all(v.get('stream') is False and len(v.get('messages',[]))<=7 and v.get('keep_alive') in ('10m','1m') and v.get('options',{}).get('num_ctx')==2048 and v.get('options',{}).get('num_predict')==144 and v['messages'][0]['role']=='system' for v in received)
 valid=valid and any(v.get('format',{}).get('type')=='object' for v in received)
 valid=valid and any(v.get('keep_alive')=='1m' and len(v.get('messages',[]))==4 and v.get('model')=='structured' for v in received)
 valid=valid and all(len(v.get('messages',[]))<=4 for v in received if v.get('keep_alive')=='1m')
 valid=valid and any(v.get('model')=='unfinished' for v in received)
 valid=valid and any(v.get('model')=='redirect' for v in received) and not redirect_hits
 valid=valid and any(v.get('model')=='qwen3:1.7b' and v.get('think') is False for v in received)
 print(('PASS: ' if valid else 'FAIL: ')+'Requests include bounded character context, retention and Qwen3 thinking settings')
 print('TERRANTI_LOCAL_PROTOCOL_DONE checks=1 failures='+('0' if valid else '1'))
 raise SystemExit(result.returncode or (0 if valid else 1))
finally:server.shutdown();server.server_close()
