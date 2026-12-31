class AuthState {
  final String nameErr;
  final String emailErr;
  final String passErr;
  final String authErr;
  final bool showPass;
  final bool isLoading;
  final String userRole;
  final bool isEmailVerified;

  AuthState({
    this.nameErr = '',
    this.emailErr = '',
    this.passErr = '',
    this.authErr = '',
    this.showPass = false,
    this.isLoading = false,
    this.userRole = 'user',
    this.isEmailVerified = false,
  });

  AuthState copyWith({
    String? nameErr,
    String? emailErr,
    String? passErr,
    String? authErr,
    bool? showPass,
    bool? isLoading,
    String? userRole,
    bool? isEmailVerified,
  }) {
    return AuthState(
      nameErr: nameErr ?? this.nameErr,
      emailErr: emailErr ?? this.emailErr,
      passErr: passErr ?? this.passErr,
      authErr: authErr ?? this.authErr,
      showPass: showPass ?? this.showPass,
      isLoading: isLoading ?? this.isLoading,
      userRole: userRole ?? this.userRole,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
    );
  }
}