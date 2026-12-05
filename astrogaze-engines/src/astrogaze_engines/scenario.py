"""Inspectable scenario bundle for reproducible local services, not live provider evidence."""
import json
from pathlib import Path
from .contracts import *


class Scenario(Contract):
    label: str
    request: PlanRequest
    weather: list[WeatherSnapshot] = Field(default_factory=list)
    darkness: list[DarknessEstimate] = Field(default_factory=list)


def load_scenario(path):
    return Scenario.model_validate_json(Path(path).read_text(encoding="utf-8-sig"))


def write_json(path,value):
    path=Path(path);path.parent.mkdir(parents=True,exist_ok=True)
    if isinstance(value,BaseModel): text=value.model_dump_json(indent=2)
    else: text=json.dumps(value,indent=2,allow_nan=False)
    path.write_text(text,encoding="utf-8")
