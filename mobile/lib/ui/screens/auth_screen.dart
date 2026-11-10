import 'package:flutter/material.dart';

import 'login_screen.dart';
import 'register_screen.dart';

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key, this.register = false});

  final bool register;

  @override
  Widget build(BuildContext context) {
    return register ? const RegisterScreen() : const LoginScreen();
  }
}
