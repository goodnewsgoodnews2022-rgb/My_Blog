// ignore_for_file: unused_local_variable

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lucide_icons/lucide_icons.dart';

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
  final TextEditingController _mediaUrlController = TextEditingController();

  String _selectedCategory = 'Tech'; // Default selected item
  String _mediaType = 'image'; // Default media type picker
  bool _isPublishing = false;

  // Exact matching Category UUIDs from your HomePage configuration
  final Map<String, String> _categoryIds = {
    'Tech': 'cd3fd2a6-ae1d-4615-bac2-e6b7e55a7e71',
    'Lifestyle': 'b637ff32-d28e-412f-ba27-b7b8d01694f0',
    'Coding': '0748718c-df83-47af-a282-66ec03bf0127',
    'Health': 'adb8592a-b2c9-41af-8003-659495391c17',
    'Travel': '5b945a5d-a339-4b57-b8f2-f00b993296c8',
  };

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _mediaUrlController.dispose();
    super.dispose();
  }

  Future<void> _publishPost() async {
    if (!_formKey.currentState!.validate()) return;

    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: You must be signed in to post.')),
      );
      return;
    }

    setState(() => _isPublishing = true);

    try {
      final String categoryUuid = _categoryIds[_selectedCategory]!;
      final String title = _titleController.text.trim();
      final String content = _contentController.text.trim();
      final String? mediaUrl = _mediaUrlController.text.trim().isNotEmpty 
          ? _mediaUrlController.text.trim() 
          : null;

      // Inserting record mapping smoothly to database columns
      await _supabase.from('posts').insert({
        'title': title,
        'content': content,
        'media_url': mediaUrl,
        'media_type': mediaUrl != null ? _mediaType : null,
        'author_id': currentUser.id,
        'category_id': categoryUuid,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('🎉 Blog post published successfully!')),
        );
        Navigator.pop(context); // Goes back and automatically triggers _loadAllFeedData on HomePage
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
      appBar: AppBar(
        title: const Text('Create Post', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: _isPublishing
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // --- Title Field ---
                    TextFormField(
                      controller: _titleController,
                      maxLength: 100,
                      decoration: InputDecoration(
                        labelText: 'Post Title',
                        prefixIcon: const Icon(LucideIcons.heading),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      validator: (value) => value == null || value.trim().isEmpty ? 'Please enter a title' : null,
                    ),
                    const SizedBox(height: 16),

                    // --- Category Dropdown Selector ---
                    DropdownButtonFormField<String>(
                      // ignore: deprecated_member_use
                      value: _selectedCategory,
                      decoration: InputDecoration(
                        labelText: 'Category',
                        prefixIcon: const Icon(LucideIcons.layers),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: _categoryIds.keys.map((String category) {
                        return DropdownMenuItem<String>(
                          value: category,
                          child: Text(category),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _selectedCategory = value);
                      },
                    ),
                    const SizedBox(height: 16),

                    // --- Media Type Segments ---
                    Row(
                      children: [
                        const Text("Media Type: ", style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(width: 12),
                        ChoiceChip(
                          label: const Text("Image"),
                          selected: _mediaType == 'image',
                          onSelected: (selected) { if (selected) setState(() => _mediaType = 'image'); },
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text("Video"),
                          selected: _mediaType == 'video',
                          onSelected: (selected) { if (selected) setState(() => _mediaType = 'video'); },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // --- Media URL Input Field ---
                    TextFormField(
                      controller: _mediaUrlController,
                      decoration: InputDecoration(
                        labelText: 'Media URL (Optional)',
                        hintText: 'https://example.com/image.jpg',
                        prefixIcon: Icon(_mediaType == 'image' ? LucideIcons.image : LucideIcons.video),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // --- Content Field ---
                    TextFormField(
                      controller: _contentController,
                      maxLines: 8,
                      keyboardType: TextInputType.multiline,
                      decoration: InputDecoration(
                        labelText: 'Write your blog content...',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      validator: (value) => value == null || value.trim().isEmpty ? 'Please write some content' : null,
                    ),
                    const SizedBox(height: 24),

                    // --- Publish Button ---
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _publishPost,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(LucideIcons.send),
                        label: const Text('Publish Post', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}