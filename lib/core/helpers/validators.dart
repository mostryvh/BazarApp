 
class Validators {
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );
  static final RegExp _passwordRegex = RegExp(
    r'^(?=.*[A-Z])(?=.*[a-z])(?=.*\d)(?=.*[@$!%*?&]).{8,}$',
  );

  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "please enter your name ";
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "plrease rnter your email";
    }
    if (!_emailRegex.hasMatch(value)) {
      return 'Invalid email: name@example.com';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "plrease rnter your password";
    }
    if (!_passwordRegex.hasMatch(value)) {
      return "invalid pass:";
    }
    return null;
  }
}
