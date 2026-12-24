import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/data/library_controller.dart';

void main() {
  test('demo books are short and never go past their last page', () {
    final c = LibraryController();
    for (final file in c.driveFiles) {
      expect(file.totalPages, lessThanOrEqualTo(5), reason: file.title);
    }
    for (final book in c.books) {
      expect(book.totalPages, lessThanOrEqualTo(5), reason: book.title);
      for (var i = 0; i < 10; i++) {
        c.nextPage(book);
      }
      expect(book.currentPage, book.totalPages, reason: book.title);
    }
    for (final h in c.highlights) {
      expect(h.page, lessThanOrEqualTo(5), reason: h.bookTitle);
    }
  });
}
