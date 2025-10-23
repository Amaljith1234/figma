import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:chewie/chewie.dart';
import 'package:video_player/video_player.dart';

class MyFeedScreen extends StatefulWidget {
  const MyFeedScreen({super.key});

  @override
  State<MyFeedScreen> createState() => _MyFeedScreenState();
}

class _MyFeedScreenState extends State<MyFeedScreen> {
  List<dynamic> _feeds = [];
  bool _isLoading = false;
  bool _isMoreLoading = false;
  bool _hasMore = true;
  int _page = 1;

  final ScrollController _scrollController = ScrollController();

  static const Color darkBackgroundColor = Color(0xFF1A1A1A);
  static const Color primaryTextColor = Colors.white;
  static const Color secondaryTextColor = Colors.grey;
  static const Color accentRed = Color(0xFFE53935);

  @override
  void initState() {
    super.initState();
    _fetchFeeds();
    _scrollController.addListener(_scrollListener);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200 &&
        !_isMoreLoading &&
        _hasMore) {
      _fetchFeeds(loadMore: true);
    }
  }

  Future<void> _fetchFeeds({bool loadMore = false}) async {
    if (loadMore) {
      setState(() => _isMoreLoading = true);
      _page++;
    } else {
      setState(() {
        _isLoading = true;
        _page = 1;
        _feeds.clear();
        _hasMore = true;
      });
    }

    final prefs = await SharedPreferences.getInstance();
    final accessToken = prefs.getString('access_token');

    if (accessToken == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User not logged in')),
      );
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('https://frijo.noviindus.in/api/my_feed?page=$_page'),
        headers: {'Authorization': 'Bearer $accessToken'},
      );

      if (response.statusCode == 200 || response.statusCode == 202) {
        final data = jsonDecode(response.body);

        final results = (data['results'] ?? data) as List;

        setState(() {
          if (results.isNotEmpty) {
            _feeds.addAll(results);
          } else {
            _hasMore = false;
          }
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to fetch feeds: ${response.body}')),
        );
      }
    } catch (e) {
      debugPrint('Error fetching feeds: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }

    setState(() {
      _isLoading = false;
      _isMoreLoading = false;
    });
  }

  Widget _buildFeedItem(Map<String, dynamic> feed) {
    final videoUrl = feed['video'] ?? '';
    final imageUrl = feed['image'] ?? '';
    final desc = feed['desc'] ?? '';

    VideoPlayerController? videoController;
    ChewieController? chewieController;

    if (videoUrl.isNotEmpty) {
      videoController = VideoPlayerController.network(videoUrl);
      chewieController = ChewieController(
        videoPlayerController: videoController,
        autoPlay: false,
        looping: false,
        aspectRatio: 16 / 9,
      );
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (videoUrl.isNotEmpty && chewieController != null)
            AspectRatio(
              aspectRatio: 16 / 9,
              child: ClipRRect(
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(15)),
                child: Chewie(controller: chewieController),
              ),
            ),
          if (imageUrl.isNotEmpty)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
              child: Image.network(imageUrl, fit: BoxFit.cover),
            ),
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Text(
              desc,
              style: const TextStyle(
                color: primaryTextColor,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }
  Future<void> _refreshFeeds() async {
    await _fetchFeeds();
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: darkBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'My Feeds',
          style: TextStyle(color: primaryTextColor),
        ),
        backgroundColor: darkBackgroundColor,
        iconTheme: const IconThemeData(color: primaryTextColor),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshFeeds,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(color: accentRed),
      )
          : RefreshIndicator(
        color: accentRed,
        onRefresh: _refreshFeeds,
        child: ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          itemCount: _feeds.length + (_isMoreLoading ? 1 : 0),
          itemBuilder: (context, index) {
            if (index < _feeds.length) {
              return _buildFeedItem(_feeds[index]);
            } else {
              return const Padding(
                padding: EdgeInsets.all(16.0),
                child: Center(
                  child: CircularProgressIndicator(color: accentRed),
                ),
              );
            }
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.pushNamed(context, '/add_feed');
          if (result == true) _refreshFeeds();
        },
        backgroundColor: accentRed,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
