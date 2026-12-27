import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/domain/core/util/ulid.dart';
import 'package:gollist/ui/core/clock_provider.dart';

final Provider<Ulid> ulidProvider = Provider<Ulid>((Ref ref) {
  return Ulid(clock: ref.watch(clockProvider), random: Random.secure());
});
