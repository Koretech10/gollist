import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/api/sync/server_sent_event.dart';
import 'package:gollist/api/sync/server_sent_event_reader.dart';

void main() {
  List<(String, String)> readLines(List<String> lines) {
    final ServerSentEventReader eventReader = ServerSentEventReader();

    return <(String, String)>[
      for (final String line in lines)
        for (final ServerSentEvent event in eventReader.readLine(line))
          (event.type, event.data),
    ];
  }

  test('lit les messages du hub, sans les signaux de vie', () {
    expect(
      readLines(<String>[
        ':',
        'event: operations',
        'id: urn:uuid:01a2b956',
        'data: {"a":1}',
        '',
        ':',
        'data:sans espace: ni type',
        '',
      ]),
      <(String, String)>[
        ('operations', '{"a":1}'),
        ('message', 'sans espace: ni type'),
      ],
    );
  });

  test('réunit les lignes d’un même contenu', () {
    expect(
      readLines(<String>['data: un', 'data: deux', '']),
      <(String, String)>[('message', 'un\ndeux')],
    );
  });

  test('ignore un message sans contenu ou inachevé', () {
    expect(
      readLines(<String>['event: operations', '', 'data: inachevé']),
      isEmpty,
    );
  });
}
