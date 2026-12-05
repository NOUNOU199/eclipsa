"""Independent service entry points share the same validated scenario input."""
import argparse
import logging
from pathlib import Path
from .contracts import *
from .scenario import load_scenario,write_json
from .demo import services,run_demo


def main(argv=None):
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("engine",choices=["astronomy","geography","planning","selection","demo","validate","notebook"])
    parser.add_argument("--input",default="scenarios/demo_plan.json")
    parser.add_argument("--output")
    parser.add_argument("--site")
    parser.add_argument("--log-level",default="WARNING",choices=["DEBUG","INFO","WARNING","ERROR"])
    args=parser.parse_args(argv)
    logging.basicConfig(level=getattr(logging,args.log_level),format='{"level":"%(levelname)s","message":"%(message)s"}')
    if args.engine=="demo":
        best,none=run_demo()
        print(f"SYNTHETIC DEMO DATA: winner={best.selected.geography.site.id}; blocked-case winner={none.selected}")
        return
    if args.engine=="validate":
        from .validation import run_reference_validation
        run_reference_validation();return
    if args.engine=="notebook":
        from .notebook import run_notebook
        run_notebook();return
    scenario=load_scenario(args.input);request=scenario.request
    engine=services(scenario)
    if args.engine=="selection": value=engine.recommend(request)
    else:
        geographic=engine.geography.candidates(request)
        if args.engine=="geography": value=geographic
        else:
            candidates=[s for s in geographic.sites if s.feasible and (not args.site or s.site.id==args.site)]
            if not candidates: parser.error("No geographically feasible matching site")
            geo=candidates[0]
            results=[engine.astronomy.calculate(geo.site,t.target,w,request.equipment,request.created_at_utc,
                request.step_minutes,request.boundary_check_seconds) for w in geo.available_windows for t in request.targets]
            if args.engine=="astronomy": value=[r.model_dump(mode="json") for r in results]
            else:
                span=TimeWindow(start_utc=geo.available_windows[0].start_utc,end_utc=geo.available_windows[-1].end_utc)
                value=engine.planner.build(geo.site,request.targets,request.equipment,request.observer,geo.available_windows,
                    results,engine.weather.snapshots(geo.site,span),engine.darkness.estimate(geo.site,span,request.created_at_utc),
                    request.created_at_utc,request.step_minutes,request.boundary_check_seconds,conditions_policy=request.conditions_policy)
    write_json(args.output or f"reports/{args.engine}_output.json",value)
    print(f"Executed {args.engine}; output {args.output or f'reports/{args.engine}_output.json'}")


if __name__=="__main__": main()
