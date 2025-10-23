import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:chewie/chewie.dart';
import 'package:video_player/video_player.dart';

import 'Add_feed_screen.dart';
import 'My_feed.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List feeds = [];
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  int? _currentlyPlayingIndex;

  static const Color darkBackgroundColor = Color(0xFF1A1A1A);
  static const Color primaryTextColor = Colors.white;
  static const Color secondaryTextColor = Colors.grey;
  static const Color accentRed = Color(0xFFE53935);

  @override
  void initState() {
    super.initState();
    fetchHomeData();
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  Future<void> fetchHomeData() async {
    try {
      final response = await http.get(Uri.parse('https://frijo.noviindus.in/api/home'));
      debugPrint('Response Status: ${response.statusCode}');
      debugPrint('Raw Response Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 202) {
        final data = json.decode(response.body);
        setState(() {
          feeds = data['results'] ?? [];
        });
      } else {
        debugPrint('Failed to load home data with status code: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Exception while fetching home data: $e');
    }
  }

  void playVideo(String url, int index) {
    if (url.isEmpty || _currentlyPlayingIndex == index) return;

    _videoController?.dispose();
    _chewieController?.dispose();

    _videoController = VideoPlayerController.networkUrl(Uri.parse(url));

    _videoController!.initialize().then((_) {
      _chewieController = ChewieController(
        videoPlayerController: _videoController!,
        autoPlay: true,
        looping: false,
        showControls: true,
        materialProgressColors: ChewieProgressColors(
          playedColor: accentRed,
          handleColor: accentRed,
          backgroundColor: secondaryTextColor,
          bufferedColor: secondaryTextColor.withOpacity(0.5),
        ),
      );

      setState(() {
        _currentlyPlayingIndex = index;
      });
    }).catchError((error) {
      debugPrint('Error initializing video: $error');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: darkBackgroundColor,
      body: feeds.isEmpty
          ? const Center(child: CircularProgressIndicator(color: accentRed))
          : CustomScrollView(
        slivers: <Widget>[
          SliverAppBar(
            pinned: true,
            automaticallyImplyLeading: false,
            backgroundColor: darkBackgroundColor,
            elevation: 0,
            // Slightly increased height to accommodate the containers
            expandedHeight: 120.0,
            titleSpacing: 0,
            title: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Text(
                        'Hello Krishna',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: primaryTextColor,
                        ),
                      ),
                      Text(
                        'Welcome back to Section',
                        style: TextStyle(
                          fontSize: 10,
                          color: secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const MyFeedScreen()),
                      );
                    },
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: secondaryTextColor,
                      child: ClipOval(
                        child: Image.network(
                          'https://picsum.photos/36',
                          fit: BoxFit.cover,
                          width: 36,
                          height: 36,
                          errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.person, color: darkBackgroundColor),
                        ),
                      ),
                    ),
                  )
                ],
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Padding(
                padding: const EdgeInsets.only(top: 80.0),
                child: SizedBox(
                  height: 38, // Height for the category row
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      // --- Explore Container (Selected Style) ---
                      Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 14), // Padding for text space
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          color: accentRed.withOpacity(0.8), // Dark Red for selected
                          borderRadius: BorderRadius.circular(10), // Rounded corners
                        ),
                        child: Row( // Using Row to potentially add an icon later, but currently just text
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.explore, size: 14, color: primaryTextColor),
                            SizedBox(width: 4),
                            Text(
                              'Explore',
                              style: TextStyle(
                                color: primaryTextColor,
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // --- Trending Container (Unselected Style) ---
                      Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          color: Colors.black54, // Dark background
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: secondaryTextColor.withOpacity(0.4), width: 1), // Light border
                        ),
                        child: const Text(
                          'Trending',
                          style: TextStyle(
                            color: primaryTextColor, // White text
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      // --- All Categories Container (Unselected Style) ---
                      Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          color: Colors.black54, // Dark background
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: secondaryTextColor.withOpacity(0.4), width: 1), // Light border
                        ),
                        child: const Text(
                          'All Categories',
                          style: TextStyle(
                            color: primaryTextColor, // White text
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          color: Colors.black54, // Dark background
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: secondaryTextColor.withOpacity(0.4), width: 1), // Light border
                        ),
                        child: const Text(
                          'Presenting',
                          style: TextStyle(
                            color: primaryTextColor, // White text
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
                  (context, index) {
                final feed = feeds[index];
                final isPlaying = _currentlyPlayingIndex == index;

                final userName = feed['user']?['name'] ?? 'Unknown Creator';
                final userImage = feed['user']?['image'] ?? 'https://picsum.photos/28';
                final description = feed['description'] ?? '';

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: secondaryTextColor,
                            child: ClipOval(
                              child: Image.network(
                                userImage,
                                fit: BoxFit.cover,
                                width: 28,
                                height: 28,
                                errorBuilder: (context, error, stackTrace) =>
                                const Icon(Icons.person, size: 18, color: darkBackgroundColor),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                userName,
                                style: const TextStyle(
                                  color: primaryTextColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '${(index * 2 + 1)} days ago',
                                style: TextStyle(
                                  color: secondaryTextColor.withOpacity(0.7),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => playVideo(feed['video'] ?? '', index),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Container(
                          color: Colors.black,
                          child: isPlaying && _chewieController != null
                              ? Chewie(controller: _chewieController!)
                              : Stack(
                            alignment: Alignment.center,
                            children: [
                              Image.network(
                                feed['image'] ?? 'https://picsum.photos/600/338',
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return const Center(
                                      child: CircularProgressIndicator(color: accentRed));
                                },
                                errorBuilder: (context, error, stackTrace) =>
                                const Center(
                                    child: Icon(Icons.videocam_off,
                                        color: secondaryTextColor, size: 50)),
                              ),
                              if (!isPlaying)
                                const Icon(
                                  Icons.play_circle_fill_rounded,
                                  color: Colors.white70,
                                  size: 60,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding:
                      const EdgeInsets.only(left: 16.0, right: 16.0, top: 12.0, bottom: 20.0),
                      child: RichText(
                        text: TextSpan(
                          text: description,
                          style: const TextStyle(
                            color: primaryTextColor,
                            fontSize: 14,
                            height: 1.5,
                          ),
                          children: const [
                            TextSpan(
                              text: ' See More',
                              style: TextStyle(
                                color: accentRed,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                );
              },
              childCount: feeds.length,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddFeedScreen(
                accessToken: 'eyJ0eXAiOiJKV1QiLCJhbGciOiJSUzI1NiJ9.eyJhdWQiOiIxIiwianRpIjoiNmM4OGM5MThkNDk1ODZjZDZiNGVmY'
                    'jRmOGMyMzIyOWEwOTlhOTQ2YzExY2RkYWU3N2QzMmQ0ZGRiZDJjNjQyZjFkOGQyMzkwMDBhMTdjYjEiLCJpYXQiOjE3NjEyMjA5N'
                    'jQuNzE3ODExMTA3NjM1NDk4MDQ2ODc1LCJuYmYiOjE3NjEyMjA5NjQuNzE3ODE0OTIyMzMyNzYzNjcxODc1LCJleHAiOjE3OTI3N'
                    'TY5NjQuNjkzNDM3MDk5NDU2Nzg3MTA5Mzc1LCJzdWIiOiI0NSIsInNjb3BlcyI6W119',
              ),
            ),
          );
        },
        backgroundColor: accentRed,
        child: const Icon(Icons.add, color: primaryTextColor, size: 30),
      ),
    );
  }
}