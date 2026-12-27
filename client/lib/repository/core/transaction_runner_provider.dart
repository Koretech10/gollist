import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/database/gollist_database_provider.dart';
import 'package:gollist/domain/core/repository/transaction_runner.dart';
import 'package:gollist/repository/core/drift_transaction_runner.dart';

final Provider<TransactionRunner> transactionRunnerProvider =
    Provider<TransactionRunner>((Ref ref) {
      return DriftTransactionRunner(ref.watch(gollistDatabaseProvider));
    });
