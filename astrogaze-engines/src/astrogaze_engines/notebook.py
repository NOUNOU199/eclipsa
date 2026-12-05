"""Build and execute the scientific validation notebook using actual production modules."""
from pathlib import Path
import os
import sys
import asyncio
import time
import traceback
import nbformat
from nbclient import NotebookClient
from jupyter_client import KernelManager

PROJECT=Path(__file__).resolve().parents[2]


def build_notebook():
    sections=[
        ('Validated request and provenance',"from pathlib import Path\nimport json,sys\nfrom astrogaze_engines.demo import make_demo, services, run_demo\nfrom astrogaze_engines.contracts import *\nscenario=make_demo()\nrequest=PlanRequest.model_validate_json(scenario.request.model_dump_json())\nprint(scenario.label)\nprint(sys.executable)\nprint('UTC sessions:',[(w.start_utc.isoformat(),w.end_utc.isoformat()) for w in request.available_windows])\nprint('Target categories and techniques:',[(t.target.name,t.target.category.value) for t in request.targets],request.observer.technique.value)"),
        ('Geography: full journeys and constraints',"engine=services(scenario)\ngeo=engine.geography.candidates(request)\nfor option in geo.sites:\n    print(option.site.id,option.feasible,option.hard_failures,'ready',option.ready_utc,'latest finish',option.latest_finish_utc,'route',option.site.route.model_dump())"),
        ('Astronomy and skyline validation',"astronomy=[]\nfor option in geo.sites:\n    if not option.feasible: continue\n    for target in request.targets:\n        result=engine.astronomy.calculate(option.site,target.target,option.available_windows[0],request.equipment,request.created_at_utc)\n        astronomy.append(result)\n        print(option.site.id,target.target.id,result.capability,'usable',[(w.start_utc.isoformat(),w.end_utc.isoformat()) for w in result.visibility_windows])\n        print('rise/set/transit within interval:',result.rise_utc,result.set_utc,result.transit_utc,'horizon:',result.horizon_assessment)"),
        ('Per-site scheduling and model rules',"conditions=engine.planner.conditions.assess(scenario.weather[0])\nassert conditions.method=='RULE_BASED'\nassert conditions.rule_version=='1.0.0'\nprint('Actual existing Model 2 response:',conditions.model_dump_json(indent=2))\nbest,none=run_demo()\nfor plan in [best.selected,*best.alternatives]:\n    print(plan.geography.site.id,plan.eligible,plan.hard_failures)\n    if plan.schedule:\n        print('Slots:',[(s.target_id,s.start_utc.isoformat(),s.end_utc.isoformat()) for s in plan.schedule.slots])\n        print('Missed:',plan.schedule.missed_targets)"),
        ('Ranking, boundaries, no feasible option, deterministic replay',"assert best.selected.geography.site.id=='nearer_open'\nassert none.selected is None\nfor plan in [best.selected,*best.alternatives]:\n    if not plan.schedule: continue\n    for left,right in zip(plan.schedule.slots,plan.schedule.slots[1:]):\n        assert left.end_utc<=right.transition_start_utc\n    for slot in plan.schedule.slots:\n        assert slot.on_target_minutes>=next(t.duration_minutes for t in request.targets if t.target.id==slot.target_id)\nassert engine.recommend(request).model_dump_json()==best.model_dump_json()\nBestObservationPlan.model_validate_json(best.model_dump_json())\nprint('Winner components',best.selected.component_scores)\nprint('Explanations:',*best.selected.explanations,sep='\\n')\nprint('Blocked case:',none.explanations)"),
        ('Independent astronomical reference',"from astrogaze_engines.validation import run_reference_validation\nreference=run_reference_validation()\nassert len(reference['cases'])==16\nprint('Actual maximum angular discrepancy:',reference['maximum_angular_error_arcsec'],'arcsec')\nprint('Rise/set differences:',reference['rise_set_error_seconds'],'seconds')\nprint('These limited tests do not establish scientific accuracy for all use cases.')"),
        ('Preservation and export checks',"from astrogaze_engines.preservation import verify\nresult=verify()\nassert result['verified_unchanged']\nprint(result)\nprint('The actual four modules, model rules, independent references and JSON exports executed successfully. No model training occurred.')"),
    ]
    nb=nbformat.v4.new_notebook()
    nb.metadata['kernelspec']={'name':'python3','display_name':'AstroGaze isolated Python','language':'python'}
    nb.cells=[nbformat.v4.new_markdown_cell('# AstroGaze engine validation\n\nAll site, route, access and environmental inputs below are **SYNTHETIC DEMO DATA**. Target coordinates are cached real OpenNGC records. The notebook calls actual package services and contains no duplicate algorithms. Independent references use Skyfield/JPL DE421 offline.')]
    for heading,code in sections:
        nb.cells.extend([nbformat.v4.new_markdown_cell('## '+heading),nbformat.v4.new_code_cell(code)])
    destination=PROJECT/'notebooks/01_engine_validation.ipynb'
    destination.parent.mkdir(exist_ok=True)
    nbformat.write(nb,destination)
    return nb,destination,len(sections)


def execute_inprocess(nb,destination):
    """Execute actual Jupyter messages in the sandbox; no sockets, ACL edits or elevation."""
    from ipykernel.inprocess.manager import InProcessKernelManager
    from ipykernel.inprocess.ipkernel import InProcessInteractiveShell
    from traitlets.config import Config
    runtime=PROJECT/'cache/ipython'
    runtime.mkdir(parents=True,exist_ok=True)
    os.environ['IPYTHONDIR']=str(runtime)
    InProcessInteractiveShell.clear_instance()
    manager=InProcessKernelManager(config=Config({'HistoryManager':{'hist_file':':memory:'}}))
    manager.start_kernel()
    client=manager.client()
    client.start_channels()
    try:
        for cell in nb.cells:
            if cell.cell_type!='code': continue
            cell.outputs=[]
            msg_id=client.execute(cell.source,store_history=True)
            reply=client.get_shell_msg(timeout=600)
            manager.kernel.stdout.flush()
            manager.kernel.stderr.flush()
            cell.execution_count=reply['content'].get('execution_count')
            while True:
                message=client.get_iopub_msg(timeout=600)
                parent=message.get('parent_header',{}).get('msg_id')
                # ipykernel's serial in-process OutStream emits parentless stream messages.
                if parent!=msg_id and not (parent is None and message['msg_type']=='stream'): continue
                kind=message['msg_type']; content=message['content']
                if kind=='status' and content.get('execution_state')=='idle': break
                if kind=='stream': cell.outputs.append(nbformat.v4.new_output('stream',name=content['name'],text=content['text']))
                elif kind in {'display_data','execute_result'}:
                    args={'data':content['data'],'metadata':content.get('metadata',{})}
                    if kind=='execute_result': args['execution_count']=content['execution_count']
                    cell.outputs.append(nbformat.v4.new_output(kind,**args))
                elif kind=='error':
                    cell.outputs.append(nbformat.v4.new_output('error',ename=content['ename'],evalue=content['evalue'],traceback=content['traceback']))
            nbformat.write(nb,destination)
            if reply['content']['status']!='ok':
                raise RuntimeError(f"Notebook cell failed: {reply['content'].get('ename')}: {reply['content'].get('evalue')}")
    finally:
        nbformat.write(nb,destination)
        client.stop_channels()
        # Gracefully finish the auxiliary loop before stopping its IOPub thread.
        # This avoids ipykernel 7's pending background-GC task warning at shutdown.
        async def finish_background_tasks():
            tasks=[task for task in asyncio.all_tasks() if task is not asyncio.current_task()]
            for task in tasks: task.cancel()
            if tasks: await asyncio.gather(*tasks,return_exceptions=True)
        future=asyncio.run_coroutine_threadsafe(finish_background_tasks(),manager.kernel.iopub_thread.io_loop.asyncio_loop)
        future.result(timeout=10)
        manager.shutdown_kernel()


def run_notebook(mode='inprocess'):
    nb,destination,count=build_notebook()
    nb.metadata['execution_method']='Jupyter in-process kernel' if mode=='inprocess' else 'nbclient external kernel'
    status={'status':'BLOCKED','execution_method':nb.metadata['execution_method'],'error':None}
    started=time.perf_counter()
    try:
        if mode=='inprocess':
            execute_inprocess(nb,destination)
        else:
            manager=KernelManager(kernel_name='python3')
            manager.kernel_spec.argv=[sys.executable,'-m','ipykernel_launcher','-f','{connection_file}']
            client=NotebookClient(nb,timeout=600,km=manager,resources={'metadata':{'path':str(PROJECT)}})
            try: client.execute()
            finally: nbformat.write(nb,destination)
        cells=[c for c in nb.cells if c.cell_type=='code']
        if not all(c.execution_count is not None and c.outputs and not any(o.output_type=='error' for o in c.outputs) for c in cells):
            raise RuntimeError('Notebook output/execution verification failed')
        status.update(status='IMPLEMENTED_AND_TESTED',code_cells=len(cells),execution_counts=[c.execution_count for c in cells],output_counts=[len(c.outputs) for c in cells])
    except Exception as error:
        status.update(error=str(error),traceback=traceback.format_exc())
        raise
    finally:
        status['duration_seconds']=time.perf_counter()-started
        from .scenario import write_json
        write_json(PROJECT/'reports/notebook_execution.json',status)
    print(f'Executed all {count} code cells: {destination}')
