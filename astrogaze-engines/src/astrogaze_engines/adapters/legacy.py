"""Read-only subprocess bridge avoids the two legacy projects' shared 'src' namespace."""
import json
import os
import sys
from pathlib import Path
import subprocess

WORKSPACE=Path(__file__).resolve().parents[4]


def invoke(project,program,payload,timeout=60):
    python=WORKSPACE/".venv/Scripts/python.exe"
    if not python.exists():
        python=WORKSPACE/".venv/bin/python"
    if not python.exists():
        python=Path(sys.executable)
    if not python.exists() or not Path(project).is_dir():
        raise RuntimeError("Existing model interpreter or project unavailable")
    result=subprocess.run([str(python),"-B","-c",program],input=json.dumps(payload),text=True,
        capture_output=True,cwd=project,timeout=timeout,env={**os.environ,"PYTHONDONTWRITEBYTECODE":"1"})
    if result.returncode: raise RuntimeError("Legacy adapter failed; model artifact unavailable or incompatible")
    return json.loads(result.stdout)
