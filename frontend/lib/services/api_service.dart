import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

//  Remplacer par ton URL Railway une fois le backend déployé.
// Exemple : 'https://medibot-backend-production.up.railway.app/api/v1'
const String kBaseUrl = 'https://TON-URL-RAILWAY.up.railway.app/api/v1';

class ApiService {
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  static Map<String, String> _headers({bool auth = false, String? token}) {
    final h = {'Content-Type': 'application/json'};
    if (auth && token != null) h['Authorization'] = 'Bearer $token';
    return h;
  }

  // ── Auth ──────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> register({
    required String email,
    required String username,
    required String password,
    required String firstName,
    required String lastName,
    String? phone,
    String? birthDate,
    String? gender,
    int?    age,
  }) async {
    final res = await http.post(
      Uri.parse('$kBaseUrl/auth/register'),
      headers: _headers(),
      body: jsonEncode({
        'email': email, 'username': username, 'password': password,
        'first_name': firstName, 'last_name': lastName,
        'phone': phone, 'birth_date': birthDate, 'gender': gender,
      }),
    );
    return _parse(res);
  }

  static Future<String> login(String email, String password) async {
    final res = await http.post(
      Uri.parse('$kBaseUrl/auth/login'),
      headers: _headers(),
      body: jsonEncode({'email': email, 'password': password}),
    );
    final data  = _parse(res);
    final token = data['access_token'] as String;
    await _saveToken(token);
    return token;
  }

  static Future<Map<String, dynamic>> getMe() async {
    final token = await _getToken();
    final res   = await http.get(
      Uri.parse('$kBaseUrl/auth/me'),
      headers: _headers(auth: true, token: token),
    );
    return _parse(res);
  }

  // ── Patient ───────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> createProfile(Map<String, dynamic> data) async {
    final token = await _getToken();
    final res   = await http.post(
      Uri.parse('$kBaseUrl/patients/profile'),
      headers: _headers(auth: true, token: token),
      body: jsonEncode(data),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> getProfile() async {
    final token = await _getToken();
    final res   = await http.get(
      Uri.parse('$kBaseUrl/patients/profile'),
      headers: _headers(auth: true, token: token),
    );
    return _parse(res);
  }

  static Future<List<dynamic>> getMedicalHistory() async {
    final token = await _getToken();
    final res   = await http.get(
      Uri.parse('$kBaseUrl/patients/history'),
      headers: _headers(auth: true, token: token),
    );
    final data = _parse(res);
    return data is List ? data : [];
  }

  static Future<Map<String, dynamic>> addHistory(Map<String, dynamic> data) async {
    final token = await _getToken();
    final res   = await http.post(
      Uri.parse('$kBaseUrl/patients/history'),
      headers: _headers(auth: true, token: token),
      body: jsonEncode(data),
    );
    return _parse(res);
  }

  static Future<List<dynamic>> getMedications() async {
    final token = await _getToken();
    final res   = await http.get(
      Uri.parse('$kBaseUrl/patients/medications'),
      headers: _headers(auth: true, token: token),
    );
    final data = _parse(res);
    return data is List ? data : [];
  }

  static Future<Map<String, dynamic>> addMedication(Map<String, dynamic> data) async {
    final token = await _getToken();
    final res   = await http.post(
      Uri.parse('$kBaseUrl/patients/medications'),
      headers: _headers(auth: true, token: token),
      body: jsonEncode(data),
    );
    return _parse(res);
  }

  // ── Analyse ───────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> analyze({
    required List<String> symptoms,
    double?  temperature,
    int?     durationDays,
    String?  bloodPressure,
    int?     heartRate,
    String   language = 'fr',
  }) async {
    final token = await _getToken();
    final res   = await http.post(
      Uri.parse('$kBaseUrl/analysis'),
      headers: _headers(auth: true, token: token),
      body: jsonEncode({
        'symptoms':       symptoms,
        'temperature':    temperature,
        'duration_days':  durationDays,
        'blood_pressure': bloodPressure,
        'heart_rate':     heartRate,
        'language':       language,
      }),
    );
    return _parse(res);
  }

  static Future<List<dynamic>> getAnalysisHistory() async {
    final token = await _getToken();
    final res   = await http.get(
      Uri.parse('$kBaseUrl/analysis/history'),
      headers: _headers(auth: true, token: token),
    );
    final data = _parse(res);
    return data is List ? data : [];
  }

  static Future<Map<String, dynamic>> getAnalysisDetail(int id) async {
    final token = await _getToken();
    final res   = await http.get(
      Uri.parse('$kBaseUrl/analysis/$id'),
      headers: _headers(auth: true, token: token),
    );
    return _parse(res);
  }

  static Future<List<dynamic>> getSymptomsList({String lang = 'fr'}) async {
    final res = await http.get(Uri.parse('$kBaseUrl/analysis/symptoms/list?lang=$lang'));
    final data = _parse(res);
    return data is List ? data : [];
  }

  // ── Parser ────────────────────────────────────────────────────────────────

  static dynamic _parse(http.Response res) {
    final body = jsonDecode(res.body);
    if (res.statusCode >= 400) {
      final msg = body['detail'] ?? body['message'] ?? 'Erreur ${res.statusCode}';
      throw ApiException(msg.toString(), res.statusCode);
    }
    return body;
  }
}

class ApiException implements Exception {
  final String message;
  final int    statusCode;
  ApiException(this.message, this.statusCode);
  @override
  String toString() => message;
}
