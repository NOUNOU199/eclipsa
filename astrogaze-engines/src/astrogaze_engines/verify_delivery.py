"""Execute and record final acceptance evidence; never modify or train sibling projects."""
import inspect
import json
from pathlib import Path
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from importlib import metadata
import nbformat
from .contracts import models
from .contracts import BestObservationPlan
from .preservation import verify
from .scenario import write_json

PROJECT=Path(__file__).resolve().parents[2]


def run_command(label,args,records):
    command=[sys.executable,'-B',*args]
    print(f'Running {label}',flush=True)
    started=time.perf_counter()
    result=subprocess.run(command,cwd=PROJECT,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
    (PROJECT/f'reports/verification_{label}.txt').write_text(result.stdout,encoding='utf-8')
    records.append({'label':label,'command':command,'exit_code':result.returncode,'duration_seconds':time.perf_counter()-started,
                    'output_log':f'reports/verification_{label}.txt'})
    write_json(PROJECT/'reports/execution_evidence.json',records)
    if result.returncode:
        print(result.stdout,flush=True)
        raise RuntimeError(f'{label} failed with exit code {result.returncode}; see saved log')
    print(f'{label}: exit 0',flush=True)


def git_audit():
    status=subprocess.run(['git','--no-optional-locks','status','--porcelain=v1','--untracked-files=all'],cwd=PROJECT,capture_output=True,text=True)
    staged=subprocess.run(['git','--no-optional-locks','diff','--cached','--name-only'],cwd=PROJECT,capture_output=True,text=True)
    (PROJECT/'reports/git_final_status.txt').write_text(status.stdout+'\nDiagnostics:\n'+status.stderr,encoding='utf-8')
    paths=staged.stdout.splitlines()
    flagged=[p for p in paths if p.lower().endswith(('.tif','.tiff','.tgz','.bsp','.pem')) or
        any(x in p.lower() for x in ['/.venv/','/.pytest_cache/','/cache/']) or
        (Path(p).name.startswith('.env') and not p.endswith('.env.example'))]
    result={'git_status_exit_code':status.returncode,'git_diff_cached_exit_code':staged.returncode,
        'staged_files':paths,'suspicious_staged_files':flagged,'no_staging_operations_performed':True,
        'large_satellite_files_staged':any(p.lower().endswith(('.tif','.tiff','.tgz')) for p in paths),
        'note':'Pre-existing inaccessible Model 1 test temporary directories can emit read-only status warnings. Virtual environment/runtime caches are ignored.'}
    write_json(PROJECT/'reports/git_staging_audit.json',result)
    if status.returncode or staged.returncode or flagged: raise RuntimeError('Git review requires attention; no staging was performed')
    return result


def summarize(records):
    tests=ET.parse(PROJECT/'reports/pytest_results.xml').getroot().find('testsuite')
    result={key:int(tests.attrib.get(key,0)) for key in ['tests','errors','failures','skipped']}
    result['seconds']=float(tests.attrib.get('time',0))
    reference=json.loads((PROJECT/'reports/astronomy_reference_validation.json').read_text())
    notebook=json.loads((PROJECT/'reports/notebook_execution.json').read_text())
    nb=nbformat.read(PROJECT/'notebooks/01_engine_validation.ipynb',as_version=4)
    cells=[c for c in nb.cells if c.cell_type=='code']
    assert notebook['status']=='IMPLEMENTED_AND_TESTED'
    assert [c.execution_count for c in cells]==list(range(1,len(cells)+1))
    assert all(c.outputs and not any(o.output_type=='error' for o in c.outputs) for c in cells)
    best=BestObservationPlan.model_validate_json((PROJECT/'reports/demo_plan_output.json').read_text())
    none=BestObservationPlan.model_validate_json((PROJECT/'reports/demo_no_feasible_output.json').read_text())
    assert best.selected.geography.site.id=='nearer_open' and none.selected is None
    preservation=verify()
    git=git_audit()
    summary={'pytest':result,'notebook':notebook,'reference':{k:v for k,v in reference.items() if k!='cases'},
        'demo_selected_site':best.selected.geography.site.id,'demo_slots':[s.model_dump(mode='json') for s in best.selected.schedule.slots],
        'demo_return_home_utc':best.selected.return_home_utc.isoformat(),'no_feasible_demo_selected':None,
        'preservation':preservation,'git':git,'execution_records':records}
    write_json(PROJECT/'reports/final_verification_summary.json',summary)
    return summary,best


def write_reports(summary,best):
    reports=PROJECT/'reports'
    t=summary['pytest']; n=summary['notebook']; r=summary['reference']
    validation=f"""# Engine execution evidence

Final pytest result: **{t['tests']} tests, {t['failures']} failures, {t['errors']} errors, {t['skipped']} skipped**, {t['seconds']:.2f} seconds. Full console output: verification_pytest.txt; machine-readable cases: pytest_results.xml.

Notebook execution: **{n['status']}**, {n['code_cells']} actual executed code cells. Counts {n['execution_counts']}; output block counts {n['output_counts']}. Execution method: {n['execution_method']}. The executed file was reopened and inspected, not just created. No cell error outputs were present. Tests also verify real stream/expression capture and that an intentional failed cell saves its traceback and records BLOCKED in an isolated test runtime.

All four independent CLI commands, complete demo and no-feasible case ran after the final changes. Exact commands and exit codes are in execution_evidence.json; individual stdout/stderr logs are verification_*.txt. Every recorded process exited 0. JSON outputs were parsed through the shared contracts and inspected.

Independent reference: {r['reference']}. Sixteen body/site/date comparisons: Sun, Moon, Mars and a fixed ICRS star at four 2025 seasons/latitudes. Maximum position discrepancy **{r['maximum_angular_error_arcsec']:.6f} arcsec**, documented test tolerance {r['acceptance_tolerance_arcsec']} arcsec. Independent fixed-star geometric rise/set differences **{r['rise_set_error_seconds']} seconds**, tolerance {r['rise_set_tolerance_seconds']} seconds. Maximum illuminated-Moon fraction difference {r['maximum_moon_illumination_fraction_error']:.9f}. Matched site, UTC→TT/UT1 handling, topocentric apparent vacuum geometry, no limb radius or refraction. Detailed case results: astronomy_reference_validation.json. These sampled checks do not establish universal scientific accuracy.

Warnings retained in the test log: packaged Skyfield ancillary finals2000A expiry (not loaded by this builtin-timescale reference), and its NumPy dtype deprecation. The first expanded suite had 78 passing tests; later typed-condition, physical-number, notebook, gust-policy and boundary tests increased the count shown above.

Preservation: {summary['preservation']['recorded_files']} recorded readable original files unchanged; zero changed/deleted/new files in model projects. Four pre-existing inaccessible temporary directories were not inspected or changed. Git index: {len(summary['git']['staged_files'])} staged files; no raw VIIRS data, credentials or runtime temporary files staged. No staging/commit/push/history operations occurred.
"""
    (reports/'engine_validation.md').write_text(validation,encoding='utf-8')
    tree=[]
    for name in ['src','tests','scenarios','notebooks','reports']:
        tree += [p for p in (PROJECT/name).rglob('*') if p.is_file() and '__pycache__' not in p.parts and not any(x.endswith('.egg-info') for x in p.parts)]
    tree += [p for p in PROJECT.iterdir() if p.is_file()]
    names=sorted({str(p.relative_to(PROJECT)).replace('\\','/') for p in tree} | {'reports/implementation_report.md','reports/created_file_inventory.json'})
    write_json(reports/'created_file_inventory.json',{'created_files':names,'modified_preexisting_files':[],
        'excluded_generated_runtime':['.venv','cache','.pytest_cache','__pycache__','editable-install egg-info']})
    slots='\n'.join(f"- `{s.target_id}`: {s.start_utc.isoformat()} → {s.end_utc.isoformat()}, {s.on_target_minutes:g} on-target min, {s.transition_minutes:.4f} transition min." for s in best.selected.schedule.slots)
    cli_commands="\n".join(' '.join(['& $python',*record['command'][1:]]) for record in summary['execution_records'])
    text=f"""# AstroGaze implementation report

Delivery is a runnable four-engine system with explicit data/provider gaps. No production-readiness, calibrated ranking weights, globally optimal schedule, trained LightGBM or validated geographic darkness accuracy is claimed.

## 1. Actual structure

`src/astrogaze_engines/` contains contracts, astronomy, geography, observation_planning, site_selection, adapters/providers, config, CLI, demo, validation, notebook, preservation and verification runners. Root pyproject/README/.env.example/lockfile configure the isolated environment. Tests have unit, integration and regression suites. Scenarios retain the inspectable request and actual OpenNGC source subset. Reports contain outputs, reference comparisons, logs, schemas, preservation and Git evidence. No existing model project was duplicated. Exact created-file inventory follows below.

## 2. Astronomy engine

**IMPLEMENTED_AND_TESTED** offline positions, apparent RA/Dec, altitude/azimuth, geometric rise/set/transit, civil/nautical/astronomical darkness, Sun/Moon geometry, Moon phase/separation, moving planets, target-specific windows, directional horizon interpolation, UTC/local time labels, midnight/polar behavior and strict solar protection gates. Results retain input and algorithm provenance. Geometry is vectorized and cached per site/time grid. All requested target categories have contracts. Catalogue/event/minor-body coverage is **PARTIALLY_IMPLEMENTED**: sourced fixed coordinates and topocentric time tables work; unresolved targets return BLOCKED_BY_PROVIDER or BLOCKED_BY_DATA. No event dates, contacts or orbit solutions were invented.

## 3. Geography engine

**IMPLEMENTED_AND_TESTED** origin/manual/curated candidates, fixed-site mode, alternative sessions, coordinate validation, great-circle distance, distinct missing/zero routes, directed route legs, walking, setup, packing, access/opening hours, buffers, custom limits and return deadlines. Local DEM CRS sampling/slope and supplied horizon/OSM files are tested. Real DEM and verified-site catalogue remain **BLOCKED_BY_DATA**. Live ORS integration is **IMPLEMENTED_BUT_NOT_VALIDATED** against the service; request contracts/failures are tested without keys. Unknown access/evidence stays provisional, known private/closed sites cannot win. No driving time is inferred from straight-line distance.

## 4. Observation planning engine

**IMPLEMENTED_AND_TESTED** one-site deterministic scheduling, must-see/priority/closing-window ordering, complete-duration validation, exact endpoints plus sub-minute checks, distinct atmosphere/darkness/Moon handling, equipment compatibility, movement/settling reservations, configured equatorial flips and explicit missed reasons. Whole exposures never cross a reserved flip; equality and microsecond boundary cases are tested. Alt-az has no equatorial flip. Completed/in-progress times are preserved by the proposed-revision service; running exposures require explicit interruption. The scheduler is a greedy heuristic, not a global optimizer. Suitability weights remain **IMPLEMENTED_BUT_NOT_VALIDATED** scientifically.

## 5. Site selection engine

**IMPLEMENTED_AND_TESTED** orchestration of geographically feasible site/session options, hard constraints before ranking, required must-see policy, priority coverage, duration-weighted quality, travel/access and evidence hierarchy, deterministic ties, alternatives and no-winner explanations. Numeric summary is subordinate to this hierarchy. It consumes combined schedule quality and does not apply raw weather/Moon/darkness again. Missing geographic and environmental evidence receives no positive evidence credit.

## 6. Shared data contracts

Pydantic v2 models cover every requested request, target, equipment, geography, astronomy, environmental, schedule, recommendation and revision object. Numeric booleans/NaN/infinities, invalid coordinates/units/ranges, naive times, nonexistent local times, overlaps and truncated durations are rejected. UTC comparisons and IANA displays are explicit. Conditions are typed as ConditionAssessment/ConditionRisks/ConditionRisk/ConditionDataQuality/IndependentAtmosphericFactors, preserving Model 2's JSON names and independent UNKNOWN fields. Physical/equipment and meridian boundary tests passed. Generated schemas and data_contracts.md document the contract.

## 7. Existing model adapter status

Model 1 adapter **IMPLEMENTED_AND_TESTED** against the genuine saved baseline and a recorded coordinate. Its original DarknessEstimate domain payload, reference date, method, units, null Bortle/uncertainty and EXPERIMENTAL status remain. It is opt-in; default is compatible supplied map or UNKNOWN. No enhanced model is manufactured. Model 2 adapter **IMPLEMENTED_AND_TESTED** against the actual sibling conditions.py; six risks, source/units, rule version, thresholds, quality and RULE_BASED identifier remain. Gusts, seeing, transparency and aerosols are separate fields; no historical CSV becomes a forecast. No model training was attempted. Read-only `-B` subprocesses avoid namespace/dependency clashes.

## 8. Providers, policy and credentials

Local tests/demo need no credentials or internet. OpenNGC records have source URL, retrieval date, download SHA-256 and upstream CC-BY-SA attribution. Builtin ephemerides and supplied caches are reused. ORS optionally reads ORS_API_KEY; see .env.example (not automatically loaded). DEM source/datum and horizons must be supplied. Weather/verified sites/events/minor-body automatic providers remain unavailable as listed in limitations.md. No web scraping or secrets are hardcoded.

Gust screening is configured through `request.conditions_policy.wind_gust_high_mps`, default 30/3.6 m/s = 30 km/h. A measured value at or above this positive finite threshold blocks. An independent instrument maximum also blocks values above its maximum, so loosening the general threshold cannot override the equipment limit. The policy/version is saved in each schedule and tested at exact equality; existing Model 2 sustained-wind rules are unmodified. This additional threshold is an engineering safety policy, not outcome-calibrated science.

## 9. Final execution results

**{t['tests']} tests passed; {t['failures']} failures; {t['errors']} errors; {t['skipped']} skipped**, {t['seconds']:.2f} seconds. This run followed the latest physical-number, typed-condition, gust, meridian and notebook changes. Full JUnit/console evidence: pytest_results.xml and verification_pytest.txt. All four independent CLI commands and both demo outcomes ran again with exit code 0. Exact recorded commands/logs: execution_evidence.json.

## 10. Scientific reference and notebook

Sixteen independent Skyfield/JPL DE421 position checks: maximum {r['maximum_angular_error_arcsec']:.6f} arcsec; two geometric rise/set differences {r['rise_set_error_seconds']} seconds; Moon illumination fraction difference at most {r['maximum_moon_illumination_fraction_error']:.9f}. Frames/refraction/time assumptions and limitations are detailed in engine_validation.md. Limited reference agreement is not a general accuracy claim.

Notebook status **{n['status']}**: {n['code_cells']} cells executed through {n['execution_method']}, counts {n['execution_counts']}, nonempty actual output blocks {n['output_counts']}, no cell error outputs. Its file was reopened and verified. Failure reporting is tested with an intentional failed cell: that isolated test records BLOCKED and the exact traceback. The initially requested elevated external-kernel launch was not executed because automatic approval review's refresh token was revoked. The successful in-process path needed no elevation, no security-setting changes and no connection-file ACL changes; it uses workspace runtime storage/in-memory history. Final runner logs are saved.

## 11. Actual demonstration outputs — SYNTHETIC DEMO DATA

Winner `{best.selected.geography.site.id}`; source, travel, permissions, skyline, weather and darkness inputs are explicitly synthetic. M57/M31 coordinates are real OpenNGC data and their positions calculated. A darker synthetic site loses because the must-see M57 is hidden by its western ridge. The nearer site fits:

{slots}

Expected return home: `{best.selected.return_home_utc.isoformat()}`. Inspect demo_plan_output.json for all actual scores, route/arrival/setup information, typed weather assessments and reasons. These are policy scores on invented scenario evidence, not genuine observing recommendations. The custom zero-drive-budget case has `selected: null` in demo_no_feasible_output.json. Independent command outputs: geography_output.json, astronomy_output.json, planning_output.json, selection_output.json.

## 12. Outstanding limitations and development tasks

Live forecast/routing service validation, verified observing/access records, real terrain/skyline coverage, authoritative minor-body/event providers, stellar proper motions/light curves, mount pier-state details and field calibration of equipment/suitability policies remain. Finer skyline crossing solutions may be needed for narrow obstructions. No refraction/limb-corrected rise-set or event-contact prediction is claimed. Ancillary Skyfield expiry/NumPy warnings remain documented. CP-SAT/global optimality, backend/frontend/Live Flight Deck and ML training are **NOT_IMPLEMENTED** and out of scope. See limitations.md for explicit per-capability statuses.

## 13–15. Files and preservation

Modified pre-existing project files: **none**. {summary['preservation']['recorded_files']} recorded readable Model 1/Model 2/backup/dataset/artifact/original-TIFF files verified unchanged. Zero new files inside those model projects. Four pre-existing inaccessible test-temp directories could not be inspected and were left untouched. Shared model environment dependencies were not replaced or downgraded. The new isolated environment is ignored. Git index has {len(summary['git']['staged_files'])} files staged, zero suspicious staged files; no Git stage/commit/push/reset/clean/history action occurred.

Created files (generated runtime/virtualenv/bytecode/egg-info excluded):

"""
    text+='\n'.join(f'- `{name}`' for name in names)
    text+=f"""

## 16. Exact Windows PowerShell commands

```powershell
Set-Location C:\\Users\\CBBC\\Desktop\\eclipsa\\astrogaze-engines
py -3.13 -m venv .venv
$python = '.\\.venv\\Scripts\\python.exe'
& $python -m pip install -r requirements-lock.txt
& $python -m pip install -e '.[validation]'
& $python -B -m pytest tests/unit -q -p no:cacheprovider
& $python -B -m pytest tests/integration -q -p no:cacheprovider
& $python -B -m pytest tests/regression -q -p no:cacheprovider
{cli_commands}
& $python -B -m astrogaze_engines.verify_delivery
```

The verification runner reruns the full test suite, all independent CLI commands, demo and notebook, validates actual JSON, verifies protected hashes and records Git staging state. No API key is needed. For optional ORS configure an environment variable and inject OpenRouteService in Python as documented in README.md; never put the key in a request/report. The engines and CLI remain reusable independently.

## 17. Delivery decision

Local engine calculations and policy behavior are IMPLEMENTED_AND_TESTED with the execution evidence above. Scientific/provider-dependent coverage remains PARTIALLY_IMPLEMENTED, BLOCKED_BY_DATA, BLOCKED_BY_PROVIDER or IMPLEMENTED_BUT_NOT_VALIDATED as explicitly itemized. This package is suitable for further integration and field validation, with no production readiness or universal observing success claim.
"""
    (reports/'implementation_report.md').write_text(text,encoding='utf-8')


def main():
    records=[]
    run_command('pytest',['-m','pytest','-q','-p','no:cacheprovider','--junitxml=reports/pytest_results.xml'],records)
    for command in ['demo','geography','astronomy','planning','selection']:
        args=['-m','astrogaze_engines',command]
        if command in {'astronomy','planning'}: args+=['--site','nearer_open']
        run_command(command,args,records)
    run_command('notebook',['-m','astrogaze_engines','notebook'],records)
    versions=sorted((d.metadata['Name'],d.version) for d in metadata.distributions() if d.metadata['Name'].lower() not in {'astrogaze-engines','pip'})
    (PROJECT/'requirements-lock.txt').write_text('\n'.join(f'{name}=={version}' for name,version in versions)+'\n',encoding='utf-8')
    for name,model in vars(models).items():
        if inspect.isclass(model) and issubclass(model,models.Contract):
            write_json(PROJECT/f'reports/schemas/{name}.schema.json',model.model_json_schema())
    summary,best=summarize(records)
    write_reports(summary,best)
    git_audit()
    print(json.dumps({'tests':summary['pytest'],'notebook':summary['notebook']['status'],
        'selected':summary['demo_selected_site'],'preserved':summary['preservation']['verified_unchanged'],
        'staged_files':summary['git']['staged_files']},indent=2),flush=True)


if __name__=='__main__': main()
