/// Un nombre con cada palabra en mayúscula inicial: «yuri MARROQUÍN» → «Yuri Marroquín».
/// Respeta las mayúsculas que van dentro, como en «McDonald».
String properName(String name) => name.trim().replaceAllMapped(RegExp(r'[^\s-]+'), (match) {
      final word = match[0]!;
      final rest = word.substring(1);
      return word[0].toUpperCase() + (word == word.toUpperCase() ? rest.toLowerCase() : rest);
    });
