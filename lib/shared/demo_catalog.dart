import 'models.dart';

const homeOrigin = Coordinates(36.7538, 3.0588);
const demoObserver = ObserverProfile(
  user: User(id: 'local', username: 'nightobserver'),
  name: 'Night Observer',
  bio: 'Making time for the night sky.',
);
const demoObservers = [
  ObserverProfile(
    user: User(id: 'leila', username: 'leilaskies'),
    name: 'Leila Benali',
    bio: 'Deep-sky imaging and long nights in the Atlas.',
    followers: 128,
    following: 23,
  ),
  ObserverProfile(
    user: User(id: 'sam', username: 'samobserves'),
    name: 'Sam Haddad',
    bio: 'Visual observing, double stars and lunar sketches.',
    followers: 64,
    following: 32,
  ),
];
const demoLocations = [
  ObservationLocation(coordinates: homeOrigin, name: 'Algiers'),
  ObservationLocation(
    coordinates: Coordinates(36.4765, 2.8281),
    name: 'Chréa',
    terrain: 'Mountain terrain',
  ),
  ObservationLocation(
    coordinates: Coordinates(36.3885, 2.7603),
    name: 'Atlas foothills',
    terrain: 'Foothills',
  ),
  ObservationLocation(
    coordinates: Coordinates(34.6746, 3.2504),
    name: 'Djelfa',
    terrain: 'High plateau',
  ),
  ObservationLocation(
    coordinates: Coordinates(35.6971, -0.6308),
    name: 'Oran',
    terrain: 'Coastal terrain',
  ),
];
const demoCatalog = [
  CelestialTarget(
    id: 'M31',
    name: 'Andromeda Galaxy',
    kind: TargetKind.galaxy,
    description:
        'Our nearest major galactic neighbor. Look for a soft, elongated glow around its bright core.',
    constellation: 'Andromeda',
    image: 'andromeda.jpg',
    magnitude: 3.4,
    angularSize: '190′ × 60′',
    visibility: AstronomicalVisibility(label: 'Evening in the demo scenario'),
    suitableEquipment: ['Binoculars', 'Wide-field telescope'],
  ),
  CelestialTarget(
    id: 'M42',
    name: 'Orion Nebula',
    kind: TargetKind.nebula,
    description:
        'A stellar nursery in Orion’s sword. Look for the Trapezium at the heart of the glowing gas.',
    constellation: 'Orion',
    image: 'orion.jpg',
    magnitude: 4,
    angularSize: '65′ × 60′',
    visibility: AstronomicalVisibility(label: 'Later in the demo evening'),
    suitableEquipment: ['Binoculars', 'Telescope'],
  ),
  CelestialTarget(
    id: 'JUP',
    name: 'Jupiter',
    kind: TargetKind.planet,
    description:
        'A gas giant with bright cloud belts and four large moons that change position from night to night.',
    constellation: 'Varies with date',
    image: 'jupiter.jpg',
    visibility: AstronomicalVisibility(label: 'Available in the demo scenario'),
    suitableEquipment: ['Telescope', 'Medium-power eyepiece'],
  ),
  CelestialTarget(
    id: 'M45',
    name: 'Pleiades',
    kind: TargetKind.cluster,
    description:
        'A compact group of young blue stars, also known as the Seven Sisters.',
    constellation: 'Taurus',
    image: '',
    magnitude: 1.6,
    angularSize: '110′',
    suitableEquipment: ['Binoculars'],
  ),
  CelestialTarget(
    id: 'VEGA',
    name: 'Vega',
    kind: TargetKind.star,
    description:
        'A bright blue-white star in Lyra and a corner of the Summer Triangle.',
    constellation: 'Lyra',
    image: '',
    magnitude: 0.03,
    suitableEquipment: ['Naked eye', 'Binoculars'],
  ),
  CelestialTarget(
    id: 'MOON',
    name: 'Moon',
    kind: TargetKind.other,
    description:
        'Trace the terminator to see long shadows bring lunar craters and mountain ranges into relief.',
    constellation: 'Varies with date',
    image: '',
    suitableEquipment: ['Binoculars', 'Telescope'],
  ),
];
const demoGear = [
  Equipment(
    id: 'demo-scope',
    name: '80 mm refractor',
    kind: EquipmentKind.telescope,
  ),
  Equipment(
    id: 'demo-mount',
    name: 'Alt-azimuth mount',
    kind: EquipmentKind.mount,
  ),
  Equipment(
    id: 'demo-eyepiece',
    name: '25 mm eyepiece',
    kind: EquipmentKind.eyepiece,
  ),
  Equipment(
    id: 'demo-filter',
    name: 'Moon filter',
    kind: EquipmentKind.filter,
    optional: true,
  ),
];

const demoDarkness = SkyDarkness(
  source: DataSource.demo,
  bortle: 4,
  lightPollution: 'Rural / suburban transition',
  explanation:
      'This illustrative Bortle class belongs to the demo scenario. Live light-pollution maps and sky brightness readings require a data source.',
);
const noDarkness = SkyDarkness(
  source: DataSource.unavailable,
  explanation:
      'No sky brightness or darkness data is available for these coordinates. A connected sky brightness layer can provide an estimate.',
);
