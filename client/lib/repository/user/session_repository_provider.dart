import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:gollist/domain/user/repository/session_repository.dart';
import 'package:gollist/repository/user/secure_session_repository.dart';

final Provider<SessionRepository> sessionRepositoryProvider =
    Provider<SessionRepository>((Ref ref) {
      return SecureSessionRepository(const FlutterSecureStorage());
    });
