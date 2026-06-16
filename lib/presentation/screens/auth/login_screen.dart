import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/localization/app_localizations.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/app_dialog.dart';
import '../../../core/services/auth_service.dart';


enum AuthMethod { phone, emailOtp, emailPassword }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoginMode = true;
  bool _isOtpSent = false;
  bool _isLoading = false;
  int _resendTimer = 0;
  AuthMethod _authMethod = AuthMethod.emailOtp;

  @override
  void initState() {
    super.initState();
    // Pre-fill test credentials
    _emailController.text = 'abdullahmubashar23@gmail.com';
    _passwordController.text = '123456789';
    _confirmPasswordController.text = '123456789';
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() {
        _isLoading = true;
      });

      try {
        if (_authMethod == AuthMethod.emailPassword) {
          // Proper email/password authentication with Supabase
          AuthResponse res;

          if (_isLoginMode) {
            res = await Supabase.instance.client.auth.signInWithPassword(
              email: _emailController.text.trim(),
              password: _passwordController.text,
            );
          } else {
            res = await Supabase.instance.client.auth.signUp(
              email: _emailController.text.trim(),
              password: _passwordController.text,
            );
          }

          final user = res.user;
          final session = res.session;

          if (user != null) {
            // Save auth token
            if (session != null) {
              await AuthService.saveAuthToken(session.accessToken);
            }
            
            try {
              // Check user role from profiles table
              final profileData = await Supabase.instance.client
                  .from('profiles')
                  .select('role')
                  .eq('id', user.id)
                  .single();

              final String role = profileData['role'] ?? 'inspector';

              // Double security check: Email + Role verification
              if (user.email == 'admin@auditapp.com' && role == 'admin') {
                // Admin user - go to admin panel
                final prefs = await SharedPreferences.getInstance();
                await prefs.setBool('isLoggedIn', true);
                await prefs.setString('userRole', 'admin');
                await prefs.setString('userEmail', user.email!);

                if (mounted) {
                  setState(() => _isLoading = false);
                  Navigator.of(context).pushReplacementNamed('/admin-panel');
                }
              } else {
                // Regular user - go to normal home screen
                final prefs = await SharedPreferences.getInstance();
                await prefs.setBool('isLoggedIn', true);
                await prefs.setString('userRole', role);
                await prefs.setString('userEmail', user.email!);

                if (mounted) {
                  setState(() => _isLoading = false);
                  Navigator.of(context).pushReplacementNamed('/home');
                }
              }
            } catch (e) {
              // In case profile data doesn't exist yet (new signup)
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('isLoggedIn', true);
              await prefs.setString('userRole', 'inspector');

              if (mounted) {
                setState(() => _isLoading = false);
                Navigator.of(context).pushReplacementNamed('/home');
              }
            }
          }
        } else if (_authMethod == AuthMethod.emailOtp) {
          await Supabase.instance.client.auth.signInWithOtp(
            email: _emailController.text.trim(),
          );

          if (mounted) {
            setState(() {
              _isLoading = false;
              _isOtpSent = true;
              _resendTimer = 60;
            });
            _startResendTimer();
          }
        } else {
          await Supabase.instance.client.auth.signInWithOtp(
            phone: _phoneController.text.trim(),
          );

          if (mounted) {
            setState(() {
              _isLoading = false;
              _isOtpSent = true;
              _resendTimer = 60;
            });
            _startResendTimer();
          }
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).clearSnackBars();
          AppDialog.showError(
            context,
            error: e,
            title: _isLoginMode ? 'Login Failed' : 'Sign Up Failed',
          );
        }
      }
    }
  }

  void _startResendTimer() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) {
        setState(() {
          _resendTimer--;
        });
        return _resendTimer > 0;
      }
      return false;
    });
  }

  Future<void> _handleSuccessfulLogin() async {
    // Check if admin credentials were used (stored in preferences)
    final prefs = await SharedPreferences.getInstance();
    final storedRole = prefs.getString('userRole');
    if (storedRole == 'admin') {
      // Admin user - redirect to admin panel
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/admin-panel');
        return;
      }
    }

    try {
      // Check if user is admin from Supabase
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser != null) {
        final userResponse = await Supabase.instance.client
            .from('profiles') // Fixed table name here
            .select('role')
            .eq('id', currentUser.id)
            .single();

        final userRole = userResponse['role'];
        if (userRole == 'admin') {
          // Redirect admin to admin panel
          if (mounted) {
            Navigator.of(context).pushReplacementNamed('/admin-panel');
            return;
          }
        } else {
          if (mounted) {
            Navigator.of(context).pushReplacementNamed('/home');
            return;
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking user role: $e');
      // Continue with normal flow if role check fails
    }

    // Default route
    if (mounted) {
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  Future<void> _verifyOtp() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() {
        _isLoading = true;
      });

      try {
        final AuthResponse res;
        if (_authMethod == AuthMethod.emailOtp) {
          res = await Supabase.instance.client.auth.verifyOTP(
            type: OtpType.email,
            email: _emailController.text.trim(),
            token: _codeController.text.trim(),
          );
        } else {
          res = await Supabase.instance.client.auth.verifyOTP(
            type: OtpType.sms,
            phone: _phoneController.text.trim(),
            token: _codeController.text.trim(),
          );
        }

        if (mounted) {
          setState(() {
            _isLoading = false;
          });

          if (res.session != null) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setBool('isLoggedIn', true);
            if (res.session!.accessToken.isNotEmpty) {
              await AuthService.saveAuthToken(res.session!.accessToken);
            }

            if (!mounted) return;

            // Check user role and redirect accordingly
            await _handleSuccessfulLogin();
          } else {
            if (!mounted) return;

            AppDialog.showError(
              context,
              error: Exception(
                'Verification failed. Please check your code and try again.',
              ),
              title: 'Verification Failed',
            );
          }
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          AppDialog.showError(context, error: e, title: 'Verification Failed');
        }
      }
    }
  }

  void _toggleMode() {
    setState(() {
      _isLoginMode = !_isLoginMode;
      _isOtpSent = false;
      _codeController.clear();
      _passwordController.clear();
      _confirmPasswordController.clear();
      _formKey.currentState?.reset();
    });
  }

  Widget _buildMethodToggle({
    required String title,
    required IconData icon,
    required AuthMethod method,
  }) {
    final isSelected = _authMethod == method;
    return InkWell(
      onTap: () {
        setState(() {
          _authMethod = method;
          _formKey.currentState?.reset();
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryColor
                : AppColors.textHint.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 40),
                  // Logo
                  Center(
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: AppColors.primaryColor,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryColor.withValues(
                              alpha: 0.3,
                            ),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.verified_user,
                        size: 50,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Title
                  Text(
                    l10n?.appName ?? 'SCI In-Sites',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isLoginMode
                        ? l10n?.login ?? 'Login'
                        : l10n?.signUp ?? 'Sign Up',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),

                  if (!_isOtpSent ||
                      _authMethod == AuthMethod.emailPassword) ...[
                    // Method Selector
                    Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Expanded(
                              child: _buildMethodToggle(
                                title: 'Phone OTP',
                                icon: Icons.phone,
                                method: AuthMethod.phone,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildMethodToggle(
                                title: 'Email OTP',
                                icon: Icons.email,
                                method: AuthMethod.emailOtp,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Expanded(
                              child: _buildMethodToggle(
                                title: 'Email + Password',
                                icon: Icons.lock,
                                method: AuthMethod.emailPassword,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Email Input (shown for all email methods)
                    if (_authMethod != AuthMethod.phone) ...[
                      CustomTextField(
                        label: 'Email',
                        hint: 'Enter your email address',
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        prefixIcon: const Icon(Icons.email),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return l10n?.requiredField ??
                                'This field is required';
                          }
                          if (!value.contains('@')) {
                            return 'Please enter a valid email';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                    ],

                    if (_authMethod == AuthMethod.phone) ...[
                      // Phone number input
                      CustomTextField(
                        label: l10n?.phoneNumber ?? 'Phone Number',
                        hint: l10n?.enterPhone ?? 'Enter your phone number',
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        prefixIcon: const Icon(Icons.phone),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return l10n?.requiredField ??
                                'This field is required';
                          }
                          if (value.length < 10) {
                            return 'Please enter a valid phone number';
                          }
                          return null;
                        },
                      ),
                    ] else if (_authMethod == AuthMethod.emailPassword) ...[
                      // Password input for email + password login
                      CustomTextField(
                        label: l10n?.password ?? 'Password',
                        hint: 'Enter your password',
                        controller: _passwordController,
                        obscureText: true,
                        prefixIcon: const Icon(Icons.lock),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return l10n?.requiredField ??
                                'This field is required';
                          }
                          if (value.length < 6) {
                            return 'Password must be at least 6 characters';
                          }
                          return null;
                        },
                      ),
                    ],

                    const SizedBox(height: 24),

                    if (!_isLoginMode &&
                        _authMethod == AuthMethod.emailPassword) ...[
                      // Password for signup
                      CustomTextField(
                        label: l10n?.confirmPassword ?? 'Confirm Password',
                        hint: 'Confirm password',
                        controller: _confirmPasswordController,
                        obscureText: true,
                        prefixIcon: const Icon(Icons.lock_outline),
                        validator: (value) {
                          if (value != _passwordController.text) {
                            return 'Passwords do not match';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Authentication Button
                    CustomButton(
                      text: _authMethod == AuthMethod.emailPassword
                          ? (_isLoginMode
                                ? (l10n?.login ?? 'Login')
                                : (l10n?.signUp ?? 'Sign Up'))
                          : (l10n?.sendCode ?? 'Send Code'),
                      icon: _authMethod == AuthMethod.emailPassword
                          ? (_isLoginMode ? Icons.login : Icons.person_add)
                          : Icons.send,
                      onPressed: _sendOtp,
                      isLoading: _isLoading,
                    ),

                    const SizedBox(height: 24),

                    // Toggle login/signup
                    if (_authMethod == AuthMethod.emailPassword)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _isLoginMode
                                ? (l10n?.dontHaveAccount ??
                                      "Don't have an account?")
                                : (l10n?.alreadyHaveAccount ??
                                      'Already have an account?'),
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          TextButton(
                            onPressed: _toggleMode,
                            child: Text(
                              _isLoginMode
                                  ? (l10n?.signUp ?? 'Sign Up')
                                  : (l10n?.login ?? 'Login'),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ] else ...[
                    // OTP verification
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.info.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.info.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, color: AppColors.info),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${l10n?.codeSent ?? 'Code sent to'} ${_authMethod == AuthMethod.phone ? '+${_phoneController.text}' : _emailController.text}',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: AppColors.info),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // OTP input
                    CustomTextField(
                      label: l10n?.verifyCode ?? 'Verification Code',
                      hint: l10n?.enterCode ?? 'Enter the verification code',
                      controller: _codeController,
                      keyboardType: TextInputType.number,
                      prefixIcon: const Icon(Icons.pin),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return l10n?.requiredField ??
                              'This field is required';
                        }
                        if (value.length < 6) {
                          return 'Please enter a valid code';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    // Verify Button
                    CustomButton(
                      text: l10n?.verifyCode ?? 'Verify Code',
                      icon: Icons.check_circle,
                      onPressed: _verifyOtp,
                      isLoading: _isLoading,
                    ),
                    const SizedBox(height: 16),

                    // Resend code
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          l10n?.didntReceive ?? "Didn't receive the code?",
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        TextButton(
                          onPressed: _resendTimer > 0 ? null : _sendOtp,
                          child: Text(
                            _resendTimer > 0
                                ? 'Resend in ${_resendTimer}s'
                                : (l10n?.resendCode ?? 'Resend Code'),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _resendTimer > 0
                                  ? AppColors.textHint
                                  : AppColors.primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Back button
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          _isOtpSent = false;
                          _codeController.clear();
                        });
                      },
                      icon: const Icon(Icons.arrow_back),
                      label: Text(
                        _authMethod == AuthMethod.phone
                            ? 'Change phone number'
                            : 'Change email address',
                      ),
                    ),
                  ],

                  const SizedBox(height: 40),

                  // Version info
                  Text(
                    'Version 1.0.0',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppColors.textHint),
                    textAlign: TextAlign.center,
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
