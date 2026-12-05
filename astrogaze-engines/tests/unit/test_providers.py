from pathlib import Path
import json
import numpy as np
import pytest
from rasterio.io import MemoryFile
from rasterio.transform import from_origin
from astrogaze_engines.contracts import *
from astrogaze_engines.geography.elevation import RasterDEM
from astrogaze_engines.geography import GeographyEngine
from astrogaze_engines.astronomy.catalogue import OpenNGCCatalogue
from astrogaze_engines.adapters.providers.local import OSMGeoJSONSites
from astrogaze_engines.demo import PROJECT


def test_real_cached_catalogue(now):
    cat=OpenNGCCatalogue(PROJECT/'scenarios/catalogue_reference.json',now)
    ring=cat.resolve('M57');m31=cat.resolve('M31')
    assert ring.ra_deg==pytest.approx(283.395875,abs=1e-5)
    assert m31.dec_deg==pytest.approx(41.2690556,abs=1e-5)
    assert ring.category==TargetCategory.NEBULA
    assert cat.resolve('not-a-real-id') is None


def test_dem_transformation_slope_and_nodata(site,now):
    with MemoryFile() as mem:
        with mem.open(driver='GTiff',width=3,height=3,count=1,dtype='float32',crs='EPSG:4326',
            transform=from_origin(2.985,36.715,.01,.01),nodata=-9999) as ds:
            ds.write(np.full((3,3),100,dtype='float32'),1)
        result=RasterDEM(mem.name,'SYNTHETIC DEM TEST','test vertical datum').terrain(site,now)
        assert result['elevation_m']==100 and result['slope_deg']==0
        outside=site.model_copy(update={'latitude':0,'longitude':0})
        assert RasterDEM(mem.name,'fixture','datum').terrain(outside,now)['elevation_m'] is None


def test_network_failure_does_not_crash_local_geography(request_data,site):
    class Failing:
        def discover(self,*a): raise OSError('offline')
        def profile(self,*a): raise OSError('offline')
        def route(self,*a): raise OSError('offline')
    req=request_data.model_copy(update={'candidates':[site.model_copy(update={'latitude':37})]})
    geo=GeographyEngine(discovery=Failing(),horizon=Failing(),routing=Failing()).candidates(req)
    assert geo.sites[0].hard_failures==['ROUTE_UNAVAILABLE']
    assert 'HORIZON_PROVIDER_UNAVAILABLE' in geo.quality_flags


def test_osm_does_not_invent_permission(monkeypatch,request_data,now):
    payload={'features':[{'id':'node/1','properties':{'name':'Fixture park','access':'yes'},
        'geometry':{'type':'Point','coordinates':[3,36]}},
        {'id':'node/2','properties':{'access':'private'},'geometry':{'type':'Point','coordinates':[3,36]}}]}
    monkeypatch.setattr(Path,'read_text',lambda *a,**k:json.dumps(payload))
    sites=OSMGeoJSONSites('fixture.geojson',now).discover(request_data)
    assert sites[0].access_status=='UNKNOWN' and sites[1].access_status=='PRIVATE'
    assert sites[0].walk_distance_m is None
