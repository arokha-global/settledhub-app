import '../repositories/auth_repository.dart';

class RegisterUseCase {
  RegisterUseCase(this._repository);

  final AuthRepository _repository;

  Future<String> call({
    required String name,
    required String email,
    required String password,
    String? university,
  }) =>
      _repository.register(
        name: name.trim(),
        email: email.trim(),
        password: password,
        university: (university?.trim().isEmpty ?? true) ? null : university!.trim(),
      );
}
