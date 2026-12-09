import 'package:flutter/material.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/app/theme/app_tokens.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/watchlist_name_validator.dart';

/// Prompts the user to enter or edit a validated watchlist name.
Future<String?> showWatchlistNameDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required List<Watchlist> existingLists,
  String initialValue = '',
  String? editingListId,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _WatchlistNameDialog(
      title: title,
      confirmLabel: confirmLabel,
      existingLists: existingLists,
      initialValue: initialValue,
      editingListId: editingListId,
    ),
  );
}

/// Prompts for confirmation before deleting [listName].
Future<bool> showDeleteWatchlistDialog(
  BuildContext context, {
  required String listName,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      final colors = context.terminalColors;
      final textTheme = context.appTextTheme;
      return AlertDialog(
        backgroundColor: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: colors.divider, width: 1),
        ),
        title: Text('Delete "$listName"?', style: textTheme.titleMedium),
        content: Text(
          'Stocks in this list will no longer appear here.',
          style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: TextButton.styleFrom(
              minimumSize: const Size(AppSpacing.tapTarget, AppSpacing.tapTarget),
              foregroundColor: colors.textSecondary,
            ),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              minimumSize: const Size(AppSpacing.tapTarget, AppSpacing.tapTarget),
              foregroundColor: colors.loss,
            ),
            child: const Text('Delete'),
          ),
        ],
      );
    },
  );
  return result ?? false;
}

class _WatchlistNameDialog extends StatefulWidget {
  const _WatchlistNameDialog({
    required this.title,
    required this.confirmLabel,
    required this.existingLists,
    required this.initialValue,
    required this.editingListId,
  });

  final String title;
  final String confirmLabel;
  final List<Watchlist> existingLists;
  final String initialValue;
  final String? editingListId;

  @override
  State<_WatchlistNameDialog> createState() => _WatchlistNameDialogState();
}

class _WatchlistNameDialogState extends State<_WatchlistNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );
  String? _errorText;
  bool _dirty = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _validate(String raw) {
    return WatchlistNameValidator.validate(
      rawName: raw,
      existingLists: widget.existingLists,
      editingListId: widget.editingListId,
    );
  }

  void _onChanged(String value) {
    setState(() {
      _dirty = true;
      _errorText = _validate(value);
    });
  }

  void _onSubmit() {
    final error = _validate(_controller.text);
    if (error != null) {
      setState(() {
        _dirty = true;
        _errorText = error;
      });
      return;
    }
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;
    final validationError = _validate(_controller.text);
    final displayedError = _dirty ? _errorText : null;
    final borderColor = displayedError != null ? colors.loss : colors.divider;

    return AlertDialog(
      backgroundColor: colors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: colors.divider, width: 1),
      ),
      title: Text(widget.title, style: textTheme.titleMedium),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            onChanged: _onChanged,
            onSubmitted: (_) => _onSubmit(),
            style: textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: 'Watchlist name',
              hintStyle: textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
              ),
              filled: true,
              fillColor: colors.surfaceElevated,
              constraints: const BoxConstraints(minHeight: AppSpacing.tapTarget),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: BorderSide(color: borderColor, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: BorderSide(
                  color: displayedError != null ? colors.loss : colors.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
          if (displayedError != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              displayedError,
              style: textTheme.labelSmall?.copyWith(color: colors.loss),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            minimumSize: const Size(AppSpacing.tapTarget, AppSpacing.tapTarget),
            foregroundColor: colors.textSecondary,
          ),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: validationError == null ? _onSubmit : null,
          style: TextButton.styleFrom(
            minimumSize: const Size(AppSpacing.tapTarget, AppSpacing.tapTarget),
            foregroundColor: colors.primary,
          ),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
