/// Un HLC hors du format du protocole (docs/normes/commun.md §2).
///
/// Pas de constructeur par défaut : l’exception se construit uniquement par
/// ses constructeurs nommés, comme InvalidHlcException côté serveur.
class InvalidHlcException implements Exception {
  InvalidHlcException.forFormattedHlc(String formattedHlc)
    : message = 'HLC invalide : « $formattedHlc ».';

  InvalidHlcException.forMilliseconds(int milliseconds)
    : message =
          'L’horodatage $milliseconds d’un HLC doit tenir sur 13 chiffres.';

  InvalidHlcException.forCounter(int counter)
    : message = 'Le compteur $counter d’un HLC doit tenir sur 4 chiffres.';

  InvalidHlcException.forDeviceId(String deviceId)
    : message =
          'L’identifiant d’appareil « $deviceId » d’un HLC doit être un ULID.';

  final String message;

  @override
  String toString() {
    return 'InvalidHlcException : $message';
  }
}
