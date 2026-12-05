/// Dart model for the daily quote returned by the REST API
/// (Lecture 9: "Convert JSON into a Dart Model").
class Quote {
  final int id;
  final String text;
  final String author;

  const Quote({required this.id, required this.text, required this.author});

  factory Quote.fromJson(Map<String, dynamic> json) {
    return Quote(
      id: json['id'] as int,
      text: json['quote'] as String,
      author: json['author'] as String,
    );
  }
}
