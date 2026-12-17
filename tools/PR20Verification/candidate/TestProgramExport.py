"""Provider-shaped source/control fixtures and independent target falsifiers."""
from dataclasses import replace
import copy
import hashlib
import json
import os
from pathlib import Path
import struct
import sys
from unittest.mock import patch

sys.dont_write_bytecode=True
HERE=Path(__file__).resolve().parent;SOURCE=HERE.parent;ROOT=SOURCE.parents[2]
sys.path.insert(0,str(SOURCE))
from Budget import Budget,Refusal
from SourceOwners import Address
from SourceAD.Contract import StageLimits,StageNode,StageRule,RawCoordinate,ProjectionRoot
from SourceAD.StageAD import derive_stage
from SourceAD.StageADChecker import check_stage
from SourceAD.TestStageAD import fixture,loop_fixture
from ProgramExport.Tables import Tables,ExportLimits,NONE
from ProgramExport.Decode import Program
from ProgramExport.SourceLowering import StageLowering
from ProgramExport.CheckMapping import check_stage as check_mapping
from ProgramExport.ActualBoundary import export_actual,required_original_mappings,required_source_roots,prior_sources,prior_readiness

LIMITS=ExportLimits(8*1024*1024,100000,16*1024*1024,0)


def setup_source():
    node=dict(op='constant',type='double',args=['0'],site=[0,0])
    graph=dict(nodes=[node],blocks=[dict(code=[0],end=['return'])],entry=0,roots={(0,Address(0,())):0})
    claim=StageRule((),(StageNode(('constant','double',('0',),(0,0)),0,None,(('bits','0000000000000000'),)*11),),
                    (((0,),('return',)),),0,(),())
    return graph,claim,[],{}


def source_case(kind,budget):
    if kind=='literal-equality':
        # This stage fixture starts at the checked graph boundary.
        nodes=[]
        def add(op,ty,*args):
            at=len(nodes);nodes.append(dict(op=op,type=ty,args=list(args),site=[0,at]));return at
        zero=add('constant','double','0')
        results=[]
        for left,right in ((8,4),(8,8),(0,0),(2**31,2**31),(2**32-1,2**32-1),(2**32-1,0),(2**31,0)):
            a=add('constant','unsigned long',str(left));b=add('constant','unsigned long',str(right))
            comparison=add('binary','int','==',a,b)
            results.append(add('cast','double','IntegralToFloating',comparison))
        graph=dict(nodes=nodes,blocks=[dict(code=list(range(len(nodes))),end=['return'])],entry=0,
                   roots={(0,Address(1,('F',i))):value for i,value in enumerate(results)})
        records=tuple(StageNode((n['op'],n['type'],tuple(n['args']),tuple(n['site'])),0,None,(('bits','0000000000000000'),)*11)for n in nodes)
        claim=StageRule((),records,((tuple(range(len(nodes))),('return',)),),0,(),())
        public=[dict(kind=key,index=row,aux=NONE,terminal=0,value=results[row]if key=='F'and row<len(results)else zero)for key in('F','Q')for row in range(11)]
        return graph,claim,public,{}
    if kind in('occurrence-phi','occurrence-phi-edge-guard','occurrence-phi-edge-uninit'):
        nodes=[dict(op='entry_cell',type='double',args=[Address(7,('raw',col))],site=None)for col in range(11)]
        coordinates=tuple(RawCoordinate(col,col,node['args'][0])for col,node in enumerate(nodes))
        for value in('0','1','2'):nodes.append(dict(op='constant',type='double',args=[value],site=[0,len(nodes)]))
        nodes.extend((dict(op='phi',type='double',args=[(0,0),(2,17)],site=[1,14]),dict(op='cell_phi',type='double',args=[(0,11),(2,18)],site=[1,15]),
            dict(op='binary',type='_Bool',args=['<',15,13],site=[1,16]),dict(op='binary',type='double',args=['+',14,12],site=[2,17]),
            dict(op='binary',type='double',args=['+',15,12],site=[2,18]),dict(op='builtin',type='int',args=['isfinite',(14,),('double',)],site=[3,19]),
            dict(op='cast',type='double',args=['IntegralToFloating',19],site=[3,20])))
        if kind!='occurrence-phi':
            nodes.extend((dict(op='move',type='double',args=[23 if kind=='occurrence-phi-edge-uninit'else 0],site=None),dict(op='constant',type='_Bool',args=['0'if kind=='occurrence-phi-edge-uninit'else'1'],site=None)))
            if kind=='occurrence-phi-edge-uninit':nodes.append(dict(op='constant',type='double',args=['0'],site=None))
            nodes[14]['args'][0]=(0,21)
        graph=dict(nodes=nodes,blocks=[dict(code=list(range(14)),end=['jump',1]),dict(code=[14,15,16],end=['branch',16,2,3]),dict(code=[17,18],end=['jump',1]),dict(code=[19,20],end=['return',None])],entry=0,roots={(3,Address(1,('F',0))):14,(3,Address(1,('Q',0))):20})
        claim=derive_stage(graph,coordinates,budget,StageLimits(128,4096,16*1024*1024));check_stage(graph,coordinates,claim,budget,StageLimits(128,4096,16*1024*1024))
        if kind!='occurrence-phi':
            nodes[21]=dict(op='checked_load',type='double',args=[22,1,23 if kind=='occurrence-phi-edge-uninit'else 0],site=None,origin=dict(guardKind='scalar-initialization'))
            if kind=='occurrence-phi-edge-uninit':nodes[23]=dict(op='uninitialized',type='double',args=[],site=None)
            changed=(21,23)if kind=='occurrence-phi-edge-uninit'else(21,)
            claim=replace(claim,nodes=tuple(replace(row,source=(nodes[at]['op'],nodes[at]['type'],tuple(nodes[at]['args']),None),local_rule=None)if at in changed else row for at,row in enumerate(claim.nodes)))
        public=[dict(kind=key,index=row,aux=NONE,terminal=len(graph['blocks'])-1,value=14 if key=='F'and row==0 else 20 if key=='Q'and row==0 else 11)for key in('F','Q')for row in range(11)]
        return graph,claim,public,{col:(10,col,NONE)for col in range(11)}
    if kind in('occurrence-lazy','occurrence-literal','occurrence-selector-unused','occurrence-selector-values','occurrence-selector-support','occurrence-selector-unused-comparison','occurrence-input-arm'):
        nodes=[dict(op='entry_cell',type='double',args=[Address(7,('raw',col))],site=None)for col in range(11)]
        coordinates=tuple(RawCoordinate(col,col,node['args'][0])for col,node in enumerate(nodes));values=kind.startswith('occurrence-selector-');unused=kind in('occurrence-selector-unused','occurrence-selector-support','occurrence-selector-unused-comparison')
        nodes.extend((dict(op='constant',type='double',args=['0'],site=[0,11]),
            dict(op='move',type='double',args=[19],site=[0,12]),dict(op='move',type='double',args=[19],site=[0,13]),
            dict(op='constant',type='_Bool',args=['1'if kind=='occurrence-literal'else'0'],site=None)if kind in('occurrence-literal','occurrence-selector-unused')else dict(op='binary',type='_Bool',args=['>',0,11],site=None),
            dict(op='constant',type='double',args=['11'],site=None)if values else dict(op='binary',type='double',args=['+',0,2],site=None),
            dict(op='constant',type='double',args=['0'],site=None),dict(op='constant',type='_Bool',args=['0'],site=None),
            dict(op='constant',type='double',args=['22'],site=None)if values else dict(op='move',type='double',args=[16],site=None),
            dict(op='store_if',type='double',args=[14,1,15,15 if kind=='occurrence-literal'else 18],site=None)))
        if kind=='occurrence-selector-support':
            nodes[14]=dict(op='cast',type='_Bool',args=['IntegralToBoolean',20],site=None)
            nodes.extend((dict(op='binary',type='int',args=['<<',21,22],site=None),dict(op='constant',type='int',args=['1'],site=None),dict(op='constant',type='int',args=['-1'],site=None)))
        if kind=='occurrence-input-arm':
            nodes[15]=dict(op='binary',type='double',args=['*',1,20],site=None);nodes[18]=dict(op='binary',type='double',args=['*',1,21],site=None)
            nodes.extend((dict(op='constant',type='double',args=['2'],site=None),dict(op='constant',type='double',args=['3'],site=None)))
        graph=dict(nodes=nodes,blocks=[dict(code=list(range(14)),end=['return'])],entry=0,roots={(0,Address(1,('F',0))):11 if unused else 12})
        if kind=='occurrence-input-arm':graph['blocks'][0]['code']=[0,11,12]
        if unused:graph['fixtureRequired']=tuple(ProjectionRoot('PRESERVE',at,0,0,None,at,at)for at in(12,13))
        claim=derive_stage(graph,coordinates,budget,StageLimits(128,4096,16*1024*1024));check_stage(graph,coordinates,claim,budget,StageLimits(128,4096,16*1024*1024))
        changed=[]
        if kind=='occurrence-lazy':
            nodes[16]=dict(op='uninitialized',type='double',args=[],site=None);nodes[18]=dict(op='checked_load',type='double',args=[17,1,16],site=None,origin=dict(guardKind='scalar-initialization'));changed=[16,18]
        if kind=='occurrence-selector-unused':nodes[14]=dict(op='uninitialized',type='_Bool',args=[],site=None);changed=[14]
        claim=replace(claim,nodes=tuple(replace(row,source=(nodes[at]['op'],nodes[at]['type'],tuple(nodes[at]['args']),None),local_rule=None)if at in changed else row for at,row in enumerate(claim.nodes)))
        public=[dict(kind=key,index=row,aux=NONE,terminal=0,value=12+row if not unused and key=='F'and row<(1 if kind=='occurrence-input-arm'else 2)else 11)for key in('F','Q')for row in range(11)]
        return graph,claim,public,{col:(10,col,NONE)for col in range(11)}
    if kind in('occurrence-read-unused','occurrence-hold-unused','occurrence-guard'):
        nodes=[dict(op='entry_cell',type='double',args=[Address(7,('raw',col))],site=None)for col in range(11)]
        coordinates=tuple(RawCoordinate(col,col,node['args'][0])for col,node in enumerate(nodes))
        nodes.extend((dict(op='constant',type='double',args=['0'],site=[0,11]),
            dict(op='move',type='double',args=[16],site=[0,12]),dict(op='move',type='double',args=[16],site=[0,13]),
            dict(op='binary',type='_Bool',args=['>',0,11],site=None)if kind=='occurrence-guard'else dict(op='constant',type='_Bool',args=['0'],site=None),
            dict(op='binary',type='double',args=['+',0,2],site=None),
            dict(op='move',type='double',args=[15],site=None)if kind=='occurrence-guard'else dict(op='constant',type='double',args=['0'],site=None)))
        graph=dict(nodes=nodes,blocks=[dict(code=list(range(14)),end=['return'])],entry=0,roots={(0,Address(1,('F',0))):12 if kind=='occurrence-guard'else 11})
        claim=derive_stage(graph,coordinates,budget,StageLimits(128,4096,16*1024*1024));check_stage(graph,coordinates,claim,budget,StageLimits(128,4096,16*1024*1024))
        if kind=='occurrence-guard':nodes[16]=dict(op='checked_load',type='double',args=[14,1,15],site=None,origin=dict(guardKind='scalar-initialization'))
        else:
            nodes[16]=dict(op='uninitialized',type='double',args=[],site=None)
            nodes[12]=dict(nodes[12],op='aggregate_copy')if kind=='occurrence-hold-unused'else dict(nodes[12],op='checked_load',args=[14,1,16],origin=dict(guardKind='scalar-initialization'))
            nodes[13]=dict(nodes[13],op='aggregate_copy')
            graph['fixtureRequired']=tuple(ProjectionRoot('PRESERVE',at,0,0,None,at,at)for at in(12,13))
        changed=(16,)if kind=='occurrence-guard'else(12,13,16)
        claim=replace(claim,nodes=tuple(replace(row,source=(nodes[at]['op'],nodes[at]['type'],tuple(nodes[at]['args']),tuple(nodes[at]['site'])if nodes[at]['site']is not None else None),local_rule=None)if at in changed else row for at,row in enumerate(claim.nodes)))
        public=[dict(kind=key,index=row,aux=NONE,terminal=0,value=12+row if kind=='occurrence-guard'and key=='F'and row<2 else 11)for key in('F','Q')for row in range(11)]
        return graph,claim,public,{col:(10,col,NONE)for col in range(11)}
    if kind in('occurrence-pure','occurrence-poison'):
        nodes=[dict(op='entry_cell',type='double',args=[Address(7,('raw',col))],site=None)for col in range(11)]
        coordinates=tuple(RawCoordinate(col,col,node['args'][0])for col,node in enumerate(nodes))
        nodes.extend((dict(op='constant',type='double',args=['0'],site=[0,11]),
            dict(op='move',type='double',args=[16],site=[0,12]),dict(op='move',type='double',args=[16],site=[0,13]),
            dict(op='constant',type='double',args=['1'],site=None),dict(op='binary',type='double',args=['+',0,2],site=None),
            dict(op='binary',type='double',args=['+',15,14],site=None)))
        graph=dict(nodes=nodes,blocks=[dict(code=list(range(14)),end=['return'])],entry=0,
            roots={(0,Address(1,('F',0))):12,(0,Address(1,('F',1))):13})
        claim=derive_stage(graph,coordinates,budget,StageLimits(128,4096,16*1024*1024));check_stage(graph,coordinates,claim,budget,StageLimits(128,4096,16*1024*1024))
        if kind=='occurrence-poison':
            nodes[16]=dict(op='uninitialized',type='double',args=[],site=None)
            claim=replace(claim,nodes=tuple(replace(row,source=('uninitialized','double',(),None),activity=0,local_rule=None)if at==16 else row for at,row in enumerate(claim.nodes)))
            # The distinct read anchors consume the same invalid source payload.
            claim=replace(claim,nodes=tuple(replace(row,activity=0,local_rule=None)if at in(12,13)else row for at,row in enumerate(claim.nodes)))
        public=[dict(kind=key,index=row,aux=NONE,terminal=0,value=12+row if key=='F'and row<2 else 11)for key in('F','Q')for row in range(11)]
        return graph,claim,public,{col:(10,col,NONE)for col in range(11)}
    if kind.startswith('branch-'):
        nodes=[dict(op='entry_cell',type='double',args=[Address(7,('raw',col))],site=None)for col in range(11)]
        coordinates=tuple(RawCoordinate(col,col,node['args'][0])for col,node in enumerate(nodes));zero=len(nodes);nodes.append(dict(op='constant',type='double',args=['0'],site=[0,zero]))
        if kind=='branch-real':condition=0
        else:
            condition=len(nodes);nodes.append(dict(op='constant',type='int',args=['0'],site=[0,condition])if kind=='branch-poison'else dict(op='binary',type='int',args=['>',0,zero],site=[0,condition]))
        negative=len(nodes);nodes.append(dict(op='unary',type='double',args=['-',0],site=[2,negative]))
        graph=dict(nodes=nodes,blocks=[dict(code=list(range(negative)),end=['branch',condition,1,2]),dict(code=[],end=['return']),dict(code=[negative],end=['return'])],entry=0,roots={(1,Address(1,('F',0))):0,(2,Address(1,('F',0))):negative})
        claim=derive_stage(graph,coordinates,budget,StageLimits(128,4096,16*1024*1024));check_stage(graph,coordinates,claim,budget,StageLimits(128,4096,16*1024*1024))
        if kind=='branch-poison':
            nodes[condition]=dict(nodes[condition],op='uninitialized',args=[])
            claim=replace(claim,nodes=tuple(replace(row,source=('uninitialized','int',(),tuple(nodes[condition]['site'])),local_rule=None)if at==condition else row for at,row in enumerate(claim.nodes)))
        public=[dict(kind=key,index=row,aux=NONE,terminal=terminal,value=(0 if terminal==1 else negative)if key=='F'and row==0 else zero)for terminal in(1,2)for key in('F','Q')for row in range(11)]
        return graph,claim,public,{col:(10,col,NONE)for col in range(11)}
    if kind.startswith('allocation-'):
        nodes=[dict(op='entry_cell',type='double',args=[Address(7,('raw',col))],site=None)for col in range(11)]
        coordinates=tuple(RawCoordinate(col,col,node['args'][0])for col,node in enumerate(nodes));inputs={col:(10,col,NONE)for col in range(11)}
        def add(op,ty,args):
            at=len(nodes);nodes.append(dict(op=op,type=ty,args=args,site=[0,at]));return at
        zero=add('constant','double',['0']);negative_zero=add('constant','double',['-0']);roots=[]
        for index in range(7):
            value=add('constant','_Bool',[str(index%2)]);roots.append(ProjectionRoot('COLLAPSE',index,NONE,0,Address(1,('collapsed',index)),value,value))
        getter=add('entry_cell','double',[Address(8,('temperature',))]);inputs[getter]=(3,0,0)
        given=add('constant','_Bool',['0']);status=add('constant','int',['2'if kind=='allocation-status-fatal'else'0'])
        roots.extend((ProjectionRoot('GETTER_VALUE',0,0,0,None,getter,getter),ProjectionRoot('GETTER_GIVEN',0,0,0,None,given,given),ProjectionRoot('STATUS',NONE,NONE,0,Address(2,('flags',)),status,status)))
        if kind=='allocation-u32':
            for value in(2147483647,2147483648,4294967295):
                at=add('constant','unsigned int',[str(value)]);roots.append(ProjectionRoot('EFFECT',value,0,0,None,at,at))
            full_word_value=add('cast','double',['IntegralToFloating',at])
        for unused in range(32):add('constant','double',['1'])
        dead=add('builtin','double',['log',(negative_zero,),('double',)])
        graph=dict(nodes=nodes,blocks=[dict(code=list(range(len(nodes))),end=['return'])],entry=0,roots={(0,'return'):status,(0,Address(1,('F',0))):full_word_value if kind=='allocation-u32'else 0},fixtureRequired=tuple(roots))
        if kind.startswith('allocation-status-'):
            graph['blocks'][0]['end']=['return',None]
            graph['roots'][0,Address(2,('flags',))]=status
            status_root=ProjectionRoot('RETURN',NONE,NONE,0,'return',status,status)
            graph['fixtureRequired']=(status_root,*graph['fixtureRequired'])
        claim=derive_stage(graph,coordinates,budget,StageLimits(128,4096,16*1024*1024));check_stage(graph,coordinates,claim,budget,StageLimits(128,4096,16*1024*1024))
        if kind=='allocation-status-uninit':
            nodes[status]=dict(nodes[status],op='uninitialized',args=[])
            claim=replace(claim,nodes=tuple(replace(row,source=('uninitialized','int',(),tuple(nodes[status]['site'])),local_rule=None)if at==status else row for at,row in enumerate(claim.nodes)))
        # This source-only declaration is preserved, never interpreted as I32.
        opaque=len(nodes);nodes.append(dict(op='entry_cell',type='unsigned long',args=[Address(9,('opaque',))],site=None));graph['blocks'][0]['code'].append(opaque)
        claim=replace(claim,nodes=claim.nodes+(StageNode(('entry_cell','unsigned long',(Address(9,('opaque',)),),None),0,None,(('bits','0000000000000000'),)*11),))
        if kind=='allocation-preserve':graph['fixtureRequired']+=(ProjectionRoot('PRESERVE',0,0,0,None,opaque,opaque),)
        public=[dict(kind=key,index=row,aux=NONE,terminal=0,value=(full_word_value if kind=='allocation-u32'else 0)if key=='F'and row==0 else negative_zero if key=='Q'and row==0 else zero)for key in('F','Q')for row in range(11)]
        if kind=='allocation-missing-effect':
            flag=len(nodes);payload=flag+1;read=flag+2
            nodes.extend((dict(op='constant',type='_Bool',args=['0'],site=[0,flag]),dict(op='uninitialized',type='double',args=[],site=[0,payload]),dict(op='checked_load',type='double',args=[flag,1,payload],site=[0,read])))
            graph['blocks'][0]['code'].extend((flag,payload,read))
            claim=replace(claim,nodes=claim.nodes+tuple(StageNode((node['op'],node['type'],tuple(node['args']),tuple(node['site'])),0,None,(('bits','0000000000000000'),)*11)for node in nodes[flag:]))
        return graph,claim,public,inputs
    if kind in('entry-phi','finite-seeded-cycle','finite-seedless-cycle','finite-prior-fallback'):
        nodes=[dict(op='entry_cell',type='double',args=[Address(7,('raw',col))],site=None)for col in range(11)]
        coordinates=tuple(RawCoordinate(col,col,node['args'][0])for col,node in enumerate(nodes));inputs={col:(10,col,NONE)for col in range(11)}
        def add(op,ty,args,block=0):
            at=len(nodes);nodes.append(dict(op=op,type=ty,args=args,site=[block,at]));return at
        zero=add('constant','double',['0']);one=add('constant','double',['1']);two=add('constant','double',['2'])
        if kind=='entry-phi':
            value=add('phi','double',[(3,0),(1,17)])
            counter=add('cell_phi','double',[(3,zero),(1,18)])
            condition=add('binary','_Bool',['<',counter,two])
            increment=add('binary','double',['+',value,one],1)
            count=add('binary','double',['+',counter,one],1)
            assert(increment,count)==(17,18)
            graph=dict(nodes=nodes,blocks=[dict(code=[value,counter,condition],end=['branch',condition,1,2]),dict(code=[increment,count],end=['jump',0]),dict(code=[],end=['return']),dict(code=list(range(14)),end=['jump',0])],entry=3,roots={(2,Address(1,('F',0))):value})
            claim=derive_stage(graph,coordinates,budget,StageLimits(128,4096,16*1024*1024));check_stage(graph,coordinates,claim,budget,StageLimits(128,4096,16*1024*1024))
            graph['blocks'].pop();graph['entry']=0;graph['blocks'][0]['code']=list(range(14))+graph['blocks'][0]['code']
            for at in(value,counter):nodes[at]['args']=[(None if pred==3 else pred,payload)for pred,payload in nodes[at]['args']]
            claim=replace(claim,entry=0,nodes=tuple(replace(row,source=(nodes[at]['op'],nodes[at]['type'],tuple(nodes[at]['args']),tuple(nodes[at]['site'])))if at in(value,counter)else row for at,row in enumerate(claim.nodes)))
            terminal=2
        else:
            temp=add('entry_cell','double',[Address(8,('temperature',))]);inputs[temp]=(1,0,0)if kind=='finite-prior-fallback'else(3,0,0)
            if kind=='finite-prior-fallback':
                value=temp;code=list(range(len(nodes)));blocks=[dict(code=code,end=['return'])];terminal=0
            else:
                value=add('phi','double',[(0,temp),(1,15)],1);assert value==15
                if kind=='finite-seedless-cycle':nodes[value]['args']=[(0,value),(1,value)]
                condition=add('constant','_Bool',['0'],1);blocks=[dict(code=list(range(15)),end=['jump',1]),dict(code=[value,condition],end=['branch',condition,1,2]),dict(code=[],end=['return'])];terminal=2
            finite=add('builtin','int',['__inline_isfinited',(value,),('double',)],terminal)
            value=add('cast','double',['IntegralToFloating',finite],terminal);blocks[terminal]['code'].extend([finite,value])
            graph=dict(nodes=nodes,blocks=blocks,entry=0,roots={(terminal,Address(1,('F',0))):value})
            claim=derive_stage(graph,coordinates,budget,StageLimits(128,4096,16*1024*1024));check_stage(graph,coordinates,claim,budget,StageLimits(128,4096,16*1024*1024))
        public=[dict(kind=key,index=row,aux=NONE,terminal=terminal,value=value if key=='F'and row==0 else zero)for key in('F','Q')for row in range(11)]
        return graph,claim,public,inputs
    if kind.startswith(('fabs-','finite-')):
        nodes=[dict(op='entry_cell',type='double',args=[Address(7,('raw',col))],site=None)for col in range(11)]
        coordinates=tuple(RawCoordinate(col,col,node['args'][0])for col,node in enumerate(nodes))
        inputs={col:(10,col,NONE)for col in range(11)}
        def add(op,ty,args):
            at=len(nodes);nodes.append(dict(op=op,type=ty,args=args,site=[0,at]));return at
        zero=add('constant','double',['0'])
        if kind.startswith('fabs-'):
            value=add('constant','double',['-0'])if kind=='fabs-constant-zero'else 0
            value=add('builtin','double',['fabs',(value,),('double',)])
            if kind=='fabs-unused':value=zero
        else:
            value=add('entry_cell','double',[Address(8,('temperature',))]);inputs[value]=(3,0,0)
            if kind=='finite-compound':value=add('binary','double',['+',value,0])
            elif kind=='finite-raw':value=0
            elif kind in('finite-invalid','finite-nan'):value=add('constant','double',['0'])
            elif kind=='finite-domain':
                negative=add('constant','double',['-1']);value=add('builtin','double',['log',(negative,),('double',)])
            elif kind=='finite-select':
                condition=add('binary','_Bool',['<',0,zero])
                value=add('store_if','double',[condition,1,value,zero])
            value=add('builtin','int',['__inline_isfinited',(value,),('double',)])
            value=add('cast','double',['IntegralToFloating',value])
        graph=dict(nodes=nodes,blocks=[dict(code=list(range(len(nodes))),end=['return'])],entry=0,roots={(0,Address(1,('F',0))):value})
        claim=derive_stage(graph,coordinates,budget,StageLimits(128,4096,16*1024*1024));check_stage(graph,coordinates,claim,budget,StageLimits(128,4096,16*1024*1024))
        if kind in('finite-invalid','finite-nan'):
            owner=next(at for at,node in enumerate(nodes)if node['op']=='builtin');payload=nodes[owner]['args'][1][0]
            operation='uninitialized'if kind=='finite-invalid'else'source_nan'
            nodes[payload]=dict(nodes[payload],op=operation,args=[])
            claim=replace(claim,nodes=tuple(replace(row,source=(operation,'double',(),tuple(nodes[payload]['site'])),local_rule=None)if at==payload else row for at,row in enumerate(claim.nodes)))
        public=[dict(kind=key,index=row,aux=NONE,terminal=0,value=value if key=='F'and row==0 else zero)for key in('F','Q')for row in range(11)]
        return graph,claim,public,inputs
    if kind in('loop','active-transfer'):
        if kind=='loop':
            graph,coordinates=loop_fixture();coordinates=list(coordinates)
            for col in range(3,11):
                at=len(graph['nodes']);cell=Address(7,('raw',col))
                graph['nodes'].append(dict(op='entry_cell',type='double',args=[cell],site=None));coordinates.append(RawCoordinate(col,at,cell));graph['blocks'][0]['code'].insert(0,at)
            f=next(iter(graph['roots'].values()));terminal=3
        else:
            nodes=[dict(op='entry_cell',type='double',args=[Address(7,('raw',col))],site=None)for col in range(11)]
            coordinates=[RawCoordinate(col,col,n['args'][0])for col,n in enumerate(nodes)]
            nodes.extend([dict(op='constant',type='_Bool',args=['1'],site=[0,11]),
                dict(op='move',type='double',args=[0],site=[0,12]),
                dict(op='move',type='double',args=[12],site=[0,13])])
            graph=dict(nodes=nodes,blocks=[dict(code=list(range(len(nodes))),end=['return'])],entry=0,roots={(0,Address(1,('f',0))):13});f=13;terminal=0
        zero=len(graph['nodes']);graph['nodes'].append(dict(op='constant',type='double',args=['0'],site=[terminal,zero]));graph['blocks'][terminal]['code'].append(zero)
        coordinates=tuple(coordinates);claim=derive_stage(graph,coordinates,budget,StageLimits(128,4096,16*1024*1024));check_stage(graph,coordinates,claim,budget,StageLimits(128,4096,16*1024*1024))
        if kind=='active-transfer':
            graph['nodes'][12]=dict(graph['nodes'][12],op='aggregate_copy')
            graph['nodes'][13]=dict(graph['nodes'][13],op='checked_store',args=[11,1,12])
            claim=replace(claim,nodes=tuple(replace(row,source=(node['op'],node['type'],tuple(node['args']),tuple(node['site'])if node['site']is not None else None),local_rule=None)if at in(12,13)else row for at,(row,node)in enumerate(zip(claim.nodes,graph['nodes']))))
        public=[dict(kind=key,index=row,aux=NONE,terminal=terminal,value=f if key=='F'and row==0 else zero)for key in('F','Q')for row in range(11)]
        return graph,claim,public,{coordinate.node:(10,coordinate.column,NONE)for coordinate in coordinates}
    if kind=='nonlinear':
        graph,coordinates=fixture(11);nodes=graph['nodes'];f=graph['roots'][0,(0,'F')];q=graph['roots'][0,(0,'Q')]
        zero=len(nodes);nodes.append(dict(op='constant',type='double',args=['0'],site=[0,zero]))
        condition=len(nodes);nodes.append(dict(op='constant',type='_Bool',args=['1'],site=[0,condition]))
        graph['blocks']=[dict(code=list(range(len(nodes))),end=['branch',condition,1,2]),dict(code=[],end=['return']),dict(code=[],end=['return'])]
        graph['roots']={(terminal,Address(1,(key,row))):(f if key=='F'and row==0 else q if key=='Q'and row==0 else zero)for terminal in(1,2)for key in('F','Q')for row in range(11)}
        claim=derive_stage(graph,coordinates,budget,StageLimits(128,2048,16*1024*1024));check_stage(graph,coordinates,claim,budget,StageLimits(128,2048,16*1024*1024))
        public=[dict(kind=key,index=row,aux=NONE,terminal=terminal,value=value)for(terminal,cell),value in graph['roots'].items()for key,row in[(cell.path[0],cell.path[1])]]
        return graph,claim,public,{i:(10,i,NONE)for i in range(11)}
    # Exact source fixture: a guarded actual read is on an unselected branch.
    nodes=[dict(op='constant',type='_Bool',args=['0'],site=[0,0]),
           dict(op='constant',type='double',args=['11'],site=[0,1]),
           dict(op='uninitialized',type='double',args=[],site=[1,0]),
           dict(op='checked_load',type='double',args=[0,1,2],site=[1,1]),
           dict(op='constant',type='double',args=['0'],site=[0,4])]
    graph=dict(nodes=nodes,blocks=[dict(code=[0,1,4],end=['branch',0,1,2]),dict(code=[2,3],end=['return']),dict(code=[],end=['return'])],entry=0,roots={})
    if kind.startswith('typed-'):
        ty='int'if 'I32'in kind else '_Bool'
        nodes[2]=dict(nodes[2],type=ty);nodes[3]=dict(nodes[3],type=ty)
        nodes.append(dict(op='cast',type='double',args=['IntegralToFloating',3],site=[1,2]));graph['blocks'][1]['code'].append(5)
    claim=StageRule((),tuple(StageNode((n['op'],n['type'],tuple(n['args']),tuple(n['site'])),0,None,(('bits','0000000000000000'),)*11)for n in nodes),(),0,(),())
    public=[dict(kind=key,index=row,aux=NONE,terminal=terminal,value=(3 if terminal==1 else 1)if key=='F'and row==0 else 4)for terminal in(1,2)for key in('F','Q')for row in range(11)]
    if kind.startswith('typed-'):
        for row in public:
            if row['terminal']==1 and row['kind']=='F'and row['index']==0:row['value']=5
    return graph,claim,public,{}


def compile_case(kind,directory,budget):
    tables=Tables(directory/'sections',budget,LIMITS);mappings=[];sources=[setup_source(),setup_source(),source_case(kind,budget)]
    try:
        if kind=='finite-prior-fallback':
            offset,count=tables.text('parameter');tables.row('parameters',0,1,1,offset,count,0,0)
            graph,claim,public,inputs=sources[0];sources[0]=(graph,claim,[dict(kind='PARAMETER',index=0,aux=1,terminal=0,value=0)],inputs)
        for index in range(11):
            offset,count=tables.text('n'+str(index));tables.row('nodes',index,offset,count,0)
        for number,(graph,claim,public,inputs)in enumerate(sources):
            mappings.append(StageLowering(tables,number,graph,claim,public,inputs,budget,128,required_roots=graph.get('fixtureRequired',())).lower())
        fact=tables.finish(directory/'fixture.program',hashlib.sha256(b'provider-local-export-fixture').digest())
    except BaseException as primary:
        cleanup=None
        for mapping in mappings:
            try:mapping['nodes'].close()
            except BaseException as error:
                if cleanup is None:cleanup=error
        if cleanup is not None:raise primary from cleanup
        raise
    finally:tables.close()
    return sources,mappings,fact


def refused(call):
    try:call()
    except Refusal as error:return error.code
    raise AssertionError('Expected explicit independent refusal')


def main(output):
    output.mkdir(exist_ok=False);budget=Budget(2000000000);results=[];mutations=[]
    worker_source=ROOT/'Products/CoreSpice/.verification/guarantee-completion-20261025/native-family/worker-source'
    sys.path.insert(0,str(worker_source/'Tools/OSDIPrecisionVerification'))
    from verify_worker import Worker
    from verify_range import RangeWorker
    worker=worker_source.parent/'numeric/osdi-precision-worker'
    assert hashlib.sha256(worker.read_bytes()).hexdigest()=='8a3f8c831c761906df967092ffe338e8573d3d3635a70b469087755bf08e05fb'
    for kind in('nonlinear','loop','active-transfer','guarded-unused','typed-I32','typed-BOOL'):
        directory=output/kind;directory.mkdir();sources,mappings,fact=compile_case(kind,directory,budget)
        mapping_bytes=sum(mapping['nodes'].bytes for mapping in mappings)
        program=Program(directory/'fixture.program',budget,LIMITS.bytes,managed_bytes=LIMITS.managed_bytes,occupied_bytes=Tables.BUFFER_BYTES+mapping_bytes)
        try:
            checked=[check_mapping(program,*source,mapping,budget,maximum_rows=10000,managed_bytes=LIMITS.managed_bytes,occupied_bytes=Tables.BUFFER_BYTES+mapping_bytes+program.managed_offer)for source,mapping in zip(sources,mappings)]
        finally:program.close()
        tape=(directory/'fixture.program').read_bytes()
        for mode in('point','range'):
            child=Worker(worker,tape,arena=1048576,work=100000,precision=192)if mode=='point'else RangeWorker(worker,tape,arena=1048576,work=100000,precision=192)
            try:
                assert child.start()==0
                result=child.evaluate_vectors([[1.,2.]+[0.]*9,[0.]*11,[1.,2.]+[0.]*9,[0.]*11])if mode=='point'else child.box([1.,2.]+[0.]*9,[1.,2.]+[0.]*9)
                assert isinstance(result,list),(kind,mode,result,child.control.detail)
                expected=2/3 if kind=='nonlinear'else 5. if kind=='loop'else 1. if kind=='active-transfer'else 11.
                if mode=='point':assert abs(result[0][0]+result[1][0]-expected)<1e-15
                else:assert result[0][0]<=expected<=result[1][0]
                if kind=='nonlinear':
                    # F=x^3*y/(x+2), Q=x*x. Exact x=1,y=2 partials.
                    if mode=='point':assert abs(result[6][0]-16/9)<1e-15 and abs(result[6][1]-1/3)<1e-15 and result[7][0]==2.
                    else:assert result[4][0]<=16/9<=result[5][0]and result[6][0]<=2<=result[7][0]
                results.append(dict(kind=kind,mode=mode,status=0,work=child.control.work,checked=checked,program=fact))
            finally:assert child.close()==0
        # Independent source-site and source-input mutations.
        for mutation in('source-site','input-index','primitive-op','true-derivative-root','phi-predecessor','duplicate-root',
                        'branch-successor','jump-successor','guard-failure-target','guard-order',
                        'phi-tangent','active-transfer-tangent','typed-poison-zero','source-literal-bits'):
            raw=bytearray(tape)
            changed=[dict(mapping,nodes=[dict(row)for row in mapping['nodes']])for mapping in mappings]
            changed_sources=sources
            if mutation=='source-site':changed[2]['nodes'][0]['sourceSHA256']='0'*64
            elif mutation=='source-literal-bits':
                graph=copy.deepcopy(sources[2][0]);owner=next(at for at,node in enumerate(graph['nodes'])if node['op']=='constant'and node['type']=='double')
                bits=struct.unpack('<Q',struct.pack('<d',float(graph['nodes'][owner]['args'][0])))[0]
                graph['nodes'][owner]['literalBits']=f'{bits^1:016x}'
                changed_sources=sources[:2]+[(graph,*sources[2][1:])]
            else:
                p=Program(directory/'fixture.program',budget,LIMITS.bytes)
                try:
                    if mutation in('branch-successor','jump-successor'):
                        wanted='branch'if mutation=='branch-successor'else'jump'
                        source=next((at for at,body in enumerate(sources[2][0]['blocks'])if body['end'][0]==wanted),None)
                        if source is None:continue
                        target=mappings[2]['finalSourceBlocks'][source];row=p.row('blocks',target);at=p.sections['blocks'][0]+target*p.sections['blocks'][2]
                        if wanted=='branch':struct.pack_into('<II',raw,at+28,row[8],row[7])
                        else:struct.pack_into('<I',raw,at+28,mappings[2]['sourceBlocks'][sources[2][0]['entry']])
                    elif mutation in('guard-failure-target','guard-order'):
                        owner=next((at for at,node in enumerate(sources[2][0]['nodes'])if node['op']in('checked_load','checked_store')),None)
                        if owner is None:continue
                        if mutation=='guard-order':changed[2]['nodes'][owner]['readFailureInstruction']+=1
                        else:
                            flag=changed[2]['nodes'][sources[2][0]['nodes'][owner]['args'][0]]['primal']
                            target=next(at for at in range(p.count('blocks'))if p.row('blocks',at)[0]==2 and p.row('blocks',at)[5:7]==(2,flag))
                            row=p.row('blocks',target);at=p.sections['blocks'][0]+target*p.sections['blocks'][2];struct.pack_into('<I',raw,at+32,row[7])
                    elif mutation=='phi-tangent':
                        owner=next((at for at,node in enumerate(sources[2][0]['nodes'])if node['op']in('phi','cell_phi')and changed[2]['nodes'][at]['derivatives']),None)
                        if owner is None:continue
                        tangent=next(iter(changed[2]['nodes'][owner]['derivatives'].values()));edge=next(i for i in range(p.count('phi_edges'))if p.row('phi_edges',i)[0]==tangent)
                        at=p.sections['phi_edges'][0]+edge*p.sections['phi_edges'][2];struct.pack_into('<I',raw,at+8,changed[2]['nodes'][owner]['primal'])
                    elif mutation=='active-transfer-tangent':
                        owner=next((at for at,node in enumerate(sources[2][0]['nodes'])if node['op']in('aggregate_copy','checked_store')and changed[2]['nodes'][at]['derivatives']),None)
                        if owner is None:continue
                        tangent=next(iter(changed[2]['nodes'][owner]['derivatives'].values()));ordinal=next(i for i in range(p.count('instructions'))if p.row('instructions',i)[1]==tangent)
                        at=p.sections['instructions'][0]+ordinal*p.sections['instructions'][2];struct.pack_into('<I',raw,at+8,changed[2]['nodes'][owner]['primal'])
                    elif mutation=='typed-poison-zero':
                        owner=next((at for at,node in enumerate(sources[2][0]['nodes'])if node['op']=='uninitialized'and node['type']in('int','_Bool')),None)
                        if owner is None:continue
                        inner=p.definition(changed[2]['nodes'][owner]['primal'])[2];ordinal=next(i for i in range(p.count('instructions'))if p.row('instructions',i)[1]==inner)
                        zero=next(p.row('constants',i)[0]for i in range(p.count('constants'))if p.row('constants',i)[1:]==(1,0))
                        at=p.sections['instructions'][0]+ordinal*p.sections['instructions'][2];struct.pack_into('<IIIIII',raw,at,12,inner,zero,NONE,NONE,0)
                    else:
                        section='inputs'if mutation=='input-index'else'instructions'if mutation=='primitive-op'else'phi_edges'if mutation=='phi-predecessor'else'roots'
                        offset,count,stride,fmt=p.sections[section]
                        if not count:continue
                        if mutation=='input-index':struct.pack_into('<I',raw,offset+12,(p.row('inputs',0)[3]+1)%11)
                        elif mutation=='primitive-op':struct.pack_into('<I',raw,offset,45)
                        elif mutation=='phi-predecessor':struct.pack_into('<I',raw,offset+4,0)
                        elif mutation=='true-derivative-root':
                            for i in range(count):
                                row=p.row('roots',i)
                                if row[1]==3:
                                    struct.pack_into('<I',raw,offset+i*stride+8,changed[2]['nodes'][public_source(sources[2][2])]['primal']);break
                        else:raw[offset+stride:offset+2*stride]=raw[offset:offset+stride]
                finally:p.close()
            path=directory/(mutation+'.program');path.write_bytes(raw)
            def check_mutant():
                p=Program(path,budget,LIMITS.bytes)
                try:
                    for source,mapping in zip(changed_sources,changed):check_mapping(p,*source,mapping,budget,maximum_rows=10000)
                finally:p.close()
            try:code=refused(check_mutant)
            except AssertionError as error:raise AssertionError((kind,mutation))from error
            mutations.append(dict(kind=kind,mutation=mutation,refusal=code))
        for mapping in mappings:mapping['nodes'].close()
    refusals={}
    refusals['actual-no-fresh-source']=refused(lambda:export_actual((),budget,output/'forbidden.program',LIMITS))
    bad=ExportLimits(128,1,1024,0)
    refusals['capacity']=refused(lambda:Tables(output/'capacity',budget,bad))
    refusals['cancel']=refused(lambda:Tables(output/'cancel',Budget(10000000,cancelled=lambda:True),LIMITS))
    assert {'branch-successor','jump-successor','guard-failure-target','guard-order','phi-tangent','active-transfer-tangent','typed-poison-zero'}<={row['mutation']for row in mutations}
    record=dict(status='passed-local-source-export-fixtures-not-original-model',cases=results,mutations=mutations,refusals=refusals,
        originalExportQualified=False,knownOriginalMappingsStillOpen=required_original_mappings(),work=budget.used,
        sources=[dict(path=str(path),sha256=hashlib.sha256(path.read_bytes()).hexdigest())for path in sorted(HERE.glob('*.py'))]+[dict(path=str(HERE/'DESIGN.md'),sha256=hashlib.sha256((HERE/'DESIGN.md').read_bytes()).hexdigest())])
    (output/'qualification.json').write_text(json.dumps(record,indent=2)+'\n');print(json.dumps({k:record[k]for k in('status','refusals','work')}))


def public_source(rows):return next(row['value']for row in rows if row['kind']=='F'and row['index']==0)


def primitive_main(output,entry=False):
    """Bounded original scalar closure gate; no original graph restore."""
    output.mkdir(exist_ok=False);budget=Budget(2000000000);results=[];mutations=[];refusals=[]
    worker_source=ROOT/'Products/CoreSpice/.verification/guarantee-completion-20261025/native-family/worker-source'
    sys.path.insert(0,str(worker_source/'Tools/OSDIPrecisionVerification'))
    from verify_worker import Worker
    from verify_range import RangeWorker
    worker=worker_source.parent/'numeric/osdi-precision-worker'
    assert hashlib.sha256(worker.read_bytes()).hexdigest()=='8a3f8c831c761906df967092ffe338e8573d3d3635a70b469087755bf08e05fb'
    kinds=('entry-phi','finite-seeded-cycle','finite-seedless-cycle','finite-prior-fallback')if entry else('fabs-active','fabs-unused','fabs-constant-zero','finite-temperature','finite-select','finite-compound','finite-raw','finite-invalid','finite-nan','finite-domain')
    for kind in kinds:
        directory=output/kind;directory.mkdir()
        if kind=='finite-prior-fallback':
            refusals.append(dict(kind=kind,refusal=refused(lambda:compile_case(kind,directory,budget))));continue
        sources,mappings,fact=compile_case(kind,directory,budget)
        def qualify(path):
            p=Program(path,budget,LIMITS.bytes)
            try:
                return [check_mapping(p,*source,mapping,budget,maximum_rows=10000)for source,mapping in zip(sources,mappings)]
            finally:p.close()
        try:
            checked=qualify(directory/'fixture.program');tape=(directory/'fixture.program').read_bytes()
            for mode in('point','range'):
                for x in(-2.,2.,0.):
                    child=Worker(worker,tape,arena=1048576,work=100000,precision=192)if mode=='point'else RangeWorker(worker,tape,arena=1048576,work=100000,precision=192)
                    try:
                        assert child.start()==0
                        values=[x]+[0.]*10
                        result=child.evaluate_vectors([values,[0.]*11,values,[0.]*11])if mode=='point'else child.box(values,values)
                        expected_status=2 if kind=='finite-seedless-cycle'else 4 if kind=='finite-invalid'or mode=='point'and kind=='fabs-active'and x==0 else 10 if mode=='range'and kind in('fabs-active','finite-select')and x==0 else 0
                        if expected_status:
                            assert result==expected_status,(kind,mode,x,result,child.control.detail)
                            if kind in('finite-invalid','finite-seedless-cycle'):assert child.control.flags==0
                        else:
                            assert isinstance(result,list),(kind,mode,x,result,child.control.detail)
                            expected=x+2 if kind=='entry-phi'else abs(x)if kind=='fabs-active'else 1. if kind.startswith('finite-')and kind not in('finite-nan','finite-domain')else 0.
                            if mode=='point':
                                assert result[0][0]+result[1][0]==expected
                                assert result[6][0]==(-1. if x<0 else 1.)if kind=='fabs-active'else result[6][0]==(1. if kind=='entry-phi'else 0.)
                            else:assert result[0][0]<=expected<=result[1][0]
                        results.append(dict(kind=kind,mode=mode,x=x,status=expected_status,flags=child.control.flags,detail=child.control.detail,work=child.control.work,
                            meaning='undefined-self-phi-entry-fails-at-SDK-phi-copy-not-admitted-original-source'if kind=='finite-seedless-cycle'else'local-source-shaped-scalar-mapping'))
                    finally:assert child.close()==0
            p=Program(directory/'fixture.program',budget,LIMITS.bytes)
            try:
                if kind=='entry-phi':
                    variants=[]
                    for name in('preheader-bypass','initial-arm-backedge'):
                        raw=bytearray(tape)
                        if name=='preheader-bypass':
                            location=p.sections['functions'][0]+2*p.sections['functions'][2]+4;struct.pack_into('<I',raw,location,mappings[2]['sourceBlocks'][0])
                        else:
                            edge=next(i for i in range(p.count('phi_edges'))if p.row('phi_edges',i)[1]==mappings[2]['preheader']);location=p.sections['phi_edges'][0]+edge*p.sections['phi_edges'][2]+4;struct.pack_into('<I',raw,location,mappings[2]['finalSourceBlocks'][1])
                        path=directory/(name+'.program');path.write_bytes(raw);mutations.append(dict(kind=kind,mutation=name,refusal=refused(lambda:qualify(path))))
                    continue
                owner=next(at for at,node in enumerate(sources[2][0]['nodes'])if node['op']=='builtin'and(not kind.startswith('finite-')or node['args'][0]in('isfinite','__inline_isfinited','__builtin_isfinite')))
                if not mappings[2]['nodes'][owner]['needed']:continue
                start,end=mappings[2]['nodes'][owner]['instructions']
                if kind.startswith('fabs-'):variants=[('source-operand',start,12,mappings[2]['nodes'][1]['primal'])]
                else:
                    literal=next(p.row('constants',i)[0]for i in range(p.count('constants'))if p.row('constants',i)[1]==3 and p.row('constants',i)[0]!=p.row('instructions',start)[2])
                    variants=[('finite-flag-replaced-by-unrelated-BOOL',start,8,literal)]
                if kind=='fabs-active':
                    poison=next(i for i in range(p.count('instructions'))if p.row('instructions',i)[0]==16)
                    zero=next(p.row('constants',i)[0]for i in range(p.count('constants'))if p.row('constants',i)[1:]==(1,0))
                    variants.append(('fabs-zero-derivative',poison,0,zero))
                for name,ordinal,offset,value in variants:
                    raw=bytearray(tape);location=p.sections['instructions'][0]+ordinal*p.sections['instructions'][2]
                    if offset==0:
                        target=p.row('instructions',ordinal)[1];struct.pack_into('<IIIIII',raw,location,12,target,value,NONE,NONE,0)
                    else:struct.pack_into('<I',raw,location+offset,value)
                    path=directory/(name+'.program');path.write_bytes(raw)
                    mutations.append(dict(kind=kind,mutation=name,refusal=refused(lambda:qualify(path))))
            finally:p.close()
        finally:
            for mapping in mappings:mapping['nodes'].close()
    record=dict(status='passed-original-scalar-closure-fixtures',cases=results,mutations=mutations,refusals=refusals,work=budget.used,originalExportQualified=False,
        sourceHashes={path.name:hashlib.sha256(path.read_bytes()).hexdigest()for path in HERE.glob('*.py')})
    (output/'qualification.json').write_text(json.dumps(record,indent=2)+'\n');print(json.dumps({key:record[key]for key in('status','work')}))


def checked_root_fixture(output,budget,consume=None):
    """Borrow fresh complete-checker results from its existing bounded fixture."""
    from types import SimpleNamespace
    import SourceStageRematerializationChecker as checker
    import SourceStageRematerialization as producer
    from SourceAD.ProjectionBinding import capture_checked
    from TestSourceStageRematerialization import verify_complete_projection,canonical_authority_fixture
    original=checker.check_complete_stage_wiring;original_producer=producer.scalarize_complete_stage;captured=[]
    class Complete(Exception):pass
    def observe(source,stage,authority,proof,adapter,plan,inventory,work,limits,**kwargs):
        result=original(source,stage,authority,proof,adapter,plan,inventory,work,limits,**kwargs)
        binding=capture_checked(source,stage,adapter,plan,inventory,result,proof,work)
        row=dict(original=source,stage=stage,adapter=adapter,plan=plan,inventory=inventory,checked=result,proof=proof,binding=binding)
        captured.append(row)
        if len(captured)==3:raise Complete()
        return result
    args=SimpleNamespace(output=output,projection_resource_red=None,projection_prior_transfer=False,projection_pure_scalars=False)
    def source_authority(source,stage,authority,proof,work,limits,*args,**kwargs):
        if 'sourceOwners'not in authority:
            qualified,parameters,fact=canonical_authority_fixture(work,True)
            authority.update(qualified)
            proof['cstringDomain']=dict(semanticProfile='official-bsim450-native-controlled-cstring-zero-class-v1',setupDigest=None,bindings=[])
        return original_producer(source,stage,authority,proof,work,limits,*args,**kwargs)
    checker.check_complete_stage_wiring=observe
    producer.scalarize_complete_stage=source_authority
    try:
        try:verify_complete_projection(args,budget,budget.used)
        except Complete:pass
        assert len(captured)==3
    finally:checker.check_complete_stage_wiring=original;producer.scalarize_complete_stage=original_producer
    if consume is not None:return consume(tuple(captured))
    counts=[];mutations=[]
    for row in captured:
        roots=required_source_roots(row,budget);counts.append(dict(stage=row['stage']['stage'],roots=len(roots),collapse=sum(root.kind=='COLLAPSE'for root in roots),getterValue=sum(root.kind=='GETTER_VALUE'for root in roots),getterGiven=sum(root.kind=='GETTER_GIVEN'for root in roots)))
        mutations.append(dict(kind='root-owner-capacity-before-allocation',stage=row['stage']['stage'],refusal=refused(lambda:required_source_roots(row,budget,managed_bytes=1024,occupied_bytes=0))))
        if row['stage']['stage']==1:
            before=row['plan']['projection'];row['plan']['projection']=[root for root in before if root['kind']!='COLLAPSE'or root['index']!=6]
            try:mutations.append(dict(kind='missing-seventh-collapse',refusal=refused(lambda:required_source_roots(row,budget))))
            finally:row['plan']['projection']=before
            before=row['plan']['products'];row['plan']['products']=before[:-1]
            try:mutations.append(dict(kind='missing-getter-given-product',refusal=refused(lambda:required_source_roots(row,budget))))
            finally:row['plan']['products']=before
        before=row['inventory']['observations'];row['inventory']['observations']=[root for root in before if root['kind']!='STATUS']
        try:mutations.append(dict(kind='missing-source-status',stage=row['stage']['stage'],refusal=refused(lambda:required_source_roots(row,budget))))
        finally:row['inventory']['observations']=before
    priors=prior_sources(tuple(captured),budget);assert priors
    consumer=priors[0][0];row=captured[consumer];before=row['plan']['priors'];index=next(i for i,value in enumerate(before)if value[5]==priors[0][1])
    for name in('missing-prior-incidence','copied-earlier-product-owner','wrong-original-scalar-alias'):
        changed=list(before)
        if name=='missing-prior-incidence':changed.pop(index)
        else:
            entry=list(changed[index])
            if name=='copied-earlier-product-owner':entry[2]=list(entry[2])
            else:entry[4]+=1
            changed[index]=tuple(entry)
        row['plan']['priors']=changed
        try:mutations.append(dict(kind=name,refusal=refused(lambda:prior_sources(tuple(captured),budget))))
        finally:row['plan']['priors']=before
    origin=row['adapter'].nodes[priors[0][1]]['origin'];index_before=origin['index'];origin['index']+=1
    try:mutations.append(dict(kind='wrong-prior-rootSlot',refusal=refused(lambda:prior_sources(tuple(captured),budget))))
    finally:origin['index']=index_before
    mutations.append(dict(kind='prior-manifest-capacity-before-allocation',refusal=refused(lambda:prior_sources(tuple(captured),budget,managed_bytes=65535))))
    readiness=prior_readiness(tuple(captured),budget)
    from ProgramExport.CheckMapping import _prior_readiness
    assert readiness==tuple(_prior_readiness(tuple(captured),prior,budget)for prior in priors)
    earlier,slot,parameter,clause,ordinal,block,condition,original_success,stage_success,cell,value=readiness[0]
    proof=captured[earlier]['proof'];before=proof['successors'];proof['successors']=before[:ordinal]+before[ordinal+1:]
    try:mutations.append(dict(kind='missing-exact-prior-getter-successor',refusal=refused(lambda:prior_readiness(tuple(captured),budget))))
    finally:proof['successors']=before
    mutations.append(dict(kind='prior-readiness-combined-manifest-capacity',refusal=refused(lambda:prior_readiness(tuple(captured),budget,managed_bytes=2*65536+1536*len(priors)-1))))
    return dict(scope='existing-small-source-fixture-full-checker-return-not-original-model',counts=counts,priorCount=len(priors),priorExample=priors[0],priorReadiness=[list(row[:9])+[dict(owner=row[9].owner,path=row[9].path),row[10]]for row in readiness],mutations=mutations)


def allocation_main(output):
    output.mkdir(exist_ok=False);budget=Budget(2000000000);results=[];mutations=[]
    worker_source=ROOT/'Products/CoreSpice/.verification/guarantee-completion-20261025/native-family/worker-source';sys.path.insert(0,str(worker_source/'Tools/OSDIPrecisionVerification'))
    from verify_worker import Worker
    from verify_range import RangeWorker
    worker=worker_source.parent/'numeric/osdi-precision-worker'
    assert hashlib.sha256(worker.read_bytes()).hexdigest()=='8a3f8c831c761906df967092ffe338e8573d3d3635a70b469087755bf08e05fb'
    for kind in('allocation-dead','allocation-preserve','allocation-missing-effect'):
        directory=output/kind;directory.mkdir();sources,mappings,fact=compile_case(kind,directory,budget)
        def qualify(path,maps=mappings):
            p=Program(path,budget,LIMITS.bytes)
            try:return [check_mapping(p,*source,mapping,budget,maximum_rows=10000,required_roots=source[0].get('fixtureRequired',()))for source,mapping in zip(sources,maps)]
            finally:p.close()
        try:
            checked=qualify(directory/'fixture.program');tape=(directory/'fixture.program').read_bytes();source=sources[2][0];mapping=mappings[2]
            assert sum(mapping['needed'])<len(source['nodes'])
            for at,node in enumerate(source['nodes']):
                row=mapping['nodes'][at]
                if not row['needed']or node['type']=='unsigned long':assert row['primal']==NONE and row['derivatives']=={}and'instructions'not in row
            zero_rows=[mapping['nodes'][root.node]['primal']for root in source['fixtureRequired']if root.kind=='COLLAPSE'and source['nodes'][root.node]['args']==['0']]
            assert len(zero_rows)==4 and len(set(zero_rows))==1
            p=Program(directory/'fixture.program',budget,LIMITS.bytes)
            try:
                negative=next(at for at,node in enumerate(source['nodes'])if node['op']=='constant'and node['args']==['-0']);assert p.constant(mapping['nodes'][negative]['primal'])==(1,0x8000000000000000)
                counts={name:p.count(name)for name in p.sections}
                assert sum(mapping['nodes'][at]['primal']!=NONE for at in range(len(source['nodes'])))<len(source['nodes'])
                assert counts['constants']<sum(node['op']=='constant'for node in source['nodes'])
            finally:p.close()
            for mode in('point','range'):
                child=Worker(worker,tape,arena=1048576,work=100000,precision=192)if mode=='point'else RangeWorker(worker,tape,arena=1048576,work=100000,precision=192)
                try:
                    assert child.start()==0;values=[2.]+[0.]*10;result=child.evaluate_vectors([values,[0.]*11,values,[0.]*11])if mode=='point'else child.box(values,values)
                    if kind=='allocation-missing-effect':assert result==4 and child.control.flags==2
                    else:
                        assert isinstance(result,list)
                        if mode=='point':assert result[0][0]+result[1][0]==2. and result[6][0]==1.
                        else:assert result[0][0]<=2.<=result[1][0]
                    results.append(dict(kind=kind,mode=mode,status=4 if kind=='allocation-missing-effect'else 0,sourceNodes=len(source['nodes']),neededNodes=sum(mapping['needed']),targetCounts=counts,program=fact,checked=checked))
                finally:assert child.close()==0
            for name in('missing-required-root','dropped-scheduled-read','unallocated-source-provenance','missing-demanded-register','invented-dead-register','dropped-read-effect'):
                changed=[dict(mapping,nodes=[dict(row)for row in mapping['nodes']])for mapping in mappings]
                if name=='missing-required-root':changed[2]['requiredRoots']=changed[2]['requiredRoots'][:-1]
                elif name=='dropped-scheduled-read':
                    at=next(i for i,node in enumerate(source['nodes'])if node['op']=='builtin'and node['args'][0]=='log')
                    assert mapping['nodes'][at]['needed']
                    changed[2]['needed']=list(mapping['needed']);changed[2]['needed'][at]=0
                    changed[2]['nodes'][at]['needed']=False
                elif name=='unallocated-source-provenance':
                    at=next(at for at in range(len(source['nodes']))if not mapping['nodes'][at]['needed']);changed[2]['nodes'][at]['sourceSHA256']='0'*64
                elif name=='missing-demanded-register':changed[2]['nodes'][0]['primal']=NONE
                elif name=='invented-dead-register':
                    at=next(at for at in range(len(source['nodes']))if not mapping['nodes'][at]['needed']);changed[2]['nodes'][at]['primal']=mapping['nodes'][0]['primal']
                else:
                    if kind!='allocation-missing-effect':continue
                    at=next(at for at,node in enumerate(source['nodes'])if node['op']=='checked_load');changed[2]['nodes'][at]['needed']=False
                mutations.append(dict(kind=kind,mutation=name,refusal=refused(lambda:qualify(directory/'fixture.program',changed))))
        finally:
            for mapping in mappings:mapping['nodes'].close()
    binding=checked_root_fixture(output/'source-root-checker',budget)
    record=dict(status='passed-demanded-numeric-allocation-fixtures',cases=results,mutations=mutations,sourceRootBinding=binding,work=budget.used,originalExportQualified=False,carriedOriginalCursor=2804377390183,localWorkSeparate=True,sourceHashes={path.name:hashlib.sha256(path.read_bytes()).hexdigest()for path in HERE.glob('*.py')})
    (output/'qualification.json').write_text(json.dumps(record,indent=2)+'\n');print(json.dumps({key:record[key]for key in('status','work')}))


def literal_occurrences(output,budget):
    from ProgramExport import TestCrossBlockStoreResult as schedule
    from ProgramExport.CheckMapping import check_phi_occurrences,checked_operand_types
    from ProgramExport.TestCrossBlockStoreMapping import Rows
    graph,claim,inputs,adapter=schedule.source_fixture()
    nodes=graph['nodes']
    nodes[4]=dict(op='binary',type='int',args=['==',7,8],site=[0,0])
    nodes.extend([dict(op='constant',type='unsigned long',args=[text],site=None)for text in ('8','4')])
    for original in (adapter.source_original,adapter.source_stage['graph']):
        original['nodes'][4]=copy.deepcopy(nodes[4]);original['nodes'].extend(copy.deepcopy(nodes[7:]))
    template=claim.nodes[4]
    claim.nodes=tuple(type(template)(activity=0,local_rule=None,
        source=tuple(schedule.freeze(node[key])for key in ('op','type','args','site')))for node in nodes)
    def inspect(data):
        program=data['program'];occurrences=data['occurrences']
        rows=Rows([list(occurrences.row(i))for i in range(len(occurrences))])
        result=check_phi_occurrences(program,graph,claim,inputs,rows,data['control'],budget,
            number=2,source_stage=2,boundary=len(nodes),maximum_rows=100000,
            maximum_control_pairs=10000,managed_bytes=67108864,occupied_bytes=0)
        registers=tuple(next(rows.row(i)[12]for i in range(len(rows))if rows.row(i)[1]==at)for at in (7,8))
        assert [program.constant(reg)for reg in registers]==[(2,8),(2,4)]
        assert checked_operand_types(program,nodes[4],nodes,(7,8),registers,budget)==('unsigned int','unsigned int')
        refusals={}
        for case,change in [('dynamic',dict(op='move',args=[7])),('wide',dict(args=['4294967296'])),
                            ('changed',dict(args=['5'])),('negative',dict(args=['-1'])),('padded',dict(args=['04'])),
                            ('space',dict(args=[' 4'])),('unicode',dict(args=['４'])),('empty',dict(args=[]))]:
            altered=nodes.copy();altered[8]=dict(nodes[8],**change)
            refusals[case]=refused(lambda:checked_operand_types(program,nodes[4],altered,(7,8),registers,budget))
            assert refusals[case]=='export-integer-check'
        return dict(checked=result,refusals=refusals)
    with patch.object(schedule,'source_fixture',return_value=(graph,claim,inputs,adapter)):
        return schedule.focused_fixture(output,budget,inspect)


def rejected_literal_sources(output,budget):
    cases={}
    for name,change in (('dynamic',dict(op='move',args=[1])),('wide',dict(args=['4294967296'])),
                        ('negative',dict(args=['-1'])),('padded',dict(args=['04'])),('space',dict(args=[' 4'])),
                        ('unicode',dict(args=['４'])),('empty',dict(args=[])),('mixed',dict(type='unsigned int')),
                        ('not-equal',dict(args=['!=',1,2])),('addition',dict(args=['+',1,2]))):
        graph,claim,public,inputs=source_case('literal-equality',budget)
        at=3 if name in ('addition','not-equal')else 2
        node=graph['nodes'][at];node.update(change)
        rows=list(claim.nodes)
        rows[at]=replace(rows[at],source=(node['op'],node['type'],tuple(node['args']),tuple(node['site'])))
        claim=replace(claim,nodes=tuple(rows))
        directory=output/name;directory.mkdir()
        with patch(__name__+'.source_case',return_value=(graph,claim,public,inputs)):
            cases[name]=refused(lambda:compile_case('literal-equality',directory,budget))
        assert cases[name]=='export-incomplete'and not(directory/'fixture.program').exists()
    return cases


def literal_equality_main(output):
    output.mkdir(exist_ok=False);budget=Budget(200000000)
    sources,mappings,fact=compile_case('literal-equality',output,budget)
    def check(path):
        program=Program(path,budget,LIMITS.bytes)
        try:return [check_mapping(program,*source,mapping,budget,maximum_rows=10000)for source,mapping in zip(sources,mappings)]
        finally:program.close()
    try:
        path=output/'fixture.program';checked=check(path);tape=path.read_bytes()
        program=Program(path,budget,LIMITS.bytes);mutations={}
        try:
            word=mappings[2]['nodes'][13]['primal']
            assert program.constant(word)==(2,0xffffffff80000000)
            index=next(i for i in range(program.count('constants'))if program.row('constants',i)[0]==word)
            equality=next(i for i in range(program.count('instructions'))if program.row('instructions',i)[0]==57)
            for name,section,row,field,fmt,value in (
                ('zero-extend','constants',index,8,'<Q',2**31),('alter-word','constants',index,8,'<Q',0),
                ('invert','instructions',equality,0,'<I',61)):
                raw=bytearray(tape);offset,_,stride=program.sections[section][:3]
                struct.pack_into(fmt,raw,offset+row*stride+field,value)
                altered=output/(name+'.program');altered.write_bytes(raw)
                mutations[name]=refused(lambda:check(altered))
        finally:program.close()
        worker_source=ROOT/'Products/CoreSpice/.verification/guarantee-completion-20261025/native-family/worker-source'
        sys.path.insert(0,str(worker_source/'Tools/OSDIPrecisionVerification'))
        from verify_worker import Worker
        from verify_range import RangeWorker
        worker=worker_source.parent/'numeric/osdi-precision-worker'
        digest=hashlib.sha256(worker.read_bytes()).hexdigest()
        assert digest=='8a3f8c831c761906df967092ffe338e8573d3d3635a70b469087755bf08e05fb'
        expected=[0,1,1,1,1,0,0]+[0]*4;cases={}
        for mode,owner in (('point',Worker),('range',RangeWorker)):
            child=owner(worker,tape,arena=1048576,work=100000,precision=192)
            try:
                assert child.start()==0;values=[0.]*11
                result=child.evaluate_vectors([values]*4)if mode=='point'else child.box(values,values)
                assert isinstance(result,list)
                if mode=='point':assert [a+b for a,b in zip(*result[:2])]==expected
                else:assert result[0]==result[1]==expected
                cases[mode]=result[:2]
            finally:assert child.close()==0
        rejected=rejected_literal_sources(output,budget)
        occurrences=literal_occurrences(output/'occurrences',budget)
        record=dict(status='passed-checked-literal-equality',occurrences=occurrences,rejected=rejected,program=fact,checked=checked,mutations=mutations,
                    cases=cases,work=budget.used,workerSHA256=digest,originalExportQualified=False)
        (output/'qualification.json').write_text(json.dumps(record,indent=2)+'\n')
        print(record['status'],mutations)
    finally:
        for mapping in mappings:mapping['nodes'].close()


def unsigned_literal_main(output):
    output.mkdir(exist_ok=False);budget=Budget(2000000000);sources,mappings,fact=compile_case('allocation-u32',output,budget);mutations=[]
    def qualify(path):
        program=Program(path,budget,LIMITS.bytes)
        try:return [check_mapping(program,*source,mapping,budget,maximum_rows=10000,required_roots=source[0].get('fixtureRequired',()))for source,mapping in zip(sources,mappings)]
        finally:program.close()
    try:
        checked=qualify(output/'fixture.program');program=Program(output/'fixture.program',budget,LIMITS.bytes);words=[]
        try:
            for at,node in enumerate(sources[2][0]['nodes']):
                if node['op']!='constant'or node['type']!='unsigned int':continue
                value=int(node['args'][0]);target=mappings[2]['nodes'][at]['primal'];expected=(value if value<2**31 else value-2**32)&((1<<64)-1)
                assert program.constant(target)==(2,expected);words.append(dict(source=at,value=value,targetBits=f'{expected:016x}'))
            owner=next(row for row in words if row['value']==2147483648);target=mappings[2]['nodes'][owner['source']]['primal'];row=next(i for i in range(program.count('constants'))if program.row('constants',i)[0]==target)
            for name,bits in(('numeric-zero',0),('noncanonical-no-sign-extension',2147483648)):
                raw=bytearray((output/'fixture.program').read_bytes());offset=program.sections['constants'][0]+row*program.sections['constants'][2]+8;struct.pack_into('<Q',raw,offset,bits);path=output/(name+'.program');path.write_bytes(raw);mutations.append(dict(mutation=name,refusal=refused(lambda:qualify(path))))
        finally:program.close()
        worker_source=ROOT/'Products/CoreSpice/.verification/guarantee-completion-20261025/native-family/worker-source';sys.path.insert(0,str(worker_source/'Tools/OSDIPrecisionVerification'))
        from verify_worker import Worker
        from verify_range import RangeWorker
        worker=worker_source.parent/'numeric/osdi-precision-worker';tape=(output/'fixture.program').read_bytes();cases=[]
        assert hashlib.sha256(worker.read_bytes()).hexdigest()=='8a3f8c831c761906df967092ffe338e8573d3d3635a70b469087755bf08e05fb'
        for mode in('point','range'):
            child=Worker(worker,tape,arena=1048576,work=100000,precision=192)if mode=='point'else RangeWorker(worker,tape,arena=1048576,work=100000,precision=192)
            try:
                assert child.start()==0;values=[2.]+[0.]*10;result=child.evaluate_vectors([values,[0.]*11,values,[0.]*11])if mode=='point'else child.box(values,values)
                assert isinstance(result,list)
                if mode=='point':assert result[0][0]+result[1][0]==4294967295.
                else:assert result[0][0]<=4294967295.<=result[1][0]
                cases.append(dict(mode=mode,status=0,work=child.control.work))
            finally:assert child.close()==0
        record=dict(status='passed-original-u32-literal-word-encoding',words=words,cases=cases,mutations=mutations,checked=checked,program=fact,work=budget.used,native64Truncated=False,originalExportQualified=False)
        (output/'qualification.json').write_text(json.dumps(record,indent=2)+'\n');print(json.dumps(dict(status=record['status'],work=budget.used)))
    finally:
        for mapping in mappings:mapping['nodes'].close()


def branch_main(output):
    output.mkdir(exist_ok=False);budget=Budget(2000000000);cases=[];mutations=[]
    worker_source=ROOT/'Products/CoreSpice/.verification/guarantee-completion-20261025/native-family/worker-source';sys.path.insert(0,str(worker_source/'Tools/OSDIPrecisionVerification'))
    from verify_worker import Worker
    from verify_range import RangeWorker
    worker=worker_source.parent/'numeric/osdi-precision-worker'
    assert hashlib.sha256(worker.read_bytes()).hexdigest()=='8a3f8c831c761906df967092ffe338e8573d3d3635a70b469087755bf08e05fb'
    for kind in('branch-int','branch-real','branch-poison'):
        directory=output/kind;directory.mkdir();sources,mappings,fact=compile_case(kind,directory,budget)
        def qualify(path):
            program=Program(path,budget,LIMITS.bytes)
            try:return[check_mapping(program,*source,mapping,budget,maximum_rows=10000)for source,mapping in zip(sources,mappings)]
            finally:program.close()
        try:
            checked=qualify(directory/'fixture.program');tape=(directory/'fixture.program').read_bytes()
            for mode in('point','range'):
                for x in(-2.,2.):
                    child=Worker(worker,tape,arena=1048576,work=100000,precision=192)if mode=='point'else RangeWorker(worker,tape,arena=1048576,work=100000,precision=192)
                    try:
                        assert child.start()==0;values=[x]+[0.]*10;result=child.evaluate_vectors([values,[0.]*11,values,[0.]*11])if mode=='point'else child.box(values,values)
                        if kind=='branch-poison':assert result==4 and child.control.flags==0
                        else:
                            expected=x if kind=='branch-real'else abs(x);assert isinstance(result,list)
                            if mode=='point':assert result[0][0]+result[1][0]==expected and result[6][0]==(1. if kind=='branch-real'or x>0 else -1.)
                            else:assert result[0][0]<=expected<=result[1][0]
                        cases.append(dict(kind=kind,mode=mode,x=x,status=4 if kind=='branch-poison'else 0,work=child.control.work,checked=checked))
                    finally:assert child.close()==0
            p=Program(directory/'fixture.program',budget,LIMITS.bytes)
            try:
                target=mappings[2]['branchTruth'][0];ordinal=p.definitions[target]
                false=next(p.row('constants',i)[0]for i in range(p.count('constants'))if p.row('constants',i)[1:]==(3,0))
                raw=bytearray(tape);offset=p.sections['instructions'][0]+ordinal*p.sections['instructions'][2];struct.pack_into('<IIIIII',raw,offset,12,target,false,NONE,NONE,0);path=directory/'invented-control.program';path.write_bytes(raw)
                mutations.append(dict(kind=kind,mutation='integer-real-or-poison-condition-replaced-by-BOOL-literal',refusal=refused(lambda:qualify(path))))
            finally:p.close()
        finally:
            for mapping in mappings:mapping['nodes'].close()
    record=dict(status='passed-original-C-truth-control-bridge',cases=cases,mutations=mutations,work=budget.used,originalExportQualified=False)
    (output/'qualification.json').write_text(json.dumps(record,indent=2)+'\n');print(json.dumps(dict(status=record['status'],work=budget.used)))


def occurrence_main(output,worker_evidence=None):
    """Exercise real repeated-fragment emission; full original authority stays open."""
    from ProgramExport.OriginalOccurrences import OriginalOccurrences
    output.mkdir(exist_ok=False);budget=Budget(2000000000);cases=[];mutations=[];counts=[];saved=None;saved_fact=None
    if worker_evidence is not None:
        raw,saved_fact=budget.read(worker_evidence,maximum_bytes=2000000);saved=json.loads(raw)
        assert saved['status']=='passed-local-original-multi-anchor-primitive-emission';cases=saved['cases']
    worker_source=ROOT/'Products/CoreSpice/.verification/guarantee-completion-20261025/native-family/worker-source'
    sys.path.insert(0,str(worker_source/'Tools/OSDIPrecisionVerification'))
    from verify_worker import Worker
    from verify_range import RangeWorker
    worker=worker_source.parent/'numeric/osdi-precision-worker'
    assert hashlib.sha256(worker.read_bytes()).hexdigest()=='8a3f8c831c761906df967092ffe338e8573d3d3635a70b469087755bf08e05fb'
    if saved is None:
        red=output/'old-global-red';red.mkdir();old_sources,old_mappings,old_fact=compile_case('occurrence-pure',red,budget)
        child=Worker(worker,(red/'fixture.program').read_bytes(),arena=1048576,work=100000,precision=192)
        try:
            red_status=child.start();assert red_status==2
            cases.append(dict(kind='old-global-missing-derived-definitions',mode='cold-point',status=red_status,work=child.control.work))
        finally:
            assert child.close()==0
            for mapping in old_mappings:mapping['nodes'].close()
    for kind in('occurrence-pure','occurrence-poison'):
        directory=output/kind;directory.mkdir();tables=Tables(directory/'sections',budget,LIMITS);emitter=store=None;setup=[]
        try:
            for index in range(11):
                offset,size=tables.text('n'+str(index));tables.row('nodes',index,offset,size,0)
            for number in(0,1):
                source=setup_source();setup.append(StageLowering(tables,number,*source,budget,128).lower())
            graph,claim,public,inputs=source_case(kind,budget)
            emitter=StageLowering(tables,2,graph,claim,public,inputs,budget,128)
            expected=10 if kind=='occurrence-pure'else 5
            store=OriginalOccurrences(directory,budget,expected,(1,1,len(graph['nodes'])),LIMITS.managed_bytes,0)
            emitter.prepare_occurrences(directory,len(graph['nodes']));block=tables.counts['blocks'];begin=tables.counts['instructions'];emitter.start(block)
            for ordinal,at in enumerate(graph['blocks'][0]['code']):
                if emitter.mapping.needed[at]&1:emitter.emit_occurrence(at,(0,0,ordinal,NONE,NONE),store,source_stage=2,boundary=14)
            store.seal();rows=tuple(store);end=tables.counts['instructions']
            tables.row('blocks',2,begin,end-begin,tables.counts['phi_edges'],0,0,NONE,NONE,NONE,0)
            tables.row('functions',3,block,block,1,0,0)
            for root in public:
                value=root['value'];tables.row('roots',2,1 if root['kind']=='F'else 2,emitter.primal[value],root['index'],NONE,0)
                for column in range(11):tables.row('roots',2,3 if root['kind']=='F'else 4,emitter.tangent.get((value,column),emitter.zero),root['index'],column,0)
            fact=tables.finish(directory/'fixture.program',hashlib.sha256(b'provider-original-occurrence-fixture').digest())
            tables.close();program=Program(directory/'fixture.program',budget,LIMITS.bytes)
            try:
                def check_rows(candidate):
                    def need(value,detail):
                        budget.charge()
                        if not value:raise Refusal('export-occurrence-local-check',detail)
                    need(len(candidate)==expected,'Exact independent small demand count')
                    selected=[]
                    for ordinal,row in enumerate(candidate):
                        need(len(row)==24 and row[0]==row[2]==2 and row[23]==1,'Completed source snapshot and target function')
                        source=row[1];need(row[3]==0 and row[4]==0 and row[6]==row[7]==NONE,'Original single-block code anchor')
                        need(row[10]==row[11]==block and row[15]<=row[16]<=row[17],'Nested same-block bounded demand interval')
                        need(row[8]==NONE or row[8]<ordinal,'Preorder immediate source demander')
                        need(row[9]==claim.nodes[source].activity,'Independent source raw activity correspondence')
                        need(row[14]==NONE if not row[9]else row[14]+row[9].bit_count()<=program.count('registers'),'Explicit tangent target-register extent')
                        for column in range(row[9].bit_count()):need(program.type(row[14]+column)==1,'Contiguous REAL tangent register block')
                        if source==16:
                            selected.append(row);parent=candidate[row[8]]
                            need(parent[1]in(12,13)and row[5]==parent[1]and parent[8]==NONE,'Derived fragment retains each actual original code anchor')
                            instruction=program.definition(row[12]);need(instruction is not None,'Original fragment has actual target definition')
                            opcode=16 if kind=='occurrence-poison'else 44
                            need(instruction[0]==opcode,'Original source primal operation')
                            if kind=='occurrence-pure':
                                operands=[child for child in candidate if child[8]==ordinal]
                                need([child[1]for child in operands]==([15,14]if row[5]==12 else[15]),'Original operand order with exact constant reuse')
                                need(instruction[2]==operands[0][12]and program.constant(instruction[3])==(1,0x3ff0000000000000),'Source arithmetic operands and exact literal bits')
                    need(len(selected)==2 and selected[0][12]!=selected[1][12],'Distinct source read anchors have distinct static destinations')
                    for record in selected:
                        parent=candidate[record[8]];operation=program.definition(parent[12])
                        need(operation[:3]==(12,parent[12],record[12]),'Each original assignment retains its own fragment result')
                    return selected
                selected=check_rows(rows)
                from ProgramExport.CheckMapping import check_pure_occurrences
                occupied=tables.BUFFER_BYTES+emitter.offer+emitter.mapping.bytes+172032+store.bytes+program.managed_offer+2*172032+131072
                independent=check_pure_occurrences(program,graph,claim,inputs,store,budget,number=2,source_stage=2,boundary=14,maximum_rows=10000,managed_bytes=LIMITS.managed_bytes,occupied_bytes=occupied)
                changed=list(rows);index=next(i for i,row in enumerate(rows)if row[1]==16 and row[5]==13);record=list(changed[index]);record[5]=12;changed[index]=tuple(record)
                mutations.append(dict(kind=kind,mutation='second-original-anchor-replaced-by-first',refusal=refused(lambda:check_rows(changed))))
                changed=list(rows);index=next(i for i,row in enumerate(rows)if row[1]==16 and row[5]==13);record=list(changed[index]);record[12]=selected[0][12];changed[index]=tuple(record)
                mutations.append(dict(kind=kind,mutation='shared-static-fragment-destination',refusal=refused(lambda:check_rows(changed))))
                counts.append(dict(kind=kind,occurrences=len(rows),registers=program.count('registers'),instructions=program.count('instructions'),sourceNamespace=len(graph['nodes']),distinctFragmentRegisters=[row[12]for row in selected],tangentExtents=[(row[14],row[9].bit_count())for row in selected],fact=fact,independent=independent,occurrenceRows=rows))
            finally:program.close()
            if saved is not None:
                previous=next(row for row in saved['counts']if row['kind']==kind)
                assert previous['fact']['sha256']==fact['sha256']and previous['fact']['bytes']==fact['bytes']
                continue
            tape=(directory/'fixture.program').read_bytes()
            for mode in('point','range'):
                for x in(-2.,2.):
                    child=Worker(worker,tape,arena=1048576,work=100000,precision=192)if mode=='point'else RangeWorker(worker,tape,arena=1048576,work=100000,precision=192)
                    try:
                        assert child.start()==0;values=[x,0.,3.]+[0.]*8;result=child.evaluate_vectors([values,[0.]*11,values,[0.]*11])if mode=='point'else child.box(values,values)
                        if kind=='occurrence-poison':assert result==4 and child.control.flags==0
                        elif mode=='point':
                            assert isinstance(result,list)and result[0][0]+result[1][0]==x+4 and result[0][1]+result[1][1]==x+4
                            assert result[6][0]==result[6][2]==result[6][11]==result[6][13]==1.
                        else:assert isinstance(result,list)and result[0][0]<=x+4<=result[1][0]and result[0][1]<=x+4<=result[1][1]
                        cases.append(dict(kind=kind,mode=mode,x=x,status=4 if kind=='occurrence-poison'else 0,flags=child.control.flags,detail=child.control.detail,work=child.control.work))
                    finally:assert child.close()==0
        finally:
            tables.close()
            if store is not None:store.close()
            if emitter is not None:emitter.close_occurrences();emitter.mapping.close()
            for mapping in setup:mapping['nodes'].close()
    record=dict(status='passed-local-original-multi-anchor-primitive-emission',cases=cases,mutations=mutations,counts=counts,work=budget.used,
        fullSevenOwnerFixture=False,originalOccurrenceSchedulingQualified=False,originalExportQualified=False,newSDKWorkers=9 if saved is None else 0,reusedWorkerEvidence=saved_fact)
    (output/'qualification.json').write_text(json.dumps(record,indent=2)+'\n');print(json.dumps(dict(status=record['status'],work=budget.used)))


def guarded_occurrence_main(output,lazy=False,dominance=None):
    """Distinguish held UNINIT from a real discarded source read."""
    from ProgramExport.OriginalOccurrences import OriginalOccurrences
    from ProgramExport.CheckMapping import check_guarded_occurrences,check_lazy_occurrences
    output.mkdir(exist_ok=False);budget=Budget(2000000000);cases=[];counts=[]
    worker_source=ROOT/'Products/CoreSpice/.verification/guarantee-completion-20261025/native-family/worker-source'
    sys.path.insert(0,str(worker_source/'Tools/OSDIPrecisionVerification'))
    from verify_worker import Worker
    from verify_range import RangeWorker
    worker=worker_source.parent/'numeric/osdi-precision-worker'
    assert hashlib.sha256(worker.read_bytes()).hexdigest()=='8a3f8c831c761906df967092ffe338e8573d3d3635a70b469087755bf08e05fb'
    layouts=(('occurrence-lazy',16,15),('occurrence-literal',10,1),('occurrence-selector-unused',9,11),('occurrence-selector-values',10,11),('occurrence-selector-support',13,11),('occurrence-selector-unused-comparison',10,11))if lazy else(('occurrence-hold-unused',5,1),('occurrence-read-unused',6,3),('occurrence-guard',11,5))
    if dominance is not None:layouts=(('occurrence-input-arm',10 if dominance=='red'else 11,6),)
    for kind,count,blocks in layouts:
        directory=output/kind;directory.mkdir();tables=Tables(directory/'sections',budget,LIMITS);emitter=store=None;setup=[]
        try:
            for index in range(11):
                offset,size=tables.text('n'+str(index));tables.row('nodes',index,offset,size,0)
            for number in(0,1):setup.append(StageLowering(tables,number,*setup_source(),budget,128).lower())
            graph,claim,public,inputs=source_case(kind,budget)
            emitter=StageLowering(tables,2,graph,claim,public,inputs,budget,128,required_roots=graph.get('fixtureRequired',()))
            store=OriginalOccurrences(directory,budget,count,(1,1,len(graph['nodes'])),LIMITS.managed_bytes,0)
            emitter.prepare_occurrences(directory,len(graph['nodes']),blocks);emitter.start(tables.counts['blocks'])
            for ordinal,at in enumerate(graph['blocks'][0]['code']):
                if emitter.mapping.needed[at]&1:emitter.emit_occurrence(at,(0,0,ordinal,NONE,NONE),store,source_stage=2,boundary=14)
            store.seal();rows=tuple(store);emitter.finish_occurrence_function()
            for root in public:
                value=root['value'];tables.row('roots',2,1 if root['kind']=='F'else 2,emitter.primal[value],root['index'],NONE,0)
                for column in range(11):tables.row('roots',2,3 if root['kind']=='F'else 4,emitter.tangent.get((value,column),emitter.zero),root['index'],column,0)
            fact=tables.finish(directory/'fixture.program',hashlib.sha256(b'provider-original-guarded-occurrence-fixture').digest());tables.close()
            program=Program(directory/'fixture.program',budget,LIMITS.bytes)
            try:
                occupied=tables.BUFFER_BYTES+emitter.offer+emitter.mapping.bytes+172032+store.bytes+program.managed_offer+2*172032+131072
                checker=check_lazy_occurrences if lazy else check_guarded_occurrences
                qualify=lambda:checker(program,graph,claim,inputs,store,budget,number=2,source_stage=2,boundary=14,maximum_rows=10000,managed_bytes=LIMITS.managed_bytes,occupied_bytes=occupied)
                checked=dict(refusal=refused(qualify),qualified=False)if dominance=='red'else qualify()
                counts.append(dict(kind=kind,occurrences=len(rows),registers=program.count('registers'),instructions=program.count('instructions'),blocks=blocks,program=fact,independent=checked,occurrenceRows=rows))
            finally:program.close()
            tape=(directory/'fixture.program').read_bytes()
            for mode in(()if kind=='occurrence-selector-unused-comparison'else('point','range')):
                for x in(-2.,2.):
                    child=Worker(worker,tape,arena=1048576,work=100000,precision=192)if mode=='point'else RangeWorker(worker,tape,arena=1048576,work=100000,precision=192)
                    try:
                        assert child.start()==0;values=([x,3.,0.]if kind=='occurrence-input-arm'else[x,0.,3.])+[0.]*8;result=child.evaluate_vectors([values,[0.]*11,values,[0.]*11])if mode=='point'else child.box(values,values)
                        expected_status=2 if dominance=='red'and x<0 else 4 if kind in('occurrence-read-unused','occurrence-selector-unused','occurrence-selector-support')or kind in('occurrence-guard','occurrence-lazy')and x<0 else 0
                        if expected_status:assert result==expected_status and child.control.flags==0
                        else:
                            expected=(6. if x>0 else 9.)if kind=='occurrence-input-arm'else(11. if x>0 else 22.)if kind=='occurrence-selector-values'else x+3 if kind in('occurrence-guard','occurrence-lazy','occurrence-literal')else 0.
                            if mode=='point':
                                assert isinstance(result,list)and result[0][0]+result[1][0]==expected and result[0][1]+result[1][1]==(0. if kind=='occurrence-input-arm'else expected)
                                if kind in('occurrence-guard','occurrence-lazy','occurrence-literal'):assert result[6][0]==result[6][2]==result[6][11]==result[6][13]==1.
                                if kind=='occurrence-input-arm':assert result[6][1]==(2. if x>0 else 3.)
                            else:assert isinstance(result,list)and result[0][0]<=expected<=result[1][0]
                        cases.append(dict(kind=kind,mode=mode,x=x,status=expected_status,flags=child.control.flags,detail=child.control.detail,work=child.control.work))
                    finally:assert child.close()==0
            if kind in('occurrence-selector-values','occurrence-selector-unused-comparison'):
                child=RangeWorker(worker,tape,arena=1048576,work=100000,precision=192)
                try:
                    assert child.start()==0;low=[-2.,0.,3.]+[0.]*8;high=[2.,0.,3.]+[0.]*8
                    result=child.box(low,high);assert result==10 and child.control.flags==0
                    cases.append(dict(kind=kind,mode='crossing-range',status=10,flags=child.control.flags,detail=child.control.detail,work=child.control.work))
                finally:assert child.close()==0
        finally:
            tables.close()
            if store is not None:store.close()
            if emitter is not None:emitter.close_occurrences();emitter.mapping.close()
            for mapping in setup:mapping['nodes'].close()
    record=dict(status='confirmed-nondominating-leaf-tangent-red'if dominance=='red'else'passed-dominance-safe-leaf-tangents'if dominance else'passed-local-original-lazy-selector-read-occurrences'if lazy else'passed-local-original-read-versus-transport-occurrences',cases=cases,counts=counts,work=budget.used,fullSevenOwnerFixture=False,originalOccurrenceSchedulingQualified=False,originalExportQualified=False)
    (output/'qualification.json').write_text(json.dumps(record,indent=2)+'\n');print(json.dumps(dict(status=record['status'],work=budget.used)))


def phi_occurrence_main(output,saved_point=None,saved_runtime=None,initial_none=False,incoming_guard=None):
    """Exercise original head state and actual predecessor-edge demand emission."""
    if initial_none:raise Refusal('export-incomplete','Original None predecessor applicability and qualified AD join are unfinished')
    from ProgramExport.OriginalOccurrences import OriginalOccurrences
    from ProgramExport.SourceAvailability import SourceAvailability
    from ProgramExport.CheckMapping import check_phi_occurrences
    output.mkdir(exist_ok=False);budget=Budget(2000000000);cases=[];tables=Tables(output/'sections',budget,LIMITS);emitter=store=availability=None;setup=[]
    try:
        for index in range(11):
            offset,size=tables.text('n'+str(index));tables.row('nodes',index,offset,size,0)
        for number in(0,1):setup.append(StageLowering(tables,number,*setup_source(),budget,128).lower())
        kind='occurrence-phi-edge-uninit'if incoming_guard=='uninit'else'occurrence-phi-edge-guard'if incoming_guard else'occurrence-phi'
        graph,claim,public,inputs=source_case(kind,budget);source_count=len(graph['blocks']);head=1
        emitter=StageLowering(tables,2,graph,claim,public,inputs,budget,128)
        sort_offer=128*len(graph['blocks']);base_occupied=tables.BUFFER_BYTES+emitter.offer+emitter.mapping.bytes+2*172032+131072+sort_offer
        availability=SourceAvailability(graph,budget,maximum_blocks=source_count,maximum_pairs=10000,managed_bytes=LIMITS.managed_bytes,occupied_bytes=base_occupied)
        emitter.attach_source_availability(availability)
        store=OriginalOccurrences(output,budget,14 if incoming_guard else 12,(1,1,len(graph['nodes'])),LIMITS.managed_bytes,0)
        emitter.prepare_occurrences(output,len(graph['nodes']),10 if incoming_guard else 8,source_blocks=source_count,source_phis=2,source_phi_edges=4)
        control=emitter.configure_source_occurrences(store,2)
        budget.charge(sort_offer);source_order=[]
        for source in range(len(graph['blocks'])):
            rank=availability.preorder(source)
            if rank is not None:source_order.append((rank,source))
        budget.charge(len(source_order)*(len(source_order).bit_length()+1));source_order.sort()
        emitter.emit_initial_phi_occurrences(store,len(graph['nodes']))
        for rank,source in source_order:
            body=graph['blocks'][source]
            emitter.start_source_occurrence_block(source,store)
            for ordinal,at in enumerate(body['code']):
                if emitter.mapping.needed[at]&1:emitter.emit_occurrence(at,(0,source,ordinal,NONE,NONE),store,source_stage=2,boundary=len(graph['nodes']))
            if body['end'][0]=='branch':emitter.finish_source_occurrence_branch(source,store,len(graph['nodes']))
            else:emitter.finish_source_occurrence_block(source)
        emitter.emit_source_phi_edges(store,len(graph['nodes']));store.seal();emitter.finish_source_occurrence_function();rows=tuple(store)
        availability.check_source(graph)
        for root in public:
            value=root['value'];tables.row('roots',2,1 if root['kind']=='F'else 2,emitter.primal[value],root['index'],NONE,0)
            for column in range(11):tables.row('roots',2,3 if root['kind']=='F'else 4,emitter.tangent.get((value,column),emitter.zero),root['index'],column,0)
        fact=tables.finish(output/'fixture.program',hashlib.sha256(b'provider-original-phi-occurrence-fixture').digest());tables.close()
        if incoming_guard=='red':
            decoder=refused(lambda:Program(output/'fixture.program',budget,LIMITS.bytes))
            worker_source=ROOT/'Products/CoreSpice/.verification/guarantee-completion-20261025/native-family/worker-source';sys.path.insert(0,str(worker_source/'Tools/OSDIPrecisionVerification'))
            from verify_worker import Worker
            child=Worker(worker_source.parent/'numeric/osdi-precision-worker',(output/'fixture.program').read_bytes(),arena=1048576,work=100000,precision=192)
            try:
                startup=child.start();assert startup==0;values=[-2.]+[0.]*10
                status=child.evaluate_vectors([values,[0.]*11,values,[0.]*11]);assert status==2
                cases.append(dict(mode='point',startup=startup,status=status,flags=child.control.flags,detail=child.control.detail,work=child.control.work))
            finally:assert child.close()==0
            record=dict(status='confirmed-phi-edge-entry-is-not-final-predecessor',cases=cases,decoderRefusal=decoder,work=budget.used,counts=dict(occurrenceRows=rows,control={key:list(value.values_)if hasattr(value,'values_')else value for key,value in control.items()},fact=fact),originalExportQualified=False)
            (output/'qualification.json').write_text(json.dumps(record,indent=2)+'\n');print(json.dumps(dict(status=record['status'],work=budget.used)));return
        program=Program(output/'fixture.program',budget,LIMITS.bytes)
        try:
            occupied=base_occupied+availability.bytes+172032+store.bytes+program.managed_offer
            independent=check_phi_occurrences(program,graph,claim,inputs,store,control,budget,number=2,source_stage=2,boundary=len(graph['nodes']),maximum_rows=10000,maximum_control_pairs=10000,managed_bytes=LIMITS.managed_bytes,occupied_bytes=occupied)
            for at in(14,15):
                declaration=next(row for row in rows if row[1]==at and row[3]==3 and row[5]==NONE)
                assert declaration[15]==declaration[16]==declaration[17]and declaration[10]==declaration[11]==control['sourceBlocks'][head]
                actual=tuple(program.phi(declaration[12]));assert len(actual)==2
                edge_map=control.get('finalEdgeBlocks',control['edgeBlocks'])
                assert {edge[1]for edge in actual}=={edge_map[0],edge_map[4]}
                if at==14:
                    flags=tuple(program.phi(declaration[13]));assert len(flags)==2
                    if declaration[9]:
                        tangents=tuple(program.phi(declaration[14]));assert len(tangents)==2 and {edge[1]for edge in flags}=={edge[1]for edge in tangents}
                    else:assert declaration[14]==NONE
            counts=dict(occurrences=len(rows),registers=program.count('registers'),instructions=program.count('instructions'),phiEdges=program.count('phi_edges'),targetBlocks=program.count('blocks'),fact=fact,
                control={key:list(value.values_)if hasattr(value,'values_')else value for key,value in control.items()},occurrenceRows=rows,independent=independent,availability=dict(bytes=availability.bytes,peakBytes=availability.peak_bytes,digest=availability.control_digest,metrics=availability.metrics))
        finally:program.close()
        worker_source=ROOT/'Products/CoreSpice/.verification/guarantee-completion-20261025/native-family/worker-source';sys.path.insert(0,str(worker_source/'Tools/OSDIPrecisionVerification'))
        from verify_worker import Worker
        from verify_range import RangeWorker
        worker=worker_source.parent/'numeric/osdi-precision-worker';assert hashlib.sha256(worker.read_bytes()).hexdigest()=='8a3f8c831c761906df967092ffe338e8573d3d3635a70b469087755bf08e05fb'
        tape=(output/'fixture.program').read_bytes();observation=None;observation_fact=None
        if saved_runtime is not None:
            raw,saved_fact=budget.read(saved_runtime,maximum_bytes=2000000);previous=json.loads(raw)
            assert previous['status']=='passed-local-original-phi-head-and-edge-emission'and previous['counts']['fact']['sha256']==hashlib.sha256(tape).hexdigest()
            cases=previous['cases'];saved_reused=saved_fact
        if saved_point is not None:
            raw,observation_fact=budget.read(saved_point,maximum_bytes=2000000);observation=json.loads(raw)
            previous_tape,previous_fact=budget.read(saved_point.parent/'fixture.program',maximum_bytes=LIMITS.bytes)
            assert hashlib.sha256(previous_tape).hexdigest()==hashlib.sha256(tape).hexdigest()and observation['start']==0
        for mode in(()if saved_runtime is not None else('point','range')):
            for x in((2.,)if incoming_guard=='uninit'else(-2.,2.)):
                if observation is not None and mode=='point'and x==-2.:
                    result=observation['result'];assert result[0][0]+result[1][0]==x+2 and result[3][0]+result[4][0]==0. and result[6][0]==1. and result[7][0]==0.
                    cases.append(dict(mode=mode,x=x,status=0,flags=observation['flags'],detail=observation['detail'],work=observation['work'],reused=True,evidence=observation_fact,previousProgram=previous_fact,
                        protocolFields=dict(F_HIGH=0,F_LOW=1,DELTA_Q_HIGH=3,DELTA_Q_LOW=4,G=6,C=7),expected=dict(F=x+2,DELTA_Q=0.,G=1.,C=0.)))
                    continue
                child=Worker(worker,tape,arena=1048576,work=100000,precision=192)if mode=='point'else RangeWorker(worker,tape,arena=1048576,work=100000,precision=192)
                try:
                    assert child.start()==0;values=[x]+[0.]*10;result=child.evaluate_vectors([values,[0.]*11,values,[0.]*11])if mode=='point'else child.box(values,values)
                    if incoming_guard=='uninit':
                        assert result==4 and child.control.flags==0
                        cases.append(dict(mode=mode,x=x,status=4,flags=child.control.flags,detail=child.control.detail,work=child.control.work));continue
                    assert isinstance(result,list),(mode,x,result,child.control.detail)
                    if mode=='point':assert result[0][0]+result[1][0]==x+2 and result[3][0]+result[4][0]==0. and result[6][0]==1. and result[7][0]==0.
                    else:assert result[0][0]<=x+2<=result[1][0]and result[2][0]<=1.<=result[3][0]
                    cases.append(dict(mode=mode,x=x,status=0,flags=child.control.flags,detail=child.control.detail,work=child.control.work))
                finally:assert child.close()==0
        record=dict(status='passed-local-original-phi-head-and-edge-emission',cases=cases,counts=counts,work=budget.used,
            fullSevenOwnerFixture=False,independentMappingQualified=True,incomingGuard=incoming_guard,initialNone=False,initialNoneFreshADQualified=False,claimMeaning='StageAD-derived-local-records-with-explicit-source-guard-codec'if incoming_guard else'StageAD-derived-and-checked-local-source-records',originalOccurrenceSchedulingQualified=False,originalExportQualified=False,newSDKWorkers=0 if saved_runtime else 2 if incoming_guard=='uninit'else 3 if saved_point else 4,reusedRuntime=saved_reused if saved_runtime else None)
        (output/'qualification.json').write_text(json.dumps(record,indent=2)+'\n');print(json.dumps(dict(status=record['status'],work=budget.used)))
    finally:
        tables.close()
        if store is not None:store.close()
        if emitter is not None:emitter.close_occurrences();emitter.mapping.close()
        if availability is not None:availability.close()
        for mapping in setup:mapping['nodes'].close()


def status_main(output):
    """Bind original terminal vocabulary and actual word reads to SDK status."""
    from ProgramExport.OriginalOccurrences import OriginalOccurrences
    from ProgramExport.SourceAvailability import SourceAvailability
    from ProgramExport.CheckMapping import _terminal_status_codec
    output.mkdir(exist_ok=False);budget=Budget(2000000000);results=[]
    worker_source=ROOT/'Products/CoreSpice/.verification/guarantee-completion-20261025/native-family/worker-source';sys.path.insert(0,str(worker_source/'Tools/OSDIPrecisionVerification'))
    from verify_worker import Worker
    from verify_range import RangeWorker
    worker=worker_source.parent/'numeric/osdi-precision-worker'
    assert hashlib.sha256(worker.read_bytes()).hexdigest()=='8a3f8c831c761906df967092ffe338e8573d3d3635a70b469087755bf08e05fb'
    for kind in('allocation-status-zero','allocation-status-fatal','allocation-status-uninit'):
        directory=output/kind;directory.mkdir();tables=Tables(directory/'sections',budget,LIMITS);emitter=store=availability=None;setup=[]
        try:
            for index in range(11):
                offset,size=tables.text('n'+str(index));tables.row('nodes',index,offset,size,0)
            for number in(0,1):setup.append(StageLowering(tables,number,*setup_source(),budget,128).lower())
            graph,claim,public,inputs=source_case(kind,budget);required=graph['fixtureRequired'];n=len(graph['nodes'])
            emitter=StageLowering(tables,2,graph,claim,public,inputs,budget,128,required_roots=required)
            occupied=tables.BUFFER_BYTES+emitter.offer+emitter.mapping.bytes+2*172032+131072
            availability=SourceAvailability(graph,budget,maximum_blocks=1,maximum_pairs=10000,managed_bytes=LIMITS.managed_bytes,occupied_bytes=occupied)
            emitter.attach_source_availability(availability)
            store=OriginalOccurrences(directory,budget,15,(1,1,n),LIMITS.managed_bytes,occupied+availability.bytes)
            emitter.prepare_occurrences(directory,n,9,source_blocks=1,status_nodes=n)
            emitter.prove_status_sources();control=emitter.configure_source_occurrences(store,2)
            emitter.start_source_occurrence_block(0,store)
            for ordinal,value in enumerate(graph['blocks'][0]['code']):
                if emitter.mapping.needed[value]&1:emitter.emit_occurrence(value,(0,0,ordinal,NONE,NONE),store,source_stage=2,boundary=n)
            emitter.finish_source_occurrence_block(0,store,n);store.seal();emitter.finish_source_occurrence_function();availability.check_source(graph);rows=tuple(store)
            for root in public:
                value=root['value'];tables.row('roots',2,1 if root['kind']=='F'else 2,emitter.primal[value],root['index'],NONE,0)
                for column in range(11):tables.row('roots',2,3 if root['kind']=='F'else 4,emitter.tangent.get((value,column),emitter.zero),root['index'],column,0)
            fact=tables.finish(directory/'fixture.program',hashlib.sha256(b'provider-original-terminal-status-fixture').digest());tables.close()
            program=Program(directory/'fixture.program',budget,LIMITS.bytes)
            try:
                codecs=[_terminal_status_codec(program,row,budget)for row in rows if row[3]==2]
                assert len(codecs)==2
                counts=dict(fact=fact,occurrenceRows=rows,control={key:list(value.values_)if hasattr(value,'values_')else value for key,value in control.items()},
                    requiredRoots=[dict(kind=root.kind,node=root.node,terminal=root.terminal,index=root.index,aux=root.aux,sourceNode=root.source_node,cell=repr(root.cell))for root in required],
                    sourceStatusNode=22,sourceNodes=n,targetCounts={name:program.count(name)for name in program.sections},statusProof=emitter.status_proof_counts,codecs=codecs)
            finally:program.close()
            (directory/'counts.json').write_text(json.dumps(counts,indent=2)+'\n')
            cases=[];tape=(directory/'fixture.program').read_bytes()
            for mode in('point','range'):
                child=Worker(worker,tape,arena=1048576,work=100000,precision=192)if mode=='point'else RangeWorker(worker,tape,arena=1048576,work=100000,precision=192)
                try:
                    startup=child.start();assert startup==0;values=[2.]+[0.]*10
                    response=child.evaluate_vectors([values,[0.]*11,values,[0.]*11])if mode=='point'else child.box(values,values)
                    expected=0 if kind=='allocation-status-zero'else 4;flags=2 if kind=='allocation-status-fatal'else 0
                    if expected:assert response==expected and child.control.flags==flags,(kind,mode,response,child.control.flags,child.control.detail)
                    else:
                        assert isinstance(response,list)
                        if mode=='point':assert response[0][0]+response[1][0]==2. and response[6][0]==1.
                        else:assert response[0][0]<=2.<=response[1][0]and response[4][0]<=1.<=response[5][0]
                    cases.append(dict(mode=mode,startup=startup,status=expected,flags=child.control.flags,detail=child.control.detail,work=child.control.work,response=response))
                finally:assert child.close()==0
            result=dict(kind=kind,counts=counts,cases=cases);results.append(result)
            (directory/'qualification.json').write_text(json.dumps(result,indent=2)+'\n')
        finally:
            tables.close()
            if store is not None:store.close()
            if emitter is not None:emitter.close_occurrences();emitter.mapping.close()
            if availability is not None:availability.close()
            for mapping in setup:mapping['nodes'].close()
    record=dict(status='passed-original-terminal-status-local-integration',cases=results,work=budget.used,newSDKWorkers=6,sourceStatusVocabularyQualified=True,
        fullSevenOwnerFixture=False,originalExportQualified=False,originalOccurrenceSchedulingQualified=False,carriedOriginalCursor=2804377390183,localWorkSeparate=True)
    (output/'qualification.json').write_text(json.dumps(record,indent=2)+'\n');print(json.dumps(dict(status=record['status'],work=budget.used)))


def connected_main(output,*,diagnostic_schedule=None,lifecycle_only=False,managed_bytes=64*1024*1024,positive_only=False,claim_row_bytes=8192,claim_row_limits=None):
    """Supply genuine fresh source/calculus to the shared production visitor."""
    from ProgramExport.TestOriginalPriorFixture import build
    from ProgramExport.SparseClaimView import SparseClaimView
    from ProgramExport.ActualBoundary import _export_bound_stages,_compile_bound_stages,_bind_export_sources,R22_STREAMS,export_actual
    from ProgramExport.OriginalOccurrences import OriginalOccurrences
    from ProgramExport.ExportStorageBudget import ExportStorageBudget
    from ProgramExport.FileIndex import FileIndex
    from SourceAD.Contract import ProjectionLimits,StreamLimits
    from SourceAD.StageProjection import project
    from SourceAD.StageProjectionChecker import check_projection
    from SourceAD.SparseStageAD import write_sparse
    from SourceAD.SparseStageChecker import check_sparse
    output.mkdir(exist_ok=False);budget=Budget(2000000000)
    def consume(stages):
        managed=managed_bytes;source_offer=2097152+sum(row['inventory']['managedBytes']+row['plan']['managedBytes']+row['adapter'].bytes for row in stages)
        descriptor_base=ROOT/'.verification/official-bsim450-diagnostic-r1'
        descriptor_contract=dict(nativeImage=(str(descriptor_base/'libofficial_bsim450.dylib'),'20b564f4997f61673a69ee450b89dca846ab876ce3fc5abfeee4eea67c594d76'),
            libraryManifest=(str(descriptor_base/'library-manifest.json'),'a89834066b1ceb49b922bc16b0c600e2a5ed621137b92d57324f4cad332b23a8'),
            sourceManifest=(str(descriptor_base/'generated/source-manifest.json'),'e4c804da136a395109184c434d15121ff77c2aba97a63a46cd3090f891bc4f4d'),
            descriptorSource=(str(descriptor_base/'generated/Descriptor.inc'),'64e634ee3b401c83563e35b89de2b6a7a9985124452b7e9c8bc125daaf32ca66'),
            providerSource=(str(ROOT/'tools/OfficialBSIM4Provider/src/Provider.c'),'566d66c13cd8a64deb9b51d8bd6bca2125db293e9eaeda40325783f84f494bcf'),
            preparationSource=(str(ROOT/'tools/OfficialBSIM4Provider/prepare.py'),'b8b1dd437a002a1c330b9dffb2f8b385ac666dd7678c5f036132a207eeeb86a6'),descriptorIndex=0,profileSHA256=hashlib.sha256(b'fresh-original-prior-status-root-integration').hexdigest())
        views=[];claims=[];owned=[];claim_streams=[]
        def held():return source_offer+sum(view.managed_bytes for view in views)+sum(claim.bytes for claim in claims)
        try:
            for number,row in enumerate(stages):
                directory=output/('source-stage-'+str(number));directory.mkdir()
                projection_limits=ProjectionLimits(len(row['adapter'].nodes),32768,8192,managed,held());args=tuple(row[key]for key in('original','stage','adapter','plan','inventory','checked','proof'))
                view=project(*args,budget,projection_limits,binding=row['binding']);views.append(view);owned.append(view.close)
                check_projection(*args,view,budget,projection_limits,binding=row['binding'])
                path=directory/'candidate.jsonl';stream_limits=StreamLimits(8*1024*1024,8192);written=write_sparse(view,path,budget,stream_limits);checked=check_sparse(view,path,budget,stream_limits);assert written['sha256']==checked['sha256']
                claim_streams.append(written['sha256'])
                claim=SparseClaimView(view,path,checked,budget,directory=directory,maximum_bytes=8*1024*1024,row_bytes=claim_row_bytes,managed_bytes=managed,occupied_bytes=held(),row_limits=claim_row_limits);claims.append(claim);owned.append(claim.close)
            limits=ExportLimits(8*1024*1024,100000,managed,held())
            options=dict(maximum_occurrences=limits.rows,maximum_occurrence_depth=max(len(row['adapter'].nodes)for row in stages),maximum_target_blocks=4096,maximum_control_pairs=10000)
            storage_floor=sum(claim.storage_offer_bytes()for claim in claims);n=options['maximum_occurrence_depth'];b=max(len(row['stage']['graph']['blocks'])for row in stages);p=e=0
            for row in stages:
                count=edges=0
                for node in row['adapter'].nodes:
                    budget.charge()
                    if node['op']in('phi','cell_phi'):count+=1;edges+=len(node['args'])
                p=max(p,count);e=max(e,edges)
            producer_upper=5*(75*n+128+4*(n+14*n+9*options['maximum_target_blocks']+12*b+2*p+2*e+3)+5*n+128)
            required_upper=sum(len(row['inventory']['observations'])+2*len(row['plan']['products'])+len(row['inventory']['reachedBlocks'])for row in stages)
            decoder_upper=24*limits.rows+128
            outer_upper=8*limits.rows+4*(6*limits.rows+1)+required_upper+128
            code_upper=max(sum(len(block['code'])for block in row['stage']['graph']['blocks'])for row in stages)
            local_upper=18*n+16*limits.rows+4*limits.rows+limits.rows+4*(code_upper+3*b+1)+limits.rows+4*(4*limits.rows+3*b+3*p+3*e+3)+128
            status_upper=5*n+128
            storage_ceiling=storage_floor+2*limits.bytes+96*limits.rows+128+producer_upper+decoder_upper+outer_upper+local_upper+status_upper
            result=_export_bound_stages(stages,tuple(claims),budget,output/'fixture.program',limits,descriptor_contract=descriptor_contract,maximum_storage_bytes=storage_ceiling,occupied_storage_bytes=storage_floor,**options)
            assert result['originalR22StreamsMatched'] is False
            if diagnostic_schedule is None:
                assert result['program']['sha256']=='900686c664722a554e7f00bec6ddb0b991a7ab0cf8d3b949496861788ebd2578'
            elif diagnostic_schedule in ('cut-direct','cut-implicit'):
                assert positive_only and result['program']['sha256']=='8ba8853381f522fe3c169f1d5deaee996f6eb616739af1cc022b876eddce9cc5'
                assert result['independent']['status']=='passed-independent-connected-original-occurrence-mapping'
            else:
                assert diagnostic_schedule in ('direct','implicit') and positive_only
                assert result['program']['sha256']=='9dad575c9523fa7abca2b018e235ef4257c3a667ed53d38d67df52233e6d93eb'
                assert result['independent']['status']=='passed-independent-connected-original-occurrence-mapping'
            negatives=[]
            def reject(name,action):
                before=len(os.listdir('/dev/fd'));code=refused(action);assert len(os.listdir('/dev/fd'))==before;negatives.append(dict(name=name,code=code))
            if not lifecycle_only and not positive_only:
                candidate=output/'forbidden-original.program'
                reject('fixture-refused-by-original',lambda:export_actual(stages,budget,candidate,limits,claims=tuple(claims),descriptor_contract=descriptor_contract,maximum_storage_bytes=storage_ceiling,occupied_storage_bytes=storage_floor,**options))
                assert negatives[-1]['code']=='export-sparse-claim-stream' and not candidate.exists()
                reject('existing-program-not-overwritten',lambda:_export_bound_stages(stages,tuple(claims),budget,output/'fixture.program',limits,descriptor_contract=descriptor_contract,maximum_storage_bytes=storage_ceiling,occupied_storage_bytes=storage_floor,**options))
                for stage in range(3):
                    streams=dict(enumerate(claim_streams));streams[stage]=R22_STREAMS[stage]
                    reject('original-stream-association-'+str(stage),lambda:_bind_export_sources(stages,tuple(claims),budget,original_streams=streams))
                primary=Refusal('injected-construction','after-table-acquisition');cleanup=Refusal('injected-cleanup','after-table-close');real_close=Tables.close
                test_limits=replace(limits,occupied_bytes=limits.occupied_bytes+ExportStorageBudget.MANAGED_BYTES)
                def fail_close(table):real_close(table);raise cleanup
                before=len(os.listdir('/dev/fd'))
                with patch('ProgramExport.ActualBoundary.required_source_roots',side_effect=primary),patch.object(Tables,'close',fail_close):
                    try:_compile_bound_stages(stages,tuple(claims),budget,output/'failed-construction',test_limits,descriptor_contract,count_only=True,storage=ExportStorageBudget(budget,storage_ceiling,storage_floor),**options)
                    except Refusal as error:assert error is primary and error.__cause__ is cleanup
                    else:raise AssertionError('Lost post-acquisition failure')
                assert len(os.listdir('/dev/fd'))==before;negatives.append(dict(name='constructor-primary-and-cleanup-preserved',code=primary.code))
                changed=copy.deepcopy(result['counts']);changed['tables']['bytes']+=8
                reject('same-source-emission-count-mismatch',lambda:_compile_bound_stages(stages,tuple(claims),budget,output/'wrong-count',test_limits,descriptor_contract,count_only=False,expected_counts=changed,storage=ExportStorageBudget(budget,storage_ceiling,storage_floor),**options))
                real_reserve=OriginalOccurrences.reserve
                def cancel_reserve(store,identity):budget.cancelled=lambda:True;return real_reserve(store,identity)
                try:
                    with patch.object(OriginalOccurrences,'reserve',cancel_reserve):reject('cancel-after-owned-index-acquisition',lambda:_compile_bound_stages(stages,tuple(claims),budget,output/'cancelled-count',test_limits,descriptor_contract,count_only=True,storage=ExportStorageBudget(budget,storage_ceiling,storage_floor),**options))
                finally:budget.cancelled=lambda:False
                allocation=MemoryError('injected-after-source-map-acquisition');before=len(os.listdir('/dev/fd'));failed_lowerer=None
                local_tables=Tables(output/'failed-lowerer-allocation',budget,test_limits,count_only=True,storage=ExportStorageBudget(budget,storage_ceiling,storage_floor))
                try:
                    graph=dict(stages[0]['stage']['graph'],nodes=stages[0]['adapter'].nodes)
                    with patch('ProgramExport.SourceLowering.array',side_effect=allocation):
                        try:StageLowering(local_tables,0,graph,claims[0],[],{},budget,len(graph['nodes']),reached_blocks=stages[0]['inventory']['reachedBlocks'],source_adapter=stages[0]['adapter'])
                        except MemoryError as error:
                            assert error is allocation;trace=error.__traceback__
                            while trace is not None:
                                value=trace.tb_frame.f_locals.get('self')
                                if isinstance(value,StageLowering):failed_lowerer=value
                                trace=trace.tb_next
                            assert failed_lowerer is not None and failed_lowerer.mapping.closed and failed_lowerer.mapping.index_io['fdCloses']==1
                        else:raise AssertionError('Missing allocation failure after owned map acquisition')
                finally:local_tables.close()
                assert len(os.listdir('/dev/fd'))==before;negatives.append(dict(name='constructor-allocation-failure-retains-exception-and-closes-map',code='MemoryError'))
                primary_two=Refusal('injected-two-close','configured source owns map and occurrence index');denied=set();real_os_close=os.close;close_storage=ExportStorageBudget(budget,storage_ceiling,storage_floor);retained_error=None
                def fail_configuration(emitter,*args,**kwargs):
                    denied.update((emitter.mapping.indices.fd,emitter.occurrence_indices.fd));raise primary_two
                def fail_two(fd):
                    if fd in denied:raise OSError('injected live private FD close failure')
                    return real_os_close(fd)
                before=len(os.listdir('/dev/fd'))
                with patch.object(StageLowering,'configure_source_occurrences',fail_configuration),patch('ProgramExport.FileIndex.os.close',fail_two):
                    try:_compile_bound_stages(stages,tuple(claims),budget,output/'two-close-failures',test_limits,descriptor_contract,count_only=True,storage=close_storage,**options)
                    except Refusal as error:assert error is primary_two;retained_error=error
                    else:raise AssertionError('Lost source failure with two cleanup owners')
                assert isinstance(retained_error.__cause__,BaseExceptionGroup)and len(retained_error.__cause__.exceptions)==2
                unresolved=[error.cleanup_owner for error in retained_error.__cause__.exceptions]
                assert all(isinstance(owner,FileIndex)for owner in unresolved)
                assert len(os.listdir('/dev/fd'))==before+2 and close_storage.current_bytes>storage_floor
                for owner in unresolved:owner.close()
                assert len(os.listdir('/dev/fd'))==before and close_storage.current_bytes==storage_floor
                negatives.append(dict(name='all-cleanup-owners-remain-reachable-until-confirmed-close',code=primary_two.code))
                stream_storage=ExportStorageBudget(budget,storage_ceiling,storage_floor);before=len(os.listdir('/dev/fd'));stream_tables=Tables(output/'failed-stream-close',budget,test_limits,storage=stream_storage)
                class FailingStream:
                    def __init__(self,stream):self.stream=stream;self.first=True
                    @property
                    def closed(self):return self.stream.closed
                    def close(self):
                        if self.first:self.first=False;raise OSError('injected before actual stream close')
                        self.stream.close()
                stream_tables.files['registers']=FailingStream(stream_tables.files['registers'])
                try:stream_tables.close()
                except OSError as error:assert error.cleanup_owner is stream_tables and not stream_tables.closed and len(stream_tables.files)==1
                else:raise AssertionError('Missing retained packing stream cleanup owner')
                assert len(os.listdir('/dev/fd'))==before+1 and stream_storage.used('output')==2*limits.bytes
                stream_tables.close();assert len(os.listdir('/dev/fd'))==before and stream_storage.used('output')==2*limits.bytes
                negatives.append(dict(name='stream-close-failure-retains-owner-and-output-reservation',code='OSError'))
            if lifecycle_only:
                for phase in(result['census'],result):
                    lifetime=phase['numericLifecycle'];assert lifetime['peakLiveNumericContexts']==3 and lifetime['finalLiveNumericContexts']==0 and len(lifetime['releases'])==5
                    assert all(event['sourceMapFDCloses']==1 and event['controlFDClosed']is False and event['controlEntry']!=NONE for event in lifetime['releases'])
                lifecycle_storage=ExportStorageBudget(budget,storage_ceiling,storage_floor);before=len(os.listdir('/dev/fd'));denied=set();real_os_close=os.close;real_release=StageLowering.release_numeric_state;retained=None
                def deny_last_use(emitter):
                    if not denied and not getattr(emitter,'numeric_released',False):denied.add(emitter.mapping.indices.fd)
                    return real_release(emitter)
                def fail_numeric_close(fd):
                    if fd in denied:raise OSError('injected numeric last-use FD close failure')
                    return real_os_close(fd)
                with patch.object(StageLowering,'release_numeric_state',deny_last_use),patch('ProgramExport.FileIndex.os.close',fail_numeric_close):
                    try:_compile_bound_stages(stages,tuple(claims),budget,output/'last-use-close-failure',replace(limits,occupied_bytes=limits.occupied_bytes+ExportStorageBudget.MANAGED_BYTES),descriptor_contract,count_only=True,storage=lifecycle_storage,**options)
                    except Refusal as error:retained=error;assert isinstance(error.cleanup_owner,FileIndex)
                    else:raise AssertionError('Missing numeric last-use cleanup failure')
                assert len(os.listdir('/dev/fd'))==before+1 and lifecycle_storage.current_bytes>storage_floor
                retained.cleanup_owner.close();assert len(os.listdir('/dev/fd'))==before and lifecycle_storage.current_bytes==storage_floor
                negatives.append(dict(name='last-use-close-failure-retains-retry-owner-and-reservation',code=retained.code))
                cancel_storage=ExportStorageBudget(budget,storage_ceiling,storage_floor);before=len(os.listdir('/dev/fd'));cancelled_emitter=[]
                def cancel_last_use(emitter):
                    if not cancelled_emitter:cancelled_emitter.append(emitter);budget.cancelled=lambda:True
                    return real_release(emitter)
                try:
                    with patch.object(StageLowering,'release_numeric_state',cancel_last_use):
                        code=refused(lambda:_compile_bound_stages(stages,tuple(claims),budget,output/'last-use-cancel',replace(limits,occupied_bytes=limits.occupied_bytes+ExportStorageBudget.MANAGED_BYTES),descriptor_contract,count_only=True,storage=cancel_storage,**options))
                finally:budget.cancelled=lambda:False
                assert code=='cancelled'and cancelled_emitter[0].mapping.index_io['fdCloses']==1 and len(os.listdir('/dev/fd'))==before and cancel_storage.current_bytes==storage_floor
                negatives.append(dict(name='cancel-at-numeric-last-use-closes-map-and-control-owners',code=code))
            result.update(status='passed-shared-genuine-source-count-emission-and-independent-mapping',negatives=negatives,work=budget.used,originalModelQualified=False,SDKWorkers=0,carriedOriginalCursor=2804377390183)
            (output/'qualification.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(dict(status=result['status'],work=budget.used)));return result
        finally:
            primary=sys.exception();cleanup=None
            for close in reversed(owned):
                try:close()
                except BaseException as error:
                    if cleanup is None:cleanup=error
            if cleanup is not None:
                if primary is not None:raise primary from cleanup
                raise cleanup
    if diagnostic_schedule is None:
        return build(output,budget,consume)
    return build(output,budget,consume,diagnostic_schedule=diagnostic_schedule)


def diagnostic_join_main(output,*,stage_cut=False):
    prefix='cut-' if stage_cut else ''
    output.mkdir(exist_ok=False)
    for mode in ('direct','implicit'):
        connected_main(output/mode,diagnostic_schedule=prefix+mode,positive_only=True)
    direct=(output/'direct/fixture.program').read_bytes()
    assert len(direct)==(118319 if stage_cut else 108927) and direct==(output/'implicit/fixture.program').read_bytes()
    try:
        connected_main(output/'bypass',diagnostic_schedule=prefix+'bypass',positive_only=True)
    except Refusal as error:
        assert error.code=='export-incomplete' and 'requires mapped dominance' in str(error)
        assert not (output/'bypass/fixture.program').exists()
        result=dict(status='passed-stage-cut' if stage_cut else 'passed-diagnostic-join',bytes=len(direct),sha256=hashlib.sha256(direct).hexdigest(),
                    bypass=str(error),originalModelQualified=False)
        (output/'qualification.json').write_text(json.dumps(result,indent=2)+'\n')
        print(json.dumps(result))
    else:
        raise AssertionError('The bypass must not consume an unexecuted diagnostic')



def connected_worker_main(output,candidate,reused=None):
    """Run only the immutable source candidate through the fixed SDK worker."""
    output.mkdir(exist_ok=False);budget=Budget(2000000000);cases=[]
    expected='900686c664722a554e7f00bec6ddb0b991a7ab0cf8d3b949496861788ebd2578'
    tape,program_fact=budget.read(candidate/'fixture.program',expected,maximum_bytes=8*1024*1024)
    program=Program(candidate/'fixture.program',budget,8*1024*1024)
    try:
        maximum=total=squares=0
        for block in range(program.count('blocks')):
            budget.charge();count=program.row('blocks',block)[4]
            if count*count>2**64-1-squares:raise Refusal('export-capacity','Native startup phi-square count exceeds U64')
            maximum=max(maximum,count);total+=count;squares+=count*count
        startup_counts=dict(registers=program.count('registers'),roots=program.count('roots'),parameters=program.count('parameters'),instructions=program.count('instructions'),blocks=program.count('blocks'),maximumPhiEdgesPerBlock=maximum,phiEdges=total,sumSquaredPhiEdges=squares,meaning='fixed-SDK-unmetered-duplicate-validation-count-not-evaluation-work-or-time')
        assert total==program.count('phi_edges')
        roots=[program.row('roots',at)for at in range(program.count('roots'))];pairs=tuple((root[3],root[4])for root in roots if root[:2]==(1,6))
        assert pairs==((4,0),(5,2),(6,1),(7,1),(8,3),(9,3),(10,3))
    finally:program.close()
    (output/'startup-counts.json').write_text(json.dumps(startup_counts,indent=2)+'\n')
    admission_path=ROOT/'Products/CoreSpice/.verification/guarantee-completion-20261025/program-export/arena-admission-r1/admission-r14.json'
    admission_raw,admission_fact=budget.read(admission_path,'dbdc03827bdd1586d7a56b43febe627fbaa79646b98bdd4d92870ba5ada0c96d',maximum_bytes=65536)
    admission=json.loads(admission_raw);assert admission['point']['minimumExplicitArenaBytes']==668784 and admission['range']['minimumExplicitArenaBytes']==787864
    assert admission['program']['sha256']==expected
    allowance=[]
    for relative in('target-semantics/completion.json','forward-validity-r1/completion.json','original-primitives-attempt-r4/output/qualification.json'):
        path=admission_path.parents[1]/relative;unused,fact=budget.read(path,retain=False,maximum_bytes=4000000);allowance.append(fact)
    assert(startup_counts['registers'],startup_counts['roots'],startup_counts['parameters'],startup_counts['instructions'],startup_counts['blocks'],startup_counts['maximumPhiEdgesPerBlock'],startup_counts['phiEdges'],startup_counts['sumSquaredPhiEdges'])==(1055,1858,806,851,206,44,84,2024)
    arena_bytes=((1366312+1048576+16383)//16384)*16384;assert arena_bytes==2424832
    work_raw,work_fact=budget.read(admission_path.parent/'work-admission-r14.json','7325a34a7384e6b9087ab9c6390254c47d3e898ea81c76fb3a25d05b3b1f9374',maximum_bytes=65536)
    work_admission=json.loads(work_raw);maximum_work=work_admission['singlePerQueryOperationalWorkOffer']
    assert work_admission['program']['sha256']==expected and maximum_work==8374852 and work_admission['precisionBits']==192 and work_admission['arenaBytesUnchanged']==arena_bytes
    worker_source=ROOT/'Products/CoreSpice/.verification/guarantee-completion-20261025/native-family/worker-source';sys.path.insert(0,str(worker_source/'Tools/OSDIPrecisionVerification'))
    from verify_worker import Worker,setup
    from verify_range import RangeWorker
    worker=worker_source.parent/'numeric/osdi-precision-worker';worker_hash=hashlib.sha256(worker.read_bytes()).hexdigest();assert worker_hash=='8a3f8c831c761906df967092ffe338e8573d3d3635a70b469087755bf08e05fb'
    saved=[];saved_fact=None
    if reused is not None:
        raw,saved_fact=budget.read(reused,maximum_bytes=4000000);saved=json.loads(raw)
        assert len(saved)==2 and(saved[1]['case'],saved[1]['mode'],saved[1]['startup'],saved[1]['status'],saved[1]['flags'],saved[1]['work'],saved[1]['close'])==('missing','range',0,7,0,100000,0)
        assert(saved[0]['case'],saved[0]['mode'],saved[0]['startup'],saved[0]['status'],saved[0]['work'],saved[0]['close'],saved[0]['facts'])==('missing','point',0,0,91000,0,[])
        count_raw,reused_count_fact=budget.read(reused.parent/'startup-counts.json',maximum_bytes=65536)
        assert json.loads(count_raw)==startup_counts
        response=saved[0]['response'];assert all(a+b==1. for a,b in zip(response[0],response[1]))and all(a+b==0. for a,b in zip(response[3],response[4]))and all(value==0. for row in response[6:8]for value in row)
    mapping=[0,1,2,3,0,2,1,1,3,3,3]
    for label,value,expected_value,expected_status,expected_flags in(('missing',None,1.,0,0),('positive',2.,1.,0,0),('defined-nonfinite',0.,0.,0,0),('source-fatal',-1.,None,4,2)):
        facts=()if value is None else((0,1,struct.unpack('<Q',struct.pack('<d',value))[0]),)
        for mode in('point','range'):
            if saved and label=='missing'and mode=='point':
                cases.append(dict(saved[0],reused=True,reusedEvidence=saved_fact));continue
            child=Worker(worker,tape,arena=arena_bytes,work=maximum_work,precision=192,facts=facts,mapping=mapping)if mode=='point'else RangeWorker(worker,tape,arena=arena_bytes,work=maximum_work,precision=192,setup_bytes=setup(11,facts,mapping))
            observation=dict(case=label,mode=mode,facts=facts)
            try:
                observation['startup']=child.start();observation.update(status=child.control.status,flags=child.control.flags,detail=child.control.detail,work=child.control.work)
                (output/'last-observation.json').write_text(json.dumps(observation,indent=2)+'\n')
                if observation['startup']!=0:raise Refusal('sdk-startup-notification','Worker ended or refused before successful startup notification')
                values=[0.]*4;response=child.evaluate_vectors([values,values,values,values])if mode=='point'else child.box(values,values)
                observation.update(status=child.control.status,flags=child.control.flags,detail=child.control.detail,work=child.control.work,response=response);cases.append(observation)
                (output/'observations.json').write_text(json.dumps(cases,indent=2)+'\n')
                if expected_status:assert response==expected_status and child.control.flags==expected_flags,observation
                else:
                    assert isinstance(response,list)and child.control.flags==0,observation
                    if mode=='point':assert all(a+b==expected_value for a,b in zip(response[0],response[1]))and all(a+b==0. for a,b in zip(response[3],response[4]))and all(value==0. for row in response[6:8]for value in row),observation
                    else:assert all(a<=expected_value<=b for row in(0,2)for a,b in zip(response[row],response[row+1]))and all(a<=0.<=b for row in(4,6)for a,b in zip(response[row],response[row+1])),observation
            finally:
                primary=sys.exception();observation['close']=child.close()
                (output/'observations.json').write_text(json.dumps(cases if cases and cases[-1]is observation else[*cases,observation],indent=2)+'\n')
                if primary is None:assert observation['close']==0
    record=dict(status='passed-genuine-source-prior-status-root-SDK-behavior',program=program_fact,workerSHA256=worker_hash,mapping=mapping,cases=cases,startupCounts=startup_counts,
        work=budget.used,SDKWork=sum(case['work']for case in cases),newSDKWork=sum(case['work']for case in cases if not case.get('reused')),newWorkers=sum(not case.get('reused',False)for case in cases),reusedWorkers=sum(bool(case.get('reused'))for case in cases),arenaBytes=arena_bytes,startupAdmission=admission_fact,startupAdmissionMeaning='exact-r14-explicit-startup-not-runtime-MPFR-scratch-proof',operationalScratchAllowanceBytes=1048576,allowanceEvidence=allowance,completeMPFRMemoryProof=False,startupProcessWork='unreported',maximumSDKWork=maximum_work,workAdmission=work_fact,priorRefusedSDKWork=100000 if reused is not None else 0,precisionBits=192,
        independentMappingQualified=False,originalModelQualified=False,runtimeEquivalent=False,carriedOriginalCursor=2804377390183,localWorkSeparate=True)
    (output/'qualification.json').write_text(json.dumps(record,indent=2)+'\n');print(json.dumps(dict(status=record['status'],work=budget.used,SDKWork=record['SDKWork'])))


def connected_coverage_main(output,candidate):
    """Compare every fresh scheduled obligation with the saved candidate once."""
    from ProgramExport.TestOriginalPriorFixture import build
    output.mkdir(exist_ok=False);budget=Budget(2000000000)
    raw,fact=budget.read(candidate/'qualification.json',maximum_bytes=8000000);saved=json.loads(raw)
    def consume(stages):
        rows=saved['occurrenceRows'];contexts=[tuple(row[:3])for row in saved['controls']];coverage={context:set()for context in contexts}
        budget.charge(196608+128*len(rows)+512*len(contexts))
        for row in rows:
            budget.charge()
            if row[3]==0 and row[5]!=NONE and row[8]==row[7]:coverage[row[0],row[2],row[7]].add((row[4],row[5],row[1]))
        missing=[];counts=[]
        for context in contexts:
            number,target,parent=context;source=stages[number];nodes=source['adapter'].nodes;demands=source['inventory']['sourceDemands'];expected=0
            from bisect import bisect_left
            for block in source['inventory']['reachedBlocks']:
                for ordinal,value in enumerate(source['stage']['graph']['blocks'][block]['code']):
                    budget.charge()
                    if nodes[value]['op']in('constant','entry_cell','phi','cell_phi'):continue
                    expected+=1
                    if(block,ordinal,value)in coverage[context]:continue
                    position=bisect_left(demands,value);rewrite=source['adapter'].rewrites.get(value)
                    original=source['original']['nodes'][value]
                    missing.append(dict(context=context,block=block,ordinal=ordinal,source=value,original=dict(op=original['op'],type=original['type'],args=repr(original['args'])),adapter=dict(op=nodes[value]['op'],type=nodes[value]['type'],args=repr(nodes[value]['args'])),sourceDemand=position<len(demands)and demands[position]==value,rewrite=rewrite))
            counts.append(dict(context=context,expectedScheduledNonleaf=expected,observedScheduled=len(coverage[context])))
        record=dict(status='complete-bounded-fresh-scheduled-coverage-difference',candidate=fact,contexts=counts,missing=missing,work=budget.used,SDKWorkers=0,originalModelQualified=False)
        (output/'facts.json').write_text(json.dumps(record,indent=2,default=repr)+'\n');print(json.dumps(dict(status=record['status'],missing=len(missing),work=budget.used)));return record
    return build(output,budget,consume)


def source_map_main(output):
    """Qualify the producer's file-owner connection and source-borrow lifetime."""
    from types import SimpleNamespace
    from ProgramExport.SourceMap import SourceMap
    from ProgramExport.FileIndex import FileIndex
    from SourceAD.SourceRecordCodec import source_digest
    output.mkdir(exist_ok=False);budget=Budget(100000000);checks=[];owners=[]
    graph,claim,public,inputs=source_case('allocation-preserve',budget)
    seeds=[public[0]['value'],len(graph['nodes'])-1]
    def children(node):
        if node['op']=='move':return(node['args'][0],)
        return()
    def construct(work=budget,managed=1048576):
        return SourceMap(graph,claim,work,managed,0,directory=output,seeds=seeds,children=children,
            validity_roots=lambda needed:(seeds[0],),validity_children=children)
    owner=construct();owners.append(owner)
    assert owner.bytes==172032 and owner.storage_offer==31*len(graph['nodes'])+4*sum(row.activity.bit_count()for row in claim.nodes)+128
    assert owner.graph is graph and owner.claim is claim
    assert owner.needed[seeds[0]]==3 and owner.needed_view[seeds[0]]==1
    assert [row['source']for row in owner]==list(range(len(graph['nodes'])))
    for at,node in enumerate(graph['nodes']):
        expected=at in seeds;row=owner[at]
        assert row['source']==at and row['sourceSHA256']==source_digest(node,budget)
        assert row['needed']==expected and row['activity']==claim.nodes[at].activity and row['primal']==NONE
        assert row['derivatives']==({str(col):NONE for col in range(11)if claim.nodes[at].activity&(1<<col)}if expected and node['type']in('double','int','unsigned int','bool','_Bool','string')else{})
    numeric=seeds[0];owner.primal_view[numeric]=42;owner.tangent_view[numeric,0]=43;owner.instructions(numeric,2,7);owner.read_failure(numeric,6)
    owner.validity[numeric]=44;owner.validity_end[numeric]=8
    assert owner[numeric]['primal']==42 and owner[numeric]['derivatives']['0']==43 and owner[numeric]['instructions']==(2,7)and owner[numeric]['readFailureInstruction']==6
    assert owner[numeric]['validity']==44 and owner[numeric]['validityInstructions']==(7,8)
    checks.append('all-source-provenance-and-demand-primal-tangent-span-equality')
    peers=[construct(),construct()];owners.extend(peers)
    assert len({entry.indices.fd for entry in owners})==3
    checked_close=FileIndex.close;retained=[]
    def close_retained(index):
        match=next(entry for entry in owners if entry.indices is index)
        assert match.graph is graph and match.claim is claim;retained.append(index.fd)
        return checked_close(index)
    with patch.object(FileIndex,'close',close_retained):
        for entry in owners:entry.close();entry.close()
    assert len(retained)==3 and all(entry.graph is None and entry.claim is None and entry.indices is None and entry.index_io['fdCloses']==1 for entry in owners)
    checks.append('three-distinct-FDs-retain-source-through-backend-close-and-release-once')
    failed=construct();backend=failed.indices;fd=backend.fd;original_fstat=os.fstat
    def fail_metadata(value):
        if value==fd:raise OSError('injected source map close metadata failure')
        return original_fstat(value)
    with patch('ProgramExport.FileIndex.os.fstat',fail_metadata):assert refused(failed.close)=='export-index-io'
    assert failed.graph is None and failed.claim is None and failed.indices is None and backend.closed and backend.metrics['fdCloses']==1
    checks.append('close-failure-releases-borrow-and-FD-with-typed-error')
    cancelled=[False];cancel_budget=Budget(10000000,lambda:cancelled[0]);created=[];original_write=FileIndex._write
    def cancel_after_write(index,raw,offset,prepaid=False):
        original_write(index,raw,offset,prepaid);created.append(index);cancelled[0]=True
    with patch.object(FileIndex,'_write',cancel_after_write):assert refused(lambda:construct(cancel_budget))=='cancelled'
    assert len(created)==1 and created[0].closed and created[0].metrics['fdCloses']==1 and cancel_budget.used>0
    checks.append('constructor-cancellation-closes-partial-FD-without-work-refund')
    with patch('ProgramExport.FileIndex.tempfile.mkstemp',side_effect=AssertionError('capacity must precede FD creation')):assert refused(lambda:construct(managed=172031))=='export-capacity'
    checks.append('managed-admission-before-FD-allocation')
    primary=Refusal('source-primary','Primary lowering failure');cleanup=Refusal('source-cleanup','Secondary owner close failure')
    def throw_primary():raise primary
    def throw_cleanup():raise cleanup
    lower=SimpleNamespace(_lower=throw_primary,mapping=SimpleNamespace(close=throw_cleanup),graph=graph,claim=claim,public=public,inputs=inputs)
    try:StageLowering.lower(lower)
    except Refusal as error:assert error is primary and error.__cause__ is cleanup
    else:raise AssertionError('Lowering failure was hidden')
    assert lower.graph is lower.claim is lower.public is lower.inputs is None
    checks.append('lowering-primary-error-survives-secondary-cleanup-failure')
    record=dict(status='passed-source-map-file-owner-connection',checks=checks,work=budget.used,cancelledWork=cancel_budget.used,
        maps=[dict(managedOfferBytes=entry.bytes,storageOfferBytes=entry.storage_offer,io=entry.index_io)for entry in owners],originalExportQualified=False)
    (output/'qualification.json').write_text(json.dumps(record,indent=2)+'\n');print(json.dumps(dict(status=record['status'],work=budget.used,cancelledWork=cancel_budget.used)))


def dispatch_cli():
    if len(sys.argv)>2 and sys.argv[2]=='connected-coverage':connected_coverage_main(Path(sys.argv[1]),Path(sys.argv[3]))
    elif len(sys.argv)>2 and sys.argv[2]=='connected-worker':connected_worker_main(Path(sys.argv[1]),Path(sys.argv[3]),Path(sys.argv[4])if len(sys.argv)>4 else None)
    elif len(sys.argv)>2 and sys.argv[2]=='connected-lifecycle':connected_main(Path(sys.argv[1]),lifecycle_only=True)
    elif len(sys.argv)>2 and sys.argv[2]=='stage-cut':diagnostic_join_main(Path(sys.argv[1]),stage_cut=True)
    elif len(sys.argv)>2 and sys.argv[2]=='diagnostic-join':diagnostic_join_main(Path(sys.argv[1]))
    elif len(sys.argv)>2 and sys.argv[2]=='connected':connected_main(Path(sys.argv[1]))
    elif len(sys.argv)>2 and sys.argv[2]=='status':status_main(Path(sys.argv[1]))
    elif len(sys.argv)>2 and sys.argv[2]=='phi-edge-red':phi_occurrence_main(Path(sys.argv[1]),incoming_guard='red')
    elif len(sys.argv)>2 and sys.argv[2]=='phi-edge-guard':phi_occurrence_main(Path(sys.argv[1]),incoming_guard='true')
    elif len(sys.argv)>2 and sys.argv[2]=='phi-edge-uninit':phi_occurrence_main(Path(sys.argv[1]),incoming_guard='uninit')
    elif len(sys.argv)>2 and sys.argv[2]=='phi-none':phi_occurrence_main(Path(sys.argv[1]),initial_none=True)
    elif len(sys.argv)>2 and sys.argv[2]=='phi-check':phi_occurrence_main(Path(sys.argv[1]),saved_runtime=Path(sys.argv[3]))
    elif len(sys.argv)>2 and sys.argv[2]=='phi-recheck':phi_occurrence_main(Path(sys.argv[1]),Path(sys.argv[3]))
    elif len(sys.argv)>2 and sys.argv[2]=='phi-occurrence':phi_occurrence_main(Path(sys.argv[1]))
    elif len(sys.argv)>2 and sys.argv[2]=='leaf-red':guarded_occurrence_main(Path(sys.argv[1]),True,'red')
    elif len(sys.argv)>2 and sys.argv[2]=='leaf-green':guarded_occurrence_main(Path(sys.argv[1]),True,'green')
    elif len(sys.argv)>2 and sys.argv[2]=='lazy-occurrence':guarded_occurrence_main(Path(sys.argv[1]),True)
    elif len(sys.argv)>2 and sys.argv[2]=='guard-occurrence':guarded_occurrence_main(Path(sys.argv[1]))
    elif len(sys.argv)>2 and sys.argv[2]=='occurrence-check':occurrence_main(Path(sys.argv[1]),Path(sys.argv[3]))
    elif len(sys.argv)>2 and sys.argv[2]=='occurrence':occurrence_main(Path(sys.argv[1]))
    elif len(sys.argv)>2 and sys.argv[2]=='source-map':source_map_main(Path(sys.argv[1]))
    elif len(sys.argv)>2 and sys.argv[2]=='branch':branch_main(Path(sys.argv[1]))
    elif len(sys.argv)>2 and sys.argv[2]=='literal-equality':literal_equality_main(Path(sys.argv[1]))
    elif len(sys.argv)>2 and sys.argv[2]=='u32':unsigned_literal_main(Path(sys.argv[1]))
    elif len(sys.argv)>2 and sys.argv[2]=='roots':
        output=Path(sys.argv[1]);output.mkdir(exist_ok=False);budget=Budget(2000000000);result=checked_root_fixture(output,budget)
        (output/'qualification.json').write_text(json.dumps(dict(status='passed-required-source-root-binding-and-capacity',result=result,work=budget.used),indent=2)+'\n');print(json.dumps(dict(status='passed-required-source-root-binding-and-capacity',work=budget.used)))
    elif len(sys.argv)>2 and sys.argv[2]=='allocation':allocation_main(Path(sys.argv[1]))
    elif len(sys.argv)>2:primitive_main(Path(sys.argv[1]),sys.argv[2]=='entry')
    else:main(Path(sys.argv[1]))


if __name__=='__main__':
    destination=Path(sys.argv[1]);already_exists=destination.exists()
    try:dispatch_cli()
    except BaseException as error:
        measured=[];seen=set();trace=error.__traceback__
        while trace is not None:
            work=trace.tb_frame.f_locals.get('budget')
            if isinstance(work,Budget)and id(work)not in seen:
                seen.add(id(work));measured.append(dict(used=work.used,maximum=work.maximum_work))
            trace=trace.tb_next
        if not already_exists and destination.is_dir():
            (destination/'partial-failure.json').write_text(json.dumps(dict(status='failed-not-qualified',budgets=measured,originalCursorChanged=False,errorType=type(error).__name__),indent=2)+'\n')
        raise
