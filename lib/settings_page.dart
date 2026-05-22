import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart'; // Import to gain access to your global themeNotifier

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  void _handleLogout(BuildContext context) async {
    try {
      await Supabase.instance.client.auth.signOut();
      if (context.mounted) {
        // Clear backstack and pop user out to the Welcome/Login route
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error signing out: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings"),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        children: [
          const Text(
            "Appearance",
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.blue),
          ),
          const SizedBox(height: 8),
          
          // --- THEME SWITCH TOGGLE ---
          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeNotifier,
            builder: (context, currentMode, _) {
              final isCurrentlyDark = currentMode == ThemeMode.dark;
              return Card(
                elevation: 0,
                color: isDark ? Colors.grey[900] : Colors.grey[100],
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: SwitchListTile(
                  title: const Text("Dark Mode"),
                  subtitle: Text(isCurrentlyDark ? "Dark theme active" : "Light theme active"),
                  secondary: Icon(
                    isCurrentlyDark ? LucideIcons.moon : LucideIcons.sun,
                    color: isCurrentlyDark ? Colors.purpleAccent : Colors.amber,
                  ),
                  value: isCurrentlyDark,
                  onChanged: (bool value) {
                    themeNotifier.value = value ? ThemeMode.dark : ThemeMode.light;
                  },
                ),
              );
            },
          ),

          const SizedBox(height: 24),
          const Text(
            "App Info & Account",
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.blue),
          ),
          const SizedBox(height: 8),

          // Security Option Placeholder
          ListTile(
            leading: const Icon(LucideIcons.shieldCheck),
            title: const Text("Account Security"),
            trailing: const Icon(LucideIcons.chevronRight, size: 16),
            onTap: () {
              // Handle sub-routing later
            },
          ),

          // Notification Configuration Placeholder
          ListTile(
            leading: const Icon(LucideIcons.bell),
            title: const Text("Notifications"),
            trailing: const Icon(LucideIcons.chevronRight, size: 16),
            onTap: () {
              // Handle notification options later
            },
          ),

          const Divider(height: 40),

          // Sign Out Action Button
          Card(
            elevation: 0,
            // ignore: deprecated_member_use
            color: Colors.red.withOpacity(0.1),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: const Icon(LucideIcons.logOut, color: Colors.red),
              title: const Text(
                "Sign Out",
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
              onTap: () => _handleLogout(context),
            ),
          ),
        ],
      ),
    );
  }
}