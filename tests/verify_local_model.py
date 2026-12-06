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
  if model in ('redirect','stream_redirect'):
   self.send_response(307);self.send_header('Location','http://127.0.0.1:'+str(self.server.server_port)+'/redirect-target');self.send_header('Content-Length','0');self.end_headers();return
  if model=='timeout':time.sleep(0.5)
  if model=='failure':status=404
  if model=='broken':body=b'not json'
  elif model=='wrong_type':body=b'{"message":{"content":123}}'
  elif model=='oversize':body=json.dumps({'message':{'content':'x'*300000}}).encode()
  elif model=='long_content':body=json.dumps({'message':{'content':'x'*8001}}).encode()
  elif model=='unfinished':body=json.dumps({'message':{'content':json.dumps({'reply':'I can walk with you.','intent':'neutral','action':{'type':'follow','job':''}})},'done':False}).encode()
  elif model in ('structured','chunked','qwen3:1.7b'):body=json.dumps({'message':{'content':json.dumps({'reply':'I can walk with you.','intent':'neutral','action':{'type':'follow','job':''}})},'done_reason':'stop','total_duration':3000000000,'load_duration':1000000000,'eval_duration':1000000000,'eval_count':50,'prompt_eval_count':20,'prompt_eval_duration':250000000}).encode()
  else:body=json.dumps({'message':{'content':'Estoy preparando mi jornada, Aren.'}}).encode()
  if value.get('stream') is True:
   if model=='stream_invalid':
    chunks=[b'not-json\n']
   else:
    envelope=json.loads(body)
    content=envelope['message']['content']
    if model in ('structured','chunked','many_records'):
     content=json.dumps({'reply':'Puedo caminar contigo, sí.','intent':'neutral','action':{'type':'follow','job':''}},ensure_ascii=False)
    if model=='foreign':content=json.dumps({'reply':'Hola, viajero.'})
    def line(part,done=False,**metrics):
     return (json.dumps({'message':{'content':part},'done':done,**metrics},ensure_ascii=False)+'\n').encode()
    chunks=[line(content[:len(content)//2]),line(content[len(content)//2:])]
    if model!='unfinished':
     metrics={k:v for k,v in envelope.items() if k not in ('message','done')}
     chunks.append(line('',True,**metrics))
    if model=='many_records':
     # Exercise several records in a read, and a long line split over reads.
     chunks=[b''.join(line(character) for character in content),
             line('',True,eval_count=-1,eval_duration='bad',load_duration=-2,padding='x'*30000)]
   try:
    chunked=model=='chunked'
    if chunked:self.protocol_version='HTTP/1.1'
    self.send_response(status);self.send_header('Content-Type','application/x-ndjson')
    if chunked:self.send_header('Transfer-Encoding','chunked')
    else:self.send_header('Content-Length',str(sum(map(len,chunks))))
    self.send_header('Connection','close');self.end_headers()
    self.close_connection=True
    for chunk in chunks:
     # Split records and multibyte UTF-8 even across HTTP chunks.
     for index in range(0,len(chunk),7):
      part=chunk[index:index+7]
      if chunked:self.wfile.write(f'{len(part):X}\r\n'.encode()+part+b'\r\n')
      else:self.wfile.write(part)
      self.wfile.flush()
     time.sleep(0.2 if chunked else 0.025)
    if chunked:self.wfile.write(b'0\r\n\r\n');self.wfile.flush()
   except (BrokenPipeError,ConnectionResetError):pass
   return
  try:
   self.send_response(status);self.send_header('Content-Length',str(len(body)));self.end_headers();self.wfile.write(body)
  except (BrokenPipeError,ConnectionResetError):pass
server=ThreadingHTTPServer(('127.0.0.1',0),Handler);thread=threading.Thread(target=server.serve_forever,daemon=True);thread.start()
try:
 base=Path(__file__).resolve().parents[1]
 result=subprocess.run([args.godot,'--headless','--path',str(base),'--script','res://tests/test_local_model.gd','--','--mock-port='+str(server.server_port)],capture_output=True,text=True,timeout=45)
 output=result.stdout+result.stderr;print(output,end='')
 valid=all(isinstance(v.get('stream'),bool) and len(v.get('messages',[]))<=7 and v.get('keep_alive') in ('10m','1m') and v.get('options',{}).get('num_ctx')==2048 and v.get('options',{}).get('num_predict')==144 and v['messages'][0]['role']=='system' for v in received)
 valid=valid and any(v.get('format',{}).get('type')=='object' for v in received)
 valid=valid and any(v.get('keep_alive')=='1m' and len(v.get('messages',[]))==4 and v.get('model')=='structured' for v in received)
 valid=valid and all(len(v.get('messages',[]))<=4 for v in received if v.get('keep_alive')=='1m')
 valid=valid and any(v.get('model')=='unfinished' and v.get('stream') is True for v in received)
 valid=valid and any(v.get('model')=='structured' and v.get('stream') is True for v in received)
 valid=valid and sum(v.get('model')=='chunked' and v.get('stream') is True for v in received)==1
 valid=valid and any(v.get('model')=='stream_redirect' and v.get('stream') is True for v in received)
 valid=valid and any(v.get('model')=='redirect' for v in received) and not redirect_hits
 valid=valid and any(v.get('model')=='qwen3:1.7b' and v.get('think') is False for v in received)
 print(('PASS: ' if valid else 'FAIL: ')+'Requests include bounded character context, retention and Qwen3 thinking settings')
 print('TERRANTI_LOCAL_PROTOCOL_DONE checks=1 failures='+('0' if valid else '1'))
 raise SystemExit(result.returncode or (0 if valid else 1))
finally:server.shutdown();server.server_close()
