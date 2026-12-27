import 'package:gollist/domain/user/exception/invalid_instance_address_exception.dart';

/// Convertit l’adresse tapée par l’utilisateur en racine de l’instance.
class InstanceAddressParser {
  const InstanceAddressParser();

  static final RegExp _validHost = RegExp(r'^[a-zA-Z0-9.-]+$');

  /// `https://` est ajouté s’il manque. Seule l’origine est gardée : une
  /// adresse copiée depuis le navigateur peut porter un chemin.
  ///
  /// Lève [InvalidInstanceAddressException] pour une adresse mal formée ou
  /// sans HTTPS.
  Uri parse(String address) {
    String completeAddress = address.trim();
    if (!completeAddress.contains('://')) {
      completeAddress = 'https://$completeAddress';
    }

    final Uri? parsedAddress = Uri.tryParse(completeAddress);
    if (parsedAddress == null || !_validHost.hasMatch(parsedAddress.host)) {
      throw InvalidInstanceAddressException.forMalformedAddress();
    }
    // Le mot de passe et le jeton ne circulent jamais en clair.
    if (!parsedAddress.isScheme('https')) {
      throw InvalidInstanceAddressException.forInsecureAddress();
    }

    return Uri(
      scheme: 'https',
      host: parsedAddress.host,
      port: parsedAddress.port,
    );
  }
}
