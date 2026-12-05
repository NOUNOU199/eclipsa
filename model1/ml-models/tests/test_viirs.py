"""Raster mechanics use explicit synthetic fixtures; real extraction is tested separately.

Fixture values never enter training, candidate CSVs or evaluation metrics.
"""
import json
import unittest
from pathlib import Path
from rasterio.io import MemoryFile
import numpy as np
import pandas as pd
import rasterio
from rasterio.transform import from_origin
from rasterio.warp import transform
from src.viirs_annual import ROOT, extract, inspect_raster, sample_point
from src.predict import SkyBrightnessPredictor, BaselineSkyBrightnessPredictor


class RasterMechanicsTests(unittest.TestCase):
    def setUp(self):
        self.paths = {}
        for name, values in {"avg_rade9h":[[0,-999],[2,3]], "cf_cvg":[[4,4],[0,2]], "cvg":[[5,5],[5,5]]}.items():
            p = MemoryFile()
            self.addCleanup(p.close)
            with p.open( driver="GTiff", width=2, height=2, count=1,
                               dtype="float32", crs="EPSG:4326", transform=from_origin(10,12,1,1), nodata=-999) as ds:
                ds.write(np.array(values,dtype="float32"),1)
            self.paths[name] = p.name

    def test_metadata_and_nodata_statistics(self):
        audit=inspect_raster(self.paths["avg_rade9h"])
        self.assertEqual(audit["valid_pixel_count"],3)
        self.assertEqual(audit["zero_pixel_count"],1)
        self.assertAlmostEqual(audit["mean"],5/3)
        self.assertEqual(audit["crs"],"EPSG:4326")

    def test_pixels_zero_nodata_outside_invalid_and_edges(self):
        with rasterio.open(self.paths["avg_rade9h"]) as ds:
            self.assertEqual(sample_point(ds,11.5,10.5),(0.,"ok"))
            self.assertEqual(sample_point(ds,11.5,11.5),(None,"nodata"))
            self.assertEqual(sample_point(ds,10.5,10.5),(2.,"ok"))
            self.assertEqual(sample_point(ds,12,10),(0.,"ok"))
            for lat,lon in [(10,10),(12,12),(0,0)]:
                self.assertEqual(sample_point(ds,lat,lon)[1],"outside_tile")
            for lat,lon in [(91,0),(0,181),(float("nan"),0),(None,0)]:
                self.assertEqual(sample_point(ds,lat,lon)[1],"invalid_coordinates")

    def test_projected_coordinate_transformation(self):
        x,y=transform("EPSG:4326","EPSG:3857",[10],[12])
        p=MemoryFile()
        self.addCleanup(p.close)
        with p.open(driver="GTiff",width=1,height=1,count=1,dtype="float32",crs="EPSG:3857",transform=from_origin(x[0]-100,y[0]+100,200,200)) as ds:
            ds.write(np.array([[7]],dtype="float32"),1)
        with p.open() as ds:
            self.assertEqual(sample_point(ds,12,10),(7.,"ok"))

    def test_alignment_coverage_and_missing_inputs(self):
        frame=pd.DataFrame(dict(measurement_id=["b","a","c","d"],timestamp_utc=["2025-01-01"]*4,
                                latitude=[11.5,10.5,10.5,0],longitude=[10.5,10.5,11.5,0]))
        result=extract(frame,self.paths)
        pd.testing.assert_frame_equal(frame,result[list(frame)])
        self.assertEqual(result.viirs_sample_status.tolist(),["ok","no_cloud_free_observations","low_cloud_free_coverage","outside_tile"])
        self.assertEqual(result.viirs_avg_rade9h.iloc[0],0)
        self.assertFalse(result.viirs_training_eligible.any())
        with self.assertRaises(ValueError):
            extract(frame.drop(columns="longitude"),self.paths)

    def test_optional_total_coverage_and_bad_grid(self):
        frame=pd.DataFrame(dict(measurement_id=["a"],timestamp_utc=["2025-01-01"],latitude=[11.5],longitude=[10.5]))
        result=extract(frame,{k:v for k,v in self.paths.items() if k != "cvg"})
        self.assertTrue(result.viirs_qc_pass.iloc[0])
        other=MemoryFile()
        self.addCleanup(other.close)
        with other.open(driver="GTiff",width=1,height=1,count=1,dtype="float32",crs="EPSG:4326",transform=from_origin(10,12,1,1)) as ds:
            ds.write(np.array([[4]],dtype="float32"),1)
        with self.assertRaises(ValueError):
            extract(frame,{**self.paths,"cf_cvg":other.name})


class RealVIIRSIntegrationTests(unittest.TestCase):
    def test_real_metadata_and_preserved_feature_alignment(self):
        audit=json.loads((ROOT/"reports/viirs_data_audit.json").read_text())
        self.assertEqual(set(audit),{"avg_rade9h","cf_cvg","cvg"})
        for info in audit.values():
            with rasterio.open(ROOT/info["copied_path"]) as ds:
                self.assertEqual([ds.width,ds.height],info["dimensions"])
                self.assertEqual(ds.crs.to_epsg(),4326)
                self.assertEqual(ds.count,1)
        original=pd.read_csv(ROOT/"data/processed/cleaned_data.csv",dtype={"measurement_id":"string","station_id":"string"})
        candidate=pd.read_csv(ROOT/"data/processed/sqm_viirs_candidate.csv",dtype={"measurement_id":"string","station_id":"string"})
        pd.testing.assert_frame_equal(original,candidate[list(original)],check_exact=False,rtol=1e-12)
        self.assertFalse(candidate.viirs_training_eligible.any())
        self.assertEqual(int(candidate.viirs_qc_pass.sum()),4)
        self.assertTrue(candidate.loc[candidate.viirs_sample_status.eq("outside_tile"),"viirs_avg_rade9h"].isna().all())

    def test_final_interface_baseline_and_unavailable_enhanced(self):
        # Baseline loads without satellite inputs and retains the established contract.
        predictor=BaselineSkyBrightnessPredictor()
        row=pd.read_csv(ROOT/"data/processed/real_prediction_inputs.csv").iloc[0]
        result=predictor.predict({k:row[k] for k in ("latitude","longitude","reported_elevation_m","date")})
        self.assertEqual(result["status"],"EXPERIMENTAL")
        self.assertIsNone(result["provenance"]["satellite_source"])
        with self.assertRaises(RuntimeError):
            SkyBrightnessPredictor()
