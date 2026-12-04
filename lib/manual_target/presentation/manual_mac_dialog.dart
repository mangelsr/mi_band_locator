// GetX 4.7.3 binds MaterialApp/Theme via flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../localization/translation_keys.dart';
import '../domain/mac_address_validator.dart';

typedef ManualMacSubmit = void Function(String mac, String label);

Future<void> showManualMacDialog({
  required BuildContext context,
  required ManualMacSubmit onSubmit,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => _ManualMacDialog(onSubmit: onSubmit),
  );
}

class _ManualMacDialog extends StatefulWidget {
  final ManualMacSubmit onSubmit;

  const _ManualMacDialog({required this.onSubmit});

  @override
  State<_ManualMacDialog> createState() => _ManualMacDialogState();
}

class _ManualMacDialogState extends State<_ManualMacDialog> {
  late final TextEditingController _macController;
  late final TextEditingController _nameController;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _macController = TextEditingController();
    _nameController = TextEditingController(
      text: TranslationKeys.manualBandDefaultLabel.tr,
    );
  }

  @override
  void dispose() {
    _macController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF0E1B28),
      title: Text(TranslationKeys.dialogMacTitle.tr),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              TranslationKeys.dialogMacHelper.tr,
              style: TextStyle(
                fontSize: 12.5,
                color: Colors.white.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _macController,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: TranslationKeys.dialogMacFieldLabel.tr,
                hintText: 'C4:7C:8D:1A:2B:3C',
                errorText: _errorText,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: TranslationKeys.dialogMacAliasLabel.tr,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(TranslationKeys.actionCancel.tr),
        ),
        FilledButton(
          onPressed: () {
            final normalized = MacAddressValidator.normalize(
              _macController.text,
            );
            if (normalized == null) {
              setState(() {
                _errorText = TranslationKeys.dialogMacError.tr;
              });
              return;
            }
            widget.onSubmit(normalized, _nameController.text);
            Navigator.of(context).pop();
          },
          child: Text(TranslationKeys.actionLockRadar.tr),
        ),
      ],
    );
  }
}
