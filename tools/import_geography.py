#!/usr/bin/env python3
"""Offline authoring tool. Runtime does not require Python or Shapely.
Usage: python3 tools/import_geography.py original-natural-earth.geojson
"""
from pathlib import Path
import argparse,json
from shapely.geometry import shape
parser=argparse.ArgumentParser();parser.add_argument('input',type=Path)
parser.add_argument('--output',type=Path,default=Path(__file__).resolve().parents[1]/'data/world_countries.json')
args=parser.parse_args();source=json.loads(args.input.read_text(encoding="utf-8"));data=[];geometries=[]
for feature in source['features']:
 p=feature['properties'];g=shape(feature['geometry']);geometries.append(g)
 parts=list(g.geoms) if g.geom_type=='MultiPolygon' else [g];point=g.representative_point()
 data.append({'id':p['ADM0_A3'],'name':p.get('NAME_ES') or p['NAME'],'lon':round(point.x,4),'lat':round(point.y,4),'continent':p['CONTINENT'],'rings':[[[round(x,3),round(y,3)] for x,y in part.exterior.coords] for part in parts],'neighbors':[]})
for i,g in enumerate(geometries):
 for j in range(i+1,len(geometries)):
  if g.distance(geometries[j])<0.075:
   data[i]['neighbors'].append(data[j]['id']);data[j]['neighbors'].append(data[i]['id'])
args.output.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
print('Wrote',len(data),'geographic areas')
