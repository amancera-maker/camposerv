import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../utils/errors.dart';

class PhotoService {
  final ImagePicker _picker = ImagePicker();

  /// Abre la cámara y devuelve la foto comprimida (JPEG), o null si se canceló.
  Future<Uint8List?> tomarFotoComprimida() async {
    var estado = await Permission.camera.status;
    if (!estado.isGranted) {
      estado = await Permission.camera.request();
    }
    if (estado.isPermanentlyDenied) {
      throw const AppException(
        'El permiso de cámara está bloqueado. Actívalo en Ajustes de la app.',
      );
    }
    if (!estado.isGranted) {
      throw const AppException('Se necesita permiso de cámara para tomar la foto.');
    }

    final foto = await _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.rear,
      maxWidth: 2560,
      maxHeight: 2560,
      imageQuality: 90,
    );
    if (foto == null) return null;

    final comprimida = await FlutterImageCompress.compressWithFile(
      foto.path,
      minWidth: 1600,
      minHeight: 1600,
      quality: 70,
      format: CompressFormat.jpeg,
      keepExif: false,
    );
    if (comprimida == null || comprimida.isEmpty) {
      // Respaldo: usar la imagen original si la compresión falla.
      return await foto.readAsBytes();
    }
    return comprimida;
  }

  Future<void> abrirAjustes() => openAppSettings();
}
