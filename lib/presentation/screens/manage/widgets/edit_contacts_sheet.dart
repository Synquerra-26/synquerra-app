import 'package:flutter/material.dart';

import '../../../themes/app_text_styles.dart';
import '../../../themes/app_tokens.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_overlays.dart';

enum ContactField { both, primary, secondary }

Future<void> showEditContactsSheet(
  BuildContext context, {
  required String primary,
  required String secondary,
  required void Function(String primary, String secondary) onSave,
  ContactField field = ContactField.both,
}) => showAppBottomSheet(
  context,
  builder: (_) => EditContactsSheet(
    primary: primary,
    secondary: secondary,
    onSave: onSave,
    field: field,
  ),
);

class EditContactsSheet extends StatefulWidget {
  final String primary;
  final String secondary;
  final void Function(String primary, String secondary) onSave;
  final ContactField field;

  const EditContactsSheet({
    super.key,
    required this.primary,
    required this.secondary,
    required this.onSave,
    this.field = ContactField.both,
  });

  @override
  State<EditContactsSheet> createState() => _EditContactsSheetState();
}

class _EditContactsSheetState extends State<EditContactsSheet> {
  late final _primary = TextEditingController(text: widget.primary);
  late final _secondary = TextEditingController(text: widget.secondary);
  String? _primaryError;

  @override
  void initState() {
    super.initState();
    _primary.addListener(() => setState(() => _primaryError = null));
    _secondary.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _primary.dispose();
    _secondary.dispose();
    super.dispose();
  }

  bool get _hasPrimary => _primary.text.trim().isNotEmpty;
  bool get _hasSecondary => _secondary.text.trim().isNotEmpty;

  void _save() {
    final p = _primary.text.trim();
    final s = _secondary.text.trim();

    switch (widget.field) {
      case ContactField.primary:
        if (p.isEmpty) {
          AppSnackBar.error(context, 'Enter a primary number.');
          return;
        }
        Navigator.pop(context);
        widget.onSave(p, widget.secondary);
      case ContactField.secondary:
        if (s.isEmpty) {
          AppSnackBar.error(context, 'Enter a secondary number.');
          return;
        }
        Navigator.pop(context);
        widget.onSave(widget.primary, s);
      case ContactField.both:
        if (!_hasPrimary && _hasSecondary) {
          const msg =
              "Primary number can't be empty while a secondary number exists.";
          setState(() => _primaryError = msg);
          AppSnackBar.error(context, msg);
          return;
        }
        Navigator.pop(context);
        widget.onSave(p, s);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBoth = widget.field == ContactField.both;
    final showPrimary = widget.field != ContactField.secondary;
    final showSecondary =
        widget.field == ContactField.secondary ||
        (isBoth && (_hasPrimary || _hasSecondary));

    final title = switch (widget.field) {
      ContactField.both => 'Edit emergency contacts',
      ContactField.primary => 'Add primary number',
      ContactField.secondary => 'Add secondary number',
    };

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTextStyles.titleWithColor(context)),
            // if (isBoth)
            //   Text(
            //     'Primary is called first. Secondary is the backup.',
            //     style: AppTextStyles.metaWithColor(context),
            //   ),
            // const SizedBox(height: AppSpacing.lg),
            if (showPrimary)
              TextField(
                controller: _primary,
                autofocus: widget.field == ContactField.primary,
                keyboardType: TextInputType.phone,
                textInputAction: showSecondary
                    ? TextInputAction.next
                    : TextInputAction.done,
                onSubmitted: (_) {
                  if (!showSecondary) _save();
                },
                decoration: InputDecoration(
                  labelText: 'Primary number',
                  errorText: _primaryError,
                  prefixIcon: const Icon(Icons.phone_in_talk_rounded),
                ),
              ),
            if (showPrimary && showSecondary)
              const SizedBox(height: AppSpacing.md),
            if (showSecondary)
              TextField(
                controller: _secondary,
                autofocus: widget.field == ContactField.secondary,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                decoration: const InputDecoration(
                  labelText: 'Secondary number',
                  prefixIcon: Icon(Icons.phone_rounded),
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: isBoth ? 'Save contacts' : 'Save number',
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
