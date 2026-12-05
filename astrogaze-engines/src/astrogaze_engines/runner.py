"""Minimal stdin/stdout JSON runner for the existing SiteSelectionEngine.

Protocol
--------
stdin  : one JSON object {"scenario": <Scenario>, "options": {...}}
stdout : exactly one JSON object, either BestObservationPlan or {"error": ...}
stderr : operator diagnostics only; never forwarded to API clients.

This module does not implement a second engine. It validates the real
``Scenario``/``PlanRequest`` contracts and calls the existing
``SiteSelectionEngine.recommend``. Weather and darkness evidence supplied by
the backend are passed through the existing local providers; Model 1 remains an
opt-in EXPERIMENTAL adapter and Model 2 remains RULE_BASED.
"""

from __future__ import annotations

import json
import sys

from pydantic import ValidationError

from .adapters import Model1Darkness
from .adapters.providers.local import SuppliedDarkness, SuppliedWeather
from .scenario import Scenario
from .site_selection import SiteSelectionEngine

MAX_INPUT_BYTES = 2_000_000


def _error(code: str, message: str) -> dict[str, object]:
    return {"error": {"code": code, "message": message}}


def _write(payload: dict[str, object]) -> None:
    json.dump(payload, sys.stdout, separators=(",", ":"), allow_nan=False)
    sys.stdout.write("\n")
    sys.stdout.flush()


def run(raw: bytes) -> dict[str, object]:
    if len(raw) > MAX_INPUT_BYTES:
        return _error("REQUEST_TOO_LARGE", "Engine request exceeds the size limit")
    try:
        packet = json.loads(raw.decode("utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError):
        return _error("INVALID_JSON", "Engine request is not valid UTF-8 JSON")
    if not isinstance(packet, dict) or "scenario" not in packet:
        return _error("INVALID_REQUEST", "Packet must contain a scenario object")
    options = packet.get("options") or {}
    if not isinstance(options, dict):
        return _error("INVALID_REQUEST", "Packet options must be an object")
    try:
        scenario = Scenario.model_validate(packet["scenario"])
    except ValidationError as error:
        issue = error.errors()[0]
        location = ".".join(str(part) for part in issue["loc"])
        return _error(
            "INVALID_REQUEST",
            f"Scenario validation failed at {location}: {issue['msg']}",
        )
    try:
        allow_experimental = bool(options.get("allow_experimental_model1", False))
        darkness = Model1Darkness(
            allow_experimental=allow_experimental,
            dated_map=SuppliedDarkness(scenario.darkness),
        )
        engine = SiteSelectionEngine(
            weather=SuppliedWeather(scenario.weather),
            darkness=darkness,
        )
        result = engine.recommend(scenario.request)
        return result.model_dump(mode="json")
    except Exception as error:  # noqa: BLE001 - process boundary must not leak details
        return _error(
            "ENGINE_EXCEPTION",
            f"Engine raised {type(error).__name__} while computing the plan",
        )


def main() -> int:
    payload = run(sys.stdin.buffer.read(MAX_INPUT_BYTES + 1))
    _write(payload)
    if "error" in payload:
        error = payload["error"]
        assert isinstance(error, dict)
        print(f"{error['code']}: {error['message']}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
