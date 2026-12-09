import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  // الإشعارات بتزيد كل يوم، فبتتحمّل 50 في المرة بدل ما تنزّل الكل.
  static const _pageSize = 50;
  int _limit = _pageSize;

  static const _primary = Color(0xFF4F46E5);
  static const _navy = Color(0xFF0F172A);
  static const _hint = Color(0xFF64748B);
  static const _pageBackground = Color(0xFFF8FAFC);

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: _pageBackground,
      appBar: AppBar(
        backgroundColor: _pageBackground,
        foregroundColor: _navy,
        title: const Text(
          'الإشعارات',
          style: TextStyle(fontFamily: 'cairo', fontWeight: FontWeight.bold),
        ),
      ),
      body: uid == null
          ? const _EmptyNotifications(
              message: 'سجّل الدخول لعرض إشعاراتك',
              icon: Icons.notifications_off_outlined,
            )
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .collection('notifications')
                  .orderBy('receivedAt', descending: true)
                  .limit(_limit)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const _EmptyNotifications(
                    message: 'تعذر تحميل الإشعارات',
                    icon: Icons.error_outline_rounded,
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: _primary),
                  );
                }

                final notifications = snapshot.data?.docs ?? [];
                if (notifications.isEmpty) {
                  return const _EmptyNotifications(
                    message: 'لا توجد إشعارات حتى الآن',
                    icon: Icons.notifications_none_rounded,
                  );
                }

                final hasMore = notifications.length >= _limit;

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: notifications.length + (hasMore ? 1 : 0),
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    if (index >= notifications.length) {
                      return Center(
                        child: TextButton.icon(
                          onPressed: () => setState(() => _limit += _pageSize),
                          icon: const Icon(
                            Icons.expand_more_rounded,
                            color: _primary,
                          ),
                          label: const Text(
                            'تحميل إشعارات أقدم',
                            style: TextStyle(
                              fontFamily: 'cairo',
                              color: _primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    }
                    final notification = notifications[index];
                    final data = notification.data();
                    final receivedAt = data['receivedAt'];
                    final date = receivedAt is Timestamp
                        ? DateFormat(
                            'yyyy/MM/dd - HH:mm',
                            'ar',
                          ).format(receivedAt.toDate().toLocal())
                        : '';
                    final isRead = data['read'] == true;

                    final cardShape = RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: isRead
                            ? const Color(0xFFE2E8F0)
                            : _primary.withValues(alpha: 0.25),
                      ),
                    );

                    return Material(
                      color: Colors.white,
                      shape: cardShape,
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        shape: cardShape,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: _primary.withValues(alpha: 0.1),
                          child: const Icon(
                            Icons.notifications_active_outlined,
                            color: _primary,
                          ),
                        ),
                        title: Text(
                          data['title'] as String? ?? 'إشعار جديد',
                          style: const TextStyle(
                            fontFamily: 'cairo',
                            color: _navy,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if ((data['body'] as String? ?? '').isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  data['body'] as String,
                                  style: const TextStyle(
                                    fontFamily: 'cairo',
                                    color: _hint,
                                  ),
                                ),
                              ),
                            if (date.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  date,
                                  style: const TextStyle(
                                    fontFamily: 'cairo',
                                    color: _hint,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        trailing: isRead
                            ? null
                            : const Icon(
                                Icons.circle,
                                size: 10,
                                color: _primary,
                              ),
                        onTap: isRead
                            ? null
                            : () =>
                                  notification.reference.update({'read': true}),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications({required this.message, required this.icon});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: const Color(0xFF94A3B8)),
          const SizedBox(height: 12),
          Text(
            message,
            style: const TextStyle(
              fontFamily: 'cairo',
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}
