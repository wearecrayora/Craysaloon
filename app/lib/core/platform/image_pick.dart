import 'package:image_picker/image_picker.dart';

/// Choosing a picture from the phone - for an owner's banner (0121).
///
/// Android uses its Photo Picker (no storage permission at all); iOS asks once
/// for the photo library (Info.plist). The same call on both (RULES 15b); an
/// interface so the editor can be tested without a gallery.
abstract interface class ImagePick {
  /// The chosen picture's bytes - already scaled down to at most 1600 px wide
  /// and recompressed, so it travels light - or null if nothing was chosen.
  Future<List<int>?> pickBanner();
}

class PlatformImagePick implements ImagePick {
  const PlatformImagePick();

  @override
  Future<List<int>?> pickBanner() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      return file == null ? null : await file.readAsBytes();
    } catch (_) {
      return null;
    }
  }
}
