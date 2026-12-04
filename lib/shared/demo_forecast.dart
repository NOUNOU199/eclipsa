import 'demo_catalog.dart';
import 'models.dart';

ObservationForecast demoForecast(
  Coordinates point,
  DateTime night,
  AtmosphericConditions conditions,
) {
  if (!demoLocations.any((site) => site.coordinates == point) ||
      conditions.source == DataSource.unavailable) {
    return ObservationForecast(point: point, source: DataSource.unavailable);
  }

  final overcast = conditions.cloudPercent == 89;
  final evening = DateTime(night.year, night.month, night.day, 20);
  final hours = <HourlyConditions>[
    for (final (index, cloud)
        in (overcast
                ? [84, 87, 89, 96, 93, 90, 88, 86]
                : [26, 20, 14, 13, 18, 23, 28, 33])
            .indexed)
      HourlyConditions(
        time: evening.add(Duration(hours: index)),
        cloudPercent: cloud,
        suitability: (overcast
            ? [24, 20, 18, 12, 15, 18, 20, 22]
            : [63, 73, 84, 88, 85, 75, 69, 60])[index],
      ),
  ];
  final recommended = overcast
      ? null
      : ObservationWindow(start: hours[2].time, end: hours[5].time);
  return ObservationForecast(
    point: point,
    source: DataSource.demo,
    issuedAt: DateTime(night.year, night.month, night.day, 12),
    provenance: 'AstroGaze forecast fixture',
    summary: conditions.summary,
    moonPhase: 'Waxing crescent',
    overall: overcast ? 18 : 84,
    atmosphere: overcast ? 21 : 82,
    darkness: ObservationWindow(
      start: evening.add(const Duration(hours: 1)),
      end: evening.add(const Duration(hours: 9)),
    ),
    recommended: recommended,
    hours: hours,
    readings: [
      const ForecastReading(
        label: 'Temperature',
        value: '12 °C',
        interpretation: 'Cool',
        impact: 'Give optics time to settle before high magnification.',
      ),
      const ForecastReading(
        label: 'Humidity',
        value: '46 %',
        interpretation: 'Moderate',
        impact: 'Moisture can accumulate on exposed glass.',
      ),
      const ForecastReading(
        label: 'Dew point',
        value: '1 °C',
        interpretation: 'Below air temperature',
        impact: 'Glass near the dew point can fog.',
      ),
      const ForecastReading(
        label: 'Condensation risk',
        value: 'Low',
        interpretation: 'Large temperature margin in this fixture',
        impact: 'Carry a dew shield if optics cool through the night.',
      ),
      ForecastReading(
        label: 'Total cloud cover',
        value: overcast ? '89 %' : '14 %',
        interpretation: overcast ? 'Most of the sky covered' : 'Mostly clear',
        impact: 'Clouds can block targets and interrupt exposures.',
      ),
      ForecastReading(
        label: 'Low cloud',
        value: overcast ? '78 %' : '6 %',
        interpretation: overcast ? 'Extensive' : 'Sparse',
        impact: 'Low clouds can obscure an entire sector.',
      ),
      ForecastReading(
        label: 'Mid-level cloud',
        value: overcast ? '63 %' : '4 %',
        interpretation: overcast ? 'Widespread' : 'Sparse',
        impact: 'Variable cover can break long imaging sequences.',
      ),
      ForecastReading(
        label: 'High cloud',
        value: overcast ? '55 %' : '10 %',
        interpretation: overcast ? 'Frequent' : 'Thin patches',
        impact: 'High cloud can reduce contrast and scatter bright light.',
      ),
      ForecastReading(
        label: 'Seeing',
        value: overcast ? 'Poor' : 'Steady',
        interpretation: 'Subjective stability category',
        impact: 'Turbulence softens fine planetary detail.',
      ),
      ForecastReading(
        label: 'Transparency',
        value: overcast ? 'Low' : 'Good',
        interpretation: 'Qualitative sky clarity',
        impact: 'Clearer air reveals fainter deep-sky objects.',
      ),
      const ForecastReading(
        label: 'Atmospheric extinction',
        impact:
            'Absorption and scattering dim objects, especially near the horizon.',
      ),
      const ForecastReading(
        label: 'Wind speed',
        value: '9 km/h',
        interpretation: 'Light breeze',
        impact: 'Wind can vibrate the mount and smear exposures.',
      ),
      const ForecastReading(
        label: 'Wind direction',
        value: 'NW',
        interpretation: 'From northwest',
        impact: 'Set up on the sheltered side when possible.',
      ),
      const ForecastReading(
        label: 'Wind gusts',
        value: '16 km/h',
        interpretation: 'Occasional stronger bursts',
        impact: 'Check tripod stability during exposures.',
      ),
      ForecastReading(
        label: 'Precipitation probability',
        value: overcast ? '35 %' : '5 %',
        interpretation: overcast ? 'Showers possible' : 'Low chance',
        impact: 'Rain can damage unprotected equipment.',
      ),
      const ForecastReading(
        label: 'Atmospheric visibility',
        value: '16 km',
        interpretation: 'Good near-surface visibility',
        impact: 'Surface haze can mute low-altitude targets.',
      ),
      const ForecastReading(
        label: 'Dust and aerosols',
        impact: 'Fine particles scatter light and lower contrast.',
      ),
      const ForecastReading(
        label: 'Moon illumination',
        value: '22 %',
        interpretation: 'Waxing crescent',
        impact: 'A bright Moon can wash out faint extended targets.',
      ),
      const ForecastReading(
        label: 'Lunar interference',
        value: 'Low',
        interpretation: 'Outside the primary fixture window',
        impact: 'Observe faint targets when lunar glare is lowest.',
      ),
      const ForecastReading(
        label: 'Astronomical darkness',
        value: '21:00–05:00',
        interpretation: 'Illustrative window',
        impact: 'Full darkness generally favors faint targets.',
      ),
    ],
  );
}

const forecastParameters = <ForecastReading>[
  ForecastReading(label: 'Temperature', impact: 'Optical acclimation'),
  ForecastReading(
    label: 'Humidity and dew point',
    impact: 'Condensation on optics',
  ),
  ForecastReading(
    label: 'Total and layered cloud',
    impact: 'Interrupted visibility',
  ),
  ForecastReading(
    label: 'Seeing, transparency and extinction',
    impact: 'Image sharpness and contrast',
  ),
  ForecastReading(
    label: 'Wind, gusts and precipitation',
    impact: 'Equipment stability and protection',
  ),
  ForecastReading(
    label: 'Visibility, dust and aerosols',
    impact: 'Near-horizon contrast',
  ),
  ForecastReading(
    label: 'Moon and astronomical darkness',
    impact: 'Background brightness',
  ),
];
