import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:typed_data';
import 'dart:async';

void main() {
  runApp(TomatoCareApp());
}

class TomatoCareApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tomato Care Bot',
      theme: ThemeData(
        primarySwatch: Colors.green,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: TomatoRobotScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

// API Service for ESP32 communication
class ApiService {
  static const String baseUrl = "http://192.168.1.100"; // Replace with your ESP32 IP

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

class TomatoRobotScreen extends StatefulWidget {
  @override
  _TomatoRobotScreenState createState() => _TomatoRobotScreenState();
}

class _TomatoRobotScreenState extends State<TomatoRobotScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool robotConnected = false;
  int batteryLevel = 78;
  Uint8List? cameraFrame;

  Map<String, dynamic> plantHealth = {
    'status': 'healthy',
    'confidence': 85,
    'lastCheck': DateTime.now().toString().substring(11, 19)
  };

  List<Map<String, dynamic>> chatMessages = [
    {
      'id': 1,
      'message': "Hi there! I'm your tomato plant buddy! 🍅",
      'timestamp': DateTime.now().subtract(Duration(seconds: 5))
    },
    {
      'id': 2,
      'message': "I'm feeling great today! My leaves are nice and green! 😊",
      'timestamp': DateTime.now().subtract(Duration(seconds: 2))
    }
  ];

  Map<String, double> sensorData = {
    'temperature': 24.0,
    'humidity': 65.0,
    'lightLevel': 75.0,
    'soilMoisture': 42.0
  };

  Timer? _cameraTimer;
  Timer? _sensorTimer;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _startRealTimeUpdates();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _cameraTimer?.cancel();
    _sensorTimer?.cancel();
    super.dispose();
  }

  void _startRealTimeUpdates() {
    // Camera updates every 2 seconds
    _cameraTimer = Timer.periodic(Duration(seconds: 2), (timer) async {
      final frameData = await ApiService.getCameraFrame();
      if (frameData != null) {
        setState(() {
          cameraFrame = frameData;
          robotConnected = true;
        });
      } else {
        setState(() {
          robotConnected = false;
        });
      }
    });

    // Sensor updates every 5 seconds
    _sensorTimer = Timer.periodic(Duration(seconds: 5), (timer) async {
      final data = await ApiService.getSensorData();
      if (data != null) {
        setState(() {
          sensorData = {
            'temperature': data['temperature']?.toDouble() ?? 24.0,
            'humidity': data['humidity']?.toDouble() ?? 65.0,
            'lightLevel': data['lightLevel']?.toDouble() ?? 75.0,
            'soilMoisture': data['soilMoisture']?.toDouble() ?? 42.0,
          };

          plantHealth = {
            'status': data['plantHealth'] ?? 'healthy',
            'confidence': data['healthConfidence'] ?? 85,
            'lastCheck': DateTime.now().toString().substring(11, 19)
          };

          robotConnected = true;
        });

        _generateTommyMessage();
      } else {
        setState(() {
          robotConnected = false;
        });
      }
    });
  }

  void _generateTommyMessage() {
    String message = "";

    if (plantHealth['status'] == 'thirsty') {
      message = "I'm feeling a bit thirsty! Could you water me? 💧";
    } else if (plantHealth['status'] == 'warning') {
      message = "Something doesn't feel quite right... maybe check my environment? 😐";
    } else if (plantHealth['status'] == 'sick') {
      message = "I'm not feeling well... I might need some help! 😷";
    } else if (sensorData['temperature']! > 30) {
      message = "It's getting quite warm! I could use some shade ☀️";
    } else if (sensorData['soilMoisture']! < 30) {
      message = "My soil is getting dry! Time for some water? 💧";
    } else if (sensorData['lightLevel']! < 20) {
      message = "It's a bit dark here... could use more light! 🌱";
    } else {
      List<String> happyMessages = [
        "Everything looks good from up here! 🌱",
        "I'm feeling fantastic today! 😊",
        "Thanks for taking such good care of me! ❤️",
        "My leaves are looking nice and green! 🍃",
        "The conditions are perfect right now! ✨"
      ];
      message = happyMessages[(DateTime.now().millisecondsSinceEpoch % happyMessages.length)];
    }

    final newMessage = {
      'id': DateTime.now().millisecondsSinceEpoch,
      'message': message,
      'timestamp': DateTime.now()
    };

    setState(() {
      chatMessages = [...chatMessages.skip(chatMessages.length >= 5 ? 1 : 0), newMessage];
    });
  }

  Widget _buildTomatoCharacter(String health, {bool isLarge = false}) {
    double size = isLarge ? 120 : 60;
    Map<String, String> expressions = {
      'healthy': '😊',
      'warning': '😐',
      'sick': '😷',
      'thirsty': '💧'
    };

    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Colors.red.shade500,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Text(
              '🍅',
              style: TextStyle(fontSize: isLarge ? 48 : 24),
            ),
          ),
        ),
        Positioned(
          bottom: -5,
          right: -5,
          child: Text(
            expressions[health] ?? expressions['healthy']!,
            style: TextStyle(fontSize: isLarge ? 32 : 16),
          ),
        ),
        if (isLarge)
          Positioned(
            top: -5,
            right: -5,
            child: Icon(
              Icons.favorite,
              color: Colors.pink.shade500,
              size: 24,
            ),
          ),
      ],
    );
  }

  Widget _buildChatBubble(String message, DateTime timestamp) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTomatoCharacter(plantHealth['status']),
          SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    message,
                    style: TextStyle(
                      color: Colors.grey.shade800,
                      fontSize: 14,
                    ),
                  ),
                ),
                SizedBox(height: 4),
                Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: Text(
                    timestamp.toString().substring(11, 19),
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    bool disabled = false,
  }) {
    return ElevatedButton(
      onPressed: (disabled || !robotConnected) ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: Colors.blue.shade600,
        padding: EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: Colors.blue.shade300, width: 2),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 24),
          SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildSensorCard({
    required IconData icon,
    required String label,
    required double value,
    required String unit,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade700,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          RichText(
            text: TextSpan(
              text: value.toStringAsFixed(1),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade900,
              ),
              children: [
                TextSpan(
                  text: ' $unit',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.normal,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          // Tomato Character
          Column(
            children: [
              _buildTomatoCharacter(plantHealth['status'], isLarge: true),
              SizedBox(height: 16),
              Text(
                'Tommy the Tomato',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
              ),
              SizedBox(height: 8),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: plantHealth['status'] == 'healthy'
                      ? Colors.green.shade100
                      : plantHealth['status'] == 'warning'
                      ? Colors.yellow.shade100
                      : Colors.red.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      plantHealth['status'] == 'healthy'
                          ? Icons.check_circle
                          : Icons.warning,
                      size: 16,
                      color: plantHealth['status'] == 'healthy'
                          ? Colors.green.shade800
                          : plantHealth['status'] == 'warning'
                          ? Colors.yellow.shade800
                          : Colors.red.shade800,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Health: ${plantHealth['status']} (${plantHealth['confidence']}%)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: plantHealth['status'] == 'healthy'
                            ? Colors.green.shade800
                            : plantHealth['status'] == 'warning'
                            ? Colors.yellow.shade800
                            : Colors.red.shade800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 24),

          // Chat Messages
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('💬', style: TextStyle(fontSize: 18)),
                    SizedBox(width: 8),
                    Text(
                      "Tommy's Messages",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                Container(
                  height: 200,
                  child: ListView.builder(
                    itemCount: chatMessages.length,
                    itemBuilder: (context, index) {
                      final message = chatMessages[index];
                      return _buildChatBubble(
                        message['message'],
                        message['timestamp'],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 24),

          // Sensor Cards
          GridView.count(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.2,
            children: [
              _buildSensorCard(
                icon: Icons.thermostat,
                label: 'Temperature',
                value: sensorData['temperature']!,
                unit: '°C',
                color: Colors.red.shade500,
              ),
              _buildSensorCard(
                icon: Icons.water_drop,
                label: 'Humidity',
                value: sensorData['humidity']!,
                unit: '%',
                color: Colors.blue.shade500,
              ),
              _buildSensorCard(
                icon: Icons.wb_sunny,
                label: 'Light Level',
                value: sensorData['lightLevel']!,
                unit: '%',
                color: Colors.yellow.shade600,
              ),
              _buildSensorCard(
                icon: Icons.water_drop_outlined,
                label: 'Soil Moisture',
                value: sensorData['soilMoisture']!,
                unit: '%',
                color: Colors.green.shade500,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCameraTab() {
    return Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            height: 250,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: cameraFrame != null
                      ? Image.memory(
                    cameraFrame!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                  )
                      : Container(
                    width: double.infinity,
                    height: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.green.shade600, Colors.green.shade800],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.camera_alt,
                            color: Colors.white70,
                            size: 48,
                          ),
                          SizedBox(height: 8),
                          Text(
                            robotConnected ? "Connecting Camera..." : "Camera Offline",
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "ESP32-CAM",
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 16,
                  left: 16,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.75),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'AI Analysis: ${plantHealth['confidence']}% ${plantHealth['status']}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 16,
                  right: 16,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: robotConnected ? Colors.green : Colors.red,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      robotConnected ? '● LIVE' : '● OFFLINE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: robotConnected ? () async {
                    final frameData = await ApiService.getCameraFrame();
                    if (frameData != null) {
                      setState(() {
                        cameraFrame = frameData;
                      });
                    }
                  } : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: robotConnected ? Colors.blue : Colors.grey.shade300,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    'Take Photo',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: robotConnected ? () async {
                    final result = await ApiService.analyzePlant();
                    if (result != null) {
                      setState(() {
                        plantHealth = {
                          'status': result['status'],
                          'confidence': result['confidence'],
                          'lastCheck': DateTime.now().toString().substring(11, 19)
                        };
                      });

                      if (result['message'] != null) {
                        final newMessage = {
                          'id': DateTime.now().millisecondsSinceEpoch,
                          'message': result['message'],
                          'timestamp': DateTime.now()
                        };
                        setState(() {
                          chatMessages = [...chatMessages.skip(chatMessages.length >= 5 ? 1 : 0), newMessage];
                        });
                      }
                    }
                  } : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: robotConnected ? Colors.green : Colors.grey.shade300,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    'Analyze Health',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildControlTab() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          // Connection Status
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: robotConnected ? Colors.green.shade100 : Colors.red.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.wifi,
                  color: robotConnected ? Colors.green.shade800 : Colors.red.shade800,
                  size: 16,
                ),
                SizedBox(width: 8),
                Text(
                  robotConnected ? 'Robot Connected' : 'Robot Disconnected',
                  style: TextStyle(
                    color: robotConnected ? Colors.green.shade800 : Colors.red.shade800,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 24),

          // Movement Controls
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Movement Controls',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade800,
                ),
              ),
              SizedBox(height: 12),
              GridView.count(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1,
                children: [
                  Container(), // Empty space
                  _buildControlButton(
                    icon: Icons.keyboard_arrow_up,
                    label: 'Forward',
                    onPressed: () async {
                      final success = await ApiService.moveRobot('forward');
                      if (!success) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Command failed. Check robot connection.')),
                        );
                      }
                    },
                  ),
                  Container(), // Empty space
                  _buildControlButton(
                    icon: Icons.keyboard_arrow_left,
                    label: 'Left',
                    onPressed: () async {
                      final success = await ApiService.moveRobot('left');
                      if (!success) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Command failed. Check robot connection.')),
                        );
                      }
                    },
                  ),
                  _buildControlButton(
                    icon: Icons.stop,
                    label: 'Stop',
                    onPressed: () async {
                      final success = await ApiService.moveRobot('stop');
                      if (!success) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Command failed. Check robot connection.')),
                        );
                      }
                    },
                  ),
                  _buildControlButton(
                    icon: Icons.keyboard_arrow_right,
                    label: 'Right',
                    onPressed: () async {
                      final success = await ApiService.moveRobot('right');
                      if (!success) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Command failed. Check robot connection.')),
                        );
                      }
                    },
                  ),
                  Container(), // Empty space
                  _buildControlButton(
                    icon: Icons.keyboard_arrow_down,
                    label: 'Backward',
                    onPressed: () async {
                      final success = await ApiService.moveRobot('backward');
                      if (!success) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Command failed. Check robot connection.')),
                        );
                      }
                    },
                  ),
                  Container(), // Empty space
                ],
              ),
            ],
          ),
          SizedBox(height: 24),

          // Camera Controls
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Camera Controls',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade800,
                ),
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildControlButton(
                      icon: Icons.camera_alt,
                      label: 'Tilt Up',
                      onPressed: () async {
                        final success = await ApiService.controlCamera('up');
                        if (!success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Command failed. Check robot connection.')),
                          );
                        }
                      },
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildControlButton(
                      icon: Icons.camera_alt,
                      label: 'Tilt Down',
                      onPressed: () async {
                        final success = await ApiService.controlCamera('down');
                        if (!success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Command failed. Check robot connection.')),
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.green.shade500,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            _buildTomatoCharacter(plantHealth['status']),
            SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tomato Care Bot',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'AceBot Smart Car',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Row(
            children: [
              Icon(Icons.battery_std, size: 16),
              SizedBox(width: 4),
              Text('$batteryLevel%', style: TextStyle(fontSize: 14)),
              SizedBox(width: 16),
            ],
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildHomeTab(),
          _buildCameraTab(),
          _buildControlTab(),
        ],
      ),
      bottomNavigationBar: Material(
        color: Colors.white,
        child: TabBar(
          controller: _tabController,
          labelColor: Colors.green.shade600,
          unselectedLabelColor: Colors.grey.shade500,
          indicatorColor: Colors.green.shade600,
          tabs: [
            Tab(
              icon: Text('🏠', style: TextStyle(fontSize: 20)),
              text: 'Home',
            ),
            Tab(
              icon: Text('📷', style: TextStyle(fontSize: 20)),
              text: 'Camera',
            ),
            Tab(
              icon: Text('🎮', style: TextStyle(fontSize: 20)),
              text: 'Control',
            ),
          ],
        ),
      ),
    );
  }
}