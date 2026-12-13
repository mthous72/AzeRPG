/// The text of a chat message as a request body sent it: its `content`,
/// which is a string, or a list of text parts when the system message's
/// fixed text is marked for caching (#532), joined back into one string.
String messageText(Object? message) => switch ((message as Map)['content']) {
      final String text => text,
      final List parts => [
          for (final part in parts) (part as Map)['text'] as String,
        ].join(),
      final other => throw ArgumentError.value(other, 'content'),
    };

/// The text of the one part of [message]'s content marked for caching
/// (#532): the system message's fixed text, which ends with the safety
/// layer. Fails when the content is not parts or not one is marked.
String cachedText(Object? message) {
  final parts = (message as Map)['content'] as List;
  final marked = [
    for (final part in parts)
      if ((part as Map).containsKey('cache_control')) part,
  ];
  if (marked.length != 1) {
    throw StateError('${marked.length} parts are marked for caching');
  }
  return marked.single['text'] as String;
}
