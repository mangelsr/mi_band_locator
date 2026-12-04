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
}) async {
  final macController = TextEditingController();
  final nameController = TextEditingController(
    text: TranslationKeys.manualBandDefaultLabel.tr,
  );
  String? errorText;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: const Color(0xFF0E1B28),
            title: Text(TranslationKeys.dialogMacTitle.tr),
            content: Column(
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
                  controller: macController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: TranslationKeys.dialogMacFieldLabel.tr,
                    hintText: 'C4:7C:8D:1A:2B:3C',
                    errorText: errorText,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: TranslationKeys.dialogMacAliasLabel.tr,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(TranslationKeys.actionCancel.tr),
              ),
              FilledButton(
                onPressed: () {
                  final normalized = MacAddressValidator.normalize(
                    macController.text,
                  );
                  if (normalized == null) {
                    setDialogState(() {
                      errorText = TranslationKeys.dialogMacError.tr;
                    });
                    return;
                  }
                  onSubmit(normalized, nameController.text);
                  Navigator.of(dialogContext).pop();
                },
                child: Text(TranslationKeys.actionLockRadar.tr),
              ),
            ],
          );
        },
      );
    },
  );

  macController.dispose();
  nameController.dispose();
}
