/// Bloqueio opcional do app com a biometria ou o PIN/padrão/senha do próprio aparelho.
library;

import 'package:local_auth/local_auth.dart';

/// Falha ao autenticar que a pessoa precisa entender (ex.: aparelho sem bloqueio de tela).
class DeviceAuthException implements Exception {
  DeviceAuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class DeviceAuth {
  /// O aparelho tem biometria ou bloqueio de tela configurado.
  Future<bool> isSupported();

  /// true: desbloqueado; false: a pessoa cancelou. Lança [DeviceAuthException] nos
  /// outros casos.
  Future<bool> authenticate(String reason);
}

class LocalDeviceAuth implements DeviceAuth {
  final LocalAuthentication _auth = LocalAuthentication();

  @override
  Future<bool> isSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } on Exception {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      // biometria quando houver, senão (ou se falhar) o PIN/padrão/senha do aparelho
      return await _auth.authenticate(localizedReason: reason, persistAcrossBackgrounding: true);
    } on LocalAuthException catch (e) {
      switch (e.code) {
        case LocalAuthExceptionCode.userCanceled:
        case LocalAuthExceptionCode.systemCanceled:
        case LocalAuthExceptionCode.timeout:
        case LocalAuthExceptionCode.authInProgress:
          return false;
        case LocalAuthExceptionCode.noCredentialsSet:
          throw DeviceAuthException('O aparelho não tem PIN, padrão, senha nem biometria configurados.');
        case LocalAuthExceptionCode.temporaryLockout:
        case LocalAuthExceptionCode.biometricLockout:
          throw DeviceAuthException('Muitas tentativas. Espere um pouco ou use o PIN do aparelho.');
        default:
          throw DeviceAuthException('Não foi possível autenticar (${e.code.name}).');
      }
    }
  }
}
