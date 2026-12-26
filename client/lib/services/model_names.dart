/// Names of models and providers sold as having no content filter. The Google
/// Play build neither bundles nor lists them (#251).
///
/// Spelled in brackets because the finished Play bundle is searched for these
/// words, and must hold them only if a model list slipped in.
final _unfiltered = RegExp(
  'uncens[o]red|ablit[e]rated|unfilt[e]red|nsf[w]',
  caseSensitive: false,
);

/// Whether [name], a model's or provider's name and ID, says it is
/// unfiltered.
bool namedAsUnfiltered(String name) => _unfiltered.hasMatch(name);
