// lib/services/api_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;

class ApiService {
  // 🔧 CAMBIA ESTO según tu entorno:
  // ----------------------------------------
  // Emulador Android: "http://10.0.2.2:8000"
  // Emulador iOS: "http://localhost:8000"
  // Dispositivo físico Android/iOS: "http://TU_IP_LOCAL:8000"
  // Web (desarrollo): "http://localhost:8000"
  // Web (producción): "https://tu-dominio.com"
  // ----------------------------------------
  static String baseUrl = "http://localhost:8000";  // ✅ Para web

  // Helper para logs de debugging
  static void _log(String message) {
    print('🔷 API: $message');
  }

  static void _logError(String message, dynamic error) {
    print('🔴 API ERROR: $message');
    print('   Error: $error');
  }

  // ==================== LOGIN ====================
  static Future<Map?> login(String email, String pass) async {
    _log('Login attempt for: $email');
    
    try {
      final url = Uri.parse('$baseUrl/login');
      _log('POST $url');
      
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': pass}),
      ).timeout(const Duration(seconds: 10));
      
      _log('Login response: ${res.statusCode}');
      
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        _log('Login successful');
        return data;
      }
      
      _logError('Login failed', 'Status: ${res.statusCode}, Body: ${res.body}');
      return null;
    } catch (e) {
      _logError('Login exception', e);
      return null;
    }
  }

  // ==================== GET PACKAGES ====================
  static Future<List?> getPackages(int agentId, String token) async {
    _log('Getting packages for agent: $agentId');
    
    try {
      final url = Uri.parse('$baseUrl/packages/$agentId');
      _log('GET $url');
      _log('Token: ${token.length > 20 ? token.substring(0, 20) : token}...');
      
      final res = await http.get(
        url,
        headers: {'Authorization': token},
      ).timeout(const Duration(seconds: 10));
      
      _log('Packages response: ${res.statusCode}');
      
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as List;
        _log('Packages loaded: ${data.length} items');
        return data;
      }
      
      _logError('Get packages failed', 'Status: ${res.statusCode}, Body: ${res.body}');
      return [];
    } catch (e) {
      _logError('Get packages exception', e);
      return [];
    }
  }

  // ==================== SEND DELIVERY (MOBILE) ====================
  // Para móvil: sube File usando MultipartRequest (usa dart:io)
  static Future<bool?> sendDeliveryMobile(
    int packageId,
    File photo,
    double lat,
    double lng,
    String token,
  ) async {
    _log('📱 Sending delivery (MOBILE) for package: $packageId');
    
    try {
      final uri = Uri.parse('$baseUrl/deliver/$packageId');
      _log('POST $uri');
      
      final req = http.MultipartRequest('POST', uri);
      req.headers['Authorization'] = token;
      req.fields['latitude'] = lat.toString();
      req.fields['longitude'] = lng.toString();

      _log('📍 Location: $lat, $lng');
      
      final fileName = path.basename(photo.path);
      final fileStream = await http.MultipartFile.fromPath(
        'photo',
        photo.path,
        filename: fileName,
      );
      req.files.add(fileStream);
      
      _log('📷 Photo: $fileName (${await photo.length()} bytes)');

      final streamed = await req.send().timeout(const Duration(seconds: 30));
      final success = streamed.statusCode == 200 || streamed.statusCode == 201;
      
      // Lee la respuesta completa
      final response = await http.Response.fromStream(streamed);
      
      if (success) {
        _log('✅ Delivery SUCCESS: ${streamed.statusCode}');
        _log('Response: ${response.body}');
      } else {
        _logError('❌ Delivery FAILED', 'Status: ${streamed.statusCode}, Body: ${response.body}');
      }
      
      return success;
    } catch (e) {
      _logError('Send delivery mobile exception', e);
      return false;
    }
  }

  // ==================== SEND DELIVERY (WEB) ====================
  // Para web: sube bytes en lugar de File
  static Future<bool?> sendDeliveryBytes(
    int packageId,
    List<int> bytes,
    String filename,
    double lat,
    double lng,
    String token,
  ) async {
    _log('🌐 Sending delivery (WEB) for package: $packageId');
    
    try {
      final uri = Uri.parse('$baseUrl/deliver/$packageId');
      _log('POST $uri');
      
      final req = http.MultipartRequest('POST', uri);
      req.headers['Authorization'] = token;
      req.fields['latitude'] = lat.toString();
      req.fields['longitude'] = lng.toString();

      _log('📍 Location: $lat, $lng');
      _log('📷 Photo: $filename (${bytes.length} bytes)');

      req.files.add(http.MultipartFile.fromBytes(
        'photo',
        bytes,
        filename: filename,
      ));

      final streamed = await req.send().timeout(const Duration(seconds: 30));
      final success = streamed.statusCode == 200 || streamed.statusCode == 201;
      
      // Lee la respuesta completa
      final response = await http.Response.fromStream(streamed);
      
      if (success) {
        _log('✅ Delivery SUCCESS: ${streamed.statusCode}');
        _log('Response: ${response.body}');
      } else {
        _logError('❌ Delivery FAILED', 'Status: ${streamed.statusCode}, Body: ${response.body}');
      }
      
      return success;
    } catch (e) {
      _logError('Send delivery bytes exception', e);
      return false;
    }
  }
}