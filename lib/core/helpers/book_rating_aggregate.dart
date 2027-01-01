class BookRatingAggregate {
  final double averageRating;
  final int reviewsCount;

  const BookRatingAggregate({
    required this.averageRating,
    required this.reviewsCount,
  });

  factory BookRatingAggregate.updated({
    required double currentAverage,
    required int currentCount,
    required int newRating,
    int? previousRating,
  }) {
    if (newRating < 1 || newRating > 5) {
      throw RangeError.range(newRating, 1, 5, 'newRating');
    }

    final validCurrentAverage =
        currentAverage.isFinite && currentAverage >= 1 && currentAverage <= 5;
    final safeCount = validCurrentAverage && currentCount > 0
        ? currentCount
        : 0;
    final safeAverage = safeCount > 0 ? currentAverage : 0.0;
    final canReplacePrevious =
        safeCount > 0 &&
        previousRating != null &&
        previousRating >= 1 &&
        previousRating <= 5;

    final nextCount = safeCount + (canReplacePrevious ? 0 : 1);
    final total =
        safeAverage * safeCount -
        (canReplacePrevious ? previousRating : 0) +
        newRating;

    return BookRatingAggregate(
      averageRating: total / nextCount,
      reviewsCount: nextCount,
    );
  }
}
