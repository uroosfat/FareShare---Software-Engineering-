// The password rule in one place (the server enforces the same one in backend/app/routers/auth.py).
const int minPasswordLength = 8;

/// Null if [password] is acceptable, otherwise a plain-words reason it is not.
String? passwordRuleProblem(String password) {
  final hasDigit = RegExp(r'[0-9]').hasMatch(password);
  if (password.length < minPasswordLength || !hasDigit) {
    return 'Password must be at least $minPasswordLength characters and include one number.';
  }
  return null;
}
