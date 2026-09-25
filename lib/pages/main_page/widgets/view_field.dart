import 'dart:async';

import 'package:air_desk/pages/data_page/qr_data_page.dart';
import 'package:air_desk/providers/view_provider.dart';
import 'package:air_desk/services/desk_cache_service.dart';
import 'package:air_desk/utils/loading_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/share_provider.dart';
import '../../../utils/desk_code.dart';

class ViewField extends ConsumerStatefulWidget {
  const ViewField({super.key});

  @override
  ConsumerState<ViewField> createState() => _ViewFieldState();
}

class _ViewFieldState extends ConsumerState<ViewField>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;
  final DeskCacheService _deskCacheService = DeskCacheService();
  late final FocusNode _focusNode;
  Timer? _typingTimer;
  late final AnimationController _cursorController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200));
    _animation = Tween<double>(begin: 1, end: 1.03).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));
    _cursorController = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
    _focusNode = FocusNode()..addListener(() => setState(() {}));
    _syncPulse(ref.read(sendCodeControllerProvider).text);
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _animationController.dispose();
    _cursorController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // Like the web, the field only pulses while it's empty, inviting a code.
  void _syncPulse(String text) {
    if (text.isEmpty) {
      if (!_animationController.isAnimating) {
        _animationController.repeat(reverse: true);
      }
    } else {
      _animationController.stop();
      _animationController.value = 0;
    }
  }

  void _onChanged(String value) {
    _typingTimer?.cancel();
    _syncPulse(value);
    ref.read(viewProvider.notifier).deskNameListener();
    setState(() {});

    // Once typing pauses on a complete view code or CODE-12 edit code, open it.
    if (value.startsWith('@')) return;
    final share = ref.read(shareProvider);
    if (share.isEdit && share.editAdminCode == value) return;
    if (DeskCode.isViewCode(value) || DeskCode.isEditCode(value)) {
      _typingTimer = Timer(const Duration(seconds: 1), _resolveCode);
    }
  }

  void _clear() {
    _typingTimer?.cancel();
    ref.read(sendCodeControllerProvider).clear();
    _onChanged('');
  }

  Future<void> _resolveCode() async {
    _typingTimer?.cancel();
    if (!mounted) return;
    showLoadingDialog(context);
    final result = await ref.read(viewProvider.notifier).submitView();

    if (!mounted) return;
    Navigator.of(context).pop(); // Dismiss loading dialog

    result.fold(
      (failure) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message), backgroundColor: Colors.red),
        );
      },
      (success) {
        if (success is DeskCheckSuccess) {
          final message = success.exists ? "Desk verified!" : "Desk not found";
          final color = success.exists ? Colors.green : Colors.red;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message), backgroundColor: color),
          );
        } else if (success is EditFilesSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text("Edit mode enabled"),
                backgroundColor: Colors.green),
          );
        } else if (success is FetchDeskSuccess) {
          _syncPulse('');
          Navigator.of(context).push(MaterialPageRoute(
            builder: (context) => QrDataPage(
              content: success.data.text,
              files: success.data.images,
              data: success.data.code,
              createdAt: success.data.createdAt ?? DateTime.now(),
            ),
          ));
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sendToDesk = ref.watch(viewProvider).changeControllerState;
    final sendController = ref.watch(sendCodeControllerProvider);
    final focused = _focusNode.hasFocus;

    // Web styles (Tailwind): slate-50 pill with a gray border; teal-400 border
    // and blue-300 ring on focus; blue-50/blue-400 while sending to a desk.
    final Color fill;
    final Color border;
    if (sendToDesk) {
      fill = isDark ? const Color(0xFF172554) : const Color(0xFFEFF6FF);
      border = focused ? const Color(0xFF3B82F6) : const Color(0xFF60A5FA);
    } else {
      fill = isDark ? const Color(0xFF1F2937) : const Color(0xFFF8FAFC);
      border = focused ? const Color(0xFF2DD4BF) : (isDark ? const Color(0xFF374151) : const Color(0xFFE5E7EB));
    }
    final ring = sendToDesk ? const Color(0xFF3B82F6) : const Color(0xFF93C5FD);
    final textColor = isDark ? const Color(0xFFE5E7EB) : const Color(0xFF374151);
    const caretColor = Color(0xFF0353FF);

    return ScaleTransition(
      scale: _animation,
      child: RawAutocomplete<String>(
        textEditingController: sendController,
        focusNode: _focusNode,
        optionsBuilder: (TextEditingValue textEditingValue) async {
          if (textEditingValue.text.startsWith('@')) {
            final cachedCodes = await _deskCacheService.getCachedDeskCodes();
            return cachedCodes.where((code) => code
                .toLowerCase()
                .contains(textEditingValue.text.toLowerCase()));
          }
          return const Iterable<String>.empty();
        },
        onSelected: (String selection) {
          sendController.text = selection;
          _onChanged(selection);
        },
        fieldViewBuilder: (BuildContext context,
            TextEditingController fieldTextEditingController,
            FocusNode fieldFocusNode,
            VoidCallback onFieldSubmitted) {
          final isEmpty = fieldTextEditingController.text.isEmpty;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 38,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: border),
              boxShadow: [
                if (focused) BoxShadow(color: ring.withValues(alpha: 0.7), spreadRadius: 2),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                TextFormField(
                  controller: fieldTextEditingController,
                  focusNode: fieldFocusNode,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9\-@/]')),
                    const _CodeCaseFormatter(),
                    LengthLimitingTextInputFormatter(50),
                  ],
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: _onChanged,
                  cursorColor: caretColor,
                  textAlign: TextAlign.center,
                  textAlignVertical: TextAlignVertical.center,
                  style: TextStyle(fontSize: 12, color: textColor),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 36, vertical: 12),
                    hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
                    hintText: sendToDesk ? 'Enter @username to send' : 'Enter code to view, or CODE-12 to edit',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                  onFieldSubmitted: (_) => _resolveCode(),
                ),
                // The web's "dancing cursor" that invites a code while the field is empty.
                if (isEmpty && !focused)
                  Positioned(
                    left: 24,
                    child: IgnorePointer(child: _DancingCursor(animation: _cursorController, color: caretColor)),
                  ),
                if (!isEmpty)
                  Positioned(
                    right: 4,
                    child: IconButton(
                      icon: const Icon(Icons.close_rounded, size: 16),
                      color: const Color(0xFF9CA3AF),
                      tooltip: 'Clear code',
                      visualDensity: VisualDensity.compact,
                      onPressed: _clear,
                    ),
                  ),
              ],
            ),
          );
        },
        optionsViewBuilder: (BuildContext context,
            AutocompleteOnSelected<String> onSelected,
            Iterable<String> options) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 0,
              color: Colors.transparent,
              child: Container(
                constraints:
                    const BoxConstraints(maxHeight: 200, minHeight: 50),
                margin: const EdgeInsets.only(top: 10),
                width: MediaQuery.of(context).size.width *
                    0.7, // Adjust width as needed since it's an overlay
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xff1e1e1e) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: isDark
                          ? Colors.black.withOpacity(0.3)
                          : Colors.black.withOpacity(0.1),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withOpacity(0.05)
                        : Colors.grey.withOpacity(0.1),
                    width: 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: options.length,
                    itemBuilder: (BuildContext context, int index) {
                      final String option = options.elementAt(index);
                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => onSelected(option),
                          hoverColor: isDark
                              ? Colors.white.withOpacity(0.05)
                              : Colors.grey.withOpacity(0.05),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            child: Text(
                              option,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color:
                                        isDark ? Colors.white : Colors.black87,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Uppercases desk codes as they're typed; `@desk` names keep their case.
class _CodeCaseFormatter extends TextInputFormatter {
  const _CodeCaseFormatter();

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.startsWith('@')) return newValue;
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}

/// Mirrors the web's `dancingCursor` keyframes: a blue caret that fades,
/// scales and tilts on a 2s loop.
class _DancingCursor extends AnimatedWidget {
  const _DancingCursor({required Animation<double> animation, required this.color}) : super(listenable: animation);

  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = (listenable as Animation<double>).value;
    const scales = [1.0, 1.1, 0.95, 1.05, 1.0];
    const opacities = [1.0, 0.7, 1.0, 0.7, 1.0];
    const angles = [0.0, 2.0, 0.0, -2.0, 0.0];
    final i = (t * 4).floor().clamp(0, 3);
    final f = Curves.easeInOut.transform(t * 4 - i);
    double lerp(List<double> v) => v[i] + (v[i + 1] - v[i]) * f;

    return Opacity(
      opacity: lerp(opacities),
      child: Transform.rotate(
        angle: lerp(angles) * 3.1415926 / 180,
        child: Transform.scale(
          scale: lerp(scales),
          child: Container(width: 2, height: 20, color: color),
        ),
      ),
    );
  }
}
