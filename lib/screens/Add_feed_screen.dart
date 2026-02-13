import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../core/theme/app_colors.dart';
import '../presentation/providers/add_feed_provider.dart';
import '../presentation/providers/category_provider.dart';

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

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CategoryProvider>().fetchCategories();
    });
  }

  @override
  void dispose() {
    _descController.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> pickThumbnail() async {
    final XFile? picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() => _thumbnail = File(picked.path));
  }

  Future<void> pickVideo() async {
    final XFile? picked = await _picker.pickVideo(source: ImageSource.gallery);
    if (picked != null) {
      if (!picked.name.toLowerCase().endsWith('.mp4')) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Only MP4 videos are allowed')));
        return;
      }
      final controller = VideoPlayerController.file(File(picked.path));
      await controller.initialize();
      final duration = controller.value.duration;
      if (duration.inMinutes > 5) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Video must be less than 5 minutes')));
        controller.dispose();
        return;
      }
      setState(() {
        _video = File(picked.path);
        _videoController = controller;
      });
    }
  }

  Future<void> submitFeed() async {
    final addProvider = context.read<AddFeedProvider>();
    if (_descController.text.trim().isEmpty ||
        _thumbnail == null ||
        _video == null ||
        addProvider.selectedCategoryIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please add video, thumbnail, description and at least one category')));
      return;
    }

    final success = await addProvider.postFeed(
      description: _descController.text.trim(),
      thumbnailPath: _thumbnail!.path,
      videoPath: _video!.path,
    );
    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Post shared successfully')));
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(addProvider.errorMessage ?? 'Upload failed')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final addProvider = context.watch<AddFeedProvider>();
    return Scaffold(
      backgroundColor: AppColors.surfaceWhite,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceWhite,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: CircleAvatar(
            backgroundColor: AppColors.scaffoldBgGray,
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.primaryText, size: 20),
              onPressed: () => Navigator.pop(context),
              padding: EdgeInsets.zero,
            ),
          ),
        ),
        title: const Text(
          'Add Feed',
          style: TextStyle(color: AppColors.primaryText, fontSize: 18, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Material(
              color: AppColors.accentRed,
              borderRadius: BorderRadius.circular(24),
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: addProvider.isUploading ? null : submitFeed,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: addProvider.isUploading
                      ? SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(value: addProvider.progress > 0 ? addProvider.progress : null, color: AppColors.textOnDark, strokeWidth: 2),
                        )
                      : const Text('Share Post', style: TextStyle(color: AppColors.textOnDark, fontWeight: FontWeight.w600, fontSize: 14)),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildVideoUploadCard(),
            const SizedBox(height: 16),
            _buildThumbnailCard(),
            const SizedBox(height: 24),
            _buildDescriptionSection(),
            const SizedBox(height: 24),
            _buildCategoriesSection(),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoUploadCard() {
    return GestureDetector(
      onTap: pickVideo,
      child: Container(
        width: double.infinity,
        height: 180,
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderGrey, width: 2, strokeAlign: BorderSide.strokeAlignInside),
        ),
        child: _video != null && _videoController != null && _videoController!.value.isInitialized
            ? ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    VideoPlayer(_videoController!),
                    Center(
                      child: Icon(Icons.play_circle_fill_rounded, color: AppColors.textOnDark.withOpacity(0.9), size: 56),
                    ),
                  ],
                ),
              )
            : Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: Size.infinite,
                    painter: _DashedBorderPainter(),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.upload_rounded, color: AppColors.secondaryText, size: 48),
                      const SizedBox(height: 12),
                      Text(
                        'Select a video from gallery',
                        style: TextStyle(color: AppColors.secondaryText, fontSize: 15),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildThumbnailCard() {
    return GestureDetector(
      onTap: pickThumbnail,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderGrey),
        ),
        child: Row(
          children: [
            Icon(Icons.add_photo_alternate_outlined, color: AppColors.secondaryText, size: 28),
            const SizedBox(width: 14),
            Expanded(
              child: _thumbnail != null
                  ? Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(_thumbnail!, width: 56, height: 56, fit: BoxFit.cover),
                        ),
                        const SizedBox(width: 12),
                        Text('Thumbnail added', style: TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w500)),
                      ],
                    )
                  : const Text('Add a thumbnail', style: TextStyle(color: AppColors.primaryText, fontSize: 15)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDescriptionSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Add Description',
          style: TextStyle(color: AppColors.primaryText, fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _descController,
          maxLines: 4,
          style: const TextStyle(color: AppColors.primaryText, fontSize: 15),
          decoration: InputDecoration(
            hintText: 'Write something about your post...',
            hintStyle: TextStyle(color: AppColors.secondaryText.withOpacity(0.8), fontSize: 15),
            filled: true,
            fillColor: AppColors.surfaceWhite,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.borderGrey)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.borderGrey)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.accentRed, width: 1.5)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ],
    );
  }

  void _showViewAllCategories() {
    final categoryProvider = context.read<CategoryProvider>();
    final addProvider = context.read<AddFeedProvider>();
    final all = categoryProvider.categories.where((c) => c.title.toLowerCase() != 'all categories').toList();
    if (all.isEmpty) return;
    final selectedNotifier = ValueNotifier<List<int>>(List.from(addProvider.selectedCategoryIds));
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.85,
        expand: false,
        builder: (context, scrollController) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.grey300, borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 16),
              const Text('All Categories', style: TextStyle(color: AppColors.primaryText, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Expanded(
                child: ValueListenableBuilder<List<int>>(
                  valueListenable: selectedNotifier,
                  builder: (context, selectedIds, _) {
                    return SingleChildScrollView(
                      controller: scrollController,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: all.map((cat) {
                          final id = cat.id;
                          final title = cat.title;
                          final isSelected = selectedIds.contains(id);
                          return FilterChip(
                            label: Text(title, style: TextStyle(fontSize: 13, color: isSelected ? AppColors.chipSelectedText : AppColors.secondaryText)),
                            selected: isSelected,
                            selectedColor: AppColors.chipSelectedBg,
                            backgroundColor: AppColors.inputBg,
                            checkmarkColor: AppColors.chipSelectedText,
                            side: BorderSide(color: isSelected ? AppColors.chipSelectedText.withOpacity(0.5) : AppColors.borderGrey),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            onSelected: (_) {
                              addProvider.toggleCategory(id);
                              selectedNotifier.value = List.from(addProvider.selectedCategoryIds);
                            },
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoriesSection() {
    final categoryProvider = context.watch<CategoryProvider>();
    final addProvider = context.watch<AddFeedProvider>();
    final visible = categoryProvider.visibleCategories;
    final rest = categoryProvider.restCategories;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Categories',
              style: TextStyle(color: AppColors.primaryText, fontSize: 16, fontWeight: FontWeight.w600),
            ),
            Material(
              color: AppColors.viewAllButton,
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _showViewAllCategories,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Text('View All >', style: const TextStyle(color: AppColors.textOnDark, fontSize: 14, fontWeight: FontWeight.w500)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              ...visible.map((cat) {
                final id = cat.id;
                final title = cat.title;
                final isSelected = addProvider.selectedCategoryIds.contains(id);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(title, style: TextStyle(fontSize: 13, color: isSelected ? AppColors.chipSelectedText : AppColors.secondaryText)),
                    selected: isSelected,
                    selectedColor: AppColors.chipSelectedBg,
                    backgroundColor: AppColors.inputBg,
                    checkmarkColor: AppColors.chipSelectedText,
                    side: BorderSide(color: isSelected ? AppColors.chipSelectedText.withOpacity(0.5) : AppColors.borderGrey),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    onSelected: (_) => addProvider.toggleCategory(id),
                  ),
                );
              }),
              if (rest.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    label: const Text('View All', style: TextStyle(fontSize: 13, color: AppColors.textOnDark, fontWeight: FontWeight.w500)),
                    backgroundColor: AppColors.viewAllButton,
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    onPressed: _showViewAllCategories,
                  ),
                ),
              ActionChip(
                avatar: Icon(Icons.add, size: 18, color: AppColors.secondaryText),
                label: Text('Add', style: TextStyle(fontSize: 13, color: AppColors.secondaryText)),
                backgroundColor: AppColors.surfaceWhite,
                side: const BorderSide(color: AppColors.borderGrey),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                onPressed: () {},
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.borderGrey
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    const dashWidth = 8.0;
    const dashSpace = 6.0;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.width, size.height), const Radius.circular(10)));
    Path dashedPath = Path();
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final length = (distance + dashWidth > metric.length) ? metric.length - distance : dashWidth;
        dashedPath.addPath(metric.extractPath(distance, distance + length), Offset.zero);
        distance += length + dashSpace;
      }
    }
    canvas.drawPath(dashedPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
