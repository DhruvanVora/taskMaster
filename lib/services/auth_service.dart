import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class AuthService {
  static const String _apiKey = 'AIzaSyCEnkcPvaWIFNStolLp-cxNmFNKs_2rfkI';
  static const String _signUpUrl =
      'https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=$_apiKey';
  static const String _signInUrl =
      'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$_apiKey';
  static const String _googleSignInUrl =
      'https://identitytoolkit.googleapis.com/v1/accounts:signInWithIdp?key=$_apiKey';

  Future<Map<String, dynamic>> signUp(String email, String password) async {
    final response = await http.post(
      Uri.parse(_signUpUrl),
      body: json.encode({
        'email': email,
        'password': password,
        'returnSecureToken': true,
      }),
    );
    final responseData = json.decode(response.body);
    if (responseData.containsKey('error')) {
      throw Exception(responseData['error']['message']);
    }
    return responseData;
  }

  Future<Map<String, dynamic>> signIn(String email, String password) async {
    final response = await http.post(
      Uri.parse(_signInUrl),
      body: json.encode({
        'email': email,
        'password': password,
        'returnSecureToken': true,
      }),
    );
    final responseData = json.decode(response.body);
    if (responseData.containsKey('error')) {
      throw Exception(responseData['error']['message']);
    }
    return responseData;
  }

  bool _isGoogleSignInInitialized = false;

  Future<void> _ensureGoogleSignInInitialized() async {
    if (_isGoogleSignInInitialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId:
          '471848260783-tjk7ori4b16p47vs0fnlqtmtf67h5735.apps.googleusercontent.com',
    );
    _isGoogleSignInInitialized = true;
  }

  Future<Map<String, dynamic>> signInWithGoogle() async {
    await _ensureGoogleSignInInitialized();
    final GoogleSignInAccount googleUser = await GoogleSignIn.instance
        .authenticate();

    final GoogleSignInAuthentication googleAuth = googleUser.authentication;
    final String? idToken = googleAuth.idToken;

    if (idToken == null) {
      throw Exception('Failed to get Google ID token');
    }

    final response = await http.post(
      Uri.parse(_googleSignInUrl),
      body: json.encode({
        'postBody': 'id_token=$idToken&providerId=google.com',
        'requestUri': 'http://localhost',
        'returnIdpCredential': true,
        'returnSecureToken': true,
      }),
    );
    final responseData = json.decode(response.body);
    if (responseData.containsKey('error')) {
      throw Exception(responseData['error']['message']);
    }
    return responseData;
  }

  Future<void> googleSignOut() async {
    await _ensureGoogleSignInInitialized();
    await GoogleSignIn.instance.signOut();
  }
}
