// AstroGaze Model 1. First run with CHECK_ONLY = true to review the image inventory.
var CHECK_ONLY = true;
var ASSET_ID = 'projects/YOUR_PROJECT/assets/viirs_extraction_requests';
var PRODUCT = 'VCMCFG'; // Set VCMSLCFG for a separate comparison export.
var REFERENCE_LAG_MONTHS = 0; // Same-month retrospective extraction. Use 3 for the Python model's policy.
var ONLY_MONTH = ''; // Optional observation month, for example '2025-01'.
var DRIVE_FOLDER = 'AstroGaze';

var PREFIX = 'NOAA/VIIRS/DNB/MONTHLY_V1/';
var PRODUCTS = ['VCMCFG', 'VCMSLCFG'];
var MONTHS = [
  '2025-01', '2025-02', '2025-03', '2025-04', '2025-05', '2025-06',
  '2025-07', '2025-08', '2025-09', '2025-10', '2025-11', '2025-12'
];
var RADII_KM = [1, 5, 10];
var JOIN_COLUMNS = [
  'request_id', 'coordinate_site', 'latitude', 'longitude', 'year_month',
  'source_measurement_ids', 'source_measurement_count'
];
var COLUMNS = JOIN_COLUMNS.concat([
  'viirs_product', 'satellite_reference_month', 'satellite_reference_start_utc',
  'satellite_reference_end_utc_exclusive', 'viirs_image_count', 'viirs_image_id',
  'extraction_status', 'avg_rad', 'cf_cvg'
]);
RADII_KM.forEach(function(radius) {
  var suffix = '_' + radius + 'km';
  COLUMNS.push('radiance' + suffix, 'cf_cvg' + suffix, 'valid_pixel_count' + suffix,
    'coverage_pixel_count' + suffix);
});

if (PRODUCTS.indexOf(PRODUCT) < 0) {
  throw new Error('Choose VCMCFG or VCMSLCFG.');
}
if (REFERENCE_LAG_MONTHS !== 0 && REFERENCE_LAG_MONTHS !== 3) {
  throw new Error('Choose a reference lag of 0 or 3 months.');
}
if (ONLY_MONTH && MONTHS.indexOf(ONLY_MONTH) < 0) {
  throw new Error('ONLY_MONTH must be an observation month found in the request CSV.');
}
if (!CHECK_ONLY && ASSET_ID.indexOf('YOUR_PROJECT') !== -1) {
  throw new Error('Set ASSET_ID to the uploaded Earth Engine table asset.');
}

function monthlyImages(product, start) {
  return ee.ImageCollection(PREFIX + product).filterDate(start, start.advance(1, 'month'));
}

function inventoryRow(observationMonth, lag) {
  var start = ee.Date(observationMonth + '-01').advance(-lag, 'month');
  var properties = {
    year_month: observationMonth,
    reference_month: start.format('yyyy-MM', 'UTC'),
    reference_start: start.format('yyyy-MM-dd', 'UTC'),
    reference_end: start.advance(1, 'month').format('yyyy-MM-dd', 'UTC')
  };
  PRODUCTS.forEach(function(product) {
    var images = monthlyImages(product, start);
    properties[product + '_count'] = images.size();
    properties[product + '_image_indexes'] = images.aggregate_array('system:index');
  });
  return ee.Feature(null, properties);
}

function makeInventory(lag) {
  return ee.FeatureCollection(MONTHS.map(function(month) {
    return inventoryRow(month, lag);
  }));
}

function pointOf(feature) {
  return ee.Geometry.Point([ee.Number(feature.get('longitude')), ee.Number(feature.get('latitude'))]);
}

function hasValue(value) {
  return ee.Number(ee.Algorithms.If(ee.Algorithms.IsEqual(value, null), 0, 1));
}

function numberForCheck(value) {
  // Internal predicate only. The exported observation stays null.
  return ee.Number(ee.Algorithms.If(hasValue(value), value, 0));
}

function bufferFeatures(features, radiance, coverage, valid, grid, radius) {
  var suffix = '_' + radius + 'km';
  var buffered = features.map(function(feature) {
    return feature.setGeometry(pointOf(feature).buffer(radius * 1000, 1));
  });
  var bands = radiance.rename('radiance' + suffix)
    .addBands(coverage.rename('cf_cvg' + suffix))
    .addBands(valid.rename('valid' + suffix));
  // Weighted reducers would include boundary pixels by fractional area.
  var reducer = ee.Reducer.mean().unweighted().combine({
    reducer2: ee.Reducer.sum().unweighted(), sharedInputs: true
  }).combine({reducer2: ee.Reducer.count(), sharedInputs: true});
  var stats = bands.reduceRegions({
    collection: buffered, reducer: reducer, crs: grid, maxPixelsPerRegion: 50000
  });
  return stats.map(function(feature) {
    var covered = numberForCheck(feature.get('cf_cvg' + suffix + '_count'));
    return feature.set('radiance' + suffix, feature.get('radiance' + suffix + '_mean'))
      .set('cf_cvg' + suffix, feature.get('cf_cvg' + suffix + '_mean'))
      .set('valid_pixel_count' + suffix,
        ee.Algorithms.If(covered.gt(0), feature.get('valid' + suffix + '_sum'), null))
      .set('coverage_pixel_count' + suffix, ee.Algorithms.If(covered.gt(0), covered, null))
      .setGeometry(pointOf(feature));
  });
}

function extractImage(features, image) {
  var rawRadiance = image.select('avg_rad');
  var coverage = image.select('cf_cvg');
  var grid = rawRadiance.projection();
  // This fills a Boolean mask only. Coverage observations retain their source mask.
  var valid = coverage.gt(0).and(rawRadiance.mask().unmask(0, false));
  var radiance = rawRadiance.updateMask(valid);
  var sampled = radiance.addBands(coverage).reduceRegions({
    collection: features, reducer: ee.Reducer.first(), crs: grid, maxPixelsPerRegion: 10
  });
  RADII_KM.forEach(function(radius) {
    sampled = bufferFeatures(sampled, radiance, coverage, valid, grid, radius);
  });
  return sampled.map(function(feature) {
    var pointValid = hasValue(feature.get('avg_rad')); // A measured zero is valid.
    var count = ee.Number(0);
    RADII_KM.forEach(function(radius) {
      count = count.add(numberForCheck(feature.get('valid_pixel_count_' + radius + 'km')).gt(0));
    });
    var status = ee.Algorithms.If(pointValid,
      ee.Algorithms.If(count.eq(3), 'ok',
        ee.Algorithms.If(count.gt(0), 'partial_buffer_coverage', 'point_only')),
      ee.Algorithms.If(count.gt(0), 'buffer_only', 'no_valid_pixels'));
    return feature.set('extraction_status', status);
  });
}

function outputRecord(feature, entry, imageId) {
  var record = {
    viirs_product: PREFIX + PRODUCT,
    satellite_reference_month: entry.reference_month,
    satellite_reference_start_utc: entry.reference_start,
    satellite_reference_end_utc_exclusive: entry.reference_end,
    viirs_image_count: entry[PRODUCT + '_count'],
    viirs_image_id: imageId
  };
  // Flat output with explicit columns. Missing image/pixel properties export as blank cells.
  return ee.Feature(null, feature.toDictionary()).set(record);
}

var observationInventory = makeInventory(0);
print('2025 observation months. Open rows to see both exact image counts and indexes:', observationInventory);
var referenceInventory = REFERENCE_LAG_MONTHS === 0 ? observationInventory : makeInventory(REFERENCE_LAG_MONTHS);
if (REFERENCE_LAG_MONTHS !== 0) {
  print('Additional inventory for the lagged satellite reference periods:', referenceInventory);
}

if (!CHECK_ONLY) {
  // The local CSV contains a row for every source measurement. Use its shared request IDs
  // to sample each exact coordinate-month once. All members share the same ID list.
  var uploaded = ee.FeatureCollection(ASSET_ID);
  var requests = uploaded.select(JOIN_COLUMNS).distinct(['request_id']).map(function(feature) {
    return feature.setGeometry(pointOf(feature));
  });
  print('Input measurements (expected 1421):', uploaded.size());
  print('Unique extraction requests (expected 1354):', requests.size());
  print('Unique request counts by observation month:', requests.aggregate_histogram('year_month'));

  referenceInventory.evaluate(function(result, error) {
    if (error || !result) {
      print('Image inventory failed. No export tasks were created.', error);
      return;
    }
    result.features.forEach(function(row) {
      var entry = row.properties;
      if (ONLY_MONTH && entry.year_month !== ONLY_MONTH) return;
      var group = requests.filter(ee.Filter.eq('year_month', entry.year_month));
      var count = entry[PRODUCT + '_count'];
      var imageId = null;
      if (count === 1) {
        var image = ee.Image(monthlyImages(PRODUCT, ee.Date(entry.reference_start)).first());
        imageId = PREFIX + PRODUCT + '/' + entry[PRODUCT + '_image_indexes'][0];
        group = extractImage(group, image);
      } else {
        var status = count === 0 ? 'monthly_image_missing' : 'multiple_monthly_images';
        group = group.map(function(feature) {
          return feature.set('extraction_status', status);
        });
      }
      var output = group.map(function(feature) {
        return outputRecord(feature, entry, imageId);
      });
      var label = 'astrogaze_viirs_' + PRODUCT + '_lag' + REFERENCE_LAG_MONTHS +
        '_' + entry.year_month.replace('-', '_');
      Export.table.toDrive({
        collection: output, description: label, fileNamePrefix: label,
        folder: DRIVE_FOLDER, fileFormat: 'CSV', selectors: COLUMNS
      });
    });
    print('Exports are ready in Tasks. Each task covers one observation month.');
  });
}

