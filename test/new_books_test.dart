import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/data/new_books.dart';

void main() {
  test('only books added after the first load are new', () {
    final books = NewBooks();
    expect(books.addedIn(['a', 'b']), isEmpty);
    expect(books.addedIn(['c', 'a', 'b']), {'c'});
    expect(books.addedIn(['a']), isEmpty);
    expect(books.addedIn(['a', 'b']), isEmpty);
  });

  test('the first book of an empty shelf is new', () {
    final books = NewBooks()..addedIn([]);
    expect(books.addedIn(['a']), {'a'});
  });

  test('another account starts over', () {
    final books = NewBooks()..addedIn(['a']);
    books.reset();
    expect(books.addedIn(['z']), isEmpty);
  });
}
