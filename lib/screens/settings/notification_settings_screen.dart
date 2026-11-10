import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seba/features/notifications/class_reminder_notification_service.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  static const _primary = Color(0xFF4F46E5);
  static const _navy = Color(0xFF0F172A);
  static const _hint = Color(0xFF64748B);

  final _service = ClassReminderNotificationService.instance;
  bool _loading = true;
  bool _saving = false;
  bool _enabled = true;
  bool _permissionGranted = false;
  int _reminderMinutes =
      ClassReminderNotificationService.defaultReminderMinutes;
  String _notificationSound = 'default';
  String _notificationSoundTitle = 'نغمة الجهاز الافتراضية';
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      await _service.start();
      if (!mounted) return;
      setState(() {
        _enabled = _service.enabled;
        _reminderMinutes = _service.reminderMinutes;
        _notificationSound = _service.notificationSound;
        _notificationSoundTitle = _service.notificationSoundTitle;
        _permissionGranted = _service.permissionGranted;
        _loading = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر تحميل إعدادات الإشعارات: $error';
        _loading = false;
      });
    }
  }

  Future<void> _saveSettings({
    required bool enabled,
    required int reminderMinutes,
    required String notificationSound,
    String? notificationSoundTitle,
  }) async {
    setState(() => _saving = true);
    try {
      final permissionGranted = await _service.updatePreferences(
        enabled: enabled,
        reminderMinutes: reminderMinutes,
        notificationSound: notificationSound,
        notificationSoundTitle: notificationSoundTitle,
      );
      if (!mounted) return;
      setState(() {
        _enabled = enabled;
        _reminderMinutes = reminderMinutes;
        _notificationSound = notificationSound;
        _notificationSoundTitle = _service.notificationSoundTitle;
        _permissionGranted = permissionGranted;
        _saving = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر حفظ إعدادات الإشعارات: $error';
        _saving = false;
      });
    }
  }

  Future<void> _requestPermission() async {
    setState(() => _saving = true);
    try {
      final permissionGranted = await _service.requestPermission();
      if (!mounted) return;
      setState(() {
        _permissionGranted = permissionGranted;
        _saving = false;
      });
      if (permissionGranted) {
        await _saveSettings(
          enabled: _enabled,
          reminderMinutes: _reminderMinutes,
          notificationSound: _notificationSound,
        );
      }
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر طلب إذن الإشعارات: $error';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFC),
        foregroundColor: _navy,
        title: const Text(
          'إعدادات الإشعارات',
          style: TextStyle(fontFamily: 'cairo', fontWeight: FontWeight.bold),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _primary))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_error != null) ...[
                  _MessageCard(
                    message: _error!,
                    color: const Color(0xFFFEF2F2),
                    icon: Icons.error_outline_rounded,
                  ),
                  const SizedBox(height: 12),
                ],
                if (!_permissionGranted) ...[
                  _MessageCard(
                    message:
                        'إذن إشعارات الجهاز غير مفعّل. اسمح للتطبيق بإرسال التنبيهات حتى تصلك تذكيرات الحصص.',
                    color: const Color(0xFFFFF7ED),
                    icon: Icons.notifications_off_outlined,
                    action: TextButton(
                      onPressed: _saving ? null : _requestPermission,
                      child: const Text(
                        'طلب الإذن',
                        style: TextStyle(
                          fontFamily: 'cairo',
                          color: _primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    value: _enabled,
                    activeThumbColor: _primary,
                    onChanged: _saving
                        ? null
                        : (value) => _saveSettings(
                            enabled: value,
                            reminderMinutes: _reminderMinutes,
                            notificationSound: _notificationSound,
                          ),
                    title: const Text(
                      'تذكير بمواعيد المجموعات',
                      style: TextStyle(
                        fontFamily: 'cairo',
                        fontWeight: FontWeight.bold,
                        color: _navy,
                      ),
                    ),
                    subtitle: const Text(
                      'إشعار على الجهاز قبل بداية كل حصة',
                      style: TextStyle(
                        fontFamily: 'cairo',
                        color: _hint,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'وقت التذكير قبل الحصة',
                        style: TextStyle(
                          fontFamily: 'cairo',
                          fontWeight: FontWeight.bold,
                          color: _navy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'سيتم تطبيق الوقت على كل مواعيد المجموعات.',
                        style: TextStyle(
                          fontFamily: 'cairo',
                          color: _hint,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: _reminderMinutes,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                        items: ClassReminderNotificationService.reminderOptions
                            .map(
                              (minutes) => DropdownMenuItem(
                                value: minutes,
                                child: Text(
                                  '$minutes دقيقة',
                                  style: const TextStyle(fontFamily: 'cairo'),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: !_enabled || _saving
                            ? null
                            : (minutes) {
                                if (minutes == null) return;
                                _saveSettings(
                                  enabled: _enabled,
                                  reminderMinutes: minutes,
                                  notificationSound: _notificationSound,
                                );
                              },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'نغمة الإشعار',
                        style: TextStyle(
                          fontFamily: 'cairo',
                          fontWeight: FontWeight.bold,
                          color: _navy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _service.supportsDeviceSounds
                            ? 'اختر من نغمات الإشعارات الموجودة على جهازك.'
                            : 'اختر نغمة الجهاز الافتراضية أو أوقف الصوت.',
                        style: TextStyle(
                          fontFamily: 'cairo',
                          color: _hint,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _notificationSound,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                        items: [
                          ...ClassReminderNotificationService
                              .soundOptions
                              .entries
                              .map(
                                (option) => DropdownMenuItem(
                                  value: option.key,
                                  child: Text(
                                    option.value,
                                    style: const TextStyle(fontFamily: 'cairo'),
                                  ),
                                ),
                              ),
                          if (_notificationSound.startsWith('content://'))
                            DropdownMenuItem(
                              value: _notificationSound,
                              child: Text(
                                _notificationSoundTitle,
                                style: const TextStyle(fontFamily: 'cairo'),
                              ),
                            ),
                        ],
                        onChanged: _saving
                            ? null
                            : (sound) {
                                if (sound == null) return;
                                _saveSettings(
                                  enabled: _enabled,
                                  reminderMinutes: _reminderMinutes,
                                  notificationSound: sound,
                                );
                              },
                      ),
                      if (_service.supportsDeviceSounds) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _saving ? null : _pickDeviceSound,
                            icon: const Icon(Icons.music_note_rounded),
                            label: const Text(
                              'اختيار نغمة من الجهاز',
                              style: TextStyle(fontFamily: 'cairo'),
                            ),
                          ),
                        ),
                        if (_notificationSound.startsWith('content://')) ...[
                          const SizedBox(height: 8),
                          Text(
                            'النغمة المختارة: $_notificationSoundTitle',
                            style: const TextStyle(
                              fontFamily: 'cairo',
                              color: _primary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
                if (_saving) ...[
                  const SizedBox(height: 20),
                  const Center(
                    child: CircularProgressIndicator(color: _primary),
                  ),
                ],
              ],
            ),
    );
  }

  Future<void> _pickDeviceSound() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final selectedSound = await _service.pickDeviceSound();
      if (!mounted) return;
      if (selectedSound == null) {
        setState(() => _saving = false);
        return;
      }

      await _saveSettings(
        enabled: _enabled,
        reminderMinutes: _reminderMinutes,
        notificationSound: selectedSound['sound']!,
        notificationSoundTitle: selectedSound['title'],
      );
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر فتح نغمات الجهاز: ${error.message}';
        _saving = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر اختيار نغمة الإشعار: $error';
        _saving = false;
      });
    }
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.message,
    required this.color,
    required this.icon,
    this.action,
  });

  final String message;
  final Color color;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFB45309)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: 'cairo',
                color: Color(0xFF334155),
                fontSize: 12,
              ),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
