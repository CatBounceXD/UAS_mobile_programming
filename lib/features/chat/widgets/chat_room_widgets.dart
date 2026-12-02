import 'package:material_ui/material_ui.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/core/widgets/profile_photo_widget.dart';
import 'package:uas/features/chat/models/message_model.dart';

class ChatRoomAppBarTitle extends StatelessWidget {
  final String partnerName;
  final List<String> partnerPhotos;
  final bool isVerified;
  final VoidCallback onTapProfile;

  const ChatRoomAppBarTitle({
    required this.partnerName,
    required this.partnerPhotos,
    required this.isVerified,
    required this.onTapProfile,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTapProfile,
      child: Row(
        children: [
          ProfileAvatarWidget(
            photos: partnerPhotos,
            fallbackName: partnerName,
            radius: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        partnerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkText,
                        ),
                      ),
                    ),
                    if (isVerified) ...[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.verified,
                        size: 16,
                        color: AppColors.primaryPink,
                      ),
                    ],
                  ],
                ),
                const Text(
                  'Ketuk untuk lihat profil',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ChatMessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;

  const ChatMessageBubble({
    required this.message,
    required this.isMe,
    super.key,
  });

  String _formatClock(DateTime? dt) {
    if (dt == null) return '';
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _previewImage(BuildContext context, String base64Photo) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: Stack(
            alignment: Alignment.topRight,
            children: [
              ProfilePhotoWidget(
                photos: [base64Photo],
                fallbackName: 'Foto',
                width: double.infinity,
                height: 420,
                fit: BoxFit.contain,
                borderRadius: BorderRadius.circular(18),
              ),
              IconButton(
                onPressed: () => Navigator.of(ctx).pop(),
                icon: const Icon(Icons.close, color: Colors.white),
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final clock = _formatClock(message.createdAt);

    if (message.type == 'sticker') {
      return Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: isMe
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Text(
                message.text,
                style: const TextStyle(fontSize: 52),
              ),
              if (clock.isNotEmpty)
                Text(
                  clock,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.mutedText,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    if (message.type == 'image' &&
        message.imageBase64 != null &&
        message.imageBase64!.isNotEmpty) {
      return Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            crossAxisAlignment: isMe
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => _previewImage(context, message.imageBase64!),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isMe ? AppColors.primaryPink : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: ProfilePhotoWidget(
                    photos: [message.imageBase64!],
                    fallbackName: 'Foto',
                    width: 210,
                    height: 210,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              if (clock.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  clock,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.mutedText,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.74,
        ),
        decoration: BoxDecoration(
          color: isMe ? AppColors.primaryPink : Colors.grey.shade100,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: TextStyle(
                fontSize: 15,
                height: 1.35,
                color: isMe ? Colors.white : AppColors.darkText,
              ),
            ),
            if (clock.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                clock,
                style: TextStyle(
                  fontSize: 10.5,
                  color: isMe
                      ? Colors.white.withValues(alpha: 0.8)
                      : AppColors.mutedText,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ChatEmptyMatchPrompt extends StatelessWidget {
  final String partnerName;
  final List<String> partnerPhotos;
  final ValueChanged<String> onSelectIcebreaker;

  const ChatEmptyMatchPrompt({
    required this.partnerName,
    required this.partnerPhotos,
    required this.onSelectIcebreaker,
    super.key,
  });

  static const List<String> _icebreakers = [
    'Halo! Salam kenal ya 👋',
    'Lagi sibuk apa akhir-akhir ini? 😊',
    'Ada rekomendasi tempat ngopi seru nggak? ☕',
  ];

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ProfileAvatarWidget(
              photos: partnerPhotos,
              fallbackName: partnerName,
              radius: 44,
            ),
            const SizedBox(height: 14),
            Text(
              'Kamu match dengan $partnerName!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.darkText,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Mulai percakapan dengan sapaan hangat atau pilih pembuka obrolan di bawah:',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: AppColors.mutedText,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: _icebreakers.map((text) {
                return ActionChip(
                  label: Text(text),
                  backgroundColor: AppColors.softPink,
                  side: const BorderSide(color: AppColors.primaryPink),
                  labelStyle: const TextStyle(
                    color: AppColors.primaryPink,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                  onPressed: () => onSelectIcebreaker(text),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatStickerPickerSheet extends StatelessWidget {
  final ValueChanged<String> onStickerSelected;

  const ChatStickerPickerSheet({
    required this.onStickerSelected,
    super.key,
  });

  static const List<String> _stickers = [
    '👋',
    '🥰',
    '😍',
    '😂',
    '☕',
    '🍜',
    '🎬',
    '🎮',
    '✨',
    '💕',
    '🙌',
    '🔥',
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kirim Stiker',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.darkText,
              ),
            ),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _stickers.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.3,
              ),
              itemBuilder: (BuildContext context, int index) {
                final sticker = _stickers[index];
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onStickerSelected(sticker),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.softPink.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(
                        sticker,
                        style: const TextStyle(fontSize: 32),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
