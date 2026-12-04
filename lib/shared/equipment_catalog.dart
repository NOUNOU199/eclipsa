import 'models.dart';
import 'repositories.dart';

class BundledEquipmentCatalog implements EquipmentCatalogRepository {
  const BundledEquipmentCatalog();

  @override
  List<EquipmentCatalogEntry> search(String query, {EquipmentKind? kind}) {
    final words = query.trim().toLowerCase().split(RegExp(r'\s+'));
    return entries.where((entry) {
      final searchable = '${entry.maker} ${entry.model} ${entry.kind.name}'
          .toLowerCase();
      return (kind == null || entry.kind == kind) &&
          words.every(searchable.contains);
    }).toList();
  }

  static const entries = [
    EquipmentCatalogEntry(
      id: 'celestron-5se',
      maker: 'Celestron',
      model: 'NexStar 5SE',
      kind: EquipmentKind.telescope,
      specifications: {
        'Aperture': '125 mm',
        'Focal length': '1250 mm',
        'Optical design': 'Schmidt-Cassegrain',
      },
      manufacturerUrl:
          'https://www.celestron.com/products/nexstar-5se-computerized-telescope',
    ),
    EquipmentCatalogEntry(
      id: 'sony-ilce7m3',
      maker: 'Sony',
      model: 'α7 III (ILCE-7M3)',
      kind: EquipmentKind.camera,
      specifications: {
        'Sensor format': '35 mm full frame',
        'Effective resolution': '24.2 MP',
        'Mount': 'Sony E',
      },
      manufacturerUrl:
          'https://www.sony.com/electronics/support/e-mount-body-ilce-7-series/ilce-7m3/specifications',
    ),
    EquipmentCatalogEntry(
      id: 'sony-sel20f18g',
      maker: 'Sony',
      model: 'FE 20 mm F1.8 G',
      kind: EquipmentKind.lens,
      specifications: {
        'Focal length': '20 mm',
        'Maximum aperture': 'f/1.8',
        'Mount': 'Sony E',
      },
      manufacturerUrl:
          'https://electronics.sony.com/imaging/lenses/all-e-mount/p/sel20f18g',
    ),
    EquipmentCatalogEntry(
      id: 'celestron-trailseeker-8x42',
      maker: 'Celestron',
      model: 'TrailSeeker 8×42',
      kind: EquipmentKind.binoculars,
      specifications: {'Magnification': '8×', 'Objective diameter': '42 mm'},
      manufacturerUrl:
          'https://www.celestron.com/products/trailseeker-8x42mm-roof-binoculars',
    ),
    EquipmentCatalogEntry(
      id: 'celestron-ultima-65',
      maker: 'Celestron',
      model: 'Ultima 65',
      kind: EquipmentKind.spottingScope,
      specifications: {
        'Magnification': '18–55×',
        'Objective diameter': '65 mm',
        'Viewing angle': '45°',
      },
      manufacturerUrl:
          'https://www.celestron.com/products/ultima-18-55x65mm-angled-zoom-spotting-scope',
    ),
    EquipmentCatalogEntry(
      id: 'skywatcher-staradventurer-2i',
      maker: 'Sky-Watcher',
      model: 'Star Adventurer 2i Pro Pack',
      kind: EquipmentKind.mount,
      specifications: {
        'Mount type': 'Equatorial camera tracker',
        'Payload capacity': '11 lb',
      },
      manufacturerUrl:
          'https://www.skywatcherusa.com/products/star-adventurer-pro-pack',
    ),
    EquipmentCatalogEntry(
      id: 'celestron-omni-32',
      maker: 'Celestron',
      model: 'Omni 32 mm',
      kind: EquipmentKind.eyepiece,
      specifications: {'Focal length': '32 mm', 'Barrel diameter': '1.25 in'},
      manufacturerUrl:
          'https://www.celestron.com/products/omni-32-mm-eyepiece-125in',
    ),
    EquipmentCatalogEntry(
      id: 'celestron-moon-filter',
      maker: 'Celestron',
      model: 'Moon Filter',
      kind: EquipmentKind.filter,
      specifications: {'Thread size': '1.25 in'},
      manufacturerUrl: 'https://www.celestron.com/products/moon-filter-125in',
    ),
    EquipmentCatalogEntry(
      id: 'celestron-phone-adapter',
      maker: 'Celestron',
      model: 'Basic Smartphone Adapter',
      kind: EquipmentKind.accessory,
      specifications: {'Compatible eyepiece class': '1.25 in'},
      manufacturerUrl:
          'https://www.celestron.com/products/basic-smartphone-adapter-1-25',
    ),
  ];
}
