import 'package:cloud_firestore/cloud_firestore.dart';

class MessageModel {
  final String id;
  final String senderId;
  final String text;
  final String type;
  final String? imageBase64;
  final DateTime? createdAt;

  MessageModel({
    required this.id,
    required this.senderId,
    required this.text,
    this.type = 'text',
    this.imageBase64,
    this.createdAt,
  });

  factory MessageModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return MessageModel(
      id: doc.id,
      senderId: (data['senderId'] ?? '') as String,
      text: (data['text'] ?? '') as String,
      type: (data['type'] ?? 'text') as String,
      imageBase64: data['imageBase64'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}