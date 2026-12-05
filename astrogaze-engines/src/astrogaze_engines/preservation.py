"""Verify every recorded sibling file and original TIFF without writing to those projects."""
import hashlib
import json
from pathlib import Path
from .scenario import write_json

PROJECT=Path(__file__).resolve().parents[2]


def digest(path):
    h=hashlib.sha256()
    with Path(path).open('rb') as f:
        for block in iter(lambda:f.read(8*1024*1024),b''): h.update(block)
    return h.hexdigest()


def verify():
    before=json.loads((PROJECT/'reports/preservation_before.json').read_text())
    workspace=PROJECT.parent
    changed=[]
    for name,expected in before.items():
        path=workspace/name
        if not path.is_file() or digest(path)!=expected: changed.append(name)
    current={str(p.relative_to(workspace)) for folder in ['model1','model2-dew-risk'] for p in (workspace/folder).rglob('*') if p.is_file()}
    new=sorted(current-set(before))
    result={'recorded_files':len(before),'changed_or_deleted':changed,'new_files_in_model_projects':new,
        'verified_unchanged':not changed and not new,
        'scope':'Model 1, Model 1 backup, Model 2, datasets, models, reports, notebooks, pre-existing caches, and three original TIFFs',
        'unreadable_preexisting_paths':['model1/ml-models/tests/tmpf9dzx96a','model1/ml-models/tests/tmpk2tle382','model1/ml-models/tests/tmpvwfgf672','model1/ml-models/tests/tmpx12kp8js']}
    write_json(PROJECT/'reports/preservation_verification.json',result)
    if not result['verified_unchanged']: raise AssertionError(f"Preservation mismatch: {changed}, new: {new}")
    return result
