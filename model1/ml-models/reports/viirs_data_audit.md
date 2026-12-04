# Supplied VIIRS audit

Originals opened read-only. Copies verified by streaming SHA-256. Statistics scan every pixel; mask-valid finite pixels include zeros. NoData=None does not imply all radiance is usable: cf_cvg determines observation support.

Layer identities use embedded TIFFTAG_DOCUMENTNAME, numeric dtype/range, matching grids and EOG documentation, rather than external filenames alone. Band descriptions are absent. Vendor authenticity is not independently established.

**Temporal blocker:** external and embedded basenames claim 20250101–20251231, but source directories say npp_202501 and TIFF creation tags are 2025-02-20 (creation code c202502181200). A completed 2025 annual composite cannot be established from these contradictory tags. Do not relabel these files January or annual without vendor provenance.

[EOG product definitions](https://eogdata.mines.edu/products/vnl/index.html) and [VCMCFG catalog](https://developers.google.com/earth-engine/datasets/catalog/NOAA_VIIRS_DNB_MONTHLY_V1_VCMCFG) describe radiance and cloud-free counts. Radiance units are nW/cm²/sr; total cvg is a count, not a radiance feature.

## avg_rade9h

```json
{
  "filename": "SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.avg_rade9h.tif",
  "dimensions": [
    28800,
    15600
  ],
  "bands": 1,
  "descriptions": [
    null
  ],
  "crs": "EPSG:4326",
  "crs_wkt": "GEOGCS[\"WGS 84\",DATUM[\"WGS_1984\",SPHEROID[\"WGS 84\",6378137,298.257223563,AUTHORITY[\"EPSG\",\"7030\"]],AUTHORITY[\"EPSG\",\"6326\"]],PRIMEM[\"Greenwich\",0,AUTHORITY[\"EPSG\",\"8901\"]],UNIT[\"degree\",0.0174532925199433,AUTHORITY[\"EPSG\",\"9122\"]],AXIS[\"Latitude\",NORTH],AXIS[\"Longitude\",EAST],AUTHORITY[\"EPSG\",\"4326\"]]",
  "resolution": [
    0.0041666667,
    0.0041666667
  ],
  "bounds": [
    -60.00208333335,
    -64.99791718665,
    59.99791762665001,
    0.00208333335
  ],
  "nodata": null,
  "dtype": "float32",
  "valid_pixel_count": 449280000,
  "invalid_pixel_count": 0,
  "minimum": -1.5,
  "maximum": 47015.078125,
  "mean": 0.23425517382914182,
  "zero_pixel_count": 169994458,
  "negative_pixel_count": 339307,
  "transform": [
    0.0041666667,
    0.0,
    -60.00208333335,
    0.0,
    -0.0041666667,
    0.00208333335,
    0.0,
    0.0,
    1.0
  ],
  "profile": {
    "driver": "GTiff",
    "dtype": "float32",
    "nodata": "None",
    "width": "28800",
    "height": "15600",
    "count": "1",
    "crs": "EPSG:4326",
    "transform": "| 0.00, 0.00,-60.00|\n| 0.00,-0.00, 0.00|\n| 0.00, 0.00, 1.00|",
    "blockxsize": "28800",
    "blockysize": "1",
    "tiled": "False",
    "interleave": "band"
  },
  "band_tags": {},
  "tags": {
    "default": {
      "TIFFTAG_DOCUMENTNAME": "/eog/data/viirs/npp/npp_202501/composites/dnb/tiles/SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.avg_rade9h.tif",
      "TIFFTAG_IMAGEDESCRIPTION": "IDL TIFF file",
      "TIFFTAG_SOFTWARE": "IDL 8.7.2, Harris Geospatial Solutions, Inc.",
      "TIFFTAG_DATETIME": "2025:02:20 21:37:09",
      "TIFFTAG_XRESOLUTION": "100",
      "TIFFTAG_YRESOLUTION": "100",
      "TIFFTAG_RESOLUTIONUNIT": "2 (pixels/inch)",
      "AREA_OR_POINT": "Area"
    },
    "IMAGE_STRUCTURE": {
      "INTERLEAVE": "BAND"
    },
    "DERIVED_SUBDATASETS": {
      "DERIVED_SUBDATASET_1_NAME": "DERIVED_SUBDATASET:LOGAMPLITUDE:C:\\Users\\CBBC\\Desktop\\eclipsa\\SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.avg_rade9h.tif",
      "DERIVED_SUBDATASET_1_DESC": "log10 of amplitude of input bands from C:\\Users\\CBBC\\Desktop\\eclipsa\\SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.avg_rade9h.tif"
    }
  },
  "mask_flags": [
    [
      "1"
    ]
  ],
  "source_path": "C:\\Users\\CBBC\\Desktop\\eclipsa\\SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.avg_rade9h.tif",
  "copied_path": "data\\raw\\viirs\\supplied_2025_period_unverified\\avg_rade9h\\SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.avg_rade9h.tif",
  "sha256": "745a970da4228178ab6e50ccedd8d6e0dafb9438f24f661bc098ce10ee2a61be",
  "layer_identity": "avg_rade9h",
  "identity_confidence": "Embedded EOG document suffix + dtype/statistics/grid; not independent vendor authentication"
}
```

## cf_cvg

```json
{
  "filename": "SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.cf_cvg.tif",
  "dimensions": [
    28800,
    15600
  ],
  "bands": 1,
  "descriptions": [
    null
  ],
  "crs": "EPSG:4326",
  "crs_wkt": "GEOGCS[\"WGS 84\",DATUM[\"WGS_1984\",SPHEROID[\"WGS 84\",6378137,298.257223563,AUTHORITY[\"EPSG\",\"7030\"]],AUTHORITY[\"EPSG\",\"6326\"]],PRIMEM[\"Greenwich\",0,AUTHORITY[\"EPSG\",\"8901\"]],UNIT[\"degree\",0.0174532925199433,AUTHORITY[\"EPSG\",\"9122\"]],AXIS[\"Latitude\",NORTH],AXIS[\"Longitude\",EAST],AUTHORITY[\"EPSG\",\"4326\"]]",
  "resolution": [
    0.0041666667,
    0.0041666667
  ],
  "bounds": [
    -60.00208333335,
    -64.99791718665,
    59.99791762665001,
    0.00208333335
  ],
  "nodata": null,
  "dtype": "uint16",
  "valid_pixel_count": 449280000,
  "invalid_pixel_count": 0,
  "minimum": 0.0,
  "maximum": 23.0,
  "mean": 4.168251141826923,
  "zero_pixel_count": 169940127,
  "negative_pixel_count": 0,
  "transform": [
    0.0041666667,
    0.0,
    -60.00208333335,
    0.0,
    -0.0041666667,
    0.00208333335,
    0.0,
    0.0,
    1.0
  ],
  "profile": {
    "driver": "GTiff",
    "dtype": "uint16",
    "nodata": "None",
    "width": "28800",
    "height": "15600",
    "count": "1",
    "crs": "EPSG:4326",
    "transform": "| 0.00, 0.00,-60.00|\n| 0.00,-0.00, 0.00|\n| 0.00, 0.00, 1.00|",
    "blockxsize": "28800",
    "blockysize": "1",
    "tiled": "False",
    "interleave": "band"
  },
  "band_tags": {},
  "tags": {
    "default": {
      "TIFFTAG_DOCUMENTNAME": "/eog/data/viirs/npp/npp_202501/composites/dnb/tiles/SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.cf_cvg.tif",
      "TIFFTAG_IMAGEDESCRIPTION": "IDL TIFF file",
      "TIFFTAG_SOFTWARE": "IDL 8.7.2, Harris Geospatial Solutions, Inc.",
      "TIFFTAG_DATETIME": "2025:02:20 21:39:49",
      "TIFFTAG_XRESOLUTION": "100",
      "TIFFTAG_YRESOLUTION": "100",
      "TIFFTAG_RESOLUTIONUNIT": "2 (pixels/inch)",
      "AREA_OR_POINT": "Area"
    },
    "IMAGE_STRUCTURE": {
      "INTERLEAVE": "BAND"
    },
    "DERIVED_SUBDATASETS": {
      "DERIVED_SUBDATASET_1_NAME": "DERIVED_SUBDATASET:LOGAMPLITUDE:C:\\Users\\CBBC\\Desktop\\eclipsa\\SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.cf_cvg.tif",
      "DERIVED_SUBDATASET_1_DESC": "log10 of amplitude of input bands from C:\\Users\\CBBC\\Desktop\\eclipsa\\SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.cf_cvg.tif"
    }
  },
  "mask_flags": [
    [
      "1"
    ]
  ],
  "source_path": "C:\\Users\\CBBC\\Desktop\\eclipsa\\SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.cf_cvg.tif",
  "copied_path": "data\\raw\\viirs\\supplied_2025_period_unverified\\cf_cvg\\SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.cf_cvg.tif",
  "sha256": "906b83bc6e7e986cd0eb41a3f1b74d721e14bc8e496df3d2f81b927129a90bd7",
  "layer_identity": "cf_cvg",
  "identity_confidence": "Embedded EOG document suffix + dtype/statistics/grid; not independent vendor authentication"
}
```

## cvg

```json
{
  "filename": "SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.cvg.tif",
  "dimensions": [
    28800,
    15600
  ],
  "bands": 1,
  "descriptions": [
    null
  ],
  "crs": "EPSG:4326",
  "crs_wkt": "GEOGCS[\"WGS 84\",DATUM[\"WGS_1984\",SPHEROID[\"WGS 84\",6378137,298.257223563,AUTHORITY[\"EPSG\",\"7030\"]],AUTHORITY[\"EPSG\",\"6326\"]],PRIMEM[\"Greenwich\",0,AUTHORITY[\"EPSG\",\"8901\"]],UNIT[\"degree\",0.0174532925199433,AUTHORITY[\"EPSG\",\"9122\"]],AXIS[\"Latitude\",NORTH],AXIS[\"Longitude\",EAST],AUTHORITY[\"EPSG\",\"4326\"]]",
  "resolution": [
    0.0041666667,
    0.0041666667
  ],
  "bounds": [
    -60.00208333335,
    -64.99791718665,
    59.99791762665001,
    0.00208333335
  ],
  "nodata": null,
  "dtype": "uint16",
  "valid_pixel_count": 449280000,
  "invalid_pixel_count": 0,
  "minimum": 0.0,
  "maximum": 24.0,
  "mean": 10.997111249109686,
  "zero_pixel_count": 143084796,
  "negative_pixel_count": 0,
  "transform": [
    0.0041666667,
    0.0,
    -60.00208333335,
    0.0,
    -0.0041666667,
    0.00208333335,
    0.0,
    0.0,
    1.0
  ],
  "profile": {
    "driver": "GTiff",
    "dtype": "uint16",
    "nodata": "None",
    "width": "28800",
    "height": "15600",
    "count": "1",
    "crs": "EPSG:4326",
    "transform": "| 0.00, 0.00,-60.00|\n| 0.00,-0.00, 0.00|\n| 0.00, 0.00, 1.00|",
    "blockxsize": "28800",
    "blockysize": "1",
    "tiled": "False",
    "interleave": "band"
  },
  "band_tags": {},
  "tags": {
    "default": {
      "TIFFTAG_DOCUMENTNAME": "/eog/data/viirs/npp/npp_202501/composites/dnb/tiles/SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.cvg.tif",
      "TIFFTAG_IMAGEDESCRIPTION": "IDL TIFF file",
      "TIFFTAG_SOFTWARE": "IDL 8.7.2, Harris Geospatial Solutions, Inc.",
      "TIFFTAG_DATETIME": "2025:02:20 21:42:06",
      "TIFFTAG_XRESOLUTION": "100",
      "TIFFTAG_YRESOLUTION": "100",
      "TIFFTAG_RESOLUTIONUNIT": "2 (pixels/inch)",
      "AREA_OR_POINT": "Area"
    },
    "IMAGE_STRUCTURE": {
      "INTERLEAVE": "BAND"
    },
    "DERIVED_SUBDATASETS": {
      "DERIVED_SUBDATASET_1_NAME": "DERIVED_SUBDATASET:LOGAMPLITUDE:C:\\Users\\CBBC\\Desktop\\eclipsa\\SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.cvg.tif",
      "DERIVED_SUBDATASET_1_DESC": "log10 of amplitude of input bands from C:\\Users\\CBBC\\Desktop\\eclipsa\\SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.cvg.tif"
    }
  },
  "mask_flags": [
    [
      "1"
    ]
  ],
  "source_path": "C:\\Users\\CBBC\\Desktop\\eclipsa\\SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.cvg.tif",
  "copied_path": "data\\raw\\viirs\\supplied_2025_period_unverified\\cvg\\SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.cvg.tif",
  "sha256": "eabce5859c81813cc6bed44727a085c31cd46b1506fc42ffd8bcb6000174029a",
  "layer_identity": "cvg",
  "identity_confidence": "Embedded EOG document suffix + dtype/statistics/grid; not independent vendor authentication"
}
```

