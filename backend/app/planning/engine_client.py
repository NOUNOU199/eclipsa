"""Safe subprocess client for the existing AstroGaze decision engines.

The engine runs in its own interpreter and package environment. Only a minimal
allow-listed environment is inherited, and neither stdout nor stderr is ever
forwarded verbatim to API clients.
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from pydantic import ValidationError

from ..core.settings import settings
from .contracts import EngineBestPlan

MAX_REQUEST_BYTES = 2_000_000
MAX_RESPONSE_BYTES = 8_000_000
ENGINE_MODULE = "astrogaze_engines.runner"
RUNNER_RELATIVE = Path("src") / "astrogaze_engines" / "runner.py"

_ENV_PASSTHROUGH = {
    "PATH",
    "PATHEXT",
    "SYSTEMROOT",
    "WINDIR",
    "COMSPEC",
    "TEMP",
    "TMP",
    "HOME",
    "USERPROFILE",
    "APPDATA",
    "LOCALAPPDATA",
    "LANG",
    "LC_ALL",
    "TZ",
}
_MODEL_ENV = {
    "ASTROGAZE_MODEL1_ROOT",
    "ASTROGAZE_MODEL2_ROOT",
    "ASTROGAZE_DEM_PATH",
    "ORS_API_KEY",
}

_SAFE_MESSAGES = {
    "INVALID_REQUEST": "Engine rejected the translated plan request",
    "INVALID_JSON": "Engine could not parse the translated plan request",
    "REQUEST_TOO_LARGE": "Engine rejected the translated plan request as too large",
    "ENGINE_EXCEPTION": "Engine raised an error while computing the plan",
}


class EngineClientError(Exception):
    """Structured, client-safe engine integration failure."""

    def __init__(self, code: str, message: str, status_code: int = 502):
        super().__init__(message)
        self.code = code
        self.message = message
        self.status_code = status_code


@dataclass(frozen=True)
class EngineConfiguration:
    root: Path
    python: Path
    timeout_seconds: float


def repository_root() -> Path:
    return Path(__file__).resolve().parents[3]


def resolve_root(configured: Path | str | None = None) -> Path:
    value = configured if configured is not None else settings().astrogaze_engine_root
    return Path(value) if value is not None else repository_root() / "astrogaze-engines"


def resolve_python(root: Path, configured: Path | str | None = None) -> Path:
    value = configured if configured is not None else settings().astrogaze_engine_python
    if value is not None:
        return Path(value)
    candidates = (
        root / ".venv" / "Scripts" / "python.exe",
        root / ".venv" / "bin" / "python",
        repository_root() / ".venv" / "Scripts" / "python.exe",
        repository_root() / ".venv" / "bin" / "python",
    )
    for candidate in candidates:
        if candidate.is_file():
            return candidate
    # Fall back to the backend interpreter so operators get a structured engine
    # failure instead of an import-time crash.
    return Path(sys.executable)


def configuration() -> EngineConfiguration:
    root = resolve_root()
    return EngineConfiguration(
        root=root,
        python=resolve_python(root),
        timeout_seconds=settings().astrogaze_engine_timeout_seconds,
    )


def engine_environment(root: Path) -> dict[str, str]:
    env = {
        key: value
        for key, value in os.environ.items()
        if key in _ENV_PASSTHROUGH
        or key.upper() in _ENV_PASSTHROUGH
        or key in _MODEL_ENV
    }
    env["PYTHONPATH"] = str(root / "src")
    env["PYTHONDONTWRITEBYTECODE"] = "1"
    env["PYTHONUTF8"] = "1"
    env["PYTHONIOENCODING"] = "utf-8"
    return env


def _response_error(payload: Any) -> EngineClientError | None:
    if not isinstance(payload, dict) or "error" not in payload:
        return None
    error = payload["error"]
    if not isinstance(error, dict):
        return EngineClientError(
            "ENGINE_PROTOCOL_ERROR", "Engine returned a malformed error object"
        )
    code = str(error.get("code") or "ENGINE_EXECUTION_FAILED")
    message = _SAFE_MESSAGES.get(code, "Engine process failed")
    return EngineClientError(code, message)


def run_engine(
    packet: dict[str, Any],
    *,
    root: Path | str | None = None,
    python: Path | str | None = None,
    timeout: float | None = None,
    environment: dict[str, str] | None = None,
) -> EngineBestPlan:
    """Serialize, launch, and validate one engine computation."""
    engine_root = resolve_root(root)
    if not (engine_root / RUNNER_RELATIVE).is_file():
        raise EngineClientError(
            "ENGINE_PACKAGE_UNAVAILABLE",
            "AstroGaze engine runner is not available at the configured root",
            503,
        )
    interpreter = resolve_python(engine_root, python)
    if not interpreter.is_file():
        raise EngineClientError(
            "ENGINE_INTERPRETER_UNAVAILABLE",
            "Configured AstroGaze engine interpreter does not exist",
            503,
        )
    try:
        request_text = json.dumps(packet, separators=(",", ":"), allow_nan=False)
    except (TypeError, ValueError):
        raise EngineClientError(
            "ENGINE_INVALID_REQUEST",
            "Translated plan request is not valid JSON-serializable data",
            422,
        ) from None
    if len(request_text.encode("utf-8")) > MAX_REQUEST_BYTES:
        raise EngineClientError(
            "ENGINE_REQUEST_TOO_LARGE",
            "Translated plan request exceeds the engine size limit",
            413,
        )
    env = environment if environment is not None else engine_environment(engine_root)
    wait = (
        timeout if timeout is not None else settings().astrogaze_engine_timeout_seconds
    )
    try:
        result = subprocess.run(
            [str(interpreter), "-B", "-m", ENGINE_MODULE],
            input=request_text,
            text=True,
            encoding="utf-8",
            capture_output=True,
            timeout=wait,
            cwd=str(engine_root),
            env=env,
            check=False,
        )
    except subprocess.TimeoutExpired:
        raise EngineClientError(
            "ENGINE_TIMEOUT", "AstroGaze engine did not finish before the timeout", 504
        ) from None
    except OSError:
        raise EngineClientError(
            "ENGINE_INTERPRETER_UNAVAILABLE",
            "AstroGaze engine interpreter could not be launched",
            503,
        ) from None

    if len(result.stdout.encode("utf-8")) > MAX_RESPONSE_BYTES:
        raise EngineClientError(
            "ENGINE_RESPONSE_TOO_LARGE",
            "AstroGaze engine response exceeds the size limit",
        )
    try:
        payload = json.loads(result.stdout)
    except json.JSONDecodeError:
        if result.returncode != 0:
            raise EngineClientError(
                "ENGINE_EXECUTION_FAILED",
                "AstroGaze engine process failed without a valid response",
            ) from None
        raise EngineClientError(
            "ENGINE_INVALID_RESPONSE",
            "AstroGaze engine returned invalid JSON",
        ) from None

    error = _response_error(payload)
    if error is not None:
        raise error
    if result.returncode != 0:
        raise EngineClientError(
            "ENGINE_EXECUTION_FAILED",
            "AstroGaze engine process failed without a structured error",
        )
    try:
        return EngineBestPlan.model_validate(payload)
    except ValidationError as validation:
        fields = ", ".join(
            ".".join(str(part) for part in issue["loc"])
            for issue in validation.errors()[:3]
        )
        raise EngineClientError(
            "ENGINE_INVALID_RESPONSE",
            f"AstroGaze engine response failed validation at {fields or 'response'}",
        ) from None
