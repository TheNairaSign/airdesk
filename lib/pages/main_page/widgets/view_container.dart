import 'package:air_desk/components/qr_scanner.dart';
import 'package:air_desk/pages/main_page/my_desk/widgets/desk_valid_container.dart';
import 'package:air_desk/pages/main_page/widgets/send_button.dart';
import 'package:air_desk/pages/main_page/widgets/status_switch.dart';
import 'package:air_desk/pages/main_page/widgets/view_field.dart';
import 'package:air_desk/providers/receive_file_provider.dart';
import 'package:air_desk/providers/share_provider.dart';
import 'package:air_desk/utils/desk_code.dart';
import 'package:air_desk/utils/global_colours.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../providers/view_provider.dart';

/// The main share/view card. Mirrors the web's ShareViewInput:
/// code field + QR scanner on top, the content box in the middle,
/// the Static/Live toggle at the bottom, and attach/send buttons on the edge.
class ViewContainer extends ConsumerStatefulWidget {
  const ViewContainer({super.key});

  @override
  ConsumerState<ViewContainer> createState() => _ViewContainerState();
}

class _ViewContainerState extends ConsumerState<ViewContainer> with SingleTickerProviderStateMixin {
  final FocusNode _focusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  late final AnimationController _hintPulse;

  @override
  void initState() {
    super.initState();
    final viewNotifier = ref.read(viewProvider.notifier);
    final receiveFile = ref.read(receiveFileProvider);
    final shareController = ref.read(shareControllerProvider);

    viewNotifier.initialText(shareText: shareController.text, viewText: receiveFile.sharedText ?? '');

    _hintPulse = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _hintPulse.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onContentChanged(TextEditingController codeController, String value, {required bool inDeskMode, required bool isEdit}) {
    // Like the web: typing content drops a half-typed view code, unless the
    // code is doing something (sending to a desk or editing a live desk).
    if (value.isNotEmpty && codeController.text.isNotEmpty && !inDeskMode && !isEdit) {
      codeController.clear();
      ref.read(viewProvider.notifier).deskNameListener();
    }
  }

  @override
  Widget build(BuildContext context) {
    final share = ref.watch(shareProvider);
    final view = ref.watch(viewProvider);

    // Watched, not read: both providers are autoDispose, so watching is what
    // keeps their controllers alive while this card uses them.
    final codeController = ref.watch(sendCodeControllerProvider);
    final contentController = ref.watch(shareControllerProvider);

    return ListenableBuilder(
      listenable: Listenable.merge([codeController, contentController]),
      builder: (context, _) => _buildCard(context, share, view, codeController, contentController),
    );
  }

  Widget _buildCard(
    BuildContext context,
    ShareState share,
    ViewState view,
    TextEditingController codeController,
    TextEditingController contentController,
  ) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final inDeskMode = view.changeControllerState;
    final code = codeController.text;
    // A complete view/edit code is about to open, so the content box is paused.
    final isResolvingCode = !code.startsWith('@') && (DeskCode.isViewCode(code) || DeskCode.isEditCode(code));
    final contentDisabled = view.isLoading || share.isLoading || (isResolvingCode && !share.isEdit);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: isDarkMode ? Colors.black.withValues(alpha: 0.3) : const Color(0xFF006CFF).withValues(alpha: 0.08),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
            border: Border.all(
              color: inDeskMode
                  ? const Color(0xFF006CFF).withValues(alpha: 0.35)
                  : isDarkMode
                      ? Colors.white.withValues(alpha: 0.05)
                      : const Color(0xFF006CFF).withValues(alpha: 0.08),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: code field + QR scanner
              Row(
                children: [
                  const Expanded(child: ViewField()),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(MaterialPageRoute(builder: (context) => const QrScanner()));
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isDarkMode ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF5F7FA),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SvgPicture.asset(
                        "assets/svg/qr-scan.svg",
                        width: 25,
                        height: 25,
                        colorFilter: ColorFilter.mode(
                          isDarkMode ? Colors.white70 : const Color(0xFF006CFF),
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // Mode indicator
              if (inDeskMode) ...[
                const SizedBox(height: 12),
                DeskValidContainer(deskName: code),
              ],
              const SizedBox(height: 12),

              // Content box
              GestureDetector(
                onTap: contentDisabled ? null : () => FocusScope.of(context).requestFocus(_focusNode),
                behavior: HitTestBehavior.translucent,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: contentDisabled ? 0.5 : 1,
                  child: SizedBox(
                    height: 300,
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Scrollbar(
                            controller: _scrollController,
                            interactive: true,
                            radius: const Radius.circular(10),
                            child: TextFormField(
                              focusNode: _focusNode,
                              scrollController: _scrollController,
                              controller: contentController,
                              enabled: !contentDisabled,
                              onChanged: (value) => _onContentChanged(codeController, value, inDeskMode: inDeskMode, isEdit: share.isEdit),
                              textDirection: TextDirection.ltr,
                              keyboardType: TextInputType.multiline,
                              scrollPadding: const EdgeInsets.only(bottom: 100),
                              scrollPhysics: const BouncingScrollPhysics(),
                              expands: true,
                              maxLines: null,
                              cursorColor: const Color(0xFF006CFF),
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: GlobalColours(context).textColorForContainer,
                                    height: 1.5,
                                    fontSize: 16,
                                  ),
                              decoration: const InputDecoration(
                                contentPadding: EdgeInsets.all(10),
                                isDense: true,
                                filled: true,
                                fillColor: Colors.transparent,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                disabledBorder: InputBorder.none,
                              ),
                            ),
                          ),
                        ),
                        if (contentController.text.isEmpty)
                          IgnorePointer(
                            child: Center(
                              child: FadeTransition(
                                opacity: Tween<double>(begin: 0.5, end: 1).animate(_hintPulse),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  child: Text(
                                    inDeskMode ? 'Type message to send' : 'Tap to type or attach a file',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 38,
                                      height: 1.1,
                                      fontWeight: FontWeight.w300,
                                      color: isDarkMode ? Colors.white.withValues(alpha: 0.15) : const Color(0xFFD1D5DB),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              // Static/Live toggle (not used when sending to a desk)
              if (!inDeskMode) ...[
                const SizedBox(height: 12),
                const Center(child: StatusSwitch()),
              ],
            ],
          ),
        ),

        // Attach button, bottom-left on the card edge
        Positioned(
          left: 15,
          bottom: -15,
          child: Tooltip(
            message: 'Attach a file',
            child: GestureDetector(
              onTap: share.isLoading ? null : () => ref.read(shareProvider.notifier).pickFiles(),
              child: Container(
                height: 60,
                width: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDarkMode ? const Color(0xFF2A2A2A) : Colors.white,
                  border: Border.all(color: isDarkMode ? Colors.white24 : const Color(0xFFD1D5DB), width: 2),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 8, offset: const Offset(0, 3)),
                  ],
                ),
                child: Icon(Icons.attach_file_rounded, color: isDarkMode ? Colors.white70 : const Color(0xFF4B5563)),
              ),
            ),
          ),
        ),
        const SendButton(),
      ],
    );
  }
}
