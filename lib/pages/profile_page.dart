// ignore_for_file: use_build_context_synchronously

import 'package:flutter/foundation.dart'; // Required for kIsWeb tracking
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:image_picker/image_picker.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  // Controllers for all profile fields
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  final TextEditingController _hobbiesController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _countryController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _townController = TextEditingController();
  final TextEditingController _religionController = TextEditingController();

  String? _avatarUrl;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _bioController.dispose();
    _hobbiesController.dispose();
    _addressController.dispose();
    _countryController.dispose();
    _stateController.dispose();
    _townController.dispose();
    _religionController.dispose();
    super.dispose();
  }

  // Fetch existing profile data from Supabase
  Future<void> _loadUserProfile() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    try {
      final data = await _supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (data != null && mounted) {
        setState(() {
          _usernameController.text = data['username']?.toString() ?? '';
          _bioController.text = data['bio']?.toString() ?? '';
          _hobbiesController.text = data['hobbies']?.toString() ?? '';
          _addressController.text = data['address']?.toString() ?? '';
          _countryController.text = data['country']?.toString() ?? '';
          _stateController.text = data['state']?.toString() ?? '';
          _townController.text = data['town']?.toString() ?? '';
          _religionController.text = data['religion']?.toString() ?? '';
          _avatarUrl = data['avatar_url']?.toString();
          _isLoading = false;
        });
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint("Error loading profile: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- NATIVE IMAGE PICKER & STORAGE UPLOAD ENGINE ---
  Future<void> _pickAndUploadImage() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    try {
      // 1. Open the native gallery selector sheet
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75, // Compresses image slightly for optimal load times
      );

      if (image == null) return; // User canceled selection

      setState(() => _isUploadingImage = true);

      // 2. Generate a structured path name using the unique userId token
      final String fileExtension = image.path.split('.').last;
      final String pathName = '$userId/avatar_${DateTime.now().millisecondsSinceEpoch}.$fileExtension';

      // 3. Read image payload as bytes for safe cross-platform compatibility
      final Uint8List imageBytes = await image.readAsBytes();

      // 4. Stream to your Supabase public bucket named 'avatars'
      await _supabase.storage.from('avatars').uploadBinary(
            pathName,
            imageBytes,
            fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
          );

      // 5. Build and capture the new public link url
      final String publicUrl = _supabase.storage.from('avatars').getPublicUrl(pathName);

      setState(() {
        _avatarUrl = publicUrl;
        _isUploadingImage = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile picture selected successfully!')),
      );
    } catch (e) {
      debugPrint("❌ UPLOAD ERROR CAUGHT: $e");
      setState(() => _isUploadingImage = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Image upload failed: $e')),
      );
    }
  }

  // Update overall profile records database mapping row
  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    setState(() => _isSaving = true);

    try {
      await _supabase.from('profiles').upsert({
        'id': userId,
        'username': _usernameController.text.trim(),
        'bio': _bioController.text.trim(),
        'hobbies': _hobbiesController.text.trim(),
        'address': _addressController.text.trim(),
        'country': _countryController.text.trim(),
        'state': _stateController.text.trim(),
        'town': _townController.text.trim(),
        'religion': _religionController.text.trim(),
        'avatar_url': _avatarUrl,
        'updated_at': DateTime.now().toIso8601String(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully! 🎉')),
        );
      }
    } catch (e) {
      debugPrint("Error updating profile: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Update failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
     // 🟢 NEW WAY: Automatically swaps between your light and dark background definitions
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Edit Profile', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          if (!_isLoading)
            IconButton(
              icon: _isSaving 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blueAccent))
                  : const Icon(LucideIcons.check, color: Colors.blueAccent),
              onPressed: _isSaving ? null : _updateProfile,
            )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    // --- DYNAMIC PROFILE AVATAR MANAGEMENT DISPLAY ---
                    GestureDetector(
                      onTap: _isUploadingImage ? null : _pickAndUploadImage,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircleAvatar(
                            radius: 55,
                            backgroundColor: Colors.grey[200],
                            backgroundImage: _avatarUrl != null && _avatarUrl!.isNotEmpty
                                ? NetworkImage(_avatarUrl!)
                                : null,
                            child: _avatarUrl == null || _avatarUrl!.isEmpty
                                ? const Icon(LucideIcons.user, size: 50, color: Colors.grey)
                                : null,
                          ),
                          if (_isUploadingImage)
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  // ignore: deprecated_member_use
                                  color: Colors.black.withOpacity(0.4),
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: CircularProgressIndicator(color: Colors.white),
                                ),
                              ),
                            ),
                          if (!_isUploadingImage)
                            Positioned(
                              bottom: 0,
                              right: 4,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(color: Colors.blueAccent, shape: BoxShape.circle),
                                child: const Icon(LucideIcons.camera, color: Colors.white, size: 16),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // --- CONTENT DATA FORM FIELDS ---
                    _buildTextField(controller: _usernameController, label: 'Username', icon: LucideIcons.user, validator: (v) => v!.isEmpty ? 'Username required' : null),
                    _buildTextField(controller: _bioController, label: 'Bio', icon: LucideIcons.fileText, maxLines: 3),
                    _buildTextField(controller: _hobbiesController, label: 'Hobbies', icon: LucideIcons.heart),
                    _buildTextField(controller: _addressController, label: 'Street Address', icon: LucideIcons.mapPin),
                    
                    Row(
                      children: [
                        Expanded(child: _buildTextField(controller: _townController, label: 'Town / City', icon: LucideIcons.building)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildTextField(controller: _stateController, label: 'State / Region', icon: LucideIcons.map)),
                      ],
                    ),
                    
                    Row(
                      children: [
                        Expanded(child: _buildTextField(controller: _countryController, label: 'Country', icon: LucideIcons.globe)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildTextField(controller: _religionController, label: 'Religion', icon: LucideIcons.bookOpen)),
                      ],
                    ),
                    
                    const SizedBox(height: 30),
                    
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        onPressed: _isSaving || _isUploadingImage ? null : _updateProfile,
                        child: _isSaving
                            ? const Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)))
                            : const Text('Save Profile Changes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 20),
          filled: true,
          fillColor: Colors.grey[50],
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.blueAccent, width: 1.5)),
        ),
      ),
    );
  }
}