import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

class StorageService {
  final _supabase = Supabase.instance.client;

  Future<String?> uploadBlogImage(File imageFile) async {
    try {
      // 1. Create a unique file name
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final filePath = 'uploads/$fileName';

      // 2. Upload to the 'blog-images' bucket
      await _supabase.storage.from('blog-images').upload(
            filePath,
            imageFile,
            fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
          );

      // 3. Get the Public URL
      final String publicUrl = _supabase.storage.from('blog-images').getPublicUrl(filePath);
      
      return publicUrl;
    } catch (e) {
      // ignore: avoid_print
      print('Upload Error: $e');
      return null;
    }
  }
}