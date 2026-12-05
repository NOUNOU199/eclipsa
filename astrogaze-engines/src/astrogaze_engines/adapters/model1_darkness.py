"""Opt-in EXPERIMENTAL baseline adapter, preserving the original DarknessEstimate payload."""
import os
import subprocess
from pathlib import Path
from .legacy import WORKSPACE, invoke
from .providers.local import SuppliedDarkness, provenance
from ..contracts import *


class Model1Darkness:
    def __init__(self,allow_experimental=False,dated_map=None,project=None):
        self.allow_experimental=allow_experimental
        self.dated_map=dated_map or SuppliedDarkness()
        self.project=Path(project or os.environ.get("ASTROGAZE_MODEL1_ROOT") or WORKSPACE/"model1/ml-models")
        self.cache={}

    def estimate(self,site,window,as_of_utc):
        mapped=self.dated_map.estimate(site,window,as_of_utc)
        if mapped.brightness_mag_arcsec2 is not None and mapped.provenance.quality in {QualityFlag.VALID,QualityFlag.PARTIAL}:
            return mapped
        key=(site.id,site.latitude,site.longitude,site.elevation_m,window.start_utc.date(),as_of_utc)
        if key in self.cache: return self.cache[key]
        if not self.allow_experimental or site.elevation_m is None:
            return DarknessEstimate(site_id=site.id,provenance=provenance("No validated compatible map","UNKNOWN",as_of_utc,
                limitations=["Experimental baseline requires explicit opt-in and known elevation"]))
        program="""import json,sys
from src.predict import BaselineSkyBrightnessPredictor,to_darkness_estimate
p=json.load(sys.stdin)
result=BaselineSkyBrightnessPredictor().predict(p['request'])
print(json.dumps({'prediction':result,'domain':to_darkness_estimate(result,p['id'])}))
"""
        try:
            payload=invoke(self.project,program,{"id":f"{site.id}:{window.start_utc.date()}","request":{
                "latitude":site.latitude,"longitude":site.longitude,"reported_elevation_m":site.elevation_m,
                "date":window.start_utc.date().isoformat()}})
            prediction=payload['prediction']
            value=DarknessEstimate(site_id=site.id,brightness_mag_arcsec2=prediction['brightness'],
                reference_date=prediction['provenance']['reference_date'],domain_payload=payload['domain'],
                provenance=provenance(prediction['provenance']['source'],payload['domain']['method'],as_of_utc,QualityFlag.EXPERIMENTAL,
                    units={"brightness":"mag/arcsec²"},version=prediction['provenance']['model_version'],
                    limitations=["Negative geographic holdout R²; accuracy not validated", "No VIIRS-enhanced model", "Reported SQM is an experimental baseline proxy, not a separated artificial-light map"]))
        except (OSError,RuntimeError,ValueError,TimeoutError,subprocess.TimeoutExpired) as error:
            value=DarknessEstimate(site_id=site.id,provenance=provenance("Model 1 unavailable","UNKNOWN",as_of_utc,
                QualityFlag.UNAVAILABLE,limitations=[type(error).__name__]))
        self.cache[key]=value
        return value
