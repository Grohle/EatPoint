import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/planner/data/planner_data_source.dart';
import 'package:opennutritracker/features/sync/data/household_store.dart';
import 'package:opennutritracker/features/sync/domain/household.dart';
import 'package:opennutritracker/features/sync/domain/household_auto_sync.dart';
import 'package:opennutritracker/features/sync/domain/household_sync_service.dart';
import 'package:opennutritracker/features/sync/domain/sync_backend.dart';

import '../../helpers/fake_hive_db_provider.dart';
import '../planner/planner_test_support.dart';

class _KeyedBox extends MemoryStringBox {
  @override
  Iterable<dynamic> get keys => data.keys;
}

class _NoSecrets extends Fake implements FlutterSecureStorage {}

/// Counts rounds; each waits for [gate] when one is set.
class _CountingSync extends HouseholdSyncService {
  int rounds = 0;
  Completer<void>? gate;
  Object? error;

  _CountingSync(PlannerDataSource planner, HouseholdStore store)
    : super(planner, store, (config, {required householdId, required secret}) {
        throw UnimplementedError();
      });

  @override
  Future<HouseholdSyncResult?> syncNow({DateTime? now}) async {
    rounds++;
    await gate?.future;
    if (error case final e?) throw e;
    return const HouseholdSyncResult(membersSeen: 1, listChanged: false);
  }
}

void main() {
  late _CountingSync sync;

  setUp(() async {
    final planner = PlannerDataSource(
      FakeHiveDBProvider(pointsSettingsBox: MemoryStringBox()),
    );
    final store = HouseholdStore(
      FakeHiveDBProvider(pointsSettingsBox: _KeyedBox()),
      _NoSecrets(),
    );
    await store.saveHousehold(
      const Household(
        householdId: '0123456789abcdef0123456789abcdef',
        memberId: 'aaaaaaaaaaaaaaaa',
        memberName: 'Ann',
        backend: SyncBackendConfig(
          kind: SyncBackendKind.webdav,
          url: 'https://example.org/dav',
        ),
      ),
    );
    sync = _CountingSync(planner, store);
    locator.registerSingleton<PlannerDataSource>(planner);
    locator.registerSingleton<HouseholdStore>(store);
    locator.registerSingleton<HouseholdSyncService>(sync);
  });

  tearDown(() async => locator.reset());

  test(
    'a change made during a round gets a round of its own right after',
    () async {
      sync.gate = Completer<void>();
      final first = HouseholdAutoSync.instance.runNow();
      await Future<void>.delayed(Duration.zero);
      expect(sync.rounds, 1);
      expect(HouseholdAutoSync.instance.running, isTrue);

      // A tick on the shopping list while the round is still out.
      HouseholdAutoSync.instance.syncSoon(Duration.zero);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(sync.rounds, 1);

      sync.gate!.complete();
      await first;
      expect(sync.rounds, 2);
      expect(HouseholdAutoSync.instance.running, isFalse);
    },
  );

  test('runNow reports a failed round', () async {
    sync.error = SyncBackendException('offline');
    await expectLater(
      HouseholdAutoSync.instance.runNow(),
      throwsA(isA<SyncBackendException>()),
    );
    expect(HouseholdAutoSync.instance.running, isFalse);
  });
}
