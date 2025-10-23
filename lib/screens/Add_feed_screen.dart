import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

class AddFeedScreen extends StatefulWidget {
  final String? accessToken;
  const AddFeedScreen({super.key, this.accessToken});

  @override
  State<AddFeedScreen> createState() => _AddFeedScreenState();
}

class _AddFeedScreenState extends State<AddFeedScreen> {
  final TextEditingController _descController = TextEditingController();
  File? _thumbnail;
  File? _video;
  VideoPlayerController? _videoController;

  List<Map<String, dynamic>> categories = [];
  List<int> selectedCategories = [];

  bool _isUploading = false;
  double _progress = 0.0;

  final ImagePicker _picker = ImagePicker();

  static const Color darkBackgroundColor = Color(0xFF1A1A1A);
  static const Color primaryTextColor = Colors.white;
  static const Color secondaryTextColor = Colors.grey;
  static const Color accentRed = Color(0xFFE53935);

  @override
  void initState() {
    super.initState();
    fetchCategories();
  }

  @override
  void dispose() {
    _descController.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> fetchCategories() async {
    final response = await http.get(Uri.parse('https://frijo.noviindus.in/api/home'));
    if (response.statusCode == 200 || response.statusCode == 202) {
      final jsonData = jsonDecode(response.body);
      setState(() {
        categories = List<Map<String, dynamic>>.from(jsonData['category_dict'] ?? []);
      });
    }
  }

  Future<void> pickThumbnail() async {
    final XFile? picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() => _thumbnail = File(picked.path));
  }

  Future<void> pickVideo() async {
    final XFile? picked = await _picker.pickVideo(source: ImageSource.gallery);
    if (picked != null) {
      final controller = VideoPlayerController.file(File(picked.path));
      await controller.initialize();
      final duration = controller.value.duration;
      if (!picked.name.endsWith('.mp4')) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Only MP4 videos are allowed')));
        return;
      }
      if (duration.inMinutes > 5) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Video must be less than 5 minutes')));
        return;
      }
      setState(() {
        _video = File(picked.path);
        _videoController = controller;
      });
    }
  }

  Future<void> submitFeed() async {
    debugPrint('submitFeed called');

    if (_descController.text.isEmpty ||
        _thumbnail == null ||
        _video == null ||
        selectedCategories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All fields are required')));
      return;
    }

    setState(() {
      _isUploading = true;
      _progress = 0.0;
    });

    final prefs = await SharedPreferences.getInstance();
    final accessToken = prefs.getString('access_token');
    if (accessToken == null) {
      setState(() => _isUploading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('User not logged in')));
      return;
    }

    try {
      final uri = Uri.parse('https://frijo.noviindus.in/api/my_feed');
      final request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer $accessToken';
      request.fields['desc'] = _descController.text;
      request.fields['category'] = selectedCategories.join(',');

      final thumbMime = lookupMimeType(_thumbnail!.path)?.split('/') ?? ['image', 'jpeg'];
      request.files.add(await http.MultipartFile.fromPath(
        'image',
        _thumbnail!.path,
        contentType: MediaType(thumbMime[0], thumbMime[1]),
      ));

      final videoMime = lookupMimeType(_video!.path)?.split('/') ?? ['video', 'mp4'];
      request.files.add(await http.MultipartFile.fromPath(
        'video',
        _video!.path,
        contentType: MediaType(videoMime[0], videoMime[1]),
      ));

      final streamedResponse = await request.send();
      final totalBytes = _thumbnail!.lengthSync() + _video!.lengthSync();
      int bytesSent = 0;
      final responseBytes = <int>[];

      streamedResponse.stream.listen(
            (chunk) {
          bytesSent += chunk.length;
          responseBytes.addAll(chunk);
          setState(() {
            _progress = bytesSent / totalBytes;
          });
        },
        onDone: () async {
          setState(() {
            _isUploading = false;
            _progress = 0.0;
          });

          final response = http.Response.bytes(
            responseBytes,
            streamedResponse.statusCode,
            request: streamedResponse.request,
          );

          if (response.statusCode == 200 ||
              response.statusCode == 201 ||
              response.statusCode == 202) {
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Feed uploaded successfully')));
            Navigator.pop(context);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Upload failed: ${response.body}')));
          }
        },
        onError: (e) {
          debugPrint('Upload error: $e');
          setState(() {
            _isUploading = false;
            _progress = 0.0;
          });
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Upload error: $e')));
        },
        cancelOnError: true,
      );
    } catch (e) {
      debugPrint('Exception caught: $e');
      setState(() {
        _isUploading = false;
        _progress = 0.0;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  // Upload Button
  Widget _buildUploadButton() {
    return GestureDetector(
      onTap: _isUploading ? null : submitFeed,
      child: Container(
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _isUploading
              ? secondaryTextColor.withOpacity(0.3)
              : primaryTextColor,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              _isUploading ? 'Uploading...' : 'Upload Feed',
              style: TextStyle(
                color: _isUploading
                    ? primaryTextColor.withOpacity(0.5)
                    : darkBackgroundColor,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (!_isUploading)
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: accentRed,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.arrow_forward_ios,
                        color: primaryTextColor, size: 20),
                  ),
                ),
              ),
            if (_isUploading)
              Positioned.fill(
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      value: _progress.clamp(0.0, 0.99),
                      color: accentRed,
                      strokeWidth: 3,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  InputDecoration _darkInputDecoration(String labelText) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: const TextStyle(color: secondaryTextColor),
      floatingLabelStyle: const TextStyle(color: accentRed),
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      filled: true,
      fillColor: Colors.black,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
            color: secondaryTextColor.withOpacity(0.3), width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: accentRed, width: 2),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: darkBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Add New Feed',
          style: TextStyle(color: primaryTextColor),
        ),
        backgroundColor: darkBackgroundColor,
        iconTheme: const IconThemeData(color: primaryTextColor),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Create & Upload',
              style: TextStyle(
                color: primaryTextColor,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Add video, image, and a description to share your creation.',
              style: TextStyle(color: secondaryTextColor, fontSize: 14),
            ),
            const SizedBox(height: 24),

            TextField(
              controller: _descController,
              style: const TextStyle(color: primaryTextColor),
              decoration: _darkInputDecoration('Description'),
              maxLines: 3,
            ),
            const SizedBox(height: 24),

            const Text(
              'Media Files',
              style: TextStyle(
                  color: primaryTextColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),

            GestureDetector(
              onTap: pickThumbnail,
              child: Container(
                height: 120,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: secondaryTextColor.withOpacity(0.3)),
                ),
                child: _thumbnail != null
                    ? ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(_thumbnail!, fit: BoxFit.cover),
                )
                    : Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.image_outlined,
                          color: secondaryTextColor, size: 30),
                      const SizedBox(height: 4),
                      Text('Pick Thumbnail',
                          style: TextStyle(
                              color: secondaryTextColor)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: pickVideo,
              child: Container(
                height: 180,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: secondaryTextColor.withOpacity(0.3)),
                ),
                child: _video != null &&
                    _videoController != null &&
                    _videoController!.value.isInitialized
                    ? ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AspectRatio(
                    aspectRatio:
                    _videoController!.value.aspectRatio,
                    child: VideoPlayer(_videoController!),
                  ),
                )
                    : Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.videocam_outlined,
                          color: accentRed, size: 30),
                      const SizedBox(height: 4),
                      Text('Pick Video (MP4, <= 5 min)',
                          style: TextStyle(
                              color: secondaryTextColor)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'Select Category',
              style: TextStyle(
                  color: primaryTextColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories.map((cat) {
                final id = int.tryParse(cat['id'].toString()) ?? 0;
                final isSelected = selectedCategories.contains(id);
                return ChoiceChip(
                  label: Text(cat['title'] ?? ''),
                  selected: isSelected,
                  selectedColor: accentRed,
                  backgroundColor: Colors.black,
                  labelStyle: TextStyle(
                    color: isSelected
                        ? primaryTextColor
                        : secondaryTextColor,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: isSelected
                          ? accentRed
                          : secondaryTextColor.withOpacity(0.3),
                    ),
                  ),
                  onSelected: (selected) {
                    setState(() {
                      if ((cat['title'] ?? '').toLowerCase() ==
                          'all categories') {
                        selectedCategories.clear();
                        if (selected) {
                          selectedCategories.add(id);
                        }
                      } else {
                        final allCategory = categories.firstWhere(
                              (c) =>
                          (c['title'] ?? '').toLowerCase() ==
                              'all categories',
                          orElse: () => {},
                        );
                        if (allCategory.isNotEmpty) {
                          final allId = int.tryParse(
                              allCategory['id'].toString());
                          if (allId != null) {
                            selectedCategories.remove(allId);
                          }
                        }
                        if (selected) {
                          selectedCategories.add(id);
                        } else {
                          selectedCategories.remove(id);
                        }
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 40),
            _buildUploadButton(),
          ],
        ),
      ),
    );
  }
}
