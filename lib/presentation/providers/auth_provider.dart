import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum AuthMethod { phone, emailOtp, emailPassword }

class AuthProvider extends ChangeNotifier {
  bool isLoginMode = true;
  bool isOtpSent = false;
  bool isLoading = false;
  int resendTimer = 0;
  AuthMethod authMethod = AuthMethod.emailOtp;

  Timer? _timer;

  void setAuthMethod(AuthMethod method) {
    authMethod = method;
    notifyListeners();
  }

  void toggleMode() {
    isLoginMode = !isLoginMode;
    isOtpSent = false;
    resendTimer = 0;
    _cancelTimer();
    notifyListeners();
  }

  void _startResendTimer() {
    _cancelTimer();
    resendTimer = 60;
    notifyListeners();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (resendTimer <= 0) {
        _cancelTimer();
        return;
      }
      resendTimer--;
      notifyListeners();
    });
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }

  Future<Map<String, dynamic>> sendOtp({
    required String email,
    required String phone,
    required String password,
    required bool useEmailPassword,
  }) async {
    isLoading = true;
    notifyListeners();

    try {
      if (useEmailPassword) {
        AuthResponse res;
        if (isLoginMode) {
          res = await Supabase.instance.client.auth.signInWithPassword(
            email: email.trim(),
            password: password,
          );
        } else {
          res = await Supabase.instance.client.auth.signUp(
            email: email.trim(),
            password: password,
          );
        }

        final user = res.user;
        if (user != null) {
          try {
            final profileData = await Supabase.instance.client
                .from('profiles')
                .select('role')
                .eq('id', user.id)
                .single();

            final String role = profileData['role'] ?? 'viewer';

            final prefs = await SharedPreferences.getInstance();
            await prefs.setBool('isLoggedIn', true);
            await prefs.setBool('isAdmin', role == 'admin');
            await prefs.setString('userRole', role);
            await prefs.setString('userEmail', user.email ?? '');

            isLoading = false;
            notifyListeners();
            return {
              'success': true,
              'route': role == 'admin' ? '/admin-panel' : '/home',
              'role': role,
            };
          } catch (_) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setBool('isLoggedIn', true);
            await prefs.setBool('isAdmin', false);
            await prefs.setString('userRole', 'viewer');
            await prefs.setString('userEmail', user.email ?? '');

            isLoading = false;
            notifyListeners();
            return {'success': true, 'route': '/home', 'role': 'viewer'};
          }
        }

        isLoading = false;
        notifyListeners();
        return {'success': false};
      }

      // Email OTP or Phone OTP
      if (authMethod == AuthMethod.emailOtp) {
        await Supabase.instance.client.auth.signInWithOtp(email: email.trim());
      } else {
        await Supabase.instance.client.auth.signInWithOtp(phone: phone.trim());
      }

      isLoading = false;
      isOtpSent = true;
      _startResendTimer();
      notifyListeners();

      return {'success': true, 'otpSent': true};
    } catch (e) {
      isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<Map<String, dynamic>> verifyOtp({
    required String email,
    required String phone,
    required String code,
  }) async {
    isLoading = true;
    notifyListeners();

    try {
      final AuthResponse res;
      if (authMethod == AuthMethod.emailOtp) {
        res = await Supabase.instance.client.auth.verifyOTP(
          type: OtpType.email,
          email: email.trim(),
          token: code.trim(),
        );
      } else {
        res = await Supabase.instance.client.auth.verifyOTP(
          type: OtpType.sms,
          phone: phone.trim(),
          token: code.trim(),
        );
      }

      isLoading = false;
      notifyListeners();

      if (res.session != null) {
        final user = res.user;
        if (user != null) {
          try {
            final profileData = await Supabase.instance.client
                .from('profiles')
                .select('role')
                .eq('id', user.id)
                .single();

            final String role = profileData['role'] ?? 'viewer';

            final prefs = await SharedPreferences.getInstance();
            await prefs.setBool('isLoggedIn', true);
            await prefs.setBool('isAdmin', role == 'admin');
            await prefs.setString('userRole', role);
            await prefs.setString('userEmail', user.email ?? '');

            return {
              'success': true,
              'route': role == 'admin' ? '/admin-panel' : '/home',
              'role': role,
            };
          } catch (_) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setBool('isLoggedIn', true);
            await prefs.setBool('isAdmin', false);
            await prefs.setString('userRole', 'viewer');
            await prefs.setString('userEmail', user.email ?? '');

            return {'success': true, 'route': '/home', 'role': 'viewer'};
          }
        }
      }

      return {'success': false};
    } catch (e) {
      isLoading = false;
      notifyListeners();
      rethrow;
    }
  }
}
