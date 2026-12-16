class DabernaCard {
  final int id;

  /// 3 rows x 9 columns. null means empty cell.
  final List<List<int?>> grid;
  final Set<int> markedNumbers;

  DabernaCard({
    required this.id,
    required this.grid,
    Set<int>? markedNumbers,
  }) : markedNumbers = markedNumbers ?? <int>{};

  bool containsNumber(int number) {
    for (final row in grid) {
      if (row.contains(number)) return true;
    }
    return false;
  }

  bool markNumber(int number) {
    if (containsNumber(number)) {
      markedNumbers.add(number);
      return true;
    }
    return false;
  }

  bool isRowComplete(int rowIndex) {
    final row = grid[rowIndex];
    int count = 0;
    for (final cell in row) {
      if (cell != null && markedNumbers.contains(cell)) {
        count++;
      }
    }
    return count == 5;
  }

  bool get hasAnyLine =>
      isRowComplete(0) || isRowComplete(1) || isRowComplete(2);

  bool get isFullHouse => markedNumbers.length >= 15;

  int get remainingCount => 15 - markedNumbers.length;

  int? get firstUnmarkedNumber {
    for (final row in grid) {
      for (final cell in row) {
        if (cell != null && !markedNumbers.contains(cell)) {
          return cell;
        }
      }
    }
    return null;
  }
}
