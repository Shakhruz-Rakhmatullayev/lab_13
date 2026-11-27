import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth/auth_cubit.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import 'shell.dart';

/// Screen 1: login form driven by [AuthCubit] through a [BlocConsumer].
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<AuthCubit>().login(_email.text, _password.text);
  }

  /// Side-effects only: runs once per new state, never during build.
  void _listener(BuildContext context, AuthState state) {
    switch (state) {
      case AuthError(:final message):
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      message,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.danger,
              margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          );
      case AuthSuccess():
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => const AppShell(initialIndex: AppShell.catalogTab),
          ),
        );
      case AuthInitial() || AuthLoading():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.of(context).bgBottom,
      body: Stack(
        children: [
          const Positioned.fill(child: AppBackground()),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Glass(
                  opacity: 0.18,
                  padding: const EdgeInsets.fromLTRB(22, 28, 22, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.lock_person_rounded,
                        size: 52,
                        color: Colors.white,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Welcome back',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Sign in to open the store',
                        textAlign: TextAlign.center,
                        style: AppText.caption.copyWith(fontSize: 14),
                      ),
                      const SizedBox(height: 26),
                      GlassTextField(
                        key: const Key('emailField'),
                        controller: _email,
                        hint: 'Email',
                        prefixIcon: Icons.alternate_email_rounded,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 12),
                      GlassTextField(
                        key: const Key('passwordField'),
                        controller: _password,
                        hint: 'Password',
                        prefixIcon: Icons.password_rounded,
                        obscureText: true,
                        onSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: 22),
                      BlocConsumer<AuthCubit, AuthState>(
                        listener: _listener,
                        // Widgets only: what to draw for the current state.
                        builder: (context, state) => SizedBox(
                          height: 56,
                          child: state is AuthLoading
                              ? const Center(
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                                )
                              : PrimaryButton(
                                  label: 'Login',
                                  icon: Icons.login_rounded,
                                  onTap: _submit,
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Demo: $kDemoEmail / $kDemoPassword',
                        textAlign: TextAlign.center,
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
