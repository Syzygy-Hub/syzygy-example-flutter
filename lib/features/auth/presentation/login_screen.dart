import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../../../config/app_server.dart';
import '../../../demo/demo_backend.dart';
import '../../../di/app_module.dart';
import '../../../navigation/app_router.dart';
import '../domain/auth_repository.dart';
import 'login_cubit.dart';
import 'login_state.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LoginCubit(appContainer.resolve<AuthRepository>()),
      child: const _LoginView(),
    );
  }
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    setState(() {
      _emailError = _email.text.trim().contains('@')
          ? null
          : 'Enter your email address';
      _passwordError = _password.text.isEmpty ? 'Enter your password' : null;
    });
    if (_emailError != null || _passwordError != null) return;
    context.read<LoginCubit>().login(
      email: _email.text,
      password: _password.text,
    );
  }

  void _fillInDemoAccount() {
    _email.text = DemoBackend.email;
    _password.text = DemoBackend.password;
    setState(() => _emailError = _passwordError = null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = SyzygyThemeProvider.of(context);
    final demo = appContainer.resolve<AppServer>().isDemo;

    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<LoginCubit, LoginState>(
          builder: (context, state) => SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpacing.xl),
                  Semantics(
                    header: true,
                    child: Text(
                      'Sign in',
                      style: theme.typography.display.copyWith(
                        color: theme.colors.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TextInput(
                    label: 'Email',
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    errorText: _emailError,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SecureInput(
                    label: 'Password',
                    controller: _password,
                    errorText: _passwordError,
                  ),
                  if (state is LoginFailure) ...[
                    const SizedBox(height: AppSpacing.md),
                    InlineAlert(
                      message: state.message,
                      variant: AlertVariant.error,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  PrimaryButton(
                    label: 'Sign in',
                    isLoading: state is LoginLoading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (demo) ...[
                    SecondaryButton(
                      label: 'Use the demo account',
                      onPressed: _fillInDemoAccount,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  GhostButton(
                    label: 'Settings',
                    onPressed: () => context.go(AppRoutes.loginSettings),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
