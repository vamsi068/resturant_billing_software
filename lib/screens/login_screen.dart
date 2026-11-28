import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  bool _forceSignInMode = false;
  bool _forceSetupMode = false;
  String _errorMessage = '';

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your email and password.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = '';
    });

    final service = SupabaseService();
    final ok = await service.loginWithAlert(email, password);

    if (!mounted) return;
    if (!ok) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = service.lastAuthError.isNotEmpty
            ? service.lastAuthError
            : 'Invalid email or password. Please check with Admin.';
      });
    }
  }

  Future<void> _handleCreateInitialAdmin() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final phone = _phoneController.text.trim();

    if (name.isEmpty || !email.contains('@') || password.length < 6) {
      setState(() {
        _errorMessage = 'Enter Admin name, valid email, and a password of at least 6 characters.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = '';
    });

    final service = SupabaseService();
    final err = await service.createInitialAdmin(
      name: name,
      email: email,
      password: password,
      phone: phone,
    );

    if (!mounted) return;
    if (err != null) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = SupabaseService();

    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final showInitialSetup =
            _forceSetupMode || (service.staff.isEmpty && !_forceSignInMode);
        final canToggleSetup =
            !service.hasConfiguredAdmin || service.needsAuthRegistrationHint || showInitialSetup;

        return Scaffold(
          backgroundColor: AppTheme.ink,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: AppTheme.cardBg,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 24,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.orange.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.restaurant, color: AppTheme.orange, size: 28),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    service.settings.restaurantName,
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.ink,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const Text(
                                    'Admin & Staff POS Login',
                                    style: TextStyle(fontSize: 12, color: AppTheme.muted, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        const Divider(height: 1),
                        const SizedBox(height: 20),
                        Text(
                          showInitialSetup ? 'First-Time Admin Setup' : 'Sign in to continue',
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.ink),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          showInitialSetup
                              ? 'No staff accounts found in database. Create your Admin account to get started.'
                              : 'Sign in with the email and password saved in the staff database & Authentication.',
                          style: const TextStyle(fontSize: 12, color: AppTheme.muted),
                        ),
                        const SizedBox(height: 18),
                        if (showInitialSetup) ...[
                          TextField(
                            controller: _nameController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Admin Name',
                              prefixIcon: Icon(Icons.person_outline, size: 19),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Phone Number (optional)',
                              prefixIcon: Icon(Icons.phone_outlined, size: 19),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            hintText: 'name@restaurant.com',
                            prefixIcon: Icon(Icons.email_outlined, size: 19),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => showInitialSetup ? _handleCreateInitialAdmin() : _handleLogin(),
                          decoration: InputDecoration(
                            labelText: showInitialSetup ? 'Password (min 6 characters)' : 'Password',
                            prefixIcon: const Icon(Icons.lock_outline, size: 19),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                size: 19,
                              ),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                        ),
                        if (_errorMessage.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppTheme.dangerBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _errorMessage,
                              style: const TextStyle(color: AppTheme.danger, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 46,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.orange,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: _isSubmitting
                                ? null
                                : (showInitialSetup ? _handleCreateInitialAdmin : _handleLogin),
                            icon: Icon(showInitialSetup ? Icons.admin_panel_settings_outlined : Icons.login, size: 18),
                            label: Text(
                              _isSubmitting
                                  ? 'Please wait...'
                                  : (showInitialSetup ? 'Create Admin Account' : 'Sign In'),
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        if (canToggleSetup) ...[
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                if (showInitialSetup) {
                                  _forceSetupMode = false;
                                  _forceSignInMode = true;
                                } else {
                                  _forceSetupMode = true;
                                  _forceSignInMode = false;
                                }
                                _errorMessage = '';
                              });
                            },
                            child: Text(
                              showInitialSetup
                                  ? 'Already registered in Authentication? Sign In'
                                  : 'First-time setup? Register Admin Account in Auth & Staff',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
