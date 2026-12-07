import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/book.dart';

class BookRepository {
  BookRepository();

  BookRepository.fromBooks(List<Book> books)
      : _books = List.unmodifiable(books),
        _loaded = true;

  List<Book> _books = const [];
  bool _loaded = false;

  List<Book> get all => _books;

  Book? byId(String? id) {
    if (id == null) return null;
    for (final b in _books) {
      if (b.id == id) return b;
    }
    return null;
  }

  Future<void> load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/books.json');
    final list = jsonDecode(raw) as List<dynamic>;
    _books = list.map((e) => Book.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    _loaded = true;
  }
}
