import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import '../services/rich_clipboard_service.dart';

/// Floating dropdown context menu displayed when text is selected or when
/// the teardrop cursor handle is tapped in the note editor.
class EditorSelectionDropdown extends StatelessWidget {
  final QuillController controller;
  final QuillRawEditorState rawEditorState;
  final VoidCallback onInsertDivider;

  const EditorSelectionDropdown({
    super.key,
    required this.controller,
    required this.rawEditorState,
    required this.onInsertDivider,
  });

  static const double _screenPadding = 8.0;
  static const double _estimatedHeight = 250.0;

  void _toggleAttribute(Attribute attribute) {
    HapticFeedback.selectionClick();
    final isActive = controller.getSelectionStyle().attributes.containsKey(attribute.key);
    controller.formatSelection(
      isActive ? Attribute.clone(attribute, null) : attribute,
    );
  }

  List<_QuickAction> _buildQuickActions() {
    final isCollapsed = controller.selection.isCollapsed;
    final actions = <_QuickAction>[];

    if (!isCollapsed) {
      actions.add(
        _QuickAction(
          label: 'Potong',
          onTap: () async {
            rawEditorState.hideToolbar();
            await RichClipboardService.cutSelection(controller);
          },
        ),
      );
      actions.add(
        _QuickAction(
          label: 'Salin',
          onTap: () async {
            rawEditorState.hideToolbar();
            await RichClipboardService.copySelection(controller);
          },
        ),
      );
    }

    actions.add(
      _QuickAction(
        label: 'Tempel',
        onTap: () async {
          rawEditorState.hideToolbar();
          await RichClipboardService.paste(controller);
        },
      ),
    );

    actions.add(
      _QuickAction(
        label: 'Pilih Semua',
        onTap: () {
          rawEditorState.selectAll(SelectionChangedCause.toolbar);
        },
      ),
    );

    for (final rawItem in rawEditorState.contextMenuButtonItems) {
      if (rawItem.type != ContextMenuButtonType.cut &&
          rawItem.type != ContextMenuButtonType.copy &&
          rawItem.type != ContextMenuButtonType.paste &&
          rawItem.type != ContextMenuButtonType.selectAll &&
          rawItem.onPressed != null) {
        final label = rawItem.label;
        if (label != null && label.isNotEmpty) {
          actions.add(
            _QuickAction(
              label: label,
              onTap: rawItem.onPressed!,
            ),
          );
        }
      }
    }

    return actions;
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final anchors = rawEditorState.contextMenuAnchors;
    final isCollapsed = controller.selection.isCollapsed;

    final Offset anchorAbove = anchors.primaryAnchor - const Offset(0.0, 8.0);
    // Leave clearance below the caret for the 30px teardrop handle when collapsed.
    final double belowOffset = isCollapsed ? 34.0 : 20.0;
    final Offset anchorBelow =
        (anchors.secondaryAnchor ?? anchors.primaryAnchor) + Offset(0.0, belowOffset);

    final double paddingAbove = mediaQuery.padding.top + _screenPadding;
    final double bottomLimit =
        mediaQuery.size.height - mediaQuery.viewInsets.bottom - mediaQuery.padding.bottom - _screenPadding;
    final double availableAbove = math.max(0.0, anchorAbove.dy - paddingAbove);
    final double availableBelow = math.max(0.0, bottomLimit - anchorBelow.dy);

    final bool fitsAbove =
        availableAbove >= _estimatedHeight || availableAbove > availableBelow;
    final double maxMenuHeight = math.max(
      140.0,
      fitsAbove ? availableAbove : availableBelow,
    );

    final localAdjustment = Offset(_screenPadding, paddingAbove);
    final quickActions = _buildQuickActions();

    return TextFieldTapRegion(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          _screenPadding,
          paddingAbove,
          _screenPadding,
          _screenPadding,
        ),
        child: CustomSingleChildLayout(
          delegate: TextSelectionToolbarLayoutDelegate(
            anchorAbove: anchorAbove - localAdjustment,
            anchorBelow: anchorBelow - localAdjustment,
            fitsAbove: fitsAbove,
          ),
          child: Material(
            key: const Key('editor_selection_dropdown'),
            color: Colors.white,
            elevation: 8,
            shadowColor: const Color(0xFF0F172A).withValues(alpha: 0.16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: 216,
                maxWidth: 256,
                maxHeight: maxMenuHeight,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final action in quickActions)
                            _QuickActionButton(
                              label: action.label,
                              onTap: action.onTap,
                            ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 4),
                      child: Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
                    ),
                    ListenableBuilder(
                      listenable: controller,
                      builder: (context, _) {
                        final attrs = controller.getSelectionStyle().attributes;
                        final isBold = attrs.containsKey(Attribute.bold.key);
                        final isItalic = attrs.containsKey(Attribute.italic.key);
                        final isUnderline = attrs.containsKey(Attribute.underline.key);

                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _DropdownOptionItem(
                              key: const Key('editor_dropdown_bold'),
                              icon: Icons.format_bold_rounded,
                              label: 'Bold',
                              isActive: isBold,
                              onTap: () => _toggleAttribute(Attribute.bold),
                            ),
                            _DropdownOptionItem(
                              key: const Key('editor_dropdown_italic'),
                              icon: Icons.format_italic_rounded,
                              label: 'Italic',
                              isActive: isItalic,
                              onTap: () => _toggleAttribute(Attribute.italic),
                            ),
                            _DropdownOptionItem(
                              key: const Key('editor_dropdown_underline'),
                              icon: Icons.format_underlined_rounded,
                              label: 'Underline',
                              isActive: isUnderline,
                              onTap: () => _toggleAttribute(Attribute.underline),
                            ),
                          ],
                        );
                      },
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 4),
                      child: Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
                    ),
                    _DropdownOptionItem(
                      key: const Key('editor_dropdown_divider'),
                      icon: Icons.horizontal_rule_rounded,
                      label: 'Sisipkan Garis Pemisah',
                      isActive: false,
                      onTap: () {
                        rawEditorState.hideToolbar();
                        onInsertDivider();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickAction {
  final String label;
  final VoidCallback onTap;

  const _QuickAction({required this.label, required this.onTap});
}

class _QuickActionButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickActionButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF334155),
          ),
        ),
      ),
    );
  }
}

class _DropdownOptionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _DropdownOptionItem({
    super.key,
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const activeColor = Color(0xFF4F46E5);
    const defaultColor = Color(0xFF1E293B);

    return Material(
      color: isActive ? const Color(0xFFEEF2FF) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: isActive ? activeColor : const Color(0xFF475569),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    color: isActive ? activeColor : defaultColor,
                  ),
                ),
              ),
              if (isActive)
                const Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: activeColor,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
