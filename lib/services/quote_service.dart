import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/quote.dart';

/// REST API client (Lecture 9: GET, status codes, jsonDecode, fromJson).
/// Uses the free DummyJSON "random quote" endpoint.
class QuoteService {
  QuoteService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  static final Uri endpoint = Uri.parse('https://dummyjson.com/quotes/random');

  Future<Quote> fetchRandomQuote() async {
    final response =
        await _client.get(endpoint).timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) {
      final map = jsonDecode(response.body) as Map<String, dynamic>;
      return Quote.fromJson(map);
    }
    throw Exception('Failed to load quote (${response.statusCode})');
  }
}
