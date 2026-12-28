/// Tire d’un nom les initiales affichées à côté d’un article coché (F05) :
/// « Marie » donne « M », « Jean-Paul Le Goff » donne « JG ».
class InitialsExtractor {
  const InitialsExtractor();

  static final RegExp _separatorPattern = RegExp(r'[\s-]+');

  /// Initiales du premier et du dernier mot, vides pour un nom vide.
  String extract(String name) {
    final List<String> words = <String>[
      for (final String word in name.split(_separatorPattern))
        if (word.isNotEmpty) word,
    ];
    if (words.isEmpty) {
      return '';
    }
    if (words.length == 1) {
      return _getInitial(words.first);
    }

    return '${_getInitial(words.first)}${_getInitial(words.last)}';
  }

  /// Un caractère Unicode entier : word[0] couperait un émoji en deux.
  String _getInitial(String word) {
    return String.fromCharCode(word.runes.first).toUpperCase();
  }
}
