import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hamrokotha/core/constants/app_colors.dart';
import 'package:hamrokotha/core/constants/app_sizes.dart';

/// Search input matching design.jpeg: white 14px-radius card, hairline
/// border, soft blue shadow, dark search icon, grey-blue hint.
///
/// Read-only pill that navigates (e.g. home search bar pushes the search
/// screen); the editable search input lives on the search screen itself.
///
/// Keyboard support: focusable via Tab, activatable via Enter/Space, with
/// a visible focus ring. No Material ancestor is required.
class MkSearchField extends StatefulWidget {
  final String hint;
  final VoidCallback? onTap;
  final Widget? suffix;

  const MkSearchField.readOnly({
    super.key,
    required this.hint,
    required this.onTap,
    this.suffix,
  });

  @override
  State<MkSearchField> createState() => _MkSearchFieldState();
}

class _MkSearchFieldState extends State<MkSearchField> {
  late final FocusNode _focusNode;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(debugLabel: 'MkSearchField');
    _focusNode.addListener(() {
      if (mounted) setState(() => _focused = _focusNode.hasFocus);
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.space)) {
      widget.onTap?.call();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final decoration = BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      border: Border.all(
        color: _focused ? AppColors.primary : AppColors.border,
        width: _focused ? 1.6 : 1.2,
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D063B7A),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    );

    const prefix = Icon(
      Icons.search_rounded,
      size: 21,
      color: AppColors.textPrimary,
      semanticLabel: 'Search',
    );

    return Semantics(
      button: true,
      label: widget.hint,
      hint: 'Opens search',
      focused: _focused,
      child: Focus(
        focusNode: _focusNode,
        onKeyEvent: _onKey,
        child: GestureDetector(
          onTap: widget.onTap,
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          child: Container(
            height: 54,
            padding: const EdgeInsets.fromLTRB(16, 0, 7, 0),
            decoration: decoration,
            child: Row(
              children: [
                prefix,
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textTertiary,
                      fontSize: 14,
                    ),
                  ),
                ),
                ?widget.suffix,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Red gradient circular filter button inside search (design.jpeg).
class MkSearchSuffixButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const MkSearchSuffixButton({
    super.key,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open filters',
      child: Tooltip(
        message: 'Open filters',
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          child: Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              gradient: AppColors.brandGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x330757B8),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, size: 20, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
