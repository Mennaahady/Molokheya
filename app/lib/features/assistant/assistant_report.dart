import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Why a user flagged an answer. Stored as the enum name.
enum AssistantReportReason { offensive, wrongOrUnsafe, other }

/// One flagged answer. Google Play requires an in-app way to report
/// AI-generated content to the developer without leaving the app; this is it.
/// The user chooses to send it, so it is the one case where we keep text
/// from a conversation.
class AssistantReport {
  const AssistantReport({
    required this.question,
    required this.answer,
    required this.reason,
    required this.locale,
    this.note = '',
  });

  final String question;
  final String answer;
  final AssistantReportReason reason;
  final String locale;
  final String note;

  static const int maxQuestion = 500;
  static const int maxAnswer = 4000;
  static const int maxNote = 300;

  /// Trimmed to the limits `firestore.rules` enforces, so a long answer is
  /// shortened rather than refused.
  Map<String, dynamic> toData(String uid) => {
        'uid': uid,
        'question': _cut(question, maxQuestion),
        'answer': _cut(answer, maxAnswer),
        'reason': reason.name,
        'note': _cut(note.trim(), maxNote),
        'locale': locale == 'ar' ? 'ar' : 'en',
      };

  static String _cut(String value, int max) => value.length <= max ? value : value.substring(0, max);
}

abstract class AssistantReportSink {
  Future<void> submit(AssistantReport report);
}

class FirestoreAssistantReportSink implements AssistantReportSink {
  FirestoreAssistantReportSink({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore,
        _auth = auth;

  final FirebaseFirestore? _firestore;
  final FirebaseAuth? _auth;

  @override
  Future<void> submit(AssistantReport report) async {
    final uid = (_auth ?? FirebaseAuth.instance).currentUser?.uid;
    if (uid == null) throw StateError('Not signed in');
    await (_firestore ?? FirebaseFirestore.instance).collection('assistantReports').add({
      ...report.toData(uid),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
