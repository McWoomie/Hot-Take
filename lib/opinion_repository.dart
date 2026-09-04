import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'opinion.dart';

abstract class OpinionRepository {
  Stream<List<Opinion>> watchOpinions();
  Future<void> seedIfEmpty();
  Future<void> create({
    required String prompt,
    required String leftSide,
    required String rightSide,
  });
  Future<void> vote(Opinion opinion, Vote side);
}

class FirestoreOpinionRepository implements OpinionRepository {
  FirestoreOpinionRepository(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _opinions =>
      _firestore.collection('opinions');

  @override
  Stream<List<Opinion>> watchOpinions() => _opinions
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(Opinion.fromFirestore).toList());

  @override
  Future<void> seedIfEmpty() async {
    final existing = await _opinions.limit(1).get();
    if (existing.docs.isNotEmpty) return;
    final userId = _requireUserId();
    final batch = _firestore.batch();
    for (final opinion in _seedOpinions) {
      batch.set(_opinions.doc(), {...opinion, 'authorId': userId});
    }
    await batch.commit();
  }

  @override
  Future<void> create({
    required String prompt,
    required String leftSide,
    required String rightSide,
  }) async {
    await _opinions.add({
      'prompt': prompt,
      'leftSide': leftSide,
      'rightSide': rightSide,
      'leftVotes': 0,
      'rightVotes': 0,
      'author': 'You',
      'authorId': _requireUserId(),
      'category': 'New',
      'createdAt': Timestamp.now(),
    });
  }

  @override
  Future<void> vote(Opinion opinion, Vote side) async {
    final userId = _requireUserId();
    final opinionRef = _opinions.doc(opinion.id);
    final voteRef = opinionRef.collection('votes').doc(userId);
    await _firestore.runTransaction((transaction) async {
      final currentVote = await transaction.get(voteRef);
      final currentOpinion = await transaction.get(opinionRef);
      if (!currentOpinion.exists) throw StateError('This debate no longer exists.');
      final oldSide = currentVote.data()?['side'] as String?;
      if (oldSide == side.name) return;

      final data = currentOpinion.data()!;
      var leftVotes = data['leftVotes'] as int? ?? 0;
      var rightVotes = data['rightVotes'] as int? ?? 0;
      if (oldSide == Vote.left.name) leftVotes--;
      if (oldSide == Vote.right.name) rightVotes--;
      if (side == Vote.left) leftVotes++;
      if (side == Vote.right) rightVotes++;
      transaction.update(opinionRef, {
        'leftVotes': leftVotes,
        'rightVotes': rightVotes,
      });
      transaction.set(voteRef, {'side': side.name, 'updatedAt': Timestamp.now()});
    });
  }

  String _requireUserId() {
    final user = _auth.currentUser;
    if (user == null) throw StateError('You are not signed in yet.');
    return user.uid;
  }
}

class MemoryOpinionRepository implements OpinionRepository {
  MemoryOpinionRepository()
      : _opinions = _seedOpinions
            .map(
              (data) => Opinion(
                id: 'sample-${data['author']}',
                prompt: data['prompt']! as String,
                leftSide: data['leftSide']! as String,
                rightSide: data['rightSide']! as String,
                leftVotes: data['leftVotes']! as int,
                rightVotes: data['rightVotes']! as int,
                author: data['author']! as String,
                createdAt: (data['createdAt']! as Timestamp).toDate(),
                category: data['category']! as String,
              ),
            )
            .toList();

  final _controller = StreamController<List<Opinion>>.broadcast();
  final List<Opinion> _opinions;

  @override
  Stream<List<Opinion>> watchOpinions() async* {
    yield List.unmodifiable(_opinions);
    yield* _controller.stream;
  }

  @override
  Future<void> seedIfEmpty() async {}

  @override
  Future<void> create({
    required String prompt,
    required String leftSide,
    required String rightSide,
  }) async {
    _opinions.insert(
      0,
      Opinion(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        prompt: prompt,
        leftSide: leftSide,
        rightSide: rightSide,
        leftVotes: 0,
        rightVotes: 0,
        author: 'You',
        createdAt: DateTime.now(),
        category: 'New',
      ),
    );
    _publish();
  }

  @override
  Future<void> vote(Opinion opinion, Vote side) async {
    final index = _opinions.indexWhere((item) => item.id == opinion.id);
    if (index == -1) throw StateError('This debate no longer exists.');
    final current = _opinions[index];
    if (opinion.myVote == side) return;
    _opinions[index] = current.copyWith(
      leftVotes: current.leftVotes +
          (side == Vote.left ? 1 : 0) -
          (opinion.myVote == Vote.left ? 1 : 0),
      rightVotes: current.rightVotes +
          (side == Vote.right ? 1 : 0) -
          (opinion.myVote == Vote.right ? 1 : 0),
    );
    _publish();
  }

  void _publish() => _controller.add(List.unmodifiable(_opinions));
}

final _seedOpinions = [
  {
    'prompt': 'Pineapple belongs on pizza.',
    'leftSide': 'Absolutely',
    'rightSide': 'Never',
    'leftVotes': 128,
    'rightVotes': 94,
    'author': 'Maya',
    'category': 'Food',
    'createdAt': Timestamp.now(),
  },
  {
    'prompt': 'Working from home makes teams more productive.',
    'leftSide': 'Remote wins',
    'rightSide': 'Office wins',
    'leftVotes': 203,
    'rightVotes': 147,
    'author': 'Chris',
    'category': 'Work',
    'createdAt': Timestamp.now(),
  },
  {
    'prompt': 'The book is almost always better than the movie.',
    'leftSide': 'Book first',
    'rightSide': 'Movies rule',
    'leftVotes': 76,
    'rightVotes': 52,
    'author': 'Jordan',
    'category': 'Culture',
    'createdAt': Timestamp.now(),
  },
];
