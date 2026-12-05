"""Preserve the existing operational conditions rules, including individual UNKNOWN risks."""
import os
from pathlib import Path
import subprocess
from .legacy import WORKSPACE, invoke
from ..contracts import QualityFlag,ConditionAssessment,WeatherSnapshot


class Model2Conditions:
    def __init__(self,project=None):
        self.project=Path(project or os.environ.get("ASTROGAZE_MODEL2_ROOT") or WORKSPACE/"model2-dew-risk")
        self.cache={}

    def assess(self,snapshot: WeatherSnapshot,as_of_utc=None) -> ConditionAssessment:
        as_of=as_of_utc or snapshot.provenance.retrieved_at_utc
        key=(snapshot.model_dump_json(),as_of.isoformat() if as_of else None)
        if key in self.cache: return self.cache[key]
        record={"timestamp_utc":snapshot.interval.start_utc.isoformat(),
                "requested_observation_time_utc":snapshot.interval.start_utc.isoformat(),
                "weather_valid_from_utc":snapshot.interval.start_utc.isoformat(),
                "weather_valid_to_utc":snapshot.interval.end_utc.isoformat(),
                "as_of_utc":as_of.isoformat() if as_of else None,
                "weather_issued_at_utc":snapshot.provenance.issued_at_utc.isoformat() if snapshot.provenance.issued_at_utc else None,
                "weather_retrieved_at_utc":snapshot.provenance.retrieved_at_utc.isoformat() if snapshot.provenance.retrieved_at_utc else None,
                "weather_source":snapshot.provenance.source,"weather_kind":snapshot.weather_kind,
                "forecast_run_id":snapshot.forecast_run_id,
                "temp_c":snapshot.temperature_c,"dew_point_c":snapshot.dew_point_c,"humidity_pct":snapshot.humidity_pct,
                "cloud_cover_pct":snapshot.cloud_cover_pct,"precipitation_mm_1h":snapshot.precipitation_mm_1h,
                "wind_speed_kmh":snapshot.wind_speed_mps*3.6 if snapshot.wind_speed_mps is not None else None}
        try:
            result=invoke(self.project,"import json,sys; from src.conditions import assess_hour; print(json.dumps(assess_hour(json.load(sys.stdin))))",record)
        except (OSError,RuntimeError,ValueError,subprocess.TimeoutExpired):
            result={"method":"RULE_BASED","rule_version":"UNAVAILABLE","overall_suitability":"UNKNOWN",
                "weather_kind":snapshot.weather_kind,"weather_suitability_status":"UNKNOWN",
                "risks":{k:{"risk":"UNKNOWN","value":None,"explanation":"Operational Model 2 unavailable"} for k in
                         ["cloud_cover","precipitation","temperature","humidity","dew","wind"]},
                "data_quality":{"status":"UNKNOWN","warnings":["No trained LightGBM used; conditions adapter unavailable"]}}
        result={**result,"evidence_provenance":snapshot.provenance.model_dump(mode="json"),
                "independent_factors":{"wind_gust_mps":snapshot.wind_gust_mps,"seeing_arcsec":snapshot.seeing_arcsec,
                    "transparency_fraction":snapshot.transparency_fraction,"aerosol_optical_depth":snapshot.aerosol_optical_depth}}
        if snapshot.provenance.quality in {QualityFlag.STALE,QualityFlag.UNKNOWN,QualityFlag.UNAVAILABLE,QualityFlag.OUT_OF_DOMAIN}:
            status="UNKNOWN" if snapshot.provenance.quality in {QualityFlag.STALE,QualityFlag.UNAVAILABLE,QualityFlag.OUT_OF_DOMAIN} else "PROVISIONAL"
            result={**result,"weather_suitability_status":status,
                    "evidence_warning":"Evidence quality prevents a confirmed weather suitability claim; known adverse values remain visible but are not current hard constraints"}
        assessed=ConditionAssessment.model_validate(result)
        self.cache[key]=assessed
        return assessed
