import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

enum MediaType { image, video }

class UploadService {
  final _supabase = Supabase.instance.client;

  Future<Map<String, String>?> uploadMedia(File file, MediaType type) async {
    try {
      final fileName = '${DateTime.now().millisecondsSinceEpoch}';
      final folder = type == MediaType.video ? 'videos' : 'images';
      final path = '$folder/$fileName';

      await _supabase.storage.from('blog-media').upload(path, file);
      
      final url = _supabase.storage.from('blog-media').getPublicUrl(path);
      
      return {'url': url, 'type': type == MediaType.video ? 'video' : 'image'};
    } catch (e) {
      return null;
    }
  }
}
