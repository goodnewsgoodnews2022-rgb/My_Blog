import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'edit_post_page.dart';

class PostDetailsPage extends StatefulWidget {
  final dynamic post;
  const PostDetailsPage({super.key, required this.post});

  @override
  State<PostDetailsPage> createState() => _PostDetailsPageState();
}

class _PostDetailsPageState extends State<PostDetailsPage> {
  // Helper to safely access fields regardless of camelCase or snake_case
  dynamic _get(String key1, String key2) {
    try {
      final map = widget.post.toJson();
      return map[key1] ?? map[key2] ?? '';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final img = _get('media_url', 'mediaUrl');
    final vid = _get('video_url', 'videoUrl');
    final title = _get('title', 'title');
    final content = _get('content', 'content');

    return Scaffold(
      appBar: AppBar(title: Text(title.isEmpty ? "Post Details" : title)),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (img.isNotEmpty) 
              Image.network(img, width: double.infinity, fit: BoxFit.cover),
            if (vid.isNotEmpty) 
              VideoPlayerWidget(url: vid),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(content, style: const TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditPostPage(post: widget.post))),
        child: const Icon(LucideIcons.edit3),
      ),
    );
  }
}

class VideoPlayerWidget extends StatefulWidget {
  final String url;
  const VideoPlayerWidget({super.key, required this.url});

  @override
  State<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) {
        setState(() => _isInitialized = true);
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _isInitialized
        ? Column(
            children: [
              AspectRatio(aspectRatio: _controller.value.aspectRatio, child: VideoPlayer(_controller)),
              IconButton(
                icon: Icon(_controller.value.isPlaying ? Icons.pause : Icons.play_arrow),
                onPressed: () => setState(() => _controller.value.isPlaying ? _controller.pause() : _controller.play()),
              ),
            ],
          )
        : const Center(child: CircularProgressIndicator());
  }
}