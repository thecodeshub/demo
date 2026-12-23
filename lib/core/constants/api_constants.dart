/// Shared API and pagination constants for the Customer Directory app.
abstract final class ApiConstants {
  static const String baseUrl = 'https://dummyjson.com';
  static const String usersPath = '/users';
  static const String searchUsersPath = '/users/search';
  static const int pageSize = 20;
  static const Duration requestTimeout = Duration(seconds: 15);
  static const Duration searchDebounceDuration = Duration(milliseconds: 400);
}

