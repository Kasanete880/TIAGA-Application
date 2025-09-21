import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = "http://192.168.1.100"; // Replace with ESP32 IP

  // Get camera stream
  static Future<Uint8List?> getCameraFrame() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/camera'));
      if (response.statusCode == 200) {
        return response.bodyBytes;
      }
    } catch (e) {
      print('Camera error: $e');
    }
    return null;
  }

  // Get sensor data
  static Future<Map<String, dynamic>?> getSensorData() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/sensors'));
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (e) {
      print('Sensor error: $e');
    }
    return null;
  }

  // Control robot movement
  static Future<bool> moveRobot(String direction) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/control/move'),
        body: {'direction': direction},
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Movement error: $e');
      return false;
    }
  }

  // Control camera
  static Future<bool> controlCamera(String action) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/control/camera'),
        body: {'action': action},
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Camera control error: $e');
      return false;
    }
  }

  // Analyze plant health
  static Future<Map<String, dynamic>?> analyzePlant() async {
    try {
      final response = await http.post(Uri.parse('$baseUrl/analyze'));
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (e) {
      print('Analysis error: $e');
    }
    return null;
  }
}