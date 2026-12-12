import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/quote.dart';
import '../services/quote_service.dart';
import '../services/settings_service.dart';

/// Remote data has several UI states (Lecture 9): loading, success, error,
/// plus "offline" when the request fails and the last saved quote is shown.
enum QuoteStatus { loading, success, error, offline }

class QuoteProvider extends ChangeNotifier {
  QuoteProvider({QuoteService? service, SettingsService? settings})
      : _service = service ?? QuoteService(),
        _settings = settings ?? SettingsService();
  final QuoteService _service;
  final SettingsService _settings;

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
      final quote = await _service.fetchRandomQuote();
      _quote = quote;
      _status = QuoteStatus.success;
      _error = null;
      // Keep the last quote as JSON so the card still has something to show
      // with no connection (Lecture 9: jsonEncode / jsonDecode).
      await _settings.setQuoteJson(jsonEncode(quote.toJson()));
    } catch (e) {
      final cached = await _settings.getQuoteJson();
      if (cached != null) {
        try {
          final map = jsonDecode(cached);
          if (map is Map<String, dynamic>) {
            _quote = Quote.fromJson(map);
            _status = QuoteStatus.offline;
            _error = 'Offline - showing your last saved quote.';
            notifyListeners();
            return;
          }
        } catch (_) {
          // Fall through to the error state.
        }
      }
      _status = QuoteStatus.error;
      _error = 'Could not load the daily quote. Check your connection.';
    }
    notifyListeners();
  }
}
