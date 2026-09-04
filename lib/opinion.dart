import 'package:cloud_firestore/cloud_firestore.dart';

enum Vote { left, right }

class Opinion {
  const Opinion({
    required this.id,
    required this.prompt,
    required this.leftSide,
    required this.rightSide,
    required this.leftVotes,
    required this.rightVotes,
    required this.author,
    required this.createdAt,
    required this.category,
    this.myVote,
  });

  final String id;
  final String prompt;
  final String leftSide;
  final String rightSide;
  final int leftVotes;
  final int rightVotes;
  final String author;
  final DateTime createdAt;
  final String category;
  final Vote? myVote;

  int get totalVotes => leftVotes + rightVotes;

  Opinion copyWith({
    Vote? myVote,
    int? leftVotes,
    int? rightVotes,
  }) => Opinion(
    id: id,
    prompt: prompt,
    leftSide: leftSide,
    rightSide: rightSide,
    leftVotes: leftVotes ?? this.leftVotes,
    rightVotes: rightVotes ?? this.rightVotes,
    author: author,
    createdAt: createdAt,
    category: category,
    myVote: myVote ?? this.myVote,
  );

  String get timeAgo {
    final elapsed = DateTime.now().difference(createdAt);
    if (elapsed.inMinutes < 1) return 'now';
    if (elapsed.inMinutes < 60) return '${elapsed.inMinutes} min';
    if (elapsed.inHours < 24) return '${elapsed.inHours} hr';
    return '${elapsed.inDays} d';
  }

  factory Opinion.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    return Opinion(
      id: doc.id,
      prompt: data['prompt'] as String? ?? '',
      leftSide: data['leftSide'] as String? ?? '',
      rightSide: data['rightSide'] as String? ?? '',
      leftVotes: data['leftVotes'] as int? ?? 0,
      rightVotes: data['rightVotes'] as int? ?? 0,
      author: data['author'] as String? ?? 'Anonymous',
      createdAt: createdAt,
      category: data['category'] as String? ?? 'New',
    );
  }
}
