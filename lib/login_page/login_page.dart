import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  bool _isLoading = false;

  Future<void> _login() async {
    final phone = _phoneController.text.trim();


    if (phone.isEmpty || phone.length < 10) {
      debugPrint(' Invalid phone number entered: "$phone"');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid phone number')),
      );
      return;
    }

    setState(() => _isLoading = true);
    debugPrint(' Sending login request for phone: $phone');

    final url = Uri.parse('https://frijo.noviindus.in/api/otp_verified');
    debugPrint(' API URL: $url');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'country_code': '+91',
          'phone': phone,
        }),
      );

      setState(() => _isLoading = false);
      debugPrint(' Response Status: ${response.statusCode}');
      debugPrint(' Raw Response Body: ${response.body}');

      if (response.statusCode == 202) {
        final data = jsonDecode(response.body);
        debugPrint(' Decoded Response: $data');

        if (data['status'] == true && data['token'] != null) {
          final accessToken = data['token']['access'];
          final refreshToken = data['token']['refresh'];
          final privilage = data['privilage'];

          debugPrint(' Access Token: $accessToken');
          debugPrint(' Refresh Token: $refreshToken');
          debugPrint(' Privilege: $privilage');

          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('access_token', accessToken);
          await prefs.setString('refresh_token', refreshToken);
          await prefs.setBool('is_privilage', privilage ?? false);

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Login successful')),
          );


          Navigator.pushReplacementNamed(context, '/home');
          debugPrint(' Navigation to Home Page triggered');
        } else {
          debugPrint(' API returned invalid response or missing token.');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(data['message'] ?? 'Invalid response')),
          );
        }
      } else {
        debugPrint(' Server returned error status: ${response.statusCode}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Login failed: ${response.statusCode}')),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      debugPrint(' Exception during login: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Something went wrong! Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {

    const Color darkBackground = Color(0xFF1C1C1E);
    const Color primaryText = Colors.white;
    const Color secondaryText = Color(0xFFB0B0B0);
    const Color accentColor = Color(0xFFEA4335);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Enter Your\nMobile Number',
                  style: TextStyle(
                    color: primaryText,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 40),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Container(
                      width: 100,
                      height: 55,
                      decoration: BoxDecoration(
                        color: darkBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white12),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '+91',
                            style: TextStyle(color: primaryText, fontSize: 16),
                          ),
                          Icon(Icons.arrow_drop_down, color: primaryText),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        style: const TextStyle(color: primaryText),
                        decoration: InputDecoration(
                          hintText: 'Enter Mobile Number',
                          hintStyle: const TextStyle(color: secondaryText),
                          filled: true,
                          fillColor: darkBackground,
                          contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none, // Hide default border
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.white12),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: accentColor),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: MediaQuery.of(context).size.height * 0.4),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      foregroundColor: primaryText,
                      backgroundColor: Colors.black,
                      shadowColor: Colors.transparent,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                        side: const BorderSide(color: Colors.white12, width: 1.5),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 24.0, right: 8.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _isLoading
                              ? const CircularProgressIndicator(
                            color: primaryText,
                            strokeWidth: 2,
                          )
                              : const Text(
                            'Continue',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: primaryText,
                            ),
                          ),
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: accentColor,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_forward_ios,
                              color: primaryText,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}