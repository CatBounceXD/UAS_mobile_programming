import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/profile_photo_widget.dart';
import '../models/message_model.dart';
import '../repositories/chat_repository.dart';

class ChatRoomScreen extends StatefulWidget {
  final String matchId;
  final String partnerId;
  final String partnerName;
  final List partnerPhotos;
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
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();
  final String _currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
  final String _currentEmail =
      FirebaseAuth.instance.currentUser?.email ?? 'user@email.com';

  static const Color _senderBubblePink = Color(0xFFF472B6);
  static const Color _receiverBubbleGrey = Color(0xFFF3F3F5);

  bool _isSending = false;
  bool _hasText = false;
  int _hoursLeft = 71;

  static const Map<String, dynamic> _reportStructure = {
    "Someone's in danger": {
      'requiresFeedback': true,
      'subcategories': [
        {'title': 'They might physically harm themselves or someone else'},
        {'title': 'A child might be in danger'},
      ],
    },
    "They shouldn't be on this app": {
      'requiresFeedback': true,
      'subcategories': [
        {'title': 'They are under 18'},
        {'title': 'Fake profile or scammer'},
        {'title': 'Impersonating someone else'},
      ],
    },
    'Behavior off the app': {
      'requiresFeedback': true,
      'subcategories': [
        {'title': 'In-person physical or sexual harm'},
        {'title': 'Harassment on another platform'},
        {'title': 'Scam or financial fraud off the app'},
      ],
    },
    'Behavior on the app': {
      'requiresFeedback': true,
      'subcategories': [
        {'title': 'Harassment or abusive messages'},
        {'title': 'Unsolicited sexual content'},
        {'title': 'Spam or commercial solicitation'},
      ],
    },
    'Something on their profile': {
      'requiresFeedback': false,
      'subcategories': [
        {
          'title': 'Photos or videos',
          'details': [
            {
              'title': 'Nude or sexually explicit content',
              'subtitle':
                  'Photos or videos containing nudity or sexual acts.',
            },
            {
              'title': 'Violent or graphic content',
              'subtitle':
                  'Media that depicts graphic violence or self-harm.',
            },
            {
              'title': 'Fake or stolen photos',
              'subtitle':
                  'Photos belonging to someone else or generated spam.',
            },
          ],
        },
        {
          'title': 'Profile text',
          'details': [
            {
              'title': "They're promoting something",
              'subtitle':
                  "They're using their profile to promote or sell something.",
            },
            {
              'title': 'Hateful or abusive content',
              'subtitle':
                  'Language that promotes hate or targets a group or person.',
            },
            {
              'title': 'Nude or sexually explicit content',
              'subtitle':
                  "Language that's sexually graphic or obscene, including graphic descriptions of fantasies or kinks.",
            },
            {
              'title': 'Violent or graphic content',
              'subtitle': 'Language that expresses graphic violence.',
            },
          ],
        },
      ],
    },
  };

  @override
  void initState() {
    super.initState();
    _messageController.addListener(() {
      final hasInput = _messageController.text.trim().isNotEmpty;
      if (hasInput != _hasText) {
        setState(() => _hasText = hasInput);
      }
    });
  }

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
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSendText([String? customText]) async {
    final text = (customText ?? _messageController.text).trim();
    if (text.isEmpty || _isSending || _currentUid.isEmpty) return;

    setState(() => _isSending = true);
    if (customText == null) _messageController.clear();

    try {
      await _chatRepository.sendMessage(
        matchId: widget.matchId,
        senderId: _currentUid,
        partnerId: widget.partnerId,
        partnerName: widget.partnerName,
        text: text,
        type: 'text',
      );
      _scrollToBottom();
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _pickAndSendImage(ImageSource source) async {
    if (_isSending || _currentUid.isEmpty) return;

    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 720,
        maxHeight: 720,
        imageQuality: 65,
      );
      if (picked == null) return;

      setState(() => _isSending = true);

      final bytes = await picked.readAsBytes();
      final base64Str = base64Encode(bytes);

      await _chatRepository.sendMessage(
        matchId: widget.matchId,
        senderId: _currentUid,
        partnerId: widget.partnerId,
        partnerName: widget.partnerName,
        text: '',
        type: 'image',
        imageBase64: base64Str,
      );
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengambil gambar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  String _formatHourMinute(DateTime? dateTime) {
    if (dateTime == null) return '';
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _maskEmail(String email) {
    final parts = email.split('@');
    if (parts.length != 2 || parts[0].length <= 3) return email;
    final prefix = parts[0].substring(0, 3);
    return '$prefix********@${parts[1]}';
  }

  Future<T?> _showCustomBottomSheet<T>({
    required BuildContext parentContext,
    required WidgetBuilder builder,
    bool isFullScreen = false,
  }) {
    return showGeneralDialog<T>(
      context: parentContext,
      barrierDismissible: !isFullScreen,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return Localizations.override(
          context: dialogContext,
          delegates: const [
            DefaultMaterialLocalizations.delegate,
            DefaultWidgetsLocalizations.delegate,
          ],
          child: isFullScreen
              ? Material(
                  color: Colors.white,
                  child: builder(dialogContext),
                )
              : Align(
                  alignment: Alignment.bottomCenter,
                  child: Material(
                    color: Colors.white,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: builder(dialogContext),
                  ),
                ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    );
  }

  Widget _buildSheetTopBar({
    required VoidCallback onClose,
    VoidCallback? onBack,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (onBack != null)
          GestureDetector(
            onTap: onBack,
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 20,
                color: Color(0xFF1E1E1E),
              ),
            ),
          )
        else
          const SizedBox(width: 28),
        GestureDetector(
          onTap: onClose,
          child: const Padding(
            padding: EdgeInsets.all(4),
            child: Icon(
              Icons.close_rounded,
              size: 26,
              color: Color(0xFF1E1E1E),
            ),
          ),
        ),
      ],
    );
  }

  void _showMoreOptionsSheet(BuildContext parentContext) {
    _showCustomBottomSheet(
      parentContext: parentContext,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(sheetContext),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: Color(0xFF1E1E1E),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showUnmatchSheet(parentContext);
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Unmatch',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E1E1E),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 24,
                          color: Color(0xFF6E6E6E),
                        ),
                      ],
                    ),
                  ),
                ),
                Divider(height: 1, color: Colors.grey.shade200),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showReportIntroSheet(parentContext);
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Report',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E1E1E),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 24,
                          color: Color(0xFF6E6E6E),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showUnmatchSheet(BuildContext parentContext) {
    _showCustomBottomSheet(
      parentContext: parentContext,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSheetTopBar(onClose: () => Navigator.pop(sheetContext)),
                const SizedBox(height: 8),
                Text(
                  'Unmatch ${widget.partnerName}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E1E1E),
                  ),
                ),
                const SizedBox(height: 18),
                const Row(
                  children: [
                    Icon(
                      Icons.visibility_off_outlined,
                      size: 22,
                      color: Color(0xFF1E1E1E),
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        "You won't see each other again",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF1E1E1E),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Row(
                  children: [
                    Icon(
                      Icons.volume_off_outlined,
                      size: 22,
                      color: Color(0xFF1E1E1E),
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        "They won't be able to message you",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF1E1E1E),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showReportIntroSheet(parentContext);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF5FA),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF6C6DF)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.flag_outlined,
                          size: 24,
                          color: AppColors.primaryPink,
                        ),
                        SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Think they've broken our guidelines?",
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1E1E1E),
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Report and flag their behavior to our team',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF6E6E6E),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(sheetContext);
                      await _chatRepository.unmatchUser(widget.matchId);
                      if (mounted) {
                        _showUnmatchReasonSheet(parentContext);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryPink,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      'Unmatch',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _showReportIntroSheet(parentContext);
                    },
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        'Report instead',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFD9383A),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showUnmatchReasonSheet(BuildContext parentContext) {
    final unmatchReasons = [
      "We've moved off the app",
      'Different relationship goals',
      "They didn't reply",
      'They made me feel uncomfortable',
      'Something else',
    ];

    void finishUnmatchFlow() {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Thanks for letting us know!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    _showCustomBottomSheet(
      parentContext: parentContext,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSheetTopBar(
                  onClose: () {
                    Navigator.pop(sheetContext);
                    finishUnmatchFlow();
                  },
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: Color(0xFF0E7A3A),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  "You've unmatched",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E1E1E),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  "Could you tell us why? Your reason will help us show you the right people. They won't know why you've unmatched.",
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: Color(0xFF555555),
                  ),
                ),
                const SizedBox(height: 16),
                ...unmatchReasons.map(
                  (reason) => GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      finishUnmatchFlow();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      child: Text(
                        reason,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E1E1E),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showReportIntroSheet(BuildContext parentContext) {
    _showCustomBottomSheet(
      parentContext: parentContext,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSheetTopBar(onClose: () => Navigator.pop(sheetContext)),
                const SizedBox(height: 8),
                Text(
                  'Report ${widget.partnerName}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E1E1E),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  "Let us know when someone's broken our guidelines. They won't know that you've reported them, or why.",
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1.4,
                    color: Color(0xFF555555),
                  ),
                ),
                const SizedBox(height: 18),
                _buildNumberedStep('1', 'Let us know what happened'),
                const SizedBox(height: 12),
                _buildNumberedStep('2', "We'll investigate your report"),
                const SizedBox(height: 12),
                _buildNumberedStep('3', "We'll keep you updated"),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showUnmatchSheet(parentContext);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF5FA),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF6C6DF)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.heart_broken_outlined,
                          size: 24,
                          color: AppColors.primaryPink,
                        ),
                        SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Don't think they've broken our guidelines?",
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1E1E1E),
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Unmatch instead',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: Color(0xFF6E6E6E),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _showReportMainCategoriesSheet(parentContext);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryPink,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      'Start report',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _showUnmatchSheet(parentContext);
                    },
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        'Unmatch instead',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E1E1E),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNumberedStep(String number, String text) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: AppColors.primaryPink,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E1E1E),
            ),
          ),
        ),
      ],
    );
  }

  void _showReportMainCategoriesSheet(BuildContext parentContext) {
    final mainCategories = _reportStructure.keys.toList();

    _showCustomBottomSheet(
      parentContext: parentContext,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSheetTopBar(
                  onClose: () => Navigator.pop(sheetContext),
                  onBack: () {
                    Navigator.pop(sheetContext);
                    _showReportIntroSheet(parentContext);
                  },
                ),
                const SizedBox(height: 10),
                const Text(
                  'What do you want to report?',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E1E1E),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  "We'll keep this private, and they won't know you've reported them. This helps us keep the community safe.",
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: Color(0xFF555555),
                  ),
                ),
                const SizedBox(height: 16),
                ...mainCategories.map(
                  (category) => GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _showReportSubcategoriesSheet(parentContext, category);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            category,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E1E1E),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Color(0xFF6E6E6E),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showReportSubcategoriesSheet(
    BuildContext parentContext,
    String mainCategory,
  ) {
    final categoryData = _reportStructure[mainCategory] as Map;
    final bool requiresFeedback = categoryData['requiresFeedback'] as bool;
    final List subcategories = List.from(categoryData['subcategories'] as List);

    _showCustomBottomSheet(
      parentContext: parentContext,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSheetTopBar(
                  onClose: () => Navigator.pop(sheetContext),
                  onBack: () {
                    Navigator.pop(sheetContext);
                    _showReportMainCategoriesSheet(parentContext);
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  mainCategory,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E1E1E),
                  ),
                ),
                const SizedBox(height: 16),
                ...subcategories.map((sub) {
                  final String subTitle = sub['title'] as String;
                  final List? details = sub['details'] != null
                      ? List.from(sub['details'] as List)
                      : null;

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      if (details != null && details.isNotEmpty) {
                        _showReportDetailOptionsSheet(
                          parentContext: parentContext,
                          mainCategory: mainCategory,
                          subCategory: subTitle,
                          details: details,
                        );
                      } else if (requiresFeedback) {
                        _showWriteReportSheet(
                          parentContext: parentContext,
                          mainCategory: mainCategory,
                          reasonSummary: '$mainCategory - $subTitle',
                        );
                      } else {
                        _submitFinalReport(
                          parentContext: parentContext,
                          reason: '$mainCategory - $subTitle',
                        );
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              subTitle,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E1E1E),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Color(0xFF6E6E6E),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showReportDetailOptionsSheet({
    required BuildContext parentContext,
    required String mainCategory,
    required String subCategory,
    required List details,
  }) {
    _showCustomBottomSheet(
      parentContext: parentContext,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSheetTopBar(
                  onClose: () => Navigator.pop(sheetContext),
                  onBack: () {
                    Navigator.pop(sheetContext);
                    _showReportSubcategoriesSheet(parentContext, mainCategory);
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  subCategory,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E1E1E),
                  ),
                ),
                const SizedBox(height: 14),
                ...details.map((item) {
                  final title = (item['title'] ?? '') as String;
                  final subtitle = (item['subtitle'] ?? '') as String;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _submitFinalReport(
                        parentContext: parentContext,
                        reason: '$mainCategory - $subCategory - $title',
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1E1E1E),
                                  ),
                                ),
                                if (subtitle.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    subtitle,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      height: 1.35,
                                      color: Color(0xFF6E6E6E),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Color(0xFF6E6E6E),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showWriteReportSheet({
    required BuildContext parentContext,
    required String mainCategory,
    required String reasonSummary,
  }) {
    final feedbackController = TextEditingController();

    _showCustomBottomSheet(
      parentContext: parentContext,
      isFullScreen: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isNotEmpty = feedbackController.text.trim().isNotEmpty;
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  14,
                  24,
                  MediaQuery.of(context).viewInsets.bottom + 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSheetTopBar(
                      onClose: () => Navigator.pop(sheetContext),
                      onBack: () {
                        Navigator.pop(sheetContext);
                        _showReportSubcategoriesSheet(
                          parentContext,
                          mainCategory,
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    const Center(
                      child: Text(
                        'Write your report',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E1E1E),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Center(
                      child: Text(
                        'The more detail you can give, the better we can understand what happened.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: Color(0xFF555555),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Feedback',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF555555),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: feedbackController,
                      maxLines: 4,
                      minLines: 2,
                      onChanged: (_) => setModalState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Tell us what happened...',
                        hintStyle: const TextStyle(
                          color: Color(0xFF9E9E9E),
                          fontSize: 15,
                        ),
                        contentPadding: const EdgeInsets.all(14),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.primaryPink,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      "If we need more information, we'll contact you at ${_maskEmail(_currentEmail)}",
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: Color(0xFF555555),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Change email address?',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                        color: Color(0xFF1E1E1E),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isNotEmpty
                            ? () {
                                final detailText =
                                    feedbackController.text.trim();
                                Navigator.pop(sheetContext);
                                _submitFinalReport(
                                  parentContext: parentContext,
                                  reason: '$reasonSummary: $detailText',
                                );
                              }
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryPink,
                          disabledBackgroundColor: Colors.grey.shade300,
                          foregroundColor: Colors.white,
                          disabledForegroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Submit',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _submitFinalReport({
    required BuildContext parentContext,
    required String reason,
  }) async {
    await _chatRepository.reportUser(
      reporterId: _currentUid,
      reportedUserId: widget.partnerId,
      matchId: widget.matchId,
      reason: reason,
    );

    if (!mounted) return;

    _showCustomBottomSheet(
      parentContext: parentContext,
      builder: (sheetContext) {
        void finishReportFlow() {
          Navigator.pop(sheetContext);
          if (mounted) {
            Navigator.pop(context);
          }
        }

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSheetTopBar(onClose: finishReportFlow),
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: Color(0xFF0E7A3A),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  "You've blocked and reported ${widget.partnerName}",
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E1E1E),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  "Thanks for helping protect our community. You'll receive updates on your report in the Help Hub on your profile page.",
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1.4,
                    color: Color(0xFF555555),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: finishReportFlow,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryPink,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Localizations.override(
      context: context,
      delegates: const [
        DefaultMaterialLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0.5,
          shadowColor: Colors.black12,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Color(0xFF1E1E1E),
              size: 20,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          titleSpacing: 0,
          title: Row(
            children: [
              ProfileAvatarWidget(
                photos: List<String>.from(widget.partnerPhotos),
                fallbackName: widget.partnerName,
                radius: 20,
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  widget.partnerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E1E1E),
                  ),
                ),
              ),
              if (widget.isPartnerVerified) ...[
                const SizedBox(width: 5),
                const Icon(
                  Icons.verified,
                  color: AppColors.primaryPink,
                  size: 17,
                ),
              ],
            ],
          ),
          actions: [
            Builder(
              builder: (btnContext) => IconButton(
                icon: const Icon(Icons.more_horiz, color: Color(0xFF1E1E1E)),
                onPressed: () => _showMoreOptionsSheet(btnContext),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: StreamBuilder<List<MessageModel>>(
                stream: _chatRepository.getMessagesStream(widget.matchId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primaryPink,
                      ),
                    );
                  }

                  final messages = snapshot.data ?? [];
                  if (messages.isEmpty) {
                    return _buildEmptyConversationBody();
                  }

                  _scrollToBottom();

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      final isMe = message.senderId == _currentUid;
                      return _buildMessageBubble(message, isMe);
                    },
                  );
                },
              ),
            ),
            _buildMessageInput(),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyConversationBody() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: const Color(0xFFFFF5FA),
          child: Row(
            children: [
              const Icon(
                Icons.access_time_filled_rounded,
                color: AppColors.primaryPink,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'You have $_hoursLeft hours left to start the conversation with ${widget.partnerName}.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF4A4A4A),
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  setState(() => _hoursLeft += 24);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Waktu chat diperpanjang 24 jam! 💕'),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryPink,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Extend',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF5FA),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFF6C6DF)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Tap to reply to ${widget.partnerName}'s prompt",
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF6E6E6E),
                  ),
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () => _handleSendText(
                    'Hai ${widget.partnerName}! Setuju banget, malam terbaik memang pas kita enjoy the night ✨',
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 3,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.primaryPink,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'The best nights are when',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF6E6E6E),
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'WE are ENJOY the night',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1E1E1E),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 28,
                          height: 28,
                          decoration: const BoxDecoration(
                            color: AppColors.primaryPink,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.reply_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMessageBubble(MessageModel message, bool isMe) {
    Widget bubbleContent;

    if (message.type == 'image' &&
        message.imageBase64 != null &&
        message.imageBase64!.isNotEmpty) {
      bubbleContent = ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.memory(
          base64Decode(message.imageBase64!),
          width: 210,
          height: 210,
          fit: BoxFit.cover,
        ),
      );
    } else {
      bubbleContent = Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.74,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          color: isMe ? _senderBubblePink : _receiverBubbleGrey,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(isMe ? 20 : 6),
            bottomRight: Radius.circular(isMe ? 6 : 20),
          ),
        ),
        child: Text(
          message.text,
          style: TextStyle(
            fontSize: 15,
            height: 1.35,
            color: isMe ? Colors.white : const Color(0xFF1E1E1E),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment:
            isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          bubbleContent,
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              _formatHourMinute(message.createdAt),
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 16, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Colors.grey.shade200),
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _messageController,
              maxLines: 3,
              minLines: 1,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _handleSendText(),
              decoration: const InputDecoration(
                hintText: 'Start a conversation...',
                hintStyle: TextStyle(
                  color: Color(0xFF757575),
                  fontSize: 16,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 4),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: _hasText
                  ? [
                      GestureDetector(
                        onTap: () => _handleSendText(),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.primaryPink,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.send_outlined,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ]
                  : [
                      _buildActionIconButton(
                        icon: Icons.photo_outlined,
                        onTap: () => _pickAndSendImage(ImageSource.gallery),
                      ),
                      const SizedBox(width: 8),
                      _buildActionIconButton(
                        icon: Icons.camera_alt_outlined,
                        onTap: () => _pickAndSendImage(ImageSource.camera),
                      ),
                    ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Icon(
          icon,
          size: 21,
          color: const Color(0xFF222222),
        ),
      ),
    );
  }
}