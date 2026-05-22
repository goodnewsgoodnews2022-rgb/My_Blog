// ignore_for_file: unnecessary_underscores, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:my_blog/pages/models/post_model.dart';
import 'package:my_blog/pages/post_detail_page.dart';
import '../settings_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'create_post_page.dart';
import 'login_page.dart';
import 'profile_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _supabase = Supabase.instance.client;
  final TextEditingController _searchController = TextEditingController();
  
  String _searchQuery = '';
  String _selectedCategory = 'All';
  final List<String> _categories = ['All', 'Tech', 'Lifestyle', 'Coding', 'Health', 'Travel'];

  final Map<String, String> _categoryIds = {
    'Tech': 'cd3fd2a6-ae1d-4615-bac2-e6b7e55a7e71',
    'Lifestyle': 'b637ff32-d28e-412f-ba27-b7b8d01694f0',
    'Coding': '0748718c-df83-47af-a282-66ec03bf0127',
    'Health': 'adb8592a-b2c9-41af-8003-659495391c17',
    'Travel': '5b945a5d-a339-4b57-b8f2-f00b993296c8',
  };

  List<Post> _posts = <Post>[];
  Map<String, dynamic>? _userProfile; 
  Set<String> _likedPostIds = <String>{};
  Set<String> _bookmarkedPostIds = <String>{};
  
  bool _isLoadingAllData = true;

  @override
  void initState() {
    super.initState();
    _loadAllFeedData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAllFeedData() async {
    final userId = _supabase.auth.currentUser?.id;
    
    try {
      if (userId != null) {
        _userProfile = await _supabase.from('profiles').select().eq('id', userId).maybeSingle();
      }

      var query = _supabase.from('posts').select('''
        id, title, content, media_url, thumbnail_url, media_type, author_id, category_id, created_at,
        categories!posts_category_id_fkey (name),
        profiles (username, avatar_url)
      ''');
      
      if (_searchQuery.isNotEmpty) {
        query = query.ilike('title', '%$_searchQuery%');
      }
      
      if (_selectedCategory != 'All') {
        final String? categoryUuid = _categoryIds[_selectedCategory];
        if (categoryUuid != null) {
          query = query.eq('category_id', categoryUuid);
        }
      }
      
      final List<dynamic> postsData = await query.order('created_at', ascending: false);

      List<dynamic> likesData = [];
      List<dynamic> bookmarksData = [];

      if (userId != null) {
        likesData = await _supabase.from('likes').select('post_id').eq('user_id', userId);
        bookmarksData = await _supabase.from('bookmarks').select('post_id').eq('user_id', userId);
      }

      if (mounted) {
        setState(() {
          _posts = postsData.map((item) => Post.fromJson(item)).toList();
          _likedPostIds = likesData.map((item) => item['post_id'].toString().trim()).toSet();
          _bookmarkedPostIds = bookmarksData.map((item) => item['post_id'].toString().trim()).toSet();
          _isLoadingAllData = false;
        });
      }
    } catch (e) {
      debugPrint("❌ MASTER FETCH ERROR: $e");
      if (mounted) setState(() => _isLoadingAllData = false);
    }
  }

  Future<void> _toggleLike(String postId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;
    final isAlreadyLiked = _likedPostIds.contains(postId);
    setState(() { isAlreadyLiked ? _likedPostIds.remove(postId) : _likedPostIds.add(postId); });
    try {
      await _supabase.rpc('toggle_post_like', params: {'target_post_id': postId, 'target_user_id': userId});
    } catch (e) {
      setState(() { isAlreadyLiked ? _likedPostIds.add(postId) : _likedPostIds.remove(postId); });
    }
  }

  Future<void> _toggleBookmark(String postId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;
    final isAlreadyBookmarked = _bookmarkedPostIds.contains(postId);
    setState(() { isAlreadyBookmarked ? _bookmarkedPostIds.remove(postId) : _bookmarkedPostIds.add(postId); });
    try {
      await _supabase.rpc('toggle_post_bookmark', params: {'target_post_id': postId, 'target_user_id': userId});
    } catch (e) {
      setState(() { isAlreadyBookmarked ? _bookmarkedPostIds.add(postId) : _bookmarkedPostIds.remove(postId); });
    }
  }

  Future<void> _deletePost(String postId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Post"),
        content: const Text("Are you sure you want to delete this blog post?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Delete", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed == true) {
      await _supabase.from('posts').delete().eq('id', postId);
      _loadAllFeedData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _supabase.auth.currentUser;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Daily Note', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 26, color: Colors.blueAccent)),
        elevation: 0,
        backgroundColor: theme.scaffoldBackgroundColor, 
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87), 
      ),
      drawer: Drawer(
        child: Column(
          children: [
            UserAccountsDrawerHeader(
  decoration: BoxDecoration(
    // Gives the header a solid background that matches the theme or a distinct color
    color: isDark ? const Color(0xFF2C2C2C) : Colors.blueAccent,
  ),
  accountName: Text(
    _userProfile?['username'] ?? "User",
    style: TextStyle(
      fontWeight: FontWeight.bold,
      // Forces white text in light mode, and explicit clear white/grey in dark mode
      color: Colors.white, 
    ),
  ),
  accountEmail: Text(
    currentUser?.email ?? "Guest",
    style: TextStyle(
      color: isDark ? Colors.grey[300] : Colors.white70,
    ),
  ),
  currentAccountPicture: CircleAvatar(
    backgroundColor: isDark ? Colors.grey[800] : Colors.white,
    backgroundImage: _userProfile?['avatar_url'] != null 
        ? NetworkImage(_userProfile!['avatar_url']) 
        : null,
    child: _userProfile?['avatar_url'] == null 
        ? Icon(LucideIcons.user, color: isDark ? Colors.white : Colors.blueAccent) 
        : null,
  ),
),
            ListTile(
              leading: const Icon(LucideIcons.home), 
              title: const Text("Home"), 
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(LucideIcons.userCog), 
              title: const Text("Profile"), 
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage())),
            ),
            // ADDED: Settings option tile in the Drawer menu
            ListTile(
              leading: const Icon(LucideIcons.settings), 
              title: const Text("Settings"), 
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage())),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(LucideIcons.logOut, color: Colors.red), 
              title: const Text('Sign Out'), 
              onTap: () async { 
                await _supabase.auth.signOut(); 
                if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage())); 
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatePostPage()));
          _loadAllFeedData();
        },
        backgroundColor: Colors.blueAccent,
        child: const Icon(LucideIcons.plus, color: Colors.white),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: (value) { _searchQuery = value; _loadAllFeedData(); },
              decoration: InputDecoration(hintText: 'Search blogs...', prefixIcon: const Icon(LucideIcons.search), filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none)),
            ),
          ),
          SizedBox(
            height: 45,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final cat = _categories[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: _selectedCategory == cat,
                    onSelected: (_) { setState(() => _selectedCategory = cat); _loadAllFeedData(); },
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: _isLoadingAllData
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadAllFeedData,
                    child: _posts.isEmpty
                        ? ListView(children: [const SizedBox(height: 100), const Center(child: Text("No posts found."))])
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _posts.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 16),
                            itemBuilder: (context, index) => _buildPostCard(_posts[index], currentUser?.id, isDark, theme),
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPostCard(Post post, String? currentUserId, bool isDark, ThemeData theme) {
    final lookupId = post.id.toString();
    final isLiked = _likedPostIds.contains(lookupId);
    final isBookmarked = _bookmarkedPostIds.contains(lookupId);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => PostDetailsPage(post: post)),
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (post.mediaUrl != null && post.mediaUrl!.isNotEmpty)
                  ClipRRect(
                    borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), bottomLeft: Radius.circular(16)),
                    child: Image.network(
                      post.mediaUrl!,
                      height: 100, width: 100,
                      fit: BoxFit.cover,
                      errorBuilder: (context, _, __) => Container(height: 100, width: 100, color: Colors.grey[200], child: const Icon(Icons.broken_image)),
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(post.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 12,
                              backgroundImage: post.authorAvatarUrl != null ? NetworkImage(post.authorAvatarUrl!) : null,
                              child: post.authorAvatarUrl == null ? const Icon(LucideIcons.user, size: 14) : null,
                            ),
                            const SizedBox(width: 8),
                            Text(post.authorName, style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                IconButton(icon: Icon(isLiked ? Icons.favorite : Icons.favorite_border, size: 20, color: isLiked ? Colors.red : null), onPressed: () => _toggleLike(lookupId)),
                IconButton(icon: const Icon(LucideIcons.messageSquare, size: 20), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PostDetailsPage(post: post)))),
                IconButton(icon: Icon(isBookmarked ? Icons.bookmark : Icons.bookmark_border, size: 20, color: isBookmarked ? Colors.blue : null), onPressed: () => _toggleBookmark(lookupId)),
                const Spacer(),
                if (post.authorId == currentUserId)
                  IconButton(icon: const Icon(LucideIcons.trash2, color: Colors.red, size: 18), onPressed: () => _deletePost(lookupId)),
              ],
            ),
          )
        ],
      ),
    );
  }
}