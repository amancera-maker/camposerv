import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Error de negocio con mensaje ya listo para mostrar al usuario.
class AppException implements Exception {
  final String message;
  const AppException(this.message);

  @override
  String toString() => message;
}

/// Convierte cualquier error en un mensaje amigable en español.
String friendlyError(Object error) {
  if (error is AppException) return error.message;
  if (error is AuthException) {
    final msg = error.message.toLowerCase();
    if (msg.contains('invalid login credentials') ||
        msg.contains('invalid_credentials')) {
      return 'Correo o contraseña incorrectos.';
    }
    if (msg.contains('email not confirmed')) {
      return 'Tu correo aún no está confirmado.';
    }
    if (msg.contains('rate limit') || msg.contains('too many')) {
      return 'Demasiados intentos. Espera un momento e inténtalo de nuevo.';
    }
    return 'No se pudo iniciar sesión: ${error.message}';
  }
  if (error is SocketException || error is TimeoutException) {
    return 'Sin conexión. Revisa tu internet e inténtalo de nuevo.';
  }
  if (error is StorageException) {
    return 'Error al subir la foto: ${error.message}';
  }
  if (error is PostgrestException) {
    if (error.code == '42501') {
      return 'No tienes permiso para realizar esta acción.';
    }
    return 'Error del servidor: ${error.message}';
  }
  final text = error.toString();
  if (text.contains('SocketException') ||
      text.contains('ClientException') ||
      text.contains('Failed host lookup')) {
    return 'Sin conexión. Revisa tu internet e inténtalo de nuevo.';
  }
  return 'Ocurrió un error inesperado. Inténtalo de nuevo.';
}
