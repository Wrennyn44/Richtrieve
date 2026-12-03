import '../models/auth_response.dart';
import '../../../../shared/models/user_model.dart';

abstract class AuthRepository {
  Future<AuthResponse> login({
    required String identifier,
    required String password,
  });
  Future<AuthResponse> register({
    required String name,
    required String email,
    required String password,
  });
  Future<void> logout();
}

class FakeAuthRepository implements AuthRepository {
  @override
  Future<AuthResponse> login({
    required String identifier,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return AuthResponse(
      token: 'fake_jwt_token',
      user: UserModel(
        id: 'user_1',
        name: 'Jane Doe',
        email: identifier,
        itemsReportedCount: 3,
        itemsFoundCount: 1,
      ),
    );
  }

  @override
  Future<AuthResponse> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return AuthResponse(
      token: 'fake_jwt_token',
      user: UserModel(id: 'user_2', name: name, email: email),
    );
  }

  @override
  Future<void> logout() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
}
