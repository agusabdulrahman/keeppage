/// Tells books added while the app is open from those already on the shelf at
/// start, so only the new ones show a cover spinner.
class NewBooks {
  Set<String>? _known;

  /// The ids in [loaded] that no earlier load had; none for the first load.
  Set<String> addedIn(Iterable<String> loaded) {
    final ids = loaded.toSet();
    final known = _known;
    _known = {...?known, ...ids};
    return known == null ? const {} : ids.difference(known);
  }

  /// Another account: its first load has nothing new again.
  void reset() => _known = null;
}
