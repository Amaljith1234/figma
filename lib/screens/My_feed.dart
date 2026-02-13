import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:chewie/chewie.dart';
import 'package:video_player/video_player.dart';

import '../core/theme/app_colors.dart';
import '../domain/entities/feed_entity.dart';
import '../presentation/providers/my_feed_provider.dart';

class MyFeedScreen extends StatefulWidget {
  const MyFeedScreen({super.key});

  @override
  State<MyFeedScreen> createState() => _MyFeedScreenState();
}

class _MyFeedScreenState extends State<MyFeedScreen> {
  final ScrollController _scrollController = ScrollController();
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _showVideoFullScreen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MyFeedProvider>().fetchFeeds();
    });
    _scrollController.addListener(_scrollListener);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _videoController?.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  void _playVideo(String url) {
    if (url.isEmpty) return;
    _videoController?.dispose();
    _chewieController?.dispose();
    _videoController = VideoPlayerController.networkUrl(Uri.parse(url));
    _videoController!.initialize().then((_) {
      if (!mounted) return;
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
        bufferingBuilder: (context) => Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          ),
        ),
      );
      setState(() => _showVideoFullScreen = true);
    }).catchError((_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load video')),
        );
      }
    });
  }

  void _closeFullScreenVideo() {
    setState(() => _showVideoFullScreen = false);
    _videoController?.pause();
  }

  void _scrollListener() {
    final provider = context.read<MyFeedProvider>();
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !provider.isMoreLoading &&
        provider.hasMore) {
      provider.fetchFeeds(loadMore: true);
    }
  }

  String _timeAgo(int index) {
    final days = (index % 7) + 1;
    if (days == 1) return '1 day ago';
    return '$days days ago';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MyFeedProvider>();
    final feeds = provider.feeds;
    return Scaffold(
      backgroundColor: AppColors.scaffoldBgGray,
      appBar: AppBar(
        title: const Text(
          'My Feeds Page',
          style: TextStyle(color: AppColors.primaryText, fontSize: 18, fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppColors.surfaceWhite,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.primaryText),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => provider.fetchFeeds(),
          ),
        ],
      ),
      body: Stack(
        children: [
          provider.isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.seeMoreColor))
              : RefreshIndicator(
                  color: AppColors.seeMoreColor,
                  onRefresh: () => provider.fetchFeeds(),
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: feeds.length + (provider.isMoreLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index < feeds.length) {
                        return _buildFeedCard(feeds[index], index);
                      }
                      return const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Center(child: CircularProgressIndicator(color: AppColors.seeMoreColor)),
                      );
                    },
                  ),
                ),
          if (_showVideoFullScreen && _chewieController != null)
            Material(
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
                    Expanded(
                      child: Center(child: Chewie(controller: _chewieController!)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFeedCard(FeedEntity feed, int index) {
    final videoUrl = feed.video ?? '';
    final imageUrl = feed.image ?? '';
    final desc = feed.displayDescription;
    final userName = feed.user?.name ?? 'User';
    final userImage = feed.user?.image ?? 'https://picsum.photos/80';
    final hasVideoOrImage = videoUrl.isNotEmpty || imageUrl.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.grey200,
                  child: ClipOval(
                    child: Image.network(
                      userImage,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(Icons.person, color: AppColors.secondaryText),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        style: const TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _timeAgo(index),
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (hasVideoOrImage) ...[
            // Full-width video/thumbnail — tap to play video
            GestureDetector(
              onTap: () {
                if (videoUrl.isNotEmpty) {
                  _playVideo(videoUrl);
                }
              },
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(0)),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    alignment: Alignment.center,
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        imageUrl.isNotEmpty ? imageUrl : 'https://picsum.photos/640/360',
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: AppColors.grey300,
                          child: const Icon(Icons.videocam_off, size: 32, color: AppColors.secondaryText),
                        ),
                      ),
                      if (videoUrl.isNotEmpty)
                        Container(
                          width: 28,
                          height: 28,
                          decoration: const BoxDecoration(
                            color: AppColors.textOnDark,
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 3, offset: Offset(0, 2))],
                          ),
                          child: const Icon(Icons.play_arrow_rounded, color: AppColors.primaryText, size: 18),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            // Full description below video
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Text(
                desc.isEmpty ? 'No description' : desc,
                style: const TextStyle(color: AppColors.primaryText, fontSize: 14, height: 1.5),
              ),
            ),
          ] else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.textPostBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  desc.isEmpty ? 'No description' : desc,
                  style: const TextStyle(color: AppColors.textOnDark, fontSize: 14, height: 1.5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
