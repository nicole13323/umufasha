import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

const kSubjects = ['Math', 'Science', 'English', 'Social Studies', 'Other'];
const kGrades = ['P1', 'P2', 'P3', 'P4', 'P5', 'P6', 'S1', 'S2', 'S3', 'S4', 'S5', 'S6'];

Color subjectColor(String s) {
  switch (s) {
    case 'Math':
      return const Color(0xFF2563EB);
    case 'Science':
      return const Color(0xFF16A34A);
    case 'English':
      return const Color(0xFF9333EA);
    case 'Social Studies':
      return const Color(0xFFEA580C);
    default:
      return const Color(0xFF6B7280);
  }
}

DateTime? _ts(dynamic v) => v is Timestamp ? v.toDate() : null;
Map<String, dynamic> _data(DocumentSnapshot<Map<String, dynamic>> d) =>
    d.data() ?? <String, dynamic>{};

class Child {
  final String id, parentId, name, grade;
  final DateTime? createdAt;
  const Child({required this.id, required this.parentId, required this.name, required this.grade, this.createdAt});

  factory Child.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = _data(d);
    return Child(
      id: d.id,
      parentId: m['parentId'] ?? '',
      name: m['name'] ?? '',
      grade: m['grade'] ?? '',
      createdAt: _ts(m['createdAt']),
    );
  }
}

class Explanation {
  final String concept;
  final List<String> steps;
  final String tip;
  final String checkYourself;
  const Explanation({required this.concept, required this.steps, required this.tip, required this.checkYourself});

  factory Explanation.fromMap(Map<String, dynamic> m) => Explanation(
        concept: (m['concept'] ?? '').toString(),
        steps: List<String>.from((m['steps'] ?? const []).map((e) => e.toString())),
        tip: (m['tip'] ?? '').toString(),
        checkYourself: (m['check_yourself'] ?? '').toString(),
      );

  Map<String, dynamic> toMap() =>
      {'concept': concept, 'steps': steps, 'tip': tip, 'check_yourself': checkYourself};

  String get allText => [concept, ...steps, tip, checkYourself].join('\n');

  static Explanation fallback(String lang) => lang == 'rw'
      ? const Explanation(
          concept: 'Mbabarira, nta bisobanuro nashoboye gutanga neza kuri iki kibazo.',
          steps: [],
          tip: 'Gerageza gufata ifoto isobanutse cyangwa wandike ikibazo neza, hanyuma wongere ugerageze.',
          checkYourself: '')
      : const Explanation(
          concept: "Sorry, I couldn't prepare a safe explanation for this problem.",
          steps: [],
          tip: 'Try a clearer photo or edit the text, then try again. You can also ask a follow-up question.',
          checkYourself: '');
}

class Problem {
  final String id, parentId, childId, grade, subject, text, language, status;
  final Explanation? explanation;
  final DateTime? createdAt;
  const Problem({
    required this.id,
    required this.parentId,
    required this.childId,
    required this.grade,
    required this.subject,
    required this.text,
    required this.language,
    required this.status,
    this.explanation,
    this.createdAt,
  });

  factory Problem.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = _data(d);
    final e = m['explanation'];
    return Problem(
      id: d.id,
      parentId: m['parentId'] ?? '',
      childId: m['childId'] ?? '',
      grade: m['grade'] ?? '',
      subject: m['subject'] ?? 'Other',
      text: m['text'] ?? '',
      language: m['language'] ?? 'en',
      status: m['status'] ?? 'pending',
      explanation: e is Map ? Explanation.fromMap(Map<String, dynamic>.from(e)) : null,
      createdAt: _ts(m['createdAt']),
    );
  }
}

class ChatMessage {
  final String id, role, text;
  final DateTime? createdAt;
  const ChatMessage({required this.id, required this.role, required this.text, this.createdAt});
  bool get isParent => role == 'parent';

  factory ChatMessage.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = _data(d);
    return ChatMessage(id: d.id, role: m['role'] ?? 'ai', text: m['text'] ?? '', createdAt: _ts(m['createdAt']));
  }
}

class FlagItem {
  final String id, parentId, problemId, reason, note, status;
  final String? messageId;
  final DateTime? createdAt;
  const FlagItem({
    required this.id,
    required this.parentId,
    required this.problemId,
    required this.reason,
    required this.note,
    required this.status,
    this.messageId,
    this.createdAt,
  });

  factory FlagItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = _data(d);
    return FlagItem(
      id: d.id,
      parentId: m['parentId'] ?? '',
      problemId: m['problemId'] ?? '',
      messageId: m['messageId'],
      reason: m['reason'] ?? '',
      note: m['note'] ?? '',
      status: m['status'] ?? 'open',
      createdAt: _ts(m['createdAt']),
    );
  }
}
