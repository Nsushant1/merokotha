import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrokotha/core/constants/app_colors.dart';
import 'package:hamrokotha/features/chat/data/chat_model.dart';
import 'package:hamrokotha/shared/widgets/mk_widgets.dart';

class ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  final ChatModel? chat;
  final String myUid;

  const ChatAppBar({super.key, required this.chat, required this.myUid});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      leadingWidth: 56,
      leading: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Material(
          color: AppColors.backgroundSecondary,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => context.pop(),
            child: const SizedBox(
              width: 38,
              height: 38,
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 17,
                color: AppColors.grey800,
              ),
            ),
          ),
        ),
      ),
      title: chat == null
          ? const SizedBox.shrink()
          : Row(
              children: [
                UserAvatar(
                  name: chat!.otherName(myUid),
                  photoUrl: chat!.otherPhoto(myUid),
                  size: 38,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        chat!.otherName(myUid),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.grey900,
                        ),
                      ),
                      Text(
                        chat!.listingTitle,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.grey600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: AppColors.border),
      ),
    );
  }
}
