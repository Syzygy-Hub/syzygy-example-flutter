import '../../../core/api_client.dart';

class User {
  const User({required this.name, required this.email});

  factory User.fromJson(Map<String, dynamic> json) =>
      User(name: json['name'] as String, email: json['email'] as String);

  final String name;
  final String email;
}

class UserRepository {
  const UserRepository(this._api);

  final ApiClient _api;

  /// The signed-in user, from `GET /me`.
  Future<User> me() => _api.get('/me', User.fromJson);
}
