/// Supprime un article (F04).
class DeleteItemCommand {
  const DeleteItemCommand({required this.itemId, required this.authorId});

  final String itemId;
  final String authorId;
}
