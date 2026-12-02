import 'package:flutter_test/flutter_test.dart';
import 'package:umufasha/services/tutor_service.dart';

void main() {
  test('detects a leaked answer', () {
    expect(TutorService.containsAnswer('The sum is 7/8.', '7/8', 'Add 3/4 and 1/8'), isTrue);
  });

  test('does not flag a method explanation', () {
    expect(TutorService.containsAnswer('Make the denominators equal first.', '7/8', 'Add 3/4 and 1/8'), isFalse);
  });

  test('detects a confirmation of a guess', () {
    expect(TutorService.confirms("Yes, that's right!"), isTrue);
    expect(TutorService.confirms("I can't confirm answers."), isFalse);
  });
}