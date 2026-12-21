import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;
import 'package:xml/xml.dart';

enum EpubBlockType { heading, paragraph, quote }

/// One piece of text in a chapter, rendered with the reader's own styles
/// (Lora, theme colors, font size) instead of the book's CSS.
class EpubBlock {
  const EpubBlock(this.type, this.text);

  final EpubBlockType type;
  final String text;
}

class EpubChapter {
  const EpubChapter(this.title, this.blocks);

  final String title;
  final List<EpubBlock> blocks;
}

class EpubBook {
  const EpubBook({this.title, this.author, required this.chapters});

  final String? title;
  final String? author;
  final List<EpubChapter> chapters;
}

class EpubFormatException implements Exception {
  const EpubFormatException(this.message);

  final String message;

  @override
  String toString() => 'File EPUB tidak bisa dibaca: $message';
}

/// Parses an EPUB (2 or 3): container.xml → OPF → spine order → XHTML text.
/// Images and styling are dropped; chapters without text (cover pages) are
/// skipped.
EpubBook parseEpub(Uint8List bytes) {
  final Archive zip;
  try {
    zip = ZipDecoder().decodeBytes(bytes);
  } on Object {
    throw const EpubFormatException('bukan file ZIP/EPUB');
  }

  String? readText(String path) {
    final file = zip.findFile(path);
    if (file == null) return null;
    return utf8.decode(file.content, allowMalformed: true);
  }

  final container = readText('META-INF/container.xml');
  if (container == null) {
    throw const EpubFormatException('META-INF/container.xml tidak ada');
  }
  final opfPath = _elements(
    XmlDocument.parse(container),
    'rootfile',
  ).map((e) => e.getAttribute('full-path')).nonNulls.firstOrNull;
  if (opfPath == null) throw const EpubFormatException('OPF tidak ditemukan');

  final opfText = readText(opfPath);
  if (opfText == null) throw const EpubFormatException('OPF tidak ada');
  final opf = XmlDocument.parse(opfText);
  final opfDir = opfPath.contains('/')
      ? opfPath.substring(0, opfPath.lastIndexOf('/') + 1)
      : '';

  final manifest = <String, String>{
    for (final item in _elements(opf, 'item'))
      if (item.getAttribute('id') != null && item.getAttribute('href') != null)
        item.getAttribute('id')!: item.getAttribute('href')!,
  };

  final chapters = <EpubChapter>[];
  for (final ref in _elements(opf, 'itemref')) {
    if (ref.getAttribute('linear') == 'no') continue;
    final href = manifest[ref.getAttribute('idref')];
    if (href == null) continue;
    final path = _resolve(opfDir, href);
    final xhtml = readText(path);
    if (xhtml == null) continue;
    final blocks = extractBlocks(xhtml);
    if (blocks.isEmpty) continue;
    final heading = blocks
        .where((b) => b.type == EpubBlockType.heading)
        .firstOrNull;
    chapters.add(
      EpubChapter(heading?.text ?? 'Bab ${chapters.length + 1}', blocks),
    );
  }
  if (chapters.isEmpty) throw const EpubFormatException('tidak ada teks');

  String? meta(String name) {
    final text = _elements(opf, name).firstOrNull?.innerText.trim();
    return (text == null || text.isEmpty) ? null : text;
  }

  return EpubBook(
    title: meta('title'),
    author: meta('creator'),
    chapters: chapters,
  );
}

/// Turns one XHTML chapter into text blocks.
List<EpubBlock> extractBlocks(String xhtml) {
  final body = html.parse(xhtml).body;
  if (body == null) return const [];
  final blocks = <EpubBlock>[];
  for (final el in body.querySelectorAll(
    'h1, h2, h3, h4, h5, h6, p, li, blockquote, pre',
  )) {
    final tag = el.localName ?? '';
    // Containers whose paragraphs are visited on their own.
    if ((tag == 'blockquote' || tag == 'li') && el.querySelector('p') != null) {
      continue;
    }
    final text = _clean(el.text);
    if (text.isEmpty) continue;
    final type = tag.startsWith('h') && tag.length == 2
        ? EpubBlockType.heading
        : (tag == 'blockquote' || _insideQuote(el))
        ? EpubBlockType.quote
        : EpubBlockType.paragraph;
    blocks.add(EpubBlock(type, text));
  }
  if (blocks.isEmpty) {
    // Text placed directly in <div>s: split the body text on blank lines.
    for (final part in body.text.split(RegExp(r'\n\s*\n'))) {
      final text = _clean(part);
      if (text.isNotEmpty) blocks.add(EpubBlock(EpubBlockType.paragraph, text));
    }
  }
  return blocks;
}

Iterable<XmlElement> _elements(XmlNode doc, String localName) => doc.descendants
    .whereType<XmlElement>()
    .where((e) => e.name.local == localName);

bool _insideQuote(dom.Element el) {
  for (var p = el.parent; p != null; p = p.parent) {
    if (p.localName == 'blockquote') return true;
  }
  return false;
}

String _clean(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

/// Resolves a manifest href against the OPF folder (handles ../ and %20).
String _resolve(String baseDir, String href) {
  final noFragment = href.split('#').first;
  final parts = <String>[];
  for (final seg in '$baseDir${Uri.decodeComponent(noFragment)}'.split('/')) {
    if (seg.isEmpty || seg == '.') continue;
    if (seg == '..') {
      if (parts.isNotEmpty) parts.removeLast();
    } else {
      parts.add(seg);
    }
  }
  return parts.join('/');
}
