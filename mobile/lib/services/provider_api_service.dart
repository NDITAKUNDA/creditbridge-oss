import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import 'api_client.dart';

/// Fetches mobile money providers from the API and caches name→ID mappings.
/// Singleton so the cache persists for the lifetime of the session.
class ProviderApiService {
  static final ProviderApiService _instance = ProviderApiService._();
  static ProviderApiService get instance => _instance;
  ProviderApiService._();

  final Dio _dio = ApiClient.instance.dio;

  /// Lowercase name → provider ID. Populated on first call, then cached.
  Map<String, int>? _cache;

  /// Returns the full name→ID map, fetching from API if not yet loaded.
  Future<Map<String, int>> getProviderMap() async {
    if (_cache != null) return _cache!;

    try {
      final response = await _dio.get(ApiConstants.providers);
      final raw = response.data;

      // API returns PagedResponse: { Data: [...] }  or a plain list
      final List<dynamic> list =
          (raw is Map && raw.containsKey('Data')) ? raw['Data'] : raw as List;

      _cache = {};
      for (final item in list) {
        final name = (item['Name'] ?? item['name'] ?? '').toString().trim();
        final id = item['Id'] ?? item['id'];
        if (name.isNotEmpty && id != null) {
          _cache![name.toLowerCase()] = id is int ? id : int.parse(id.toString());
        }
      }
    } catch (_) {
      // If the API is unreachable, return an empty map so callers fall back
      // gracefully rather than crashing.
      _cache = {};
    }

    return _cache!;
  }

  /// Resolves a platform name (e.g. 'EcoCash') to its API provider ID.
  /// Returns null if the name isn't found (caller should decide the fallback).
  Future<int?> getIdByName(String? name) async {
    if (name == null || name.isEmpty) return null;
    final map = await getProviderMap();
    return map[name.toLowerCase()];
  }

  /// Call this after login/logout to force a fresh fetch on next use.
  void clearCache() => _cache = null;
}
