import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_constants.dart';

class AuthService {
  /// Saves the authentication token to shared preferences.
  /// The token will persist until the user logs out, at which point
  /// all preferences are cleared (except skipLoginMode which is restored).
  static Future<void> saveAuthToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.keyUserToken, token);
  }
}
