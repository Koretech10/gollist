import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/core/repository/transaction_runner.dart';

class DriftTransactionRunner implements TransactionRunner {
  DriftTransactionRunner(this._database);

  final GollistDatabase _database;

  /// drift rattache lui-même à la transaction toute requête lancée pendant
  /// [action] sur la même base : les repositories n’ont rien à recevoir.
  @override
  Future<void> run(Future<void> Function() action) async {
    await _database.transaction(action);
  }
}
