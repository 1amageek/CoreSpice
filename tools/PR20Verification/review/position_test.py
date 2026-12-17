import os,sys,json
from pathlib import Path as P
sys.path.insert(0,os.environ['z'])
import run_export
from Budget import Refusal
def emit_occurrence():
    at,value,source_stage=201,False,1
    raise Refusal('source-phase-work','Current phase allowance exhausted')
def _compile_bound_stages():
    number,source,ordinal,rank=2,-1,4,'never retain'
    emit_occurrence()
def _export_bound_stages():
    start=2**64-1
    _compile_bound_stages()
try:_export_bound_stages()
except Refusal as error:
    data=run_export.failure_position(error,10)
    assert data=={'consumerStart':10,'_export_bound_stages.start':2**64-1,'_compile_bound_stages.number':2,'_compile_bound_stages.ordinal':4,'emit_occurrence.at':201,'emit_occurrence.source_stage':1}
    assert len(json.dumps(data))<1024 and error.code=='source-phase-work'
else:raise AssertionError()
assert run_export.failure_position(Exception(),None)=={}
print('passed bounded failure locations, unchanged refusal and missing location')

def _check_local_occurrences():
    at,source_stage,source,ordinal=266,1,None,-1
    raise Refusal('export-pure-occurrence-check','bounded')
def check_occurrences():
    count,nc,at,context=900,10,False,4
    _check_local_occurrences()
try:check_occurrences()
except Refusal as error:
    data=run_export.failure_position(error,None)
    assert data=={'check_occurrences.count':900,'check_occurrences.nc':10,'check_occurrences.context':4,'_check_local_occurrences.at':266,'_check_local_occurrences.source_stage':1}
else:raise AssertionError()
