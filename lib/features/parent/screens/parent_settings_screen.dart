import 'package:flutter/material.dart';
import 'package:seba/features/parent/parent_auth_dependencies.dart';

const _kPrimary = Color(0xFF4F46E5);
const _kNavy = Color(0xFF0F172A);
const _kHint = Color(0xFF64748B);

/// Parent-only settings page with the account sign-out action.
class ParentSettingsScreen extends StatelessWidget {
  const ParentSettingsScreen({super.key});

  Future<void> _signOut(BuildContext context) async {
    try {
      await ParentAuthDependencies.signOut();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'تعذر تسجيل الخروج، حاول مرة أخرى',
            style: TextStyle(fontFamily: 'cairo'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ParentAuthDependencies.currentSession();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFC),
        foregroundColor: _kNavy,
        title: const Text(
          'الإعدادات',
          style: TextStyle(fontFamily: 'cairo', fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFEEF2FF),
                child: Icon(Icons.person_outline, color: _kPrimary),
              ),
              title: Text(
                user?.displayName?.isNotEmpty == true
                    ? user!.displayName!
                    : 'ولي الأمر',
                style: const TextStyle(
                  fontFamily: 'cairo',
                  color: _kNavy,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                user?.email ?? '',
                style: const TextStyle(fontFamily: 'cairo', color: _kHint),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            child: ListTile(
              leading: const Icon(Icons.logout_rounded, color: Colors.red),
              title: const Text(
                'تسجيل الخروج',
                style: TextStyle(
                  fontFamily: 'cairo',
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () => _signOut(context),
            ),
          ),
        ],
      ),
    );
  }
}
