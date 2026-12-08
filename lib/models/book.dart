class Book {
  const Book({
    required this.id,
    required this.title,
    required this.shortTitle,
    required this.subtitle,
    required this.publisher,
    required this.edition,
    required this.isbn,
    required this.pages,
    required this.seal,
    required this.questionCount,
    required this.description,
    this.asset = '',
    this.explanationAsset = '',
  });

  final String id;
  final String title;
  final String shortTitle;
  final String subtitle;
  final String publisher;
  final String edition;
  final String isbn;
  final int pages;
  final String seal;
  final int questionCount;
  final String description;
  final String asset;
  final String explanationAsset;

  String get assetPath => asset.isEmpty ? 'assets/books/$id.json' : asset;

  factory Book.fromJson(Map<String, dynamic> json) => Book(
        id: json['id'] as String,
        title: json['title'] as String,
        shortTitle: json['shortTitle'] as String? ?? json['title'] as String,
        subtitle: json['subtitle'] as String? ?? '',
        publisher: json['publisher'] as String? ?? '',
        edition: json['edition'] as String? ?? '',
        isbn: json['isbn'] as String? ?? '',
        pages: (json['pages'] as num?)?.toInt() ?? 0,
        seal: json['seal'] as String? ?? '书',
        questionCount: (json['questionCount'] as num?)?.toInt() ?? 0,
        description: json['description'] as String? ?? '',
        asset: json['asset'] as String? ?? '',
        explanationAsset: json['explanationAsset'] as String? ?? '',
      );
}
