import '../data/models.dart';

/// How many books a free account can be reading at the same time.
const int kFreeActiveBooks = 2;

/// A book is active while it is started but not finished.
bool isActiveBook(Book b) => b.progress > 0 && b.progress < 100;

/// Whether a free account may open [book]: it is already active, or there is
/// still a free slot among [library].
bool canOpenWithoutPro(Book book, List<Book> library) =>
    isActiveBook(book) || library.where(isActiveBook).length < kFreeActiveBooks;
