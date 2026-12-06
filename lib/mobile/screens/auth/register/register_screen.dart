import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/app_colors.dart';
import 'package:mommolife/core/theme/app_text_styles.dart';
import 'package:mommolife/mobile/widgets/mommo_button.dart';
import 'package:mommolife/mobile/widgets/mommo_text_field.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameController = TextEditingController();
  final _contactController = TextEditingController();
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      _showMessage('Please fill in your name, email and password.');
      return;
    }
    if (password != _confirmPasswordController.text) {
      _showMessage('Passwords do not match.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await ref.read(authServiceProvider).register(
            name: name,
            email: email,
            password: password,
          );
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/app');
    } catch (_) {
      if (!mounted) return;
      _showMessage('Could not create account. That email may already be in use.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white,
              AppColors.surface,
              Color(0xFFF5BEB0),
            ],
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.chevron_left,
                    color: AppColors.primary,
                  ),
                ),
              ),
              Center(
                child: Column(
                  children: [
                    Text(
                      'Welcome to',
                      style: AppTextStyles.serif(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'MommaLife',
                      style: AppTextStyles.serif(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Your Baby is in Good Hands',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: const Color(0xFF9E584D),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              MommoTextField(
                hintText: 'Enter full name',
                controller: _nameController,
              ),
              const SizedBox(height: 10),
              MommoTextField(
                hintText: 'Enter contact no.',
                keyboardType: TextInputType.phone,
                controller: _contactController,
              ),
              const SizedBox(height: 10),
              MommoTextField(
                hintText: 'Enter email address',
                keyboardType: TextInputType.emailAddress,
                controller: _emailController,
              ),
              const SizedBox(height: 10),
              MommoTextField(
                hintText: 'Enter username',
                controller: _usernameController,
              ),
              const SizedBox(height: 10),
              MommoTextField(
                hintText: 'Enter password',
                isPassword: true,
                controller: _passwordController,
              ),
              const SizedBox(height: 10),
              MommoTextField(
                hintText: 'Confirm password',
                isPassword: true,
                controller: _confirmPasswordController,
              ),
              const SizedBox(height: 12),
              MommoButton(
                label: _isLoading ? 'Creating…' : 'Create account',
                onPressed: _isLoading ? () {} : _submit,
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Already have an account? ',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Text(
                        'Sign in',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}