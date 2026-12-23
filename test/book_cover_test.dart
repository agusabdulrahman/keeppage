import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/data/library_controller.dart';
import 'package:pustakadrive/widgets/common.dart';

Widget _cover({String? imageUrl, bool loading = false}) => MaterialApp(
  home: Center(
    child: SizedBox(
      width: 160,
      child: BookCover(
        title: 'Judul Buku',
        author: 'Penulis',
        format: 'PDF',
        accentLabel: 'PDF',
        colors: const [Colors.teal, Colors.black],
        imageUrl: imageUrl,
        loading: loading,
        cacheKey: imageUrl == null ? null : 'user/book.jpg',
      ),
    ),
  ),
);

void main() {
  testWidgets('a book without a picture shows the template', (tester) async {
    await tester.pumpWidget(_cover());
    expect(find.text('Judul Buku'), findsOneWidget);
  });

  testWidgets('a book with a picture never flashes the template', (
    tester,
  ) async {
    await tester.pumpWidget(_cover(imageUrl: 'https://example.com/a.jpg'));
    expect(find.text('Judul Buku'), findsNothing);
  });

  testWidgets('shows a spinner while the cover is being made', (tester) async {
    await tester.pumpWidget(_cover(loading: true));
    expect(find.byKey(const Key('cover-loading')), findsOneWidget);
    expect(find.text('Judul Buku'), findsNothing);
  });

  test('pending covers stay marked across a reload', () {
    final controller = LibraryController()..setPendingCovers({'bk-1'});
    controller.replaceBooks(LibraryController().books);
    expect(controller.bookById('bk-1')!.coverLoading, isTrue);
    controller.setPendingCovers(const {});
    expect(controller.bookById('bk-1')!.coverLoading, isFalse);
  });
}
