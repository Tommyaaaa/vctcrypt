/// VCTCrypt - File Selection Card
/// Displays file state, handles tap + drag-and-drop on desktop

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../platform/vfs.dart';
import 'expressive.dart';

class FileSelectionCard extends StatefulWidget {
  final String? filePath;

  /// v1.3.0: when non-null, the card shows "selected" state with this
  /// label instead of a single file name (batch mode).
  final String? multiLabel;
  final String hint;
  final IconData icon;
  final VoidCallback onTap;
  final ValueChanged<String> onFileDropped;

  /// v3.0.2 (AG-01): called with an error code when a dropped file could not
  /// be imported (too large or memory full); previously this failed silently.
  final ValueChanged<String>? onFileRejected;

  const FileSelectionCard({
    super.key,
    this.filePath,
    this.multiLabel,
    required this.hint,
    this.icon = Icons.upload_file,
    required this.onTap,
    required this.onFileDropped,
    this.onFileRejected,
  });

  @override
  State<FileSelectionCard> createState() => _FileSelectionCardState();
}

class _FileSelectionCardState extends State<FileSelectionCard> {
  bool _isDragging = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasFile = widget.filePath != null && widget.filePath!.isNotEmpty;
    final isMulti = widget.multiLabel != null;
    final selected = hasFile || isMulti;
    final fileName = hasFile ? p.basename(widget.filePath!) : null;

    Color bgColor;
    if (_isDragging) {
      bgColor = theme.colorScheme.primaryContainer;
    } else if (selected) {
      bgColor = theme.colorScheme.secondaryContainer;
    } else {
      bgColor = theme.colorScheme.surfaceContainerHighest;
    }

    return DropTarget(
      onDragEntered: (_) => setState(() => _isDragging = true),
      onDragExited: (_) => setState(() => _isDragging = false),
      onDragDone: (details) {
        // v3.0.1 (AF-18): dropping several files used to silently ignore all
        // but the first one. Import them in order and hand each to the screen.
        final dropped = List.of(details.files);
        setState(() => _isDragging = false);
        () async {
          for (final file in dropped) {
            final path = await importDroppedFile(file.path, file.name);
            if (!mounted) return;
            if (path != null) {
              widget.onFileDropped(path);
            } else {
              widget.onFileRejected
                  ?.call(takeStoreRejectCode() ?? 'FILE_TOO_LARGE');
            }
          }
        }();
      },
      child: ExpressiveScale(
        active: _isDragging,
        child: Material(
          color: bgColor,
          borderRadius: BorderRadius.circular(expressiveRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(expressiveRadius),
            child: AnimatedContainer(
              duration: expressiveFast,
              curve: expressiveDecelerate,
              constraints: const BoxConstraints(minHeight: 136),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(expressiveRadius),
                border: _isDragging
                    ? Border.all(
                        color: theme.colorScheme.primary,
                        width: 2,
                      )
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    selected ? Icons.check_circle_rounded : widget.icon,
                    size: 48,
                    color: selected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 12),
                  if (hasFile) ...[
                    Text(
                      fileName!,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.filePath!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ] else if (isMulti) ...[
                    Text(
                      widget.multiLabel!,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ] else ...[
                    Text(
                      widget.hint,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
