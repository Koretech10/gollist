import 'package:gollist/domain/sync/value_object/recorded_operation.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// Abonne l’appareil aux opérations que l’instance enregistre, au moment où
/// elle les enregistre.
abstract interface class OperationSubscriber {
  /// Se termine une fois l’abonnement en place : tout ce que le serveur
  /// enregistre ensuite arrive dans le flux, un lot à la fois. Ce qui
  /// précède ne s’obtient que par un rattrapage.
  ///
  /// Le flux se termine, ou émet une erreur, quand la connexion est coupée.
  /// Annuler son écoute ferme la connexion : il faut donc toujours
  /// l’écouter, même pour l’abandonner aussitôt.
  ///
  /// Lève SessionRefusedException si le jeton n’est plus accepté,
  /// OutdatedApplicationException si l’application est trop ancienne,
  /// SubscriptionFailedException pour tout autre échec.
  Future<Stream<List<RecordedOperation>>> subscribe(Session session);
}
