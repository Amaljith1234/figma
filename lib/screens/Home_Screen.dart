import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:chewie/chewie.dart';
import 'package:video_player/video_player.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../core/theme/app_colors.dart';
import '../domain/entities/feed_entity.dart';
import '../presentation/providers/home_feed_provider.dart';
import 'Add_feed_screen.dart';
import 'Messages_page.dart';
import 'My_feed.dart';
import 'Profile_page.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  int _selectedNavIndex = 0;
  bool _showVideoFullScreen = false;
  final TextEditingController _searchController = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeFeedProvider>().fetchFeeds();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _videoController?.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  List<FeedEntity> _filteredFeeds(List<FeedEntity> feeds) {
    final q = _searchController.text.trim().toLowerCase();
    if (q.isEmpty) return feeds;
    return feeds.where((f) {
      final desc = f.displayDescription.toLowerCase();
      final name = (f.user?.name ?? '').toLowerCase();
      return desc.contains(q) || name.contains(q);
    }).toList();
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }
    final available = await _speech.initialize(
      onStatus: (status) => setState(() => _isListening = _speech.isListening),
      onError: (_) => setState(() => _isListening = false),
    );
    if (!available) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Speech not available')),
        );
      }
      return;
    }
    await _speech.listen(
      onResult: (result) {
        if (result.finalResult && result.recognizedWords.isNotEmpty) {
          _searchController.text = result.recognizedWords;
          _searchController.selection = TextSelection.collapsed(offset: _searchController.text.length);
          setState(() {});
        }
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 5),
      partialResults: true,
      cancelOnError: false,
    );
    setState(() => _isListening = true);
  }

  void playVideo(String url, int index) {
    if (url.isEmpty) return;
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
          playedColor: AppColors.accentRed,
          handleColor: AppColors.accentRed,
          backgroundColor: AppColors.grey300,
          bufferedColor: AppColors.grey300.withOpacity(0.5),
        ),
      );
      setState(() => _showVideoFullScreen = true);
    }).catchError((_) {});
  }

  void _closeFullScreenVideo() {
    setState(() => _showVideoFullScreen = false);
    _videoController?.pause();
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  List<Map<String, dynamic>> _featuredInstructorsFromFeeds(List<FeedEntity> feeds) {
    final seen = <String>{};
    final list = <Map<String, dynamic>>[];
    for (final f in feeds) {
      final user = f.user;
      if (user == null) continue;
      final name = user.name ?? 'Creator';
      if (seen.add(name)) {
        list.add({
          'name': name,
          'image': user.image ?? 'https://picsum.photos/200',
          'courses': list.length + 1,
        });
        if (list.length >= 3) break;
      }
    }
    while (list.length < 3) {
      list.add({
        'name': 'Creator ${list.length + 1}',
        'image': 'https://picsum.photos/20${list.length}',
        'courses': list.length + 1,
      });
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final homeProvider = context.watch<HomeFeedProvider>();
    final feeds = homeProvider.feeds;
    final isLoading = homeProvider.isLoading;
    final errorMessage = homeProvider.errorMessage;

    if (_selectedNavIndex != 0) {
      return _buildScaffoldWithNav(
        body: _buildNavBody(),
      );
    }

    return Stack(
      children: [
        _buildScaffoldWithNav(
      body: isLoading && feeds.isEmpty
          ? const Center(child: CircularProgressIndicator(color: AppColors.accentRed))
          : errorMessage != null && feeds.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline, size: 48, color: AppColors.secondaryText),
                        const SizedBox(height: 16),
                        Text(errorMessage, textAlign: TextAlign.center, style: TextStyle(color: AppColors.secondaryText)),
                        const SizedBox(height: 24),
                        TextButton.icon(
                          onPressed: () => homeProvider.fetchFeeds(),
                          icon: const Icon(Icons.refresh, color: AppColors.accentRed),
                          label: const Text('Retry', style: TextStyle(color: AppColors.accentRed)),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    _buildSearchBar(),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: () => homeProvider.fetchFeeds(),
                        color: AppColors.accentRed,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 100),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                        _buildClassTypeCards(),
                        _buildRecommendedSection(feeds),
                        _buildFeaturedInstructors(feeds),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        if (_showVideoFullScreen && _chewieController != null)
          Positioned.fill(
            child: Container(
              color: Colors.black,
              child: SafeArea(
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.topRight,
                      child: IconButton(
                        icon: const Icon(Icons.close, color: AppColors.textOnDark, size: 28),
                        onPressed: _closeFullScreenVideo,
                      ),
                    ),
                    Expanded(child: Center(child: Chewie(controller: _chewieController!))),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildScaffoldWithNav({required Widget body}) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: body,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, -2))],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _navItem(Icons.home_rounded, 'Home', 0),
                _navItem(Icons.play_circle_outline_rounded, 'Live', 1),
                _navItem(Icons.chat_bubble_outline_rounded, 'Messages', 2),
                _navItem(Icons.feed_rounded, 'Feeds', 3),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: _selectedNavIndex == 0
          ? FloatingActionButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddFeedScreen())),
              backgroundColor: AppColors.accentRed,
              child: const Icon(Icons.add, color: AppColors.textOnDark, size: 28),
            )
          : null,
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final isSelected = _selectedNavIndex == index;
    return InkWell(
      onTap: () => setState(() => _selectedNavIndex = index),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 26, color: isSelected ? AppColors.accentRed : AppColors.secondaryText),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 12, color: isSelected ? AppColors.accentRed : AppColors.secondaryText, fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal)),
          ],
        ),
      ),
    );
  }

  Widget _buildNavBody() {
    switch (_selectedNavIndex) {
      case 1:
        return _buildPlaceholderPage('Live', Icons.play_circle_outline_rounded);
      case 2:
        return const MessagesPage();
      case 3:
        return const MyFeedScreen(); // or wrap in a scaffold with back + nav
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildPlaceholderPage(String title, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: AppColors.secondaryText),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.primaryText)),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$_greeting, Figma 👋', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.primaryText)),
                const SizedBox(height: 4),
                Text("Let's continue learning", style: TextStyle(fontSize: 14, color: AppColors.secondaryText)),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage())),
            child: CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.grey300,
              child: ClipOval(
                child: Image.network('https://picsum.photos/48', fit: BoxFit.cover, width: 48, height: 48, errorBuilder: (_, __, ___) => Icon(Icons.person, color: AppColors.secondaryText)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 48,
        decoration: BoxDecoration(color: AppColors.searchBarBg, borderRadius: BorderRadius.circular(14)),
        child: TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search courses, teachers...',
            hintStyle: TextStyle(color: AppColors.secondaryText, fontSize: 15),
            prefixIcon: Icon(Icons.search_rounded, color: AppColors.secondaryText, size: 22),
            suffixIcon: IconButton(
              icon: Icon(
                _isListening ? Icons.mic : Icons.mic_rounded,
                color: _isListening ? AppColors.accentRed : AppColors.secondaryText,
                size: 22,
              ),
              onPressed: _toggleListening,
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
    );
  }

  Widget _buildClassTypeCards() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 0, 8),
      child: SizedBox(
        height: 76,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            _classCard('Live Classes', '06 ongoing', Icons.videocam_rounded, AppColors.liveCardBg, AppColors.accentRed),
            const SizedBox(width: 10),
            _classCard('Recorded Classes', '18 available', Icons.video_library_rounded, AppColors.recordedCardBg, Colors.blue),
            const SizedBox(width: 10),
            _classCard('Trending Now', '132 classes', Icons.local_fire_department_rounded, AppColors.trendingCardBg, Colors.purple),
            const SizedBox(width: 20),
          ],
        ),
      ),
    );
  }

  Widget _classCard(String title, String subtitle, IconData icon, Color bg, Color iconColor) {
    return Container(
      width: 115,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: iconColor.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primaryText), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 10, color: AppColors.secondaryText), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendedSection(List<FeedEntity> feeds) {
    final filtered = _filteredFeeds(feeds);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 0, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recommended for you', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primaryText)),
              Padding(
                padding: const EdgeInsets.only(right: 20),
                child: GestureDetector(
                  onTap: () {},
                  child: Text('View all', style: TextStyle(fontSize: 14, color: AppColors.accentRed, fontWeight: FontWeight.w500)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 220,
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      feeds.isEmpty ? 'No videos yet' : 'No results for "${_searchController.text.trim()}"',
                      style: TextStyle(color: AppColors.secondaryText),
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final feed = filtered[index];
                      final userName = feed.user?.name ?? 'Creator';
                      final userImage = feed.user?.image ?? 'https://picsum.photos/28';
                      final desc = feed.displayDescription;
                      final imageUrl = feed.image ?? 'https://picsum.photos/320/180';
                      final videoUrl = feed.video ?? '';
                      return Padding(
                        padding: const EdgeInsets.only(right: 14),
                        child: _recommendedCard(
                          imageUrl: imageUrl,
                          userName: userName,
                          userImage: userImage,
                          title: desc.length > 25 ? '${desc.substring(0, 25)}...' : (desc.isEmpty ? 'Video ${index + 1}' : desc),
                          duration: '${(index + 1) * 10} mins',
                          onTap: () => playVideo(videoUrl, index),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _recommendedCard({
    required String imageUrl,
    required String userName,
    required String userImage,
    required String title,
    required String duration,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 200,
        decoration: BoxDecoration(
          color: AppColors.videoCardBg,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 8, offset: const Offset(0, 4))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 120,
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      loadingBuilder: (_, child, progress) => progress == null ? child : const Center(child: CircularProgressIndicator(color: AppColors.accentRed)),
                      errorBuilder: (_, __, ___) => Container(color: AppColors.grey800, child: const Icon(Icons.videocam_off, color: AppColors.textOnDarkMuted)),
                    ),
                    const Icon(Icons.play_circle_fill_rounded, color: AppColors.textOnDarkSoft, size: 48),
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: AppColors.surfaceWhite,
                        child: ClipOval(
                          child: Image.network(userImage, fit: BoxFit.cover, width: 28, height: 28, errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 20)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(userName, style: TextStyle(fontSize: 11, color: AppColors.secondaryText)),
                    const SizedBox(height: 2),
                    Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textOnDark), maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.access_time_rounded, size: 12, color: AppColors.secondaryText),
                        const SizedBox(width: 4),
                        Text(duration, style: TextStyle(fontSize: 11, color: AppColors.secondaryText)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturedInstructors(List<FeedEntity> feeds) {
    final instructors = _featuredInstructorsFromFeeds(feeds);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 0, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Featured instructors', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primaryText)),
          const SizedBox(height: 12),
          SizedBox(
            height: 180,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: instructors.length,
              itemBuilder: (context, index) {
                final i = instructors[index];
                return Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: Container(
                    width: 140,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 2))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                          child: SizedBox(
                            height: 100,
                            width: double.infinity,
                            child: Image.network(
                              i['image'] as String,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(color: AppColors.grey200, child: Icon(Icons.person, size: 40, color: AppColors.secondaryText)),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(i['name'] as String, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primaryText), maxLines: 1, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 2),
                              Text('${i['courses']} courses', style: TextStyle(fontSize: 12, color: AppColors.secondaryText)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
