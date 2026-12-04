import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

final photoLibraryProvider = Provider((ref) => PhotoLibrary(ImagePicker()));

class PhotoLibrary {
  PhotoLibrary(this.picker);
  final ImagePicker picker;

  Future<String?> pick() async {
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      requestFullMetadata: false,
    );
    if (picked == null) return null;
    // Render the selected image to a new file so original camera metadata
    // such as GPS EXIF cannot be carried over when publishing.
    final codec = await ui.instantiateImageCodec(await picked.readAsBytes());
    try {
      final frame = await codec.getNextFrame();
      try {
        final bytes = await frame.image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        final data = await getApplicationDocumentsDirectory();
        final folder = await Directory(
          '${data.path}/observation_media',
        ).create();
        final file = File(
          '${folder.path}/photo-${DateTime.now().microsecondsSinceEpoch}.png',
        );
        await file.writeAsBytes(
          bytes!.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        );
        return file.path;
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }
}
