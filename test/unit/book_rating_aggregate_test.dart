import 'package:flutter_application_1/core/helpers/book_rating_aggregate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('adds the first rating to an empty aggregate', () {
    final aggregate = BookRatingAggregate.updated(
      currentAverage: 0,
      currentCount: 0,
      newRating: 5,
    );

    expect(aggregate.averageRating, 5);
    expect(aggregate.reviewsCount, 1);
  });

  test('replaces an existing user rating without increasing the count', () {
    final aggregate = BookRatingAggregate.updated(
      currentAverage: 4,
      currentCount: 2,
      previousRating: 4,
      newRating: 2,
    );

    expect(aggregate.averageRating, 3);
    expect(aggregate.reviewsCount, 2);
  });

  test('adds a new user rating to an existing aggregate', () {
    final aggregate = BookRatingAggregate.updated(
      currentAverage: 4,
      currentCount: 2,
      newRating: 5,
    );

    expect(aggregate.averageRating, closeTo(4.3333333333, 0.0000000001));
    expect(aggregate.reviewsCount, 3);
  });

  test('rejects ratings outside the supported range', () {
    expect(
      () => BookRatingAggregate.updated(
        currentAverage: 0,
        currentCount: 0,
        newRating: 0,
      ),
      throwsRangeError,
    );
  });
}
