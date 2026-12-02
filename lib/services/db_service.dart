import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';

/// All Firestore reads and writes live here.
class DbService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DateTime _t(DateTime? d) => d ?? DateTime.now();

  // ---------- users ----------
  Future<void> createUser(String uid, String name, String email) =>
      _db.collection('users').doc(uid).set({
        'name': name,
        'email': email,
        'language': 'en',
        'role': 'parent',
        'createdAt': FieldValue.serverTimestamp(),
      });

  Stream<Map<String, dynamic>> userStream(String uid) =>
      _db.collection('users').doc(uid).snapshots().map((d) => d.data() ?? <String, dynamic>{});

  Future<void> updateUser(String uid, Map<String, dynamic> data) =>
      _db.collection('users').doc(uid).update(data);

  // ---------- children ----------
  Stream<List<Child>> childrenStream(String uid) => _db
          .collection('children')
          .where('parentId', isEqualTo: uid)
          .snapshots()
          .map((s) {
        final list = s.docs.map(Child.fromDoc).toList();
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return list;
      });

  Future<void> addChild(String uid, String name, String grade) => _db.collection('children').add({
        'parentId': uid,
        'name': name,
        'grade': grade,
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> updateChild(String id, String name, String grade) =>
      _db.collection('children').doc(id).update({'name': name, 'grade': grade});

  Future<void> deleteChild(String uid, String id) async {
    final ps = await _db
        .collection('problems')
        .where('parentId', isEqualTo: uid)
        .where('childId', isEqualTo: id)
        .get();
    for (final p in ps.docs) {
      await deleteProblem(p.id);
    }
    await _db.collection('children').doc(id).delete();
  }

  // ---------- problems ----------
  Stream<List<Problem>> problemsStream(String uid, String childId) => _db
          .collection('problems')
          .where('parentId', isEqualTo: uid)
          .where('childId', isEqualTo: childId)
          .snapshots()
          .map((s) {
        final list = s.docs.map(Problem.fromDoc).toList();
        list.sort((a, b) => _t(b.createdAt).compareTo(_t(a.createdAt)));
        return list;
      });

  Stream<Problem?> problemStream(String id) => _db
      .collection('problems')
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? Problem.fromDoc(d) : null);

  Future<Problem?> getProblem(String id) async {
    final d = await _db.collection('problems').doc(id).get();
    return d.exists ? Problem.fromDoc(d) : null;
  }

  /// Returns the new id immediately (the write completes in the background).
  String addProblem({
    required String uid,
    required String childId,
    required String grade,
    required String subject,
    required String text,
    required String language,
  }) {
    final ref = _db.collection('problems').doc();
    ref.set({
      'parentId': uid,
      'childId': childId,
      'grade': grade,
      'subject': subject,
      'text': text,
      'language': language,
      'status': 'pending',
      'explanation': null,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> updateProblem(String id, Map<String, dynamic> data) =>
      _db.collection('problems').doc(id).update(data);

  Future<void> deleteProblem(String id) async {
    final msgs = await _db.collection('problems').doc(id).collection('messages').get();
    for (final m in msgs.docs) {
      await m.reference.delete();
    }
    await _db.collection('problems').doc(id).delete();
  }

  // ---------- messages ----------
  Stream<List<ChatMessage>> messagesStream(String problemId) => _db
          .collection('problems')
          .doc(problemId)
          .collection('messages')
          .snapshots()
          .map((s) {
        final list = s.docs.map(ChatMessage.fromDoc).toList();
        list.sort((a, b) => _t(a.createdAt).compareTo(_t(b.createdAt)));
        return list;
      });

  Future<void> addMessage(String problemId, String role, String text) => _db
      .collection('problems')
      .doc(problemId)
      .collection('messages')
      .add({'role': role, 'text': text, 'createdAt': FieldValue.serverTimestamp()});

  // ---------- flags ----------
  Future<void> addFlag({
    required String uid,
    required String problemId,
    String? messageId,
    required String reason,
    String? note,
  }) =>
      _db.collection('flags').add({
        'parentId': uid,
        'problemId': problemId,
        'messageId': messageId,
        'reason': reason,
        'note': note ?? '',
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });

  Stream<List<FlagItem>> flagsStream() => _db.collection('flags').snapshots().map((s) {
        final list = s.docs.map(FlagItem.fromDoc).toList();
        list.sort((a, b) => _t(b.createdAt).compareTo(_t(a.createdAt)));
        return list;
      });

  Future<void> setFlagStatus(String id, String status) =>
      _db.collection('flags').doc(id).update({'status': status});
}
