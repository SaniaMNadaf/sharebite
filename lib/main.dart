import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';

class ForumPost {
  final int id;
  final String username;
  final String category;
  final String timestamp;
  final String contentText;
  final String? imageUrl;
  final int commentCount;
  final int likesCount;

  ForumPost({
    required this.id,
    required this.username,
    required this.category,
    required this.timestamp,
    required this.contentText,
    this.imageUrl,
    required this.commentCount,
    required this.likesCount,
  });

  factory ForumPost.fromMap(Map<String, dynamic> map) {
    return ForumPost(
      id: map['id'] is int ? map['id'] as int : int.tryParse(map['id'].toString()) ?? 0,
      username: map['username'] as String? ?? 'Anonymous',
      category: map['category'] as String? ?? 'General',
      timestamp: map['timestamp'] as String? ?? map['created_at'] as String? ?? '',
      contentText: map['content_text'] as String? ?? '',
      imageUrl: map['image_url'] as String?,
      commentCount: (map['comment_count'] is int)
          ? map['comment_count'] as int
          : ((map['comment_count'] is num) ? (map['comment_count'] as num).toInt() : 0),
      likesCount: (map['likes_count'] is int)
          ? map['likes_count'] as int
          : ((map['likes_count'] is num) ? (map['likes_count'] as num).toInt() : 0),
    );
  }
}

const String kAIBackendUrl = String.fromEnvironment(
  'AI_BACKEND_URL',
  defaultValue: 'http://127.0.0.1:5001/analyze-food',
);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase using your project keys
  await Supabase.initialize(
    url: 'https://julkudazptathahzvdsc.supabase.co', 
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imp1bGt1ZGF6cHRhdGhhaHp2ZHNjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzkxOTEzNTcsImV4cCI6MjA5NDc2NzM1N30.a5n69aXEfMaZqX65ZYi1esNq3DqPlu2M_Yl2yEi5ZzY', 
  );

  runApp(const ShareBiteApp());
}

class ShareBiteApp extends StatelessWidget {
  const ShareBiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ShareBite',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff135992)),
        useMaterial3: true,
      ),
      home: const AuthScreen(),
    );
  }
}

// ==========================================
// AUTHENTICATION SCREEN (DYNAMIC RENDERING)
// ==========================================
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
  
  String? _currentWorkflow; 
  String _selectedRole = 'Restaurant'; 
  bool _isProcessing = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your email and password.')),
      );
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final AuthResponse res = await Supabase.instance.client.auth.signInWithPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      if (res.user != null) {
        final profile = await Supabase.instance.client
            .from('app_users')
            .select()
            .eq('id', res.user!.id)
            .maybeSingle();

        if (profile != null) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => HomeScreen(currentUser: profile)),
          );
        } else {
          setState(() => _currentWorkflow = 'signup');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Auth verified! Please complete your organization profile details.')),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Login Failed: ${e.toString().replaceAll("Exception: ", "")}')),
      );
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleSignUp() async {
    if (_emailController.text.isEmpty || 
        _passwordController.text.isEmpty || 
        _nameController.text.isEmpty || 
        _locationController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All fields are required for profile registration!')),
      );
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final AuthResponse res = await Supabase.instance.client.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      if (res.user != null) {
        final profileResponse = await Supabase.instance.client.from('app_users').insert({
          'id': res.user!.id, 
          'name': _nameController.text.trim(),
          'role': _selectedRole, 
          'location': _locationController.text.trim(),
        }).select();

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => HomeScreen(currentUser: profileResponse.first)),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Registration Failed: ${e.toString()}')),
      );
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    String nameLabel = 'Organization / Business Name';
    String nameHint = 'e.g. Burger King';
    IconData nameIcon = Icons.storefront;

    String locationLabel = 'Operating Address / City Base';
    String locationHint = 'e.g. Airport Terminal, Bangalore';

    if (_selectedRole == 'NGO / Charity') {
      nameLabel = 'NGO / Charity Name';
      nameHint = 'e.g. Feeding India NGO';
      nameIcon = Icons.volunteer_activism;
      locationLabel = 'HQ / Office Location';
      locationHint = 'e.g. Guthalu, Mandya';
    } else if (_selectedRole == 'Volunteer') {
      nameLabel = 'Your Full Name';
      nameHint = 'e.g. Pixel';
      nameIcon = Icons.person_outline;
      locationLabel = 'Your Current City / Neighborhood';
      locationHint = 'e.g. Mysore Center';
    }

    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/images/logo.png', 
                height: 120, 
                errorBuilder: (c, e, s) => const Icon(Icons.fastfood, size: 80, color: Color(0xffa1cc3a))
              ),
              const SizedBox(height: 16),
              const Text('ShareBite', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xff0f172a))),
              const SizedBox(height: 8),
              const Text('Let\'s Share Happiness, One Bite at a Time.', style: TextStyle(fontSize: 14, color: Color(0xff475569), fontStyle: FontStyle.italic)),
              const SizedBox(height: 40),

              if (_currentWorkflow == null) ...[
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 500),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
                  child: Column(
                    children: [
                      const Text('Ready to join the ecosystem?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const Text("Give it away and make someone's day.", style: TextStyle(color: Colors.grey, fontSize: 12)),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffa1cc3a), minimumSize: const Size.fromHeight(50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                        onPressed: () => setState(() => _currentWorkflow = 'login'),
                        icon: const Icon(Icons.login, color: Colors.white),
                        label: const Text('Yes, Sign In with Email', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50), side: const BorderSide(color: Color(0xff135992)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                        onPressed: () => setState(() => _currentWorkflow = 'signup'),
                        icon: const Icon(Icons.person_add, color: Color(0xff135992)),
                        label: const Text('No, Create New Profile', style: TextStyle(color: Color(0xff135992))),
                      ),
                    ],
                  ),
                )
              ] else ...[
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 550),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextButton.icon(
                        onPressed: () => setState(() => _currentWorkflow = null),
                        icon: const Icon(Icons.arrow_back_ios, size: 16, color: Colors.black),
                        label: Text(_currentWorkflow == 'login' ? 'Sign In Credentials' : 'Create New Account', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black)),
                      ),
                      const SizedBox(height: 20),
                      
                      if (_currentWorkflow == 'signup') ...[
                        const Text('Select Your Account Type:', style: TextStyle(fontSize: 12, color: Colors.grey)),
                        const SizedBox(height: 8),
                        Row(
                          children: ['Restaurant', 'NGO / Charity', 'Volunteer'].map((role) {
                            bool isSel = _selectedRole == role;
                            return Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isSel ? const Color(0xff135992) : const Color(0xfff1f5f9),
                                    foregroundColor: isSel ? Colors.white : Colors.black87,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    elevation: 0,
                                  ),
                                  onPressed: () => setState(() => _selectedRole = role),
                                  child: Text(role, style: const TextStyle(fontSize: 11)),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _nameController,
                          decoration: InputDecoration(
                            labelText: nameLabel,
                            hintText: nameHint,
                            prefixIcon: Icon(nameIcon),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _locationController,
                          decoration: InputDecoration(
                            labelText: locationLabel,
                            hintText: locationHint,
                            prefixIcon: const Icon(Icons.location_on),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: 'Email Address',
                          prefixIcon: const Icon(Icons.email_outlined),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                      const SizedBox(height: 24),
                      
                      _isProcessing 
                        ? const Center(child: CircularProgressIndicator())
                        : ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffa1cc3a), minimumSize: const Size.fromHeight(50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                            onPressed: _currentWorkflow == 'login' ? _handleLogin : _handleSignUp,
                            child: Text(_currentWorkflow == 'login' ? 'Access Account' : 'Complete Registration', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                    ],
                  ),
                )
              ]
            ],
          ),
        ),
      ),
    );
  }
}

// ========================================================
// HOME MONITOR / MAIN DASHBOARD WORKSPACE (BISTRO INSPIRED)
// ========================================================
class HomeScreen extends StatefulWidget {
  final Map<String, dynamic> currentUser; 
  HomeScreen({super.key, required this.currentUser});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _foodTypeController = TextEditingController();
  final _quantityController = TextEditingController();
  final _contactController = TextEditingController();
  final _addressController = TextEditingController();
  final MapController _mapController = MapController();
  List<LatLng> _routePoints = [];
  
  List<dynamic> _listings = [];
  bool _isLoading = false;
  // Ratings cache: maps restaurant_id (string) -> {avg: double, count: int}
  final Map<String, Map<String, dynamic>> _ratingsCache = {};

  List<ForumPost> _forumPosts = [];
  bool _isForumLoading = false;
  String _selectedForumCategory = 'General';
  final _postContentController = TextEditingController();
  final _postImageUrlController = TextEditingController();

  // --- VIEWPORT STATE CONTROL ---
  String _activeViewId = "hub_home"; 

  // --- AI IMAGE TELEMETRY TRACKING VARIABLES ---
  bool _isScanningAI = false;
  String _aiWeightReport = "";
  String _aiFreshnessReport = "";
  String _aiExpiryReport = "";

  // Mock geographical coordinates based on common test locations
  final Map<String, LatLng> _mockCoordinates = {
    'yeshwantpur, banglore': const LatLng(13.0285, 77.5401),
    'bangalore': const LatLng(12.9716, 77.5946),
    'mysore': const LatLng(12.2958, 76.6394),
    'mandya': const LatLng(12.5218, 76.8951),
  };

  @override
  void initState() {
    super.initState();
    _addressController.text = widget.currentUser['location'] ?? '';
    _fetchListings();
    _fetchForumPosts();
  }

  @override
  void dispose() {
    _foodTypeController.dispose();
    _quantityController.dispose();
    _contactController.dispose();
    _addressController.dispose();
    _postContentController.dispose();
    _postImageUrlController.dispose();
    super.dispose();
  }

  Future<void> _drawRoute(LatLng start, LatLng end) async {
    final url = Uri.parse("https://router.project-osrm.org/route/v1/driving/${start.longitude},${start.latitude};${end.longitude},${end.latitude}?overview=full&geometries=polyline");
    final response = await http.get(url);
    
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final String geometry = data['routes'][0]['geometry'];
      
      PolylinePoints polylinePoints = PolylinePoints();
      List<PointLatLng> decodedPoints = polylinePoints.decodePolyline(geometry); // Try assigning to a result object
      

      setState(() {
        _routePoints = decodedPoints.map((p) => LatLng(p.latitude, p.longitude)).toList();
      });

      if (_routePoints.isNotEmpty) {
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(_routePoints),
            padding: const EdgeInsets.all(50),
           ),
        );
      }
    } 
    else {
      debugPrint("Failed to fetch route: ${response.statusCode}");
    }
  }
  // --- NATIVE GOOGLE MAPS DIRECT ROUTING ENGINE ---
  Future<void> _openGoogleMapsRouting(String baseDestination) async {
  // 1. Correct URL structure for Google Maps
  // This directs Google Maps to search for and route to the specific address
  final String urlString = "https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(baseDestination)}";
  final Uri googleMapsUri = Uri.parse(urlString);

  try {
    if (await canLaunchUrl(googleMapsUri)) {
      await launchUrl(googleMapsUri, mode: LaunchMode.externalApplication);
    } else {
      // Fallback if the user doesn't have Maps installed or launch fails
      throw "Could not launch map application.";
    }
  } catch (e) {
    debugPrint("Error launching maps: $e");
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Could not open navigation for: $baseDestination'),
        duration: const Duration(seconds: 4),
      ),
    );
  }
}

  // --- TIME-SENSING LOGIC ENGINE FOR FOOD FRESHNESS ---
  Widget _buildTimeSensingBanner() {
    final currentHour = DateTime.now().hour;
    String warningMessage = "";
    Color bannerColor = Colors.blue.shade50;
    Color textColor = Colors.blue.shade900;
    IconData bannerIcon = Icons.info_outline;

    if (currentHour >= 11 && currentHour < 16) {
      warningMessage = "Warning: It is past 11:00 AM. Breakfast batches (Idli, Dosa) may have lower claim relevance now.";
      bannerColor = Colors.orange.shade50;
      textColor = Colors.orange.shade900;
      bannerIcon = Icons.access_time_filled;
    } else if (currentHour >= 16) {
      warningMessage = "Warning: It is past 4:00 PM. Lunch menu batches (Meals, Rice) may have lower claim relevance now.";
      bannerColor = Colors.red.shade50;
      textColor = Colors.red.shade900;
      bannerIcon = Icons.warning_amber_rounded;
    } else {
      warningMessage = "💡 Early listing active! Best time to batch-share morning items for instant rescue matching.";
      bannerColor = Colors.green.shade50;
      textColor = Colors.green.shade900;
      bannerIcon = Icons.g_mobiledata;
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bannerColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: textColor.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(bannerIcon, color: textColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              warningMessage,
              style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  // --- PROFILE OVERLAY MENU DIALOG (REFACTORED ACTION PANELS) ---
  void _showProfileDetailsDialog() {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.badge_rounded, color: Color(0xff135992)),
              const SizedBox(width: 10),
              const Text('Verified Account Profile', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProfileMetaRow(Icons.person, "Name/Org", widget.currentUser['name'] ?? 'N/A'),
                const Divider(height: 20),
                _buildProfileMetaRow(Icons.shield_outlined, "Operational Role", widget.currentUser['role'] ?? 'N/A'),
                const Divider(height: 20),
                _buildProfileMetaRow(Icons.location_on_outlined, "Base Address", widget.currentUser['location'] ?? 'N/A'),
              ],
            ),
          ),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actions: [
            TextButton.icon(
              onPressed: () async {
                Navigator.pop(dialogContext); 
                await Supabase.instance.client.auth.signOut();
                if (mounted) {
                  Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const AuthScreen()));
                }
              },
              icon: const Icon(Icons.logout_rounded, color: Colors.redAccent, size: 18),
              label: const Text('Logout', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildProfileMetaRow(IconData icon, String title, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.grey[600], size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontSize: 14, color: Color(0xFF2C2C2C), fontWeight: FontWeight.w500)),
            ],
          ),
        )
      ],
    );
  }

  // --- LIVE MULTIMODAL COMPUTER VISION UPLOAD LOOP ---
  Future<void> _triggerAIImageAnalysis() async {
    if (_foodTypeController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill out the Day surplus inventory box first to give the AI context ruleset!')),
      );
      return;
    }

    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true, 
    );

    if (result == null || result.files.isEmpty) {
      return; 
    }

    setState(() {
      _isScanningAI = true;
      _aiWeightReport = "Uploading image to YOLOv8 core matrix engine...";
      _aiFreshnessReport = "";
      _aiExpiryReport = "";
    });

    try {
      final pickedFile = result.files.first;
      var request = http.MultipartRequest(
        'POST',
        Uri.parse(kAIBackendUrl),
      );

      request.fields['food_type'] = _foodTypeController.text;
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          pickedFile.bytes!,
          filename: pickedFile.name,
        ),
      );

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final metrics = data['metrics'];
        final detections = data['detections_found'] as List;

        setState(() {
          _aiWeightReport = "YOLOv8 Detected: ${detections.isNotEmpty ? detections.map((d) => d['object']).join(', ') : 'Containers'} -> Estimated Mass: ${metrics['estimated_weight_kg']} kg";
          _aiFreshnessReport = "Color Analytics Index: ${(metrics['freshness_score'] * 100).toStringAsFixed(0)}% Freshness Match";
          _aiExpiryReport = "Estimated Safe Window: ${metrics['shelf_life_remaining_hours']} Hours remaining";

          _quantityController.text = "~${metrics['estimated_weight_kg']} kg (AI Verified Multi-Batch)";
        });
      } else {
        throw Exception("Backend server dropped request payload packages");
      }
    } on http.ClientException catch (e) {
      debugPrint("AI ClientException: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('AI Scan failed: Cannot reach backend at $kAIBackendUrl. Start the Flask service and try again.')),
      );
      setState(() {
        _aiWeightReport = "AI Scan Error: Cannot connect to AI backend.";
      });
    } catch (e) {
      debugPrint("AI Exception: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('AI Scan failed: Ensure your Python Flask backend is active on port 5001!')),
      );
      setState(() {
        _aiWeightReport = "AI Scan Error: Connection to backend dropped.";
      });
    } finally {
      setState(() => _isScanningAI = false);
    }
  }

  Future<void> _fetchListings() async {
    setState(() => _isLoading = true);
    try {
      final data = await Supabase.instance.client
          .from('food_listings')
          .select('*, app_users(*)')
          .order('id', ascending: false);
      setState(() => _listings = data);
    } catch (e) {
      debugPrint('Error loading listings: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchForumPosts() async {
    setState(() => _isForumLoading = true);
    try {
      final data = await (_selectedForumCategory != 'General'
          ? Supabase.instance.client
              .from('forum_posts')
              .select()
              .filter('category', 'eq', _selectedForumCategory)
              .order('created_at', ascending: false)
          : Supabase.instance.client
              .from('forum_posts')
              .select()
              .order('created_at', ascending: false));

      if (data != null && data is List) {
        setState(() {
          _forumPosts = data.map((e) => ForumPost.fromMap(e as Map<String, dynamic>)).toList();
        });
      }
    } catch (e) {
      debugPrint('Error loading forum posts: $e');
    } finally {
      setState(() => _isForumLoading = false);
    }
  }

  Future<void> _likeForumPost(ForumPost post) async {
    try {
      await Supabase.instance.client
          .from('forum_posts')
          .update({'likes_count': post.likesCount + 1})
          .eq('id', post.id);
      await _fetchForumPosts();
    } catch (e) {
      debugPrint('Error updating likes: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unable to update likes right now.')));
      }
    }
  }

  Future<void> _createForumPost() async {
    final contentText = _postContentController.text.trim();
    if (contentText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter post content before publishing.')));
      return;
    }

    try {
      await Supabase.instance.client.from('forum_posts').insert({
        'username': widget.currentUser['name'] ?? 'Anonymous',
        'category': _selectedForumCategory,
        'content_text': contentText,
        'image_url': _postImageUrlController.text.trim().isEmpty ? null : _postImageUrlController.text.trim(),
        'comment_count': 0,
        'likes_count': 0,
        'user_id': widget.currentUser['id'],
      });
      _postContentController.clear();
      _postImageUrlController.clear();
      setState(() => _activeViewId = 'community');
      await _fetchForumPosts();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your post was added to the community forum!')));
      }
    } catch (e) {
      debugPrint('Error creating forum post: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to publish forum post.')));
      }
    }
  }

  // Load ratings for a restaurant and cache them
  Future<void> _loadRatingForRestaurant(dynamic restaurantId) async {
    final key = restaurantId?.toString() ?? '';
    if (key.isEmpty) return;
    try {
      final data = await Supabase.instance.client.from('ratings').select('rating').eq('restaurant_id', restaurantId);
      if (data == null) return;
      final List ratings = data as List;
      final int count = ratings.length;
      double avg = 0.0;
      if (count > 0) {
        final total = ratings.map((r) => (r['rating'] as num).toDouble()).fold(0.0, (a, b) => a + b);
        avg = total / count;
      }
      setState(() {
        _ratingsCache[key] = {'avg': avg, 'count': count};
      });
    } catch (e) {
      debugPrint('Error loading ratings: $e');
    }
  }

  Future<void> _submitRating(dynamic restaurantId, int rating) async {
    if (restaurantId == null) return;
    try {
      await Supabase.instance.client.from('ratings').insert({
        'restaurant_id': restaurantId,
        'user_id': widget.currentUser['id'],
        'rating': rating,
      });
      await _loadRatingForRestaurant(restaurantId);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thanks for your rating!')));
    } catch (e) {
      debugPrint('Error submitting rating: $e');
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to submit rating.')));
    }
  }

  // Render simple star icons for an average rating (0.0 - 5.0)
  Widget _buildRatingStars(double avg) {
    final int full = avg.round();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        if (i < full) {
          return const Icon(Icons.star, size: 14, color: Colors.amber);
        }
        return const Icon(Icons.star_border, size: 14, color: Colors.grey);
      }),
    );
  }

  // Show a dialog to submit a rating 1..5
  void _showRatingDialog(dynamic restaurantId, String donorName) {
    if (restaurantId == null) return;
    int selected = 5;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Rate $donorName'),
        content: StatefulBuilder(
          builder: (context, setInner) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) => IconButton(
                  icon: Icon(i < selected ? Icons.star : Icons.star_border, color: Colors.amber),
                  onPressed: () => setInner(() => selected = i + 1),
                )),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _submitRating(restaurantId, selected);
            },
            child: const Text('Submit'),
          )
        ],
      ),
    );
  }

  Future<void> _addFoodListing() async {
    if (_foodTypeController.text.isEmpty || _quantityController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please specify both the Food Items list and Quantity Portions!'))
      );
      return;
    }

    try {
      await Supabase.instance.client.from('food_listings').insert({
        'restaurant_id': widget.currentUser['id'], 
        'food_type': _foodTypeController.text.trim(),
        'quantity': _quantityController.text.trim(),
        'contact_number': _contactController.text.trim(),
        'pickup_address': _addressController.text.trim(),
        'status': 'Available',
      });

      _foodTypeController.clear();
      _quantityController.clear();
      _contactController.clear();
      _addressController.text = widget.currentUser['location'] ?? '';
      
      setState(() {
        _aiWeightReport = "";
        _aiFreshnessReport = "";
        _aiExpiryReport = "";
        _activeViewId = "hub_home"; 
      });

      _fetchListings();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Surplus food batch inventory published to marketplace successfully!'))
      );
    } catch (e) {
      debugPrint('Error saving listing: $e');
    }
  }

  Future<void> _claimFoodItem(int itemId, String donorAddress) async {
    try {
      await Supabase.instance.client
          .from('food_listings')
          .update({'status': 'Claimed'})
          .eq('id', itemId);

      await Supabase.instance.client.from('requests').insert({
        'food_id': itemId,
        'ngo_id': widget.currentUser['id'],
        'status': 'assigned'
      });

      _fetchListings();

      // 3. NEW STEP: Calculate route from Donor (donorAddress) to NGO (current user location)
    LatLng start = _getCoordinatesFromAddress(donorAddress);
    LatLng end = _getCoordinatesFromAddress(widget.currentUser['location']);
    
    await _drawRoute(start, end);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Food rescue confirmed! Routing you to pickup location.'))
      );

      // 5. Optional: Switch to the Map view
    setState(() => _activeViewId = "marketplace_view"); 

    } catch (e) {
      debugPrint('Error claiming item: $e');
    }
  }

  LatLng _getCoordinatesFromAddress(String? address) {
    if (address == null) return const LatLng(12.9716, 77.5946);
    String cleanStr = address.toLowerCase().trim();
    
    for (var entry in _mockCoordinates.entries) {
      if (cleanStr.contains(entry.key)) {
        return entry.value;
      }
    }
    return const LatLng(12.9716, 77.5946); 
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    bool isDesktop = screenWidth > 950;

    final String currentRole = widget.currentUser['role'] ?? 'Restaurant';
    String displayProfileName = widget.currentUser['name'] ?? 'Partner Profile';

    return Scaffold(
      backgroundColor: const Color(0xFFFDFBF9), 
      body: SingleChildScrollView(
        child: Column(
          children: [
            // PREMIUM BRANDING HEADER ROW
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
              color: Colors.white,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () => setState(() => _activeViewId = "hub_home"),
                    child: Row(
                      children: [
                        Image.asset(
                          'assets/images/logo.png', 
                          height: 32, 
                          errorBuilder: (c, e, s) => Icon(Icons.restaurant_menu_rounded, color: Colors.red[700], size: 28),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'ShareBite',
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF2C2C2C)),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: _showProfileDetailsDialog, 
                    borderRadius: BorderRadius.circular(30),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEF),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: const Color(0xFFFBE4A0)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.account_circle_rounded, color: Color(0xFFD97706), size: 18),
                          const SizedBox(width: 8),
                          Text(
                            "$displayProfileName ($currentRole)",
                            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.amber[900], fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // HERO BLOCK VIEWPORTS CONTAINER
            if (_activeViewId == "hub_home") _buildHeroBannerView(),

            // ACTIVE VIEW WORKSPACE CONTROL
            Container(
              constraints: const BoxConstraints(maxWidth: 1200),
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
              child: isDesktop
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: _buildPrimaryWorkspace(currentRole)),
                        const SizedBox(width: 40),
                        Expanded(flex: 2, child: _buildGamificationHub()),
                      ],
                    )
                  : Column(
                      children: [
                        _buildPrimaryWorkspace(currentRole),
                        const SizedBox(height: 32),
                        _buildGamificationHub(),
                      ],
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => setState(() => _activeViewId = 'create_post'),
        backgroundColor: const Color(0xFF135992),
        child: const Icon(Icons.add, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        elevation: 8,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 10.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildBottomNavItem(Icons.home_outlined, 'Home', 'hub_home'),
              _buildBottomNavItem(Icons.search_outlined, 'Search', 'hub_home'),
              const SizedBox(width: 48),
              _buildBottomNavItem(Icons.forum_outlined, 'Community', 'community'),
              _buildBottomNavItem(Icons.message_outlined, 'Messages', 'hub_home'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavItem(IconData icon, String label, String viewId) {
    final isActive = _activeViewId == viewId;
    return InkWell(
      onTap: () {
        setState(() {
          _activeViewId = viewId;
          if (viewId == 'community') {
            _fetchForumPosts();
          }
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 56,
        width: 70,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: isActive ? const Color(0xFF135992) : const Color(0xFF6B7280), size: 22),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? const Color(0xFF135992) : const Color(0xFF6B7280),
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroBannerView() {
    return Container(
      width: double.infinity,
      height: 340,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.amber[50]!, const Color(0xFFFFF4EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -40,
            child: CircleAvatar(radius: 160, backgroundColor: Colors.white.withOpacity(0.35)),
          ),
          Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 800),
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Best food rescue for your community',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: Color(0xFF2C2C2C), height: 1.2),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Instantly route surplus kitchen resources or secure meals live across your sector. Real-time telemetry operations paired cleanly with local distribution grids.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: Color(0xFF6B7280), height: 1.5),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      _fetchListings();
                    setState(() => _activeViewId = "marketplace_view");
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFAD343E),
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                    child: const Text('Explore Active Feed', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryWorkspace(String currentRole) {
    switch (_activeViewId) {
      case "post_wizard":
        return _buildDonationFormWidget();
      case "marketplace_view":
        return _buildMarketplaceWidget(currentRole);
      case "community":
        return _buildCommunityScreen();
      case "create_post":
        return _buildCreatePostScreen();
      case "hub_home":
      default:
        return _buildDashboardShortcutsMenu(currentRole);
    }
  }

  Widget _buildDashboardShortcutsMenu(String currentRole) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Quick Access Hub', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF2C2C2C))),
        const SizedBox(height: 16),
        _buildShortcutCard(
          title: 'See Food Availability',
          subtitle: 'Browse excess listings available live in your current operational radius.',
          icon: Icons.fastfood_outlined,
          themeColor: Colors.teal[600]!,
          btnText: 'View Marketplace',
          onTap: () => setState(() => _activeViewId = "marketplace_view"),
        ),
        if (currentRole == 'Restaurant') ...[
          const SizedBox(height: 20),
          _buildShortcutCard(
            title: 'Do you want to post your food?',
            subtitle: 'Deploy deep vision automation to analyze weight and color matrix parameters instantly.',
            icon: Icons.add_circle_outline_rounded,
            themeColor: const Color(0xFFAD343E),
            btnText: 'Launch Donation Wizard',
            onTap: () => setState(() => _activeViewId = "post_wizard"),
          ),
        ],
      ],
    );
  }

  Widget _buildShortcutCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color themeColor,
    required String btnText,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: themeColor.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(icon, color: themeColor, size: 28),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF2C2C2C))),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
              ],
            ),
          ),
          const SizedBox(width: 12),
          OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: themeColor),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            child: Text(btnText, style: TextStyle(color: themeColor, fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  // 📝 DONATION CREATOR FORM WITH TIME-SENSING LIVE BANNER
  Widget _buildDonationFormWidget() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xffe2e8f0))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => setState(() => _activeViewId = "hub_home")),
              const SizedBox(width: 8),
              const Text('Publish Surplus Food Donation', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const Divider(height: 24),
          
          // Live Time-Sensing Assistant Banner
          _buildTimeSensingBanner(),
          
          // BATCH-POSTING COMPATIBLE MULTI-ITEM TEXTFIELD
          TextField(
            controller: _foodTypeController, 
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'Surplus Inventory Items List', 
              hintText: 'e.g. 5 plates Veg Biryani, 3 bowls Sambar, 12 Rotis (List all left-overs)',
              alignLabelWithHint: true,
              suffixIcon: Tooltip(
                message: 'Tap the microphine icon on your mobile software keyboard to dictate this list seamlessly.',
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 24.0),
                  child: Icon(Icons.mic_none_outlined, color: Colors.blueGrey[300]),
                ),
              ),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(45),
              side: const BorderSide(color: Colors.purple, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              backgroundColor: Colors.purple.withOpacity(0.02)
            ),
            onPressed: _isScanningAI ? null : _triggerAIImageAnalysis,
            icon: _isScanningAI 
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.purple)) 
              : const Icon(Icons.center_focus_strong, color: Colors.purple, size: 18),
            label: Text(_isScanningAI ? 'Processing Vision Models...' : 'Scan Layout via Multimodal Vision AI', style: const TextStyle(color: Colors.purple, fontWeight: FontWeight.bold)),
          ),

          if (_aiWeightReport.isNotEmpty) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 12, bottom: 4),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xfffaf5ff), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xffe9d5ff))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.psychology, size: 16, color: Colors.purple),
                      const SizedBox(width: 6),
                      Text("AI Telemetry Engine Output:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.purple.shade700, fontSize: 12)),
                    ],
                  ),
                  const Divider(height: 12, color: Color(0xfff3e8ff)),
                  Text("- $_aiWeightReport", style: const TextStyle(fontSize: 12, color: Color(0xff581c87))),
                  if (_aiFreshnessReport.isNotEmpty) Text("- $_aiFreshnessReport", style: const TextStyle(fontSize: 12, color: Color(0xff581c87))),
                  if (_aiExpiryReport.isNotEmpty) Text("- $_aiExpiryReport", style: const TextStyle(fontSize: 12, color: Color(0xff581c87), fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          TextField(controller: _quantityController, decoration: const InputDecoration(labelText: 'Total Consolidated Weight / Volume', hintText: 'e.g. ~8 kg total batch weight', border: OutlineInputBorder())),
          const SizedBox(height: 16),
          TextField(controller: _contactController, decoration: const InputDecoration(labelText: 'Contact Phone Number', hintText: 'e.g. +91 9876543210', border: OutlineInputBorder())),
          const SizedBox(height: 16),
          TextField(controller: _addressController, decoration: const InputDecoration(labelText: 'Pickup Core Address', border: OutlineInputBorder())),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffa1cc3a), minimumSize: const Size.fromHeight(48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            onPressed: _addFoodListing, 
            icon: const Icon(Icons.campaign, color: Colors.white),
            label: const Text('Post Food Batch Now', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // 🛒 MARKETPLACE DATAFEED WITH DEEP-LINK MAP LAUNCHERS
  Widget _buildMarketplaceWidget(String currentRole) {
    List<Marker> activeMapMarkers = _listings.where((item) => item['status'] == 'Available').map((item) {
      LatLng itemLocation = _getCoordinatesFromAddress(item['pickup_address']);
      return Marker(
        point: itemLocation,
        width: 40,
        height: 40,
        child: Tooltip(
          message: "${item['food_type']} (${item['quantity']})",
          child: const Icon(Icons.location_pin, color: Colors.redAccent, size: 32),
        ),
      );
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => setState(() => _activeViewId = "hub_home")),
            const SizedBox(width: 8),
            const Text('Available Marketplace Listings', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xff0f172a))),
          ],
        ),
        const Padding(
          padding: EdgeInsets.only(left: 48.0, bottom: 16),
          child: Text('Real-time feed of available excess meals in your vicinity.', style: TextStyle(color: Colors.grey, fontSize: 13)),
        ),

        Container(
          height: 300,
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xffe2e8f0)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child:FlutterMap(
                  mapController: _mapController, // Ensure you have this controller defined
                  options: MapOptions(
                    initialCenter: _getCoordinatesFromAddress(widget.currentUser['location']),
                    initialZoom: 11.0,
                  ),
                   children: [
                     TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.sharebite.app',
                      ),
    
                        // --- ADD THIS POLYLINE LAYER ---
                      if (_routePoints.isNotEmpty)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: _routePoints, // This links to your route data
                              color: Colors.blueAccent,
                              strokeWidth: 8.0,
                            ),
                          ],
                        ),
                     // -------------------------------
                     MarkerLayer(markers: activeMapMarkers),
                    ],
              ),
          ),
        ),

        _isLoading 
          ? const Center(child: Padding(padding: EdgeInsets.all(32.0), child: CircularProgressIndicator()))
          : _listings.isEmpty
            ? Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xffe2e8f0))),
                child: const Column(
                  children: [
                    Icon(Icons.layers_clear, size: 40, color: Colors.grey),
                    SizedBox(height: 8),
                    Text('No active donation listings found.', style: TextStyle(fontWeight: FontWeight.w500, color: Colors.grey)),
                  ],
                ),
              )
            : ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _listings.length,
                itemBuilder: (context, index) {
                  final item = _listings[index];
                  final donor = item['app_users']?['name'] ?? 'Unknown Business';
                  final restaurantId = item['restaurant_id'] ?? item['app_users']?['id'];
                  final String restaurantKey = restaurantId?.toString() ?? '';
                  final bool isAvailable = item['status'] == 'Available';

                  return Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xffe2e8f0))),
                    child: Row(
                      children: [
                        Icon(Icons.fastfood, color: isAvailable ? const Color(0xffa1cc3a) : Colors.grey, size: 32),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item['food_type'], style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, decoration: isAvailable ? null : TextDecoration.lineThrough)),
                              Text("Donor: $donor", style: const TextStyle(color: Colors.grey, fontSize: 12)),
                              Text("Quantity/Weight: ${item['quantity']}", style: const TextStyle(color: Colors.grey, fontSize: 12)),
                              if (item['pickup_address'] != null && item['pickup_address'].toString().isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.location_on, size: 12, color: Color(0xff135992)),
                                      const SizedBox(width: 4),
                                      Expanded(child: Text(item['pickup_address'], style: const TextStyle(fontSize: 11, color: Color(0xff135992)), overflow: TextOverflow.ellipsis)),
                                    ],
                                  ),
                                ),

                              // Rating display + rate action
                              Padding(
                                padding: const EdgeInsets.only(top: 6.0),
                                child: Row(
                                  children: [
                                    if (_ratingsCache.containsKey(restaurantKey)) ...[
                                      _buildRatingStars(_ratingsCache[restaurantKey]!['avg'] ?? 0.0),
                                      const SizedBox(width: 6),
                                      Text('${(_ratingsCache[restaurantKey]!['avg'] as double).toStringAsFixed(1)} (${_ratingsCache[restaurantKey]!['count']})', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                    ] else ...[
                                      // trigger load; the widget will rebuild when cache is filled
                                      FutureBuilder(
                                        future: _loadRatingForRestaurant(restaurantId),
                                        builder: (c, s) => const SizedBox.shrink(),
                                      ),
                                    ],
                                    const Spacer(),
                                    TextButton.icon(
                                      onPressed: () => _showRatingDialog(restaurantId, donor),
                                      icon: const Icon(Icons.star_border, size: 16),
                                      label: const Text('Rate', style: TextStyle(fontSize: 12)),
                                    ),
                                  ],
                                ),
                              )
                            ],
                          ),
                        ),
                        
                        // 🗺️ DEEP-LINK EXTERNAL ROUTING MAP BUTTON
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: IconButton(
                            style: IconButton.styleFrom(backgroundColor: const Color(0xfff1f5f9)),
                            icon: const Icon(Icons.directions_outlined, color: Color(0xff135992)),
                            tooltip: 'Launch Navigation Route Map',
                            onPressed: () => _openGoogleMapsRouting(item['pickup_address'] ?? 'Bangalore'),
                          ),
                        ),

                        if (currentRole == 'NGO / Charity' && isAvailable)
                          ElevatedButton(
                             style: ElevatedButton.styleFrom(
                             backgroundColor: const Color(0xff135992), 
                             foregroundColor: Colors.white, 
                             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                             ),
                             // --- UPDATED THIS LINE ---
                            onPressed: () => _claimFoodItem(item['id'], item['pickup_address']), 
                            child: const Text('Claim', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                           )
                        else
                          Container(
                           padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                             color: isAvailable ? Colors.green.shade50 : Colors.grey.shade100, 
                             borderRadius: BorderRadius.circular(6)
                          ),
                        child: Text(
                           item['status'] ?? 'Available',
                           style: TextStyle(
                              color: isAvailable ? Colors.green.shade700 : Colors.grey, 
                              fontSize: 11, 
                              fontWeight: FontWeight.bold
                            ),
                          ),
                        )
                      ],
                    ),
                  );
                },
              ),
      ],
    );
  }

  // 🏆 DYNAMIC GAMIFICATION PROFILE HUB
  Widget _buildCommunityScreen() {
    final categories = ['General', 'Food Rescue', 'Volunteer', 'Events', 'Donations', 'Pickup'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.0),
          child: Text('Community', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF101827))),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: categories.map((category) {
              final selected = category == _selectedForumCategory;
              return ChoiceChip(
                label: Text(category),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    _selectedForumCategory = category;
                  });
                  _fetchForumPosts();
                },
                selectedColor: const Color(0xFF135992),
                backgroundColor: const Color(0xFFF8FAFC),
                labelStyle: TextStyle(
                  color: selected ? Colors.white : const Color(0xFF475569),
                  fontWeight: FontWeight.w600,
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 18),
        if (_isForumLoading)
          const Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 28.0), child: CircularProgressIndicator()))
        else if (_forumPosts.isEmpty)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 24.0),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 14, offset: const Offset(0, 6))],
            ),
            child: const Text('No posts found yet. Tap + to create the first community update.', style: TextStyle(color: Colors.grey, fontSize: 14)),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _forumPosts.length,
            itemBuilder: (context, index) {
              final post = _forumPosts[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 14, offset: const Offset(0, 6))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(18.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(post.username, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(post.category, style: const TextStyle(fontSize: 12, color: Color(0xFF475569), fontWeight: FontWeight.w600)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(post.timestamp, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                            const SizedBox(height: 14),
                            Text(post.contentText, style: const TextStyle(fontSize: 14, height: 1.6, color: Color(0xFF334155))),
                          ],
                        ),
                      ),
                      if (post.imageUrl != null && post.imageUrl!.isNotEmpty)
                        ClipRRect(
                          borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(20), bottomRight: Radius.circular(20)),
                          child: Image.network(post.imageUrl!, fit: BoxFit.cover, width: double.infinity, height: 190, errorBuilder: (context, error, stackTrace) => Container(color: const Color(0xFFF8FAFC), height: 190, alignment: Alignment.center, child: const Icon(Icons.broken_image, color: Colors.grey))),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 14.0),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextButton.icon(
                                style: TextButton.styleFrom(
                                  backgroundColor: const Color(0xFFF8FAFC),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                ),
                                icon: const Icon(Icons.comment_outlined, color: Color(0xFF475569), size: 18),
                                label: Text('${post.commentCount} Comments', style: const TextStyle(color: Color(0xFF475569))),
                                onPressed: () {},
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextButton.icon(
                                style: TextButton.styleFrom(
                                  backgroundColor: const Color(0xFFF8FAFC),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                ),
                                icon: const Icon(Icons.favorite_border, color: Color(0xFF475569), size: 18),
                                label: Text('${post.likesCount} Likes', style: const TextStyle(color: Color(0xFF475569))),
                                onPressed: () => _likeForumPost(post),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildCreatePostScreen() {
    final categories = ['General', 'Food Rescue', 'Volunteer', 'Events', 'Donations', 'Pickup'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() => _activeViewId = 'community'),
              ),
              const SizedBox(width: 8),
              const Text('Create Post', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
            ],
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _postContentController,
            maxLines: 5,
            decoration: InputDecoration(
              hintText: 'Share an update, request help, or announce a pickup schedule.',
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _postImageUrlController,
            decoration: InputDecoration(
              hintText: 'Optional image URL',
              prefixIcon: const Icon(Icons.link),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _selectedForumCategory,
            items: categories.map((category) => DropdownMenuItem(value: category, child: Text(category))).toList(),
            decoration: InputDecoration(
              labelText: 'Category',
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedForumCategory = value);
              }
            },
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF135992),
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: _createForumPost,
            child: const Text('Publish Post', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildGamificationHub() {
    final String activeUserSessionName = widget.currentUser['name'] ?? 'subway';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 12, offset: const Offset(0, 4))],
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Impact & Rewards', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2C2C2C))),
              Icon(Icons.military_tech_rounded, color: Colors.amber[700], size: 28),
            ],
          ),
          const Divider(height: 32),
          const Text('Level 4 - Platinum Rescuer', style: TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: const LinearProgressIndicator(value: 0.65, minHeight: 8, backgroundColor: Color(0xFFF3F4F6), color: Colors.deepPurple),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('45 Meals Contributed', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF4B5563), fontSize: 13)),
              Text('2,450 XP', style: TextStyle(color: Color(0xFF9CA3AF), fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 32),
          const Text('Weekly Leaderboard', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF2C2C2C))),
          const SizedBox(height: 16),
          _leaderboardItem('1', 'Taj Mysore', '120 meals', activeUserSessionName == 'Taj Mysore'),
          _leaderboardItem('2', '$activeUserSessionName (You)', '45 meals', true),
          _leaderboardItem('3', 'Corner House', '32 meals', activeUserSessionName == 'Corner House'),
        ],
      ),
    );
  }

  Widget _leaderboardItem(String position, String storeName, String statusCount, bool isCurrentSession) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isCurrentSession ? Colors.amber[50] : const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Text('#$position', style: TextStyle(fontWeight: FontWeight.bold, color: isCurrentSession ? Colors.amber[900] : Colors.grey[500])),
          const SizedBox(width: 14),
          Expanded(child: Text(storeName, style: TextStyle(fontWeight: isCurrentSession ? FontWeight.bold : FontWeight.normal, color: const Color(0xFF374151), fontSize: 13))),
          Text(statusCount, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 13)),
        ],
      ),
    );
  }
  
}