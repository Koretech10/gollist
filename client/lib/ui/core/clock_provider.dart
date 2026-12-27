import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/domain/core/util/clock.dart';
import 'package:gollist/domain/core/util/system_clock.dart';

final Provider<Clock> clockProvider = Provider<Clock>((Ref ref) {
  return const SystemClock();
});
