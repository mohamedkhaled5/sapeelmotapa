import 'package:flutter/material.dart';

/// نافذة إضافة ابن بكود الطالب.
///
/// الـ TextEditingController بيتعمل ويتقفل جوه النافذة نفسها. السبب إن
/// `showDialog` بترجع فورًا بعد ما النافذة تتقفل، بينما حركة الخروج لسه
/// شغالة والـ TextField لسه بيتبني، فلو الشاشة اللي فتحت النافذة هي اللي
/// تقفل الـ controller بيبقى استُخدم بعد ما اتقفل:
/// "A TextEditingController was used after being disposed".
class AddChildByCodeDialog extends StatefulWidget {
  const AddChildByCodeDialog({super.key});

  @override
  State<AddChildByCodeDialog> createState() => _AddChildByCodeDialogState();
}

class _AddChildByCodeDialogState extends State<AddChildByCodeDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_controller.text);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text(
        'إضافة ابن بكود الطالب',
        style: TextStyle(fontFamily: 'cairo', fontWeight: FontWeight.bold),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: const InputDecoration(
          hintText: 'كود الطالب',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء', style: TextStyle(fontFamily: 'cairo')),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('إضافة', style: TextStyle(fontFamily: 'cairo')),
        ),
      ],
    );
  }
}
