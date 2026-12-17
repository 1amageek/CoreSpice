"""Task-local carried-work supervisor; sampled RSS is not a hard allocation bound."""
import argparse,json,os,resource,shutil,signal,subprocess,sys,tempfile,time,traceback
from pathlib import Path
sys.path.insert(0,'@WORKSPACE@/tools/OfficialBSIM4Provider/SourcePrecision')
# This task uses the same already-frozen Budget implementation.
from Budget import Budget,Refusal

STAGE=Path(__file__).resolve().parent

def require(value,detail):
    if not value:raise Refusal('input',detail)

def process_anchor(pid,budget,timeout=2):
    """Observe the exact live group leader incarnation before any signal."""
    observed=subprocess.run(['/bin/ps','-p',str(pid),'-o','pid=,pgid=,uid=,state=,lstart=,comm='],capture_output=True,timeout=timeout)
    require(len(observed.stdout)<=8192 and len(observed.stderr)<=8192,'Bounded leader anchor observation')
    budget.charge(3*(len(observed.stdout)+len(observed.stderr))+1)
    require(observed.returncode in(0,1),'Leader anchor observation succeeded or process is gone')
    rows=observed.stdout.decode('utf-8').splitlines()
    if not rows:return None
    require(len(rows)==1,'One exact leader anchor')
    fields=rows[0].split(None,9);require(len(fields)==10,'Complete leader PID/group/UID/start/executable anchor')
    if fields[3].startswith('Z'):return None
    return dict(pid=int(fields[0]),pgid=int(fields[1]),uid=int(fields[2]),start=' '.join(fields[4:9]),executable=fields[9])


def attempt_owned_signal(pgid,anchor,sig,budget,events,started):
    """Keep signal errors as evidence and refuse uncertain process ownership."""
    event=dict(signal=int(sig),seconds=time.monotonic()-started,attempted=False)
    events.append(event)
    try:
        current=process_anchor(pgid,budget)
        if anchor is None or current!=anchor or anchor['pid']!=pgid or anchor['pgid']!=pgid or anchor['uid']!=os.getuid():
            event.update(status='refused-unconfirmed-incarnation',observedAnchor=current);return False
        event['attempted']=True
        os.killpg(pgid,sig);event['status']='sent';return True
    except BaseException as error:
        event.update(status='signal-failed'if event['attempted']else'anchor-observation-failed',error=type(error).__name__,errno=getattr(error,'errno',None),detail=str(error)[:512]);return False


def main():
    p=argparse.ArgumentParser();p.add_argument('--admission',type=Path,required=True);p.add_argument('--sha256',required=True);a=p.parse_args();bootstrap=Budget(196609);raw,fact=bootstrap.read(a.admission,a.sha256,maximum_bytes=65536);admission=json.loads(raw);work=admission['work'];budget=Budget(work['supervisorAllowance']);budget.charge(bootstrap.used);unused,supervisor_fact=budget.read(Path(__file__).resolve(),retain=False,maximum_bytes=65536);require(admission['schema']=='task-local-full-binding-supervisor-v1','Admission schema');work=admission['work'];carry=work['carriedCursor'];maximum=work['maximumWork'];prior_gap=work['priorConservativeGap'];inner_maximum=maximum-work['supervisorAllowance'];require(0<=prior_gap<=carry<inner_maximum<maximum,'Disjoint inner and supervisor allowances');require(sys.platform=='darwin','wait4 RSS byte units are pinned to Darwin');command=admission['command'];require(type(command)is list and command and all(type(x)is str for x in command),'Structured argv');worker_profile=admission['invocationProfile'];require(command.count('--profile')==command.count('--profile-sha256')==1 and command[command.index('--profile')+1]==worker_profile['path']and command[command.index('--profile-sha256')+1]==worker_profile['sha256'],'Exact admitted worker-profile argv');worker_raw,worker_fact=budget.read(Path(worker_profile['path']),worker_profile['sha256'],maximum_bytes=65536);budget.charge(len(worker_raw));require(worker_fact==worker_profile,'Exact admitted worker profile fact');worker_config=json.loads(worker_raw);require(worker_config['carriedWork']==carry and worker_config['maximumWork']==inner_maximum,'Worker profile uses the admitted carried counter and separate allowance');prefix=Path(admission['prefix']).resolve();inner_work=Path(work['innerWorkFile']).resolve();require(prefix.is_relative_to(STAGE)and inner_work.is_relative_to(STAGE),'Task-local output ownership');require(not inner_work.exists(),'No stale inner work authority');require(0<admission['timeoutSeconds']==admission['selectedMaximumWallSeconds'] and admission['sampleSeconds']==0.2,'Bounded wall and sampling profile');require(admission['rssStopBytes']>0 and admission['diskFloorBytes']==admission['selectedDiskFloorBytes']and admission['diskFloorBytes']>=5368709120,'Explicit RSS and disk policy');prefix.parent.mkdir(parents=True,exist_ok=True)
    require(Path(command[0]).resolve()==Path(sys.executable).resolve(),'Worker and supervisor use the same pinned interpreter executable');unused,interpreter_fact=budget.read(Path(sys.executable).resolve(),retain=False,maximum_bytes=1048576)
    supervisor_anchor=process_anchor(os.getpid(),budget);require(supervisor_anchor is not None and supervisor_anchor['uid']==os.getuid(),'Exact already-running supervisor interpreter');expected_executable=supervisor_anchor['executable'];unused,running_interpreter_fact=budget.read(Path(expected_executable).resolve(),retain=False,maximum_bytes=1048576)
    for suffix in('.stdout','.stderr','.samples.jsonl','.json'):require(not Path(str(prefix)+suffix).exists(),'New output prefix')
    budget.charge(4000000);final_budget=Budget(3700000);cleanup_budget=Budget(300000)
    started=time.monotonic();cpu=resource.getrusage(resource.RUSAGE_SELF);child=None;pgid=None;usage=None;code=None;reason=None;sample_count=0;sample_peak=0;sample_seconds=0.0;last_cursor=carry;live=[];work_fact=None;inner_saved=None;events=[];anchor=None;secondary=[];primary_failure=None;cleanup_attempted=False;startup_observations=0;startup_last_anchor=None;startup_seconds=0.0
    def sample(paid=budget):
        nonlocal sample_count,sample_peak,sample_seconds,live
        before=time.monotonic()
        with tempfile.TemporaryFile(dir=prefix.parent)as output,tempfile.TemporaryFile(dir=prefix.parent)as error:
            monitor=subprocess.run(['/bin/ps','-g',str(pgid),'-o','pid=,pgid=,rss=,state='],stdout=output,stderr=error,timeout=2)
            size=output.tell();require(size<=65536,'Bounded owned-group ps output');paid.charge(size*3+1);output.seek(0);text=output.read().decode('ascii');rows=[]
            for line in text.splitlines():
                paid.charge();fields=line.split();require(len(fields)==4,'Owned-group ps row');pid,group,kib=map(int,fields[:3]);require(pid>0 and kib>=0,'Finite owned process fields')
                if group==pgid and not fields[3].startswith('Z'):rows.append(dict(pid=pid,rssBytes=kib*1024))
            require(monitor.returncode in(0,1),'ps monitor succeeded or group is gone')
        live=rows;rss=sum(row['rssBytes']for row in rows);free=shutil.disk_usage(prefix.parent).free;sample_count+=1;sample_peak=max(sample_peak,rss);record=dict(seconds=time.monotonic()-started,group=pgid,livePIDs=[row['pid']for row in rows],rssBytes=rss,freeBytes=free);encoded=json.dumps(record,separators=(',',':'))+'\n';paid.charge(3*len(encoded));samples.write(encoded);samples.flush();sample_seconds+=time.monotonic()-before;return rss,free
    def reap():
        nonlocal code,usage
        if code is None:
            pid,status,observed=os.wait4(child.pid,os.WNOHANG)
            if pid:code=os.waitstatus_to_exitcode(status);usage=observed;child.returncode=code
    def stop_owned():
        nonlocal live,cleanup_attempted
        if child is None or cleanup_attempted:return
        cleanup_attempted=True
        for sig,grace in((signal.SIGINT,1.0),(signal.SIGTERM,0.5),(signal.SIGKILL,1.0)):
            try:
                reap();sample(cleanup_budget)
                if code is not None:
                    if live:secondary.append(dict(operation='cleanup',error='UnconfirmedOwnership',detail='Leader was reaped while group remained; no signal permitted'))
                    return
                if not attempt_owned_signal(pgid,anchor,sig,cleanup_budget,events,started):return
                end=time.monotonic()+grace
                while time.monotonic()<end:
                    reap();sample(cleanup_budget)
                    if code is not None and not live:return
                    time.sleep(0.2)
            except BaseException as error:
                secondary.append(dict(operation='cleanup',error=type(error).__name__,detail=str(error)[:512]));return
        try:reap()
        except BaseException as error:secondary.append(dict(operation='final-reap',error=type(error).__name__,detail=str(error)[:512]))
    def interrupted(unused_signal,unused_frame):raise KeyboardInterrupt()
    signal.signal(signal.SIGTERM,interrupted)
    with Path(str(prefix)+'.stdout').open('xb')as output,Path(str(prefix)+'.stderr').open('xb')as error,Path(str(prefix)+'.samples.jsonl').open('x')as samples:
        try:
            require(shutil.disk_usage(prefix.parent).free>=admission['diskFloorBytes'],'Disk floor before launch');child=subprocess.Popen(command,cwd=admission['cwd'],stdout=output,stderr=error,start_new_session=True);pgid=child.pid
            launch_started=time.monotonic();startup_deadline=min(launch_started+2,started+admission['timeoutSeconds'])
            while anchor is None and code is None:
                reap()
                if code is not None:break
                remaining=startup_deadline-time.monotonic()
                if remaining<=0:break
                try:startup_last_anchor=process_anchor(pgid,budget,timeout=min(2,remaining));startup_observations+=1
                except subprocess.TimeoutExpired:break
                if startup_last_anchor is not None and startup_last_anchor['pid']==pgid and startup_last_anchor['pgid']==pgid and startup_last_anchor['uid']==os.getuid()and startup_last_anchor['executable']==expected_executable:anchor=startup_last_anchor;break
                time.sleep(min(0.01,max(0,startup_deadline-time.monotonic())))
            startup_seconds=time.monotonic()-launch_started
            if time.monotonic()-started>=admission['timeoutSeconds']:reason='timeout'
            if anchor is None and code is None and reason is None:
                reap()
                require(code is not None,'Stable pinned interpreter anchor before bounded startup deadline')
            next_sample=started+0.2
            while code is None and reason is None:
                reap()
                if code is not None:break
                now=time.monotonic()
                if now-started>=admission['timeoutSeconds']:reason='timeout';break
                if now>=next_sample:
                    rss,free=sample();next_sample=time.monotonic()+0.2
                    if rss>admission['rssStopBytes']:reason='sampled-rss-stop';break
                    if free<admission['diskFloorBytes']:reason='disk-floor-stop';break
                time.sleep(0.01)
            if reason is not None:stop_owned()
            else:
                sample()
                if live:reason='owned-group-remained';stop_owned()
            if code!=0 and reason is None:reason='inner-nonzero'
            if usage is not None and usage.ru_maxrss>admission['rssStopBytes']and reason is None:reason='exact-child-peak-exceeded'
        except BaseException as failure:
            reason=reason or'supervisor-'+type(failure).__name__;primary_failure=dict(error=type(failure).__name__,detail=str(failure)[:2048],traceback=traceback.format_exc(limit=8)[-8192:]);stop_owned()
        finally:
            if child is not None and code is None:reason=reason or'cleanup-unreaped';stop_owned()
            if child is not None:
                observed_group=False
                try:
                    # Waiting targets only this unreaped child. Never retry a refused signal.
                    deadline=time.monotonic()+1.0
                    for _ in range(100):
                        if code is not None:break
                        cleanup_budget.charge()
                        reap()
                        remaining=deadline-time.monotonic()
                        if code is not None or remaining<=0:break
                        time.sleep(min(0.01,remaining))
                    if code is None:
                        cleanup_budget.charge()
                        reap()
                    sample(cleanup_budget)
                    observed_group=True
                except BaseException as error:
                    reason=reason or 'final-observation-failed'
                    secondary.append(dict(operation='final-observation',error=type(error).__name__,detail=str(error)[:512]))
    cleanup_confirmed=(child is not None and observed_group and code is not None and not live
        and all(event.get('status')=='sent' for event in events))
    if not cleanup_confirmed:reason=reason or 'cleanup-unconfirmed'
    # Finalization was prepaid before launch, independently of monitor exhaustion.
    try:
        raw,unused=final_budget.read(Path(str(prefix)+'.stdout'),maximum_bytes=1048576)
        for line in raw.splitlines():
            final_budget.charge();require(len(line)<=65536,'Bounded phase log inspection')
            try:phase=json.loads(line)
            except (ValueError,UnicodeError):continue
            if type(phase)is dict and type(phase.get('stage'))is str and type(phase.get('work'))is int and carry<=phase['work']<=inner_maximum:last_cursor=max(last_cursor,phase['work'])
        raw=None
    except BaseException as error:
        reason=reason or'phase-log-inspection-failed';secondary.append(dict(operation='phase-log-inspection',error=type(error).__name__,detail=str(error)[:512]))
    if inner_work.exists():
        try:
            raw,work_fact=final_budget.read(inner_work,maximum_bytes=65536);saved=json.loads(raw);require(type(saved)is dict and set(saved)=={'status','cumulativeWork','maximumWork'}and saved['maximumWork']==inner_maximum and type(saved['cumulativeWork'])is int and last_cursor<=saved['cumulativeWork']<=inner_maximum,'Saved work belongs to this admitted invocation');inner_saved=saved['cumulativeWork'];reason=reason or(None if saved['status']=='passed' else 'inner-work-not-passed')
        except (Refusal,ValueError,UnicodeError,OSError)as error:
            reason=reason or'invalid-inner-work';secondary.append(dict(operation='inner-work-read',error=type(error).__name__,detail=str(error)[:512]))
    if inner_saved is None:reason=reason or'missing-inner-work'
    if live:reason=reason or'owned-group-not-closed'
    final_budget.charge(32768);known=inner_saved if inner_saved is not None else last_cursor;charged=known+budget.used if inner_saved is not None else maximum;measured_lower=known-prior_gap+budget.used;gap=charged-measured_lower;end_cpu=resource.getrusage(resource.RUSAGE_SELF)
    receipt=dict(supervisor=supervisor_fact,interpreter=dict(executable=interpreter_fact,runningExecutable=running_interpreter_fact,version=sys.version,implementation=sys.implementation.name),status='passed'if reason is None and code==0 else'failed',reason=reason,admission=fact,command=command,cwd=admission['cwd'],ownedPGID=pgid,ownedAnchor=anchor,startupExpectedExecutable=expected_executable,startupObservations=startup_observations,startupLastAnchor=startup_last_anchor,startupSeconds=startup_seconds,primaryFailure=primary_failure,secondaryFailures=secondary,cleanupConfirmed=cleanup_confirmed,exitCode=code,seconds=time.monotonic()-started,timeoutSeconds=admission['timeoutSeconds'],sampleSeconds=0.2,sampleCount=sample_count,sampledGroupPeakRSSBytes=sample_peak,exactChildPeakRSSBytes=None if usage is None else usage.ru_maxrss,rssStopBytes=admission['rssStopBytes'],rssSemantics='Sampling may transiently overshoot. Kernel wait4 child peak is checked separately; concurrent aggregate group peak is only sampled.',diskFloorBytes=admission['diskFloorBytes'],monitorSeconds=sample_seconds,supervisorCPUSeconds=(end_cpu.ru_utime+end_cpu.ru_stime)-(cpu.ru_utime+cpu.ru_stime),finalOwnedLivePIDs=[row['pid']for row in live],cleanupSignals=events,innerWork=work_fact,lastObservedInnerCursor=last_cursor,savedInnerCursor=inner_saved,unknownInnerExtraUpperBound=None if inner_saved is not None else inner_maximum-last_cursor,supervisorChargedWork=budget.used,finalizationPrepaidWork=4000000,finalizationActualWork=final_budget.used+cleanup_budget.used,cleanupObservedWork=cleanup_budget.used,accountingCursor=charged,actualMeasuredWorkLowerBound=measured_lower,conservativeGap=gap,maximumWork=maximum)
    encoded=json.dumps(receipt,indent=2)+'\n';require(len(encoded)<=32768,'Reserved final receipt');Path(str(prefix)+'.json').write_text(encoded);print(json.dumps(receipt));return 0 if receipt['status']=='passed'else 1

if __name__=='__main__':raise SystemExit(main())
