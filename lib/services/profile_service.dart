import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class ProfileService extends ChangeNotifier {
  static final ProfileService instance = ProfileService._internal();
  factory ProfileService() => instance;
  ProfileService._internal();

  XFile? _driverPhoto;
  Uint8List? _driverPhotoBytes;

  XFile? _authorizerPhoto;
  Uint8List? _authorizerPhotoBytes;

  XFile? get driverPhoto => _driverPhoto;
  Uint8List? get driverPhotoBytes => _driverPhotoBytes;

  XFile? get authorizerPhoto => _authorizerPhoto;
  Uint8List? get authorizerPhotoBytes => _authorizerPhotoBytes;

  Future<void> setDriverPhoto(XFile file) async {
    _driverPhoto = file;
    try {
      _driverPhotoBytes = await file.readAsBytes();
    } catch (e) {
      debugPrint('Error reading driver photo bytes: $e');
    }
    notifyListeners();
  }

  void clearDriverPhoto() {
    _driverPhoto = null;
    _driverPhotoBytes = null;
    notifyListeners();
  }

  Future<void> setAuthorizerPhoto(XFile file) async {
    _authorizerPhoto = file;
    try {
      _authorizerPhotoBytes = await file.readAsBytes();
    } catch (e) {
      debugPrint('Error reading authorizer photo bytes: $e');
    }
    notifyListeners();
  }

  void clearAuthorizerPhoto() {
    _authorizerPhoto = null;
    _authorizerPhotoBytes = null;
    notifyListeners();
  }
}
