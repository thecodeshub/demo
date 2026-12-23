import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/customer.dart';
import '../models/customer_page.dart';

/// Persists the last successfully loaded customer list for offline viewing.
class CustomerLocalDataSource {
  CustomerLocalDataSource({this._preferences});

  static const String _cachedPageKey = 'cached_customers_page_v1';
  static const String _cachedAtKey = 'cached_customers_updated_at_v1';

  SharedPreferences? _preferences;

  Future<SharedPreferences> _getPrefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  Future<void> cacheCustomerPage(CustomerPage page) async {
    final prefs = await _getPrefs();
    final encoded = jsonEncode(page.toJson());
    await prefs.setString(_cachedPageKey, encoded);
    await prefs.setString(_cachedAtKey, DateTime.now().toIso8601String());
  }

  Future<CustomerPage?> getCachedCustomerPage() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_cachedPageKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      return CustomerPage.fromJson(decoded);
    } catch (_) {
      // Corrupt cache should never block app startup; ignore it safely.
      return null;
    }
  }

  Future<DateTime?> getLastCachedAt() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_cachedAtKey);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  /// Looks up a single customer inside the cached list as an offline fallback.
  Future<Customer?> getCachedCustomerById(int id) async {
    final page = await getCachedCustomerPage();
    if (page == null) return null;
    for (final customer in page.customers) {
      if (customer.id == id) return customer;
    }
    return null;
  }
}
