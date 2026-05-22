import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

class EditPostPage extends StatefulWidget {
  final dynamic post;
  const EditPostPage({super.key, required this.post});

  @override
  State<EditPostPage> createState() => _EditPostPageState();
}

class _EditPostPageState extends State<EditPostPage> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  // ignore: unused_field
  bool _isLoading = false;
  XFile? _newImage;
  XFile? _newVideo;

  @override
  void initState() {
    super.initState();
    // Use a map lookup to avoid errors
    final map = widget.post.toJson();
    _titleController.text = (map['title'] ?? '').toString();
    _contentController.text = (map['content'] ?? '').toString();
  }

  Future<String?> _upload(XFile file, String folder) async {
    final path = "${DateTime.now().millisecondsSinceEpoch}_${file.name}";
    await Supabase.instance.client.storage.from('blog-media').uploadBinary(path, await file.readAsBytes());
    return Supabase.instance.client.storage.from('blog-media').getPublicUrl(path);
  }

  Future<void> _save() async {
    setState(() => _isLoading = true);
    try {
      final map = widget.post.toJson();
      String? img = map['media_url'] ?? map['mediaUrl'];
      String? vid = map['video_url'] ?? map['videoUrl'];

      if (_newImage != null) img = await _upload(_newImage!, 'images');
      if (_newVideo != null) vid = await _upload(_newVideo!, 'videos');

      await Supabase.instance.client.from('posts').update({
        'title': _titleController.text,
        'content': _contentController.text,
        'media_url': img,
        'video_url': vid,
      }).eq('id', map['id']);

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint("Save error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Post")),
      body: Column(children: [
        TextField(controller: _titleController, decoration: const InputDecoration(labelText: "Title")),
        TextField(controller: _contentController, decoration: const InputDecoration(labelText: "Content")),
        ElevatedButton(onPressed: () async {
          final p = await ImagePicker().pickImage(source: ImageSource.gallery);
          if (p != null) setState(() => _newImage = p);
        }, child: const Text("Change Image")),
        ElevatedButton(onPressed: _save, child: const Text("Save")),
      ]),
    );
  }
}