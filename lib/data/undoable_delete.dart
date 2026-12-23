import 'dart:async';

import 'library_controller.dart';
import 'models.dart';

/// Takes books off the shelf at once, but deletes them only after [window],
/// so "Urungkan" can bring them back with their highlights and history.
class UndoableDelete {
  UndoableDelete(
    this._library, {
    required this.delete,
    required this.onDeleted,
    required this.onError,
  });

  static const Duration window = Duration(seconds: 5);

  final LibraryController _library;
  final Future<void> Function(Book book) delete;
  final void Function() onDeleted;
  final void Function(Object error) onError;

  Timer? _timer;
  List<Book> _books = const [];
  void Function()? _restore;
  final Set<String> _deleting = {};

  /// Ids a reload must leave off the shelf.
  Set<String> get hiddenIds => {..._deleting, for (final b in _books) b.id};

  void remove(List<Book> books) {
    unawaited(commit());
    _books = List.of(books);
    _restore = _library.removeBooks({for (final b in books) b.id});
    _timer = Timer(window, () => unawaited(commit()));
  }

  void undo() {
    final restore = _restore;
    _clear();
    restore?.call();
  }

  /// Deletes what is waiting, without waiting for the rest of [window].
  Future<void> commit() async {
    final books = _books;
    final restore = _restore;
    _clear();
    if (books.isEmpty) return;
    final ids = [for (final b in books) b.id];
    _deleting.addAll(ids);
    try {
      for (final book in books) {
        await delete(book);
      }
      onDeleted();
    } on Exception catch (e) {
      restore?.call();
      onError(e);
    } finally {
      _deleting.removeAll(ids);
    }
  }

  void _clear() {
    _timer?.cancel();
    _timer = null;
    _books = const [];
    _restore = null;
  }
}
