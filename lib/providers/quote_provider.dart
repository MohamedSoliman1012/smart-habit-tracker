import 'package:flutter/foundation.dart';

import '../models/quote.dart';
import '../services/quote_service.dart';

/// Remote data has several UI states (Lecture 9):
/// loading, success, and error are all handled.
enum QuoteStatus { loading, success, error }

class QuoteProvider extends ChangeNotifier {
  QuoteProvider({QuoteService? service}) : _service = service ?? QuoteService();
  final QuoteService _service;

  QuoteStatus _status = QuoteStatus.loading;
  Quote? _quote;
  String? _error;

  QuoteStatus get status => _status;
  Quote? get quote => _quote;
  String? get error => _error;

  Future<void> fetch() async {
    _status = QuoteStatus.loading;
    notifyListeners();
    try {
      _quote = await _service.fetchRandomQuote();
      _status = QuoteStatus.success;
      _error = null;
    } catch (e) {
      _status = QuoteStatus.error;
      _error = 'Could not load the daily quote. Check your connection.';
    }
    notifyListeners();
  }
}
