import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/sync/exception/catch_up_failed_exception.dart';
import 'package:gollist/domain/sync/exception/full_resync_required_exception.dart';
import 'package:gollist/domain/sync/exception/outdated_application_exception.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';

import '../../../helpers/fake_operation_server.dart';
import '../../../helpers/local_writer_fixture.dart';
import '../../../helpers/operation_factory.dart';
import '../../../helpers/synced_device_fixture.dart';

/// Plusieurs appareils simulés autour d’un serveur factice : le test décide
/// de l’heure de chacun et du moment où il échange avec le serveur.
void main() {
  const int startMilliseconds = LocalWriterFixture.initialMilliseconds;
  const String marieId = '01JFZ9A0000000000000000001';
  const String paulId = '01JFZ9A0000000000000000002';
  const String itemId = '01JFZ9B0000000000000000001';

  late FakeOperationServer server;
  late SyncedDeviceFixture phone;
  late SyncedDeviceFixture tablet;
  final List<SyncedDeviceFixture> openDevices = <SyncedDeviceFixture>[];

  SyncedDeviceFixture createDevice(int deviceNumber, String userId) {
    final SyncedDeviceFixture device = SyncedDeviceFixture(
      deviceNumber: deviceNumber,
      userId: userId,
      server: server,
    );
    openDevices.add(device);

    return device;
  }

  Future<void> createItem(SyncedDeviceFixture device, String id) async {
    await device.create('Item', id, <String, Object?>{
      'shoppingList': OperationFactory.shoppingListId,
      'category': OperationFactory.categoryId,
      'label': 'lait',
      'isChecked': false,
      'position': 'a0',
    });
  }

  setUp(() async {
    server = FakeOperationServer();
    phone = createDevice(1, marieId);
    tablet = createDevice(2, paulId);
    await phone.create(
      'ShoppingList',
      OperationFactory.shoppingListId,
      <String, Object?>{
        'name': 'Courses',
        'isArchived': false,
        'position': 'a0',
      },
    );
    await phone.create(
      'Category',
      OperationFactory.categoryId,
      <String, Object?>{
        'shoppingList': OperationFactory.shoppingListId,
        'name': 'Frais',
        'position': 'a0',
        'isDefault': true,
      },
    );
    await createItem(phone, itemId);
    await phone.synchronize();
    await tablet.synchronize();
  });

  tearDown(() async {
    for (final SyncedDeviceFixture device in openDevices) {
      await device.close();
    }
    openDevices.clear();
  });

  test('donne à un nouvel appareil tout ce que l’autre a créé', () async {
    final Item item = (await tablet.findVisibleItems()).single;

    expect(item.label, 'lait');
    expect(item.updatedById, marieId);
    expect(
      await tablet.lastServerSequenceRepository.findLastServerSequence(),
      3,
    );
    expect(await tablet.local.findQueuedOperations(), isEmpty);
  });

  test('une modification en attente plus récente reste affichée, puis '
      'gagne partout', () async {
    phone.local.clock.setMilliseconds(startMilliseconds + 1000);
    await phone.updateItem(itemId, 'label', '1 L lait');
    await phone.synchronize();
    tablet.local.clock.setMilliseconds(startMilliseconds + 2000);
    await tablet.updateItem(itemId, 'label', '1 pack lait');

    await tablet.catchUp();
    expect((await tablet.findVisibleItems()).single.label, '1 pack lait');
    expect(await tablet.local.findQueuedOperations(), hasLength(1));

    await tablet.synchronize();
    await phone.synchronize();
    expect((await phone.findVisibleItems()).single.label, '1 pack lait');
    expect((await phone.findVisibleItems()).single.updatedById, paulId);
  });

  test('une modification en attente plus ancienne prend la valeur du '
      'serveur', () async {
    tablet.local.clock.setMilliseconds(startMilliseconds + 1000);
    await tablet.updateItem(itemId, 'label', '1 pack lait');
    await tablet.updateItem(itemId, 'isChecked', true);
    phone.local.clock.setMilliseconds(startMilliseconds + 2000);
    await phone.updateItem(itemId, 'label', '1 L lait');
    await phone.synchronize();

    await tablet.catchUp();
    Item item = (await tablet.findVisibleItems()).single;
    expect(item.label, '1 L lait');
    // Un autre champ : les deux modifications s’appliquent.
    expect(item.isChecked, isTrue);

    await tablet.synchronize();
    await phone.synchronize();
    item = (await phone.findVisibleItems()).single;
    expect(item.label, '1 L lait');
    expect(item.isChecked, isTrue);
    expect(item.checkedById, paulId);
  });

  test('un article supprimé ailleurs disparaît, malgré une modification en '
      'attente', () async {
    phone.local.clock.setMilliseconds(startMilliseconds + 1000);
    await phone.deleteItem(itemId);
    await phone.synchronize();
    tablet.local.clock.setMilliseconds(startMilliseconds + 2000);
    await tablet.updateItem(itemId, 'label', '1 pack lait');

    await tablet.synchronize();
    await phone.synchronize();

    expect(await tablet.findVisibleItems(), isEmpty);
    expect(await phone.findVisibleItems(), isEmpty);
  });

  test('une modification faite après réception est la plus récente, même '
      'avec une horloge en retard', () async {
    phone.local.clock.setMilliseconds(startMilliseconds + 60000);
    await phone.updateItem(itemId, 'label', '1 L lait');
    await phone.synchronize();
    await tablet.synchronize();

    // La tablette retarde d’une minute sur le téléphone.
    await tablet.updateItem(itemId, 'label', '2 L lait');
    await tablet.synchronize();
    await phone.synchronize();

    expect((await phone.findVisibleItems()).single.label, '2 L lait');
  });

  test('reprend après une coupure, sans rien perdre ni recommencer', () async {
    for (int index = 0; index < 250; index++) {
      await createItem(phone, '01JFZ9B1${index.toString().padLeft(18, '0')}');
    }
    await phone.synchronize();
    server
      ..catchUpPageSize = 120
      ..failingCatchUps = <int>{server.catchUpCount + 2};

    await expectLater(tablet.catchUp(), throwsA(isA<CatchUpFailedException>()));
    expect(await tablet.findVisibleItems(), hasLength(121));
    expect(
      await tablet.lastServerSequenceRepository.findLastServerSequence(),
      123,
    );

    await tablet.catchUp();
    expect(await tablet.findVisibleItems(), hasLength(251));
  });

  test('un lot interrompu ne laisse ni opération appliquée, ni numéro ou '
      'HLC avancé', () async {
    phone.local.clock.setMilliseconds(startMilliseconds + 1000);
    await phone.updateItem(itemId, 'label', '1 L lait');
    await phone.synchronize();
    server.recordedOperations.add(
      OperationFactory().delete(
        entityType: 'ListTemplate',
        entityId: '01JFZ9D0000000000000000001',
        hlc: '1734567899999-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3',
      ),
    );
    final Hlc? previousLastHlc =
        (await tablet.local.database
                .select(tablet.local.database.deviceStateTable)
                .getSingle())
            .lastHlc;

    await expectLater(
      tablet.catchUp(),
      throwsA(isA<OutdatedApplicationException>()),
    );

    final DeviceState deviceState = await tablet.local.database
        .select(tablet.local.database.deviceStateTable)
        .getSingle();
    expect((await tablet.findVisibleItems()).single.label, 'lait');
    expect(deviceState.lastServerSequence, 3);
    expect(deviceState.lastHlc, previousLastHlc);
  });

  test('refuse un journal plus court que ce qu’il connaît', () async {
    await tablet.lastServerSequenceRepository.saveLastServerSequence(9);

    await expectLater(
      tablet.catchUp(),
      throwsA(isA<FullResyncRequiredException>()),
    );
  });

  test('n’applique rien d’une page où manque une opération', () async {
    phone.local.clock.setMilliseconds(startMilliseconds + 1000);
    await phone.updateItem(itemId, 'label', '1 L lait');
    await phone.updateItem(itemId, 'isChecked', true);
    await phone.synchronize();
    server.skippedSequences = <int>{4};

    await expectLater(tablet.catchUp(), throwsA(isA<CatchUpFailedException>()));

    expect((await tablet.findVisibleItems()).single.isChecked, isFalse);
  });

  test('applique un lot publié sans rattrapage, une seule fois', () async {
    final int catchUpCount = server.catchUpCount;
    phone.local.clock.setMilliseconds(startMilliseconds + 1000);
    await phone.updateItem(itemId, 'label', '1 L lait');
    await phone.updateItem(itemId, 'isChecked', true);
    await phone.send();

    // La première opération du lot est déjà connue de la tablette.
    expect(await tablet.receivePublishedFrom(3), isTrue);
    expect(await tablet.receivePublishedFrom(3), isTrue);

    final Item item = (await tablet.findVisibleItems()).single;
    expect(item.label, '1 L lait');
    expect(item.isChecked, isTrue);
    expect(
      await tablet.lastServerSequenceRepository.findLastServerSequence(),
      5,
    );
    expect(server.catchUpCount, catchUpCount);
  });

  test('n’applique rien d’un lot publié après un trou, que le rattrapage '
      'comble', () async {
    phone.local.clock.setMilliseconds(startMilliseconds + 1000);
    await phone.updateItem(itemId, 'label', '1 L lait');
    await phone.updateItem(itemId, 'isChecked', true);
    await phone.send();

    expect(await tablet.receivePublishedFrom(5), isFalse);
    expect((await tablet.findVisibleItems()).single.isChecked, isFalse);

    await tablet.catchUp();
    expect((await tablet.findVisibleItems()).single.label, '1 L lait');
    expect((await tablet.findVisibleItems()).single.isChecked, isTrue);
  });

  test('un contenu publié inconnu signale une application trop '
      'ancienne', () async {
    server.recordedOperations.add(
      OperationFactory().delete(
        entityType: 'ListTemplate',
        entityId: '01JFZ9D0000000000000000001',
        hlc: '1734567899999-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3',
      ),
    );

    await expectLater(
      tablet.receivePublishedFrom(4),
      throwsA(isA<OutdatedApplicationException>()),
    );
  });

  test('quel que soit l’ordre des échanges, tous les appareils finissent '
      'dans le même état', () async {
    // Tirages reproductibles : la graine est fixe.
    for (int seed = 1; seed <= 10; seed++) {
      final Random random = Random(seed);
      server.recordedOperations.removeRange(
        3,
        server.recordedOperations.length,
      );
      final List<SyncedDeviceFixture> devices = <SyncedDeviceFixture>[
        createDevice(100 * seed + 1, marieId),
        createDevice(100 * seed + 2, marieId),
        createDevice(100 * seed + 3, paulId),
      ];
      final List<int> clockOffsets = <int>[0, -45000, 30000];
      for (final SyncedDeviceFixture device in devices) {
        await device.synchronize();
      }

      for (int step = 0; step < 150; step++) {
        final int deviceIndex = random.nextInt(devices.length);
        final SyncedDeviceFixture device = devices[deviceIndex];
        device.local.clock.setMilliseconds(
          startMilliseconds + step * 500 + clockOffsets[deviceIndex],
        );
        final List<Item> visibleItems = await device.findVisibleItems();
        final int action = random.nextInt(11);
        if (action == 0 || visibleItems.isEmpty) {
          await createItem(
            device,
            '01JFZ9B2${step.toString().padLeft(18, '0')}',
          );
          continue;
        }
        final Item item = visibleItems[random.nextInt(visibleItems.length)];
        switch (action) {
          case 1:
            await device.deleteItem(item.id);
          case 2 || 3 || 4:
            await device.updateItem(item.id, 'label', 'article $step');
          case 5 || 6:
            await device.updateItem(item.id, 'isChecked', !item.isChecked);
          case 7:
            await device.send();
          case 8:
            await device.catchUp();
          case 9:
            // Un lot publié, parfois après un trou ou déjà connu.
            await device.receivePublishedFrom(
              1 + random.nextInt(server.recordedOperations.length),
            );
          default:
            await device.synchronize();
        }
      }

      for (final SyncedDeviceFixture device in devices) {
        await device.send();
      }
      final SyncedDeviceFixture newDevice = createDevice(100 * seed, paulId);
      for (final SyncedDeviceFixture device in <SyncedDeviceFixture>[
        ...devices,
        newDevice,
      ]) {
        await device.catchUp();
      }

      // Le nouvel appareil n’a que l’état confirmé par le serveur.
      final List<Item> confirmedItems = await newDevice.findVisibleItems();
      expect(confirmedItems, isNotEmpty);
      for (final SyncedDeviceFixture device in devices) {
        expect(
          await device.findVisibleItems(),
          confirmedItems,
          reason: 'graine $seed',
        );
      }
    }
  });
}
