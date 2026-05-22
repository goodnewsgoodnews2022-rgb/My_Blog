// ignore_for_file: deprecated_member_use, unused_local_variable

import 'dart:io';
import 'package:flutter/foundation.dart'; 
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

class CreatePostPage extends StatefulWidget {
  const CreatePostPage({super.key});

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  final _supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  
  VideoPlayerController? _videoPlayerController;

  XFile? _pickedImage;
  XFile? _pickedVideo;
  
  String _selectedCategory = 'Coding'; 
  bool _isPublishing = false;

  final Map<String, String> _categoryIds = {
    'Tech': 'cd3fd2a6-ae1d-4615-bac2-e6b7e55a7e71',
    'Lifestyle': 'b637ff32-d28e-412f-ba27-b7b8d01694f0',
    'Coding': '0748718c-df83-47af-a282-66ec03bf0127',
    'Health': 'adb8592a-b2c9-41af-8003-659495391c17',
    'Travel': '5b945a5d-a339-4b57-b8f2-f00b993296c8',
    'Others': 'e9c8511a-1123-4bde-8f83-122c193af41a', 
  };

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _videoPlayerController?.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _pickedImage = image);
    }
  }

  Future<void> _pickVideo() async {
    final XFile? video = await _picker.pickVideo(source: ImageSource.gallery);
    if (video != null) {
      _videoPlayerController?.dispose();
      
      if (kIsWeb) {
        _videoPlayerController = VideoPlayerController.networkUrl(Uri.parse(video.path));
      } else {
        _videoPlayerController = VideoPlayerController.file(File(video.path));
      }

      await _videoPlayerController!.initialize();
      _videoPlayerController!.setLooping(true);
      setState(() => _pickedVideo = video);
    }
  }

  Future<String?> _uploadFileToStorage(XFile file, String folder) async {
    try {
      final bytes = await file.readAsBytes();
      final fileExt = file.name.split('.').last;
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
      final filePath = '$folder/$fileName';

      await _supabase.storage.from('blog-media').uploadBinary(
            filePath,
            bytes,
            fileOptions: FileOptions(contentType: file.mimeType),
          );

      return _supabase.storage.from('blog-media').getPublicUrl(filePath);
    } catch (e) {
      debugPrint("❌ STORAGE UPLOAD ERROR: $e");
      return null;
    }
  }

  Future<void> _publishPost() async {
    if (!_formKey.currentState!.validate()) return;

    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: Please sign in to publish.')),
      );
      return;
    }

    setState(() => _isPublishing = true);

    try {
      String? finalImageUrl;
      String? finalVideoUrl;

      if (_pickedImage != null) {
        finalImageUrl = await _uploadFileToStorage(_pickedImage!, 'images');
      }

      if (_pickedVideo != null) {
        finalVideoUrl = await _uploadFileToStorage(_pickedVideo!, 'videos');
      }

      final String categoryUuid = _categoryIds[_selectedCategory]!;
      final String title = _titleController.text.trim();
      final String content = _contentController.text.trim();

      String? calculatedMediaType;
      if (finalImageUrl != null && finalVideoUrl != null) {
        calculatedMediaType = 'mixed';
      } else if (finalImageUrl != null) {
        calculatedMediaType = 'image';
      } else if (finalVideoUrl != null) {
        calculatedMediaType = 'video';
      }

      await _supabase.from('posts').insert({
        'title': title,
        'content': content,
        'media_url': finalImageUrl ?? finalVideoUrl, 
        'video_url': finalVideoUrl, 
        'media_type': calculatedMediaType,
        'author_id': currentUser.id,
        'category_id': categoryUuid,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('🎉 Blog post published successfully!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint("❌ PUBLISH ERROR: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to publish post: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8F9FA),
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: isDark ? Colors.white : Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Create Blog Post', 
          style: TextStyle(fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black87, fontSize: 20)
        ),
        backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8F9FA),
        elevation: 0,
      ),
      body: _isPublishing
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // --- Side-by-Side Live Media Preview Box Grid ---
                    Container(
                      width: double.infinity,
                      height: 220,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFEEEEEE),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: _pickedImage == null && _pickedVideo == null
                          ? Center(
                              child: Text(
                                'No media selected',
                                style: TextStyle(color: Colors.grey[600], fontSize: 16),
                              ),
                            )
                          : Row(
                              children: [
                                // Left Side: Visual Image Preview Window
                                if (_pickedImage != null)
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: kIsWeb
                                          ? Image.network(_pickedImage!.path, fit: BoxFit.cover, width: double.infinity, height: double.infinity)
                                          : Image.file(File(_pickedImage!.path), fit: BoxFit.cover, width: double.infinity, height: double.infinity),
                                    ),
                                  ),
                                if (_pickedImage != null && _pickedVideo != null) const SizedBox(width: 8),
                                
                                // Right Side: Interactive Local Video Player Window
                                if (_pickedVideo != null && _videoPlayerController != null)
                                  Expanded(
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(12),
                                          child: AspectRatio(
                                            aspectRatio: _videoPlayerController!.value.aspectRatio,
                                            child: VideoPlayer(_videoPlayerController!),
                                          ),
                                        ),
                                        CircleAvatar(
                                          backgroundColor: Colors.black54,
                                          child: IconButton(
                                            icon: Icon(
                                              _videoPlayerController!.value.isPlaying ? Icons.pause : Icons.play_arrow,
                                              color: Colors.white,
                                            ),
                                            onPressed: () {
                                              setState(() {
                                                _videoPlayerController!.value.isPlaying
                                                    ? _videoPlayerController!.pause()
                                                    : _videoPlayerController!.play();
                                              });
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 16),

                    // --- Action Selector Buttons ---
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickImage,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(color: _pickedImage != null ? Colors.green : Colors.grey.shade300),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                            ),
                            icon: Icon(Icons.image_outlined, size: 20, color: _pickedImage != null ? Colors.green : null),
                            label: const Text('Add Image', style: TextStyle(color: Colors.black87)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickVideo,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(color: _pickedVideo != null ? Colors.red : Colors.grey.shade300),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                            ),
                            icon: Icon(Icons.videocam_outlined, size: 20, color: _pickedVideo != null ? Colors.red : null),
                            label: const Text('Add Video', style: TextStyle(color: Colors.black87)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // --- Dropdown Category Picker ---
                    DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      icon: const Icon(Icons.arrow_drop_down, size: 28),
                      decoration: InputDecoration(
                        labelText: 'Select Category',
                        prefixIcon: const Icon(LucideIcons.layers, size: 20),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      items: _categoryIds.keys.map((String category) {
                        return DropdownMenuItem<String>(
                          value: category,
                          child: Text(category, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _selectedCategory = value);
                      },
                    ),
                    const SizedBox(height: 20),

                    // --- Post Title ---
                    TextFormField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        hintText: 'Post Title',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      validator: (value) => value == null || value.trim().isEmpty ? 'Please enter a title' : null,
                    ),
                    const SizedBox(height: 20),

                    // --- Description Content Area ---
                    TextFormField(
                      controller: _contentController,
                      maxLines: 6,
                      keyboardType: TextInputType.multiline,
                      decoration: InputDecoration(
                        hintText: 'Description',
                        contentPadding: const EdgeInsets.all(16),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      validator: (value) => value == null || value.trim().isEmpty ? 'Please write a description' : null,
                    ),
                    const SizedBox(height: 30),

                    // --- Bottom Submission Button ---
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _publishPost,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E90FF), 
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Publish Post', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }
}