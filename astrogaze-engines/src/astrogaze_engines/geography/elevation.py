"""Optional local DEM sampling and finite-difference terrain slope, with explicit datum."""
from pathlib import Path
import numpy as np
from ..contracts import QualityFlag
from ..adapters.providers.local import provenance


class RasterDEM:
    def __init__(self,path,source,vertical_datum):
        self.path=str(path); self.source=source; self.vertical_datum=vertical_datum
        if not vertical_datum: raise ValueError("DEM vertical datum must be documented")

    def terrain(self,site,as_of_utc):
        import rasterio
        from rasterio.warp import transform
        from rasterio.windows import Window
        from .engine import great_circle_km
        try:
            with rasterio.open(self.path) as ds:
                x,y=transform("EPSG:4326",ds.crs,[site.longitude],[site.latitude])
                row,col=ds.index(x[0],y[0])
                if not (1<=row<ds.height-1 and 1<=col<ds.width-1): raise ValueError("DEM edge or out of coverage")
                data=ds.read(1,window=Window(col-1,row-1,3,3),masked=True)
                if np.ma.getmaskarray(data).any() or not np.isfinite(data).all(): raise ValueError("DEM NoData")
                xs,ys=zip(*[ds.xy(r,c) for r,c in [(row,col-1),(row,col+1),(row-1,col),(row+1,col)]])
                lon,lat=transform(ds.crs,"EPSG:4326",xs,ys)
                dx=1000*great_circle_km(lat[0],lon[0],lat[1],lon[1])
                dy=1000*great_circle_km(lat[2],lon[2],lat[3],lon[3])
                slope=float(np.degrees(np.arctan(np.hypot((float(data[1,2])-float(data[1,0]))/dx,(float(data[2,1])-float(data[0,1]))/dy))))
                return {"elevation_m":float(data[1,1]),"slope_deg":slope,"provenance":provenance(self.source,
                    "local DEM metre heights; 3x3 finite-difference slope",as_of_utc,QualityFlag.PARTIAL,
                    units={"elevation":"m","slope":"deg"},limitations=[f"Vertical datum: {self.vertical_datum}","Terrain slope does not certify access or local skyline"])}
        except (OSError,ValueError):
            return {"elevation_m":None,"slope_deg":None,"provenance":provenance(self.source,"DEM_UNAVAILABLE",as_of_utc,QualityFlag.UNAVAILABLE)}
