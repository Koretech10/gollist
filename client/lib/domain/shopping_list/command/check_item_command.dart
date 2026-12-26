/// Coche ou décoche un article (F05).
class CheckItemCommand {
  const CheckItemCommand({
    required this.itemId,
    required this.isChecked,
    required this.authorId,
  });

  final String itemId;
  final bool isChecked;
  final String authorId;
}
