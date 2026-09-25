import 'dart:io';

import 'package:air_desk/utils/success_dialog.dart';
import 'package:air_desk/api/api_config.dart';
import 'package:air_desk/utils/desk_code.dart';
import 'package:air_desk/pages/data_page/qr_data_page.dart';
import 'package:air_desk/constants.dart';
import 'package:air_desk/pages/qr_display_page.dart';
import 'package:air_desk/providers/my_desk_provider.dart';
import 'package:air_desk/providers/share_provider.dart';
import 'package:air_desk/providers/view_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

class SendButton extends ConsumerWidget {
  const SendButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final share = ref.watch(shareProvider);

    final viewText = ref.read(sendCodeControllerProvider).text;
    final shareController = ref.read(shareControllerProvider);

    final sendToDesk = ref.watch(viewProvider).changeControllerState;



    final deskExists = ref.watch(deskNotifierProvider).deskExists;
    final color = sendToDesk ? deskExists == true? primaryBlue : Colors.red : (share.isEdit ? const Color(0xff069383) : primaryBlue);


    return Positioned(
      right: 15,
      bottom: -15,
      child: GestureDetector(
    onTap: share.isLoading ? null : () async {
      FocusScope.of(context).unfocus();
      debugPrint("Sending Data");
      if(shareController.text.isNotEmpty
          || share.files.isNotEmpty
          || share.editFiles.isNotEmpty
          || (shareController.text.isEmpty && DeskCode.isViewCode(viewText))
      ) {
        // Captured before submitting, which clears the composer.
        final sentContent = shareController.text;
        final sentFileNames = share.files.map((f) => f.path.split(Platform.pathSeparator).last).toList();
        final result = await ref.read(shareProvider.notifier).submit();
        if (!context.mounted) return;
        
        result.fold(
          (failure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(failure.message), backgroundColor: Colors.red),
            );
          },
          (success) {
            if (success is FetchDataSuccess) {
              Navigator.of(context).push(MaterialPageRoute(
                builder: (context) => QrDataPage(
                  content: success.data.text,
                  files: success.data.images,
                  data: success.data.code,
                  createdAt: success.data.createdAt ?? DateTime.now(),
                ),
              ));
            } else if (success is PostDataSuccess) {
              final data = success.data['data'];
              final generatedCode = data['code'];
              final qrData = ApiConfig.viewUrl(generatedCode);
              Navigator.of(context).push(MaterialPageRoute(
                builder: (context) => QRDisplayPage(
                  data: qrData,
                  code: generatedCode,
                  editCode: data['editCode'],
                ),
              ));
            } else if (success is DeskSubmitSuccess) {
              showSuccessDialog(
                context,
                deskName: viewText,
                fileNames: sentFileNames,
                content: sentContent,
                onPop: () {
                  Navigator.of(context).pop();
                  ref.read(sendCodeControllerProvider).clear();
                  ref.read(viewProvider.notifier).deskNameListener();
                },
              );
            } else if (success is UpdateEditSuccess) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Changes saved successfully!"), backgroundColor: Colors.green),
              );
            }
          },
        );
      }
    },
    child: Container(
      height: 60,
      width: 60,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6)),
        ],
      ),
      child: share.isLoading
          ? const CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white, backgroundColor: Colors.white30)
          : SvgPicture.asset("assets/svg/paper-plane.svg"),
    ),
      )
    );
  }
}