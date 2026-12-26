/// Remplace le libellé d’un article (F04).
class UpdateItemLabelCommand {
  const UpdateItemLabelCommand({
    required this.itemId,
    required this.label,
    required this.authorId,
  });

  final String itemId;
  final String label;
  final String authorId;
}
