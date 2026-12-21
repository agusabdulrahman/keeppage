import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/data/books_repository.dart';
import 'package:pustakadrive/data/drive_picker/drive_picker.dart';

void main() {
  test('parses picker JSON and derives title and format', () {
    final files = parsePickedFiles(
      '[{"id":"f1","name":"Filosofi_Teras.epub",'
      '"mimeType":"application/epub+zip","sizeBytes":4800000},'
      '{"id":"f2","name":"notes.txt","mimeType":"text/plain"}]',
    );

    expect(files, hasLength(2));
    expect(files[0].title, 'Filosofi Teras');
    expect(files[0].format, 'epub');
    expect(files[0].sizeBytes, 4800000);
    expect(files[1].format, isNull);
  });

  test('cancelled picker returns no files', () {
    expect(parsePickedFiles('[]'), isEmpty);
  });

  test('builds an insert row without user_id', () {
    const f = PickedDriveFile(
      id: 'abc',
      name: 'Deep Work.pdf',
      mimeType: 'application/pdf',
      sizeBytes: 1024,
    );
    final row = bookRowFromPickedFile(f);

    expect(row['drive_file_id'], 'abc');
    expect(row['title'], 'Deep Work');
    expect(row['format'], 'pdf');
    expect(row['cover_label'], 'PDF');
    expect(row.containsKey('user_id'), isFalse);
    expect(kCoverPalettes, contains(row['cover_colors']));
    // Same file always gets the same cover.
    expect(bookRowFromPickedFile(f)['cover_colors'], row['cover_colors']);
  });
}
