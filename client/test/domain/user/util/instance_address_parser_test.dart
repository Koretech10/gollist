import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/domain/user/exception/invalid_instance_address_exception.dart';
import 'package:gollist/domain/user/util/instance_address_parser.dart';

import '../../../helpers/value_object/instance_address_case.dart';

void main() {
  const InstanceAddressParser instanceAddressParser = InstanceAddressParser();

  const List<InstanceAddressCase> validCases = <InstanceAddressCase>[
    InstanceAddressCase(
      description: 'ajoute https:// à un nom de domaine seul',
      address: 'gollist.exemple.fr',
      expectedUrl: 'https://gollist.exemple.fr',
    ),
    InstanceAddressCase(
      description: 'garde le port, sans schéma',
      address: 'localhost:8443',
      expectedUrl: 'https://localhost:8443',
    ),
    InstanceAddressCase(
      description: 'accepte une adresse complète',
      address: 'https://gollist.exemple.fr',
      expectedUrl: 'https://gollist.exemple.fr',
    ),
    InstanceAddressCase(
      description: 'ignore les espaces autour et les majuscules',
      address: '  HTTPS://Gollist.Exemple.fr ',
      expectedUrl: 'https://gollist.exemple.fr',
    ),
    InstanceAddressCase(
      description: 'retire le chemin, la requête et l’ancre',
      address: 'https://gollist.exemple.fr/listes?a=1#b',
      expectedUrl: 'https://gollist.exemple.fr',
    ),
    InstanceAddressCase(
      description: 'accepte une adresse IP',
      address: '192.168.1.10',
      expectedUrl: 'https://192.168.1.10',
    ),
  ];
  for (final InstanceAddressCase validCase in validCases) {
    test(validCase.description, () {
      expect(
        instanceAddressParser.parse(validCase.address).toString(),
        validCase.expectedUrl,
      );
    });
  }

  const List<String> invalidAddresses = <String>[
    '',
    '   ',
    'https://',
    'mon instance',
    'http://gollist.exemple.fr',
    'ftp://gollist.exemple.fr',
    'gollist.exemple.fr:port',
  ];
  for (final String invalidAddress in invalidAddresses) {
    test('refuse « $invalidAddress »', () {
      expect(
        () => instanceAddressParser.parse(invalidAddress),
        throwsA(isA<InvalidInstanceAddressException>()),
      );
    });
  }
}
