import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/services/photo_helper.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/features/chat/models/message_model.dart';
import 'package:uas/features/chat/repositories/chat_repository.dart';
import 'package:uas/features/chat/widgets/chat_room_widgets.dart';
import 'package:uas/features/discover/views/discover_profile_detail_screen.dart';

class ChatRoomScreen extends StatefulWidget {
  final String matchId;
  final String partnerId;
  final String partnerName;
  final List<String> partnerPhotos;
  final bool isPartnerVerified;

  const ChatRoomScreen({
    required this.matchId,
    required this.partnerId,
    required this.partnerName,
    this.partnerPhotos = const [],
    this.isPartnerVerified = false,
    super.key,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final ChatRepository _chatRepository = ChatRepository();
  final PhotoHelper _photoHelper = PhotoHelper();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isSendingImage = false;
  int _lastMessageCount = 0; // <-- Tambahan untuk melacak jumlah pesan

  String get _currentUid => FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // <-- Helper untuk mengecek apakah layar sedang di bawah
  bool _isNearBottom() {
    if (!_scrollController.hasClients) return true;
    final position = _scrollController.position;
    return position.pixels >= position.maxScrollExtent - 120;
  }

  Future<void> _sendTextMessage([String? presetText]) async {
    final content = (presetText ?? _messageController.text).trim();
    if (content.isEmpty || _currentUid.isEmpty) return;

    if (presetText == null) {
      _messageController.clear();
    }

    await _chatRepository.sendMessage(
      matchId: widget.matchId,
      senderId: _currentUid,
      partnerId: widget.partnerId,
      partnerName: widget.partnerName,
      text: content,
      type: 'text',
    );
    _scrollToBottom();
  }

  Future<void> _sendSticker(String sticker) async {
    if (_currentUid.isEmpty) return;
    await _chatRepository.sendMessage(
      matchId: widget.matchId,
      senderId: _currentUid,
      partnerId: widget.partnerId,
      partnerName: widget.partnerName,
      text: sticker,
      type: 'sticker',
    );
    _scrollToBottom();
  }

  Future<void> _pickAndSendPhoto() async {
    if (_isSendingImage || _currentUid.isEmpty) return;

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.primaryPink,
                ),
                title: const Text('Kirim dari Galeri'),
                onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.primaryPink,
                ),
                title: const Text('Ambil Foto Kamera'),
                onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
              ),
            ],
          ),
        );
      },
    );

    if (source == null) return;

    setState(() => _isSendingImage = true);
    try {
      final base64Photo = await _photoHelper.pickCompressedBase64(
        source: source,
      );
      if (base64Photo != null) {
        await _chatRepository.sendMessage(
          matchId: widget.matchId,
          senderId: _currentUid,
          partnerId: widget.partnerId,
          partnerName: widget.partnerName,
          text: '',
          type: 'image',
          imageBase64: base64Photo,
        );
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengirim foto: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSendingImage = false);
      }
    }
  }

  void _openStickerSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) {
        return ChatStickerPickerSheet(
          onStickerSelected: (String sticker) {
            Navigator.of(sheetContext).pop();
            _sendSticker(sticker);
          },
        );
      },
    );
  }

  void _openPartnerProfile() {
    if (widget.partnerId.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DiscoverProfileDetailScreen(userId: widget.partnerId),
      ),
    );
  }

  Future<void> _confirmUnmatch() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Batalkan Match?',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: Text(
            'Riwayat obrolan dengan ${widget.partnerName} akan dihapus permanen.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              child: const Text('Batalkan Match'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await _chatRepository.unmatchUser(widget.matchId);
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _confirmReport() async {
    const reasons = [
      'Profil palsu atau spam',
      'Pesan tidak pantas / melecehkan',
      'Foto melanggar pedoman komunitas',
      'Perilaku mencurigakan',
    ];

    final selectedReason = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) {
        return SimpleDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Laporkan ${widget.partnerName}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          children: reasons
              .map(
                (reason) => SimpleDialogOption(
                  onPressed: () => Navigator.of(ctx).pop(reason),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(reason, style: const TextStyle(fontSize: 15)),
                  ),
                ),
              )
              .toList(),
        );
      },
    );

    if (selectedReason != null && _currentUid.isNotEmpty) {
      await _chatRepository.reportUser(
        reporterId: _currentUid,
        reportedUserId: widget.partnerId,
        matchId: widget.matchId,
        reason: selectedReason,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Laporan terkirim dan match telah dibatalkan.'),
          ),
        );
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        titleSpacing: 0,
        title: ChatRoomAppBarTitle(
          partnerName: widget.partnerName,
          partnerPhotos: widget.partnerPhotos,
          isVerified: widget.isPartnerVerified,
          onTapProfile: _openPartnerProfile,
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (String value) {
              if (value == 'profile') {
                _openPartnerProfile();
              } else if (value == 'unmatch') {
                _confirmUnmatch();
              } else if (value == 'report') {
                _confirmReport();
              }
            },
            itemBuilder: (BuildContext _) => const [
              PopupMenuItem(
                value: 'profile',
                child: Text('Lihat profil'),
              ),
              PopupMenuItem(
                value: 'unmatch',
                child: Text('Batalkan match'),
              ),
              PopupMenuItem(
                value: 'report',
                child: Text(
                  'Laporkan pengguna',
                  style: TextStyle(color: Colors.redAccent),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (_isSendingImage)
            const LinearProgressIndicator(
              color: AppColors.primaryPink,
              backgroundColor: AppColors.softPink,
            ),
          Expanded(
            child: StreamBuilder<List<MessageModel>>(
              stream: _chatRepository.getMessagesStream(widget.matchId),
              builder:
                  (
                    BuildContext context,
                    AsyncSnapshot<List<MessageModel>> snapshot,
                  ) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryPink,
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Text('Gagal memuat pesan: ${snapshot.error}'),
                      );
                    }

                    final messages = snapshot.data ?? [];
                    if (messages.isEmpty) {
                      return ChatEmptyMatchPrompt(
                        partnerName: widget.partnerName,
                        partnerPhotos: widget.partnerPhotos,
                        onSelectIcebreaker: _sendTextMessage,
                      );
                    }

                    // --- Logika Auto Scroll Baru ---
                    final hasNewMessage = messages.length > _lastMessageCount;
                    final shouldAutoScroll =
                        _lastMessageCount == 0 ||
                        (hasNewMessage && _isNearBottom());
                    _lastMessageCount = messages.length;

                    if (shouldAutoScroll) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _scrollToBottom();
                      });
                    }
                    // -------------------------------

                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      itemCount: messages.length,
                      itemBuilder: (BuildContext context, int index) {
                        final msg = messages[index];
                        return ChatMessageBubble(
                          message: msg,
                          isMe: msg.senderId == _currentUid,
                        );
                      },
                    );
                  },
            ),
          ),
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 12, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Colors.grey.shade200),
          ),
        ),
        child: Row(
          children: [
            IconButton(
              onPressed: _isSendingImage ? null : _pickAndSendPhoto,
              tooltip: 'Kirim foto',
              icon: const Icon(
                Icons.photo_camera_outlined,
                color: AppColors.primaryPink,
              ),
            ),
            IconButton(
              onPressed: _openStickerSheet,
              tooltip: 'Kirim stiker',
              icon: const Icon(
                Icons.emoji_emotions_outlined,
                color: AppColors.primaryPink,
              ),
            ),
            Expanded(
              child: TextField(
                controller: _messageController,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendTextMessage(),
                decoration: InputDecoration(
                  hintText: 'Tulis pesan...',
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _sendTextMessage,
              child: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.primaryPink,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.send_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
