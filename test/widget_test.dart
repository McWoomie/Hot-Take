import 'package:flutter_test/flutter_test.dart';
import 'package:hot_take/opinion.dart';

void main() {
  test('calculates total votes', () {
    const opinion = Opinion(
      id: 'test',
      prompt: 'Tabs are better than spaces.',
      leftSide: 'Tabs',
      rightSide: 'Spaces',
      leftVotes: 128,
      rightVotes: 94,
      author: 'Test',
      createdAt: DateTime(2026, 9, 4),
      category: 'Test',
    );
    expect(opinion.totalVotes, 222);
  });
}
