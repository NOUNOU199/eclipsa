import json
import sys

import pytest

from app.planning import engine_client
from app.planning.engine_client import EngineClientError


def valid_plan(recommendation_id="r1"):
    return {
        "recommendation_id": recommendation_id,
        "selected": None,
        "alternatives": [],
        "explanations": [],
        "data_sources": [],
        "quality_flags": [],
        "confidence_limitations": [],
        "policy_version": "balanced-0.1",
        "engine_versions": {"site_selection": "site-selection-0.1"},
        "created_at_utc": "2026-12-01T18:00:00Z",
        "synthetic_demo": False,
    }


def fake_engine(tmp_path, source):
    package = tmp_path / "src" / "astrogaze_engines"
    package.mkdir(parents=True)
    (package / "__init__.py").write_text("", encoding="utf-8")
    (package / "runner.py").write_text(source, encoding="utf-8")
    return tmp_path


def valid_engine(tmp_path, plan=None):
    plan = plan or valid_plan()
    source = (
        "import json,sys\n"
        f"PAYLOAD=json.loads({json.dumps(json.dumps(plan))})\n"
        "json.dump(PAYLOAD,sys.stdout)\n"
    )
    return fake_engine(tmp_path, source)


def run(root, **kwargs):
    kwargs.setdefault("timeout", 5)
    return engine_client.run_engine(
        {"scenario": {"label": "test"}},
        root=root,
        python=sys.executable,
        **kwargs,
    )


def test_valid_engine_response_is_validated(tmp_path):
    root = valid_engine(tmp_path)
    result = run(root)
    assert result.recommendation_id == "r1"
    assert result.selected is None


def test_engine_error_object_is_structured(tmp_path):
    root = fake_engine(
        tmp_path,
        "import json,sys\n"
        "json.dump({'error':{'code':'INVALID_REQUEST','message':'bad'}},sys.stdout)\n"
        "raise SystemExit(1)\n",
    )
    with pytest.raises(EngineClientError) as error:
        run(root)
    assert error.value.code == "INVALID_REQUEST"
    assert error.value.status_code == 502
    assert "bad" not in error.value.message


def test_invalid_json_response_is_rejected(tmp_path):
    root = fake_engine(tmp_path, "print('not json')\n")
    with pytest.raises(EngineClientError) as error:
        run(root)
    assert error.value.code == "ENGINE_INVALID_RESPONSE"


def test_nonzero_exit_without_payload_is_rejected(tmp_path):
    root = fake_engine(
        tmp_path,
        "import sys\nprint('boom',file=sys.stderr)\nraise SystemExit(3)\n",
    )
    with pytest.raises(EngineClientError) as error:
        run(root)
    assert error.value.code == "ENGINE_EXECUTION_FAILED"


def test_timeout_is_structured(tmp_path):
    root = fake_engine(tmp_path, "import time\ntime.sleep(2)\n")
    with pytest.raises(EngineClientError) as error:
        run(root, timeout=0.2)
    assert error.value.code == "ENGINE_TIMEOUT"
    assert error.value.status_code == 504


def test_missing_interpreter_is_structured(tmp_path):
    root = valid_engine(tmp_path)
    with pytest.raises(EngineClientError) as error:
        engine_client.run_engine(
            {"scenario": {"label": "test"}},
            root=root,
            python=tmp_path / "missing-python.exe",
        )
    assert error.value.code == "ENGINE_INTERPRETER_UNAVAILABLE"
    assert error.value.status_code == 503


def test_missing_engine_package_is_structured(tmp_path):
    with pytest.raises(EngineClientError) as error:
        engine_client.run_engine(
            {"scenario": {"label": "test"}}, root=tmp_path, python=sys.executable
        )
    assert error.value.code == "ENGINE_PACKAGE_UNAVAILABLE"


def test_engine_exception_code_is_preserved_without_details(tmp_path):
    root = fake_engine(
        tmp_path,
        "import json,sys\n"
        "json.dump({'error':{'code':'ENGINE_EXCEPTION','message':'secret path'}},sys.stdout)\n"
        "raise SystemExit(1)\n",
    )
    with pytest.raises(EngineClientError) as error:
        run(root)
    assert error.value.code == "ENGINE_EXCEPTION"
    assert "secret" not in error.value.message


def test_oversized_request_is_rejected_before_spawn(tmp_path):
    root = valid_engine(tmp_path)
    huge = {"scenario": {"label": "x" * (engine_client.MAX_REQUEST_BYTES + 1)}}
    with pytest.raises(EngineClientError) as error:
        engine_client.run_engine(huge, root=root, python=sys.executable, timeout=5)
    assert error.value.code == "ENGINE_REQUEST_TOO_LARGE"
    assert error.value.status_code == 413


def test_oversized_response_is_rejected(tmp_path):
    root = fake_engine(
        tmp_path,
        f"print('x' * {engine_client.MAX_RESPONSE_BYTES + 10})\n",
    )
    with pytest.raises(EngineClientError) as error:
        run(root)
    assert error.value.code == "ENGINE_RESPONSE_TOO_LARGE"


def test_invalid_engine_contract_is_rejected(tmp_path):
    root = valid_engine(tmp_path, plan={"recommendation_id": "only-this"})
    with pytest.raises(EngineClientError) as error:
        run(root)
    assert error.value.code == "ENGINE_INVALID_RESPONSE"


def test_engine_environment_excludes_backend_secrets(tmp_path, monkeypatch):
    monkeypatch.setenv("DATABASE_URL", "postgresql://user:secret@db/app")
    monkeypatch.setenv("SUPABASE_JWT_SECRET", "super-secret")
    monkeypatch.setenv("ASTROGAZE_MODEL2_ROOT", str(tmp_path / "model2"))
    env = engine_client.engine_environment(tmp_path)
    assert "DATABASE_URL" not in env
    assert "SUPABASE_JWT_SECRET" not in env
    assert env["PYTHONPATH"] == str(tmp_path / "src")
    assert env["PYTHONDONTWRITEBYTECODE"] == "1"
    assert env["ASTROGAZE_MODEL2_ROOT"] == str(tmp_path / "model2")
