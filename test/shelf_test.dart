import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/app/app_shell.dart';
import 'package:pustakadrive/data/library_controller.dart';
import 'package:pustakadrive/data/models.dart';
import 'package:pustakadrive/data/undoable_delete.dart';
import 'package:pustakadrive/pages/other_pages.dart';
import 'package:pustakadrive/widgets/book_sheets.dart';

void main() {
  for (final (name, width) in [('mobile', 393.0), ('web', 1280.0)]) {
    testWidgets('$name shows an empty shelf without books', (tester) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controller = LibraryController()..replaceBooks(const []);
      await tester.pumpWidget(
        MaterialApp(home: AppShell(controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('shelf-empty')), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav-perpustakaan')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('shelf-empty')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the three-dot menu deletes or starts selecting', (tester) async {
    tester.view.physicalSize = const Size(393, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = LibraryController();
    final deleted = <Book>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LibraryPage(
              controller: controller,
              onOpenBook: (_) => fail('the menu must not open the book'),
              onImport: () {},
              onDelete: deleted.addAll,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('book-menu-bk-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('book-menu-delete')));
    await tester.pumpAndSettle();
    expect(deleted.single.id, 'bk-1');

    await tester.tap(find.byKey(const Key('book-menu-bk-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('book-menu-select')));
    await tester.pumpAndSettle();
    expect(controller.selection, {'bk-2'});
  });

  testWidgets('selection mode replaces the header and bottom nav', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = LibraryController()..navigate(AppRoute.perpustakaan);
    await tester.pumpWidget(
      MaterialApp(home: AppShell(controller: controller)),
    );
    controller.select({'bk-1'});
    await tester.pumpAndSettle();
    expect(find.text('1 dipilih'), findsOneWidget);
    expect(find.text('Hapus 1 buku'), findsOneWidget);
    expect(find.byKey(const Key('nav-beranda')), findsNothing);

    await tester.tap(find.byKey(const Key('select-all')));
    await tester.pumpAndSettle();
    expect(controller.selection, hasLength(controller.books.length));

    await tester.tap(find.byKey(const Key('select-cancel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nav-beranda')), findsOneWidget);
  });

  testWidgets('a deletion can be undone until the window ends', (tester) async {
    final controller = LibraryController();
    final total = controller.books.length;
    final deleted = <String>[];
    final removal = UndoableDelete(
      controller,
      delete: (b) async => deleted.add(b.id),
      onDeleted: () {},
      onError: (e) => fail('$e'),
    );

    removal.remove([controller.books[1]]);
    expect(controller.books, hasLength(total - 1));
    removal.undo();
    expect(controller.books[1].id, 'bk-2');
    await tester.pump(UndoableDelete.window);
    expect(deleted, isEmpty);

    removal.remove([controller.books[1]]);
    await tester.pump(UndoableDelete.window);
    expect(deleted, ['bk-2']);
    expect(controller.books, hasLength(total - 1));
  });

  testWidgets('deleting asks for confirmation', (tester) async {
    bool? answer;
    final book = LibraryController().books.first;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  answer = await confirmDeleteBooks(context, [book]),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(answer, isFalse);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('book-delete-confirm')));
    await tester.pumpAndSettle();
    expect(answer, isTrue);
  });
}
