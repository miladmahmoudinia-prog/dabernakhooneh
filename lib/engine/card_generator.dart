import 'dart:math';
import '../models/daberna_card.dart';

/// Generates authentic Iranian 90-ball Daberna cards (3 rows x 9 columns).
/// Rules:
/// - Each row has exactly 5 numbers and 4 blanks (15 numbers total).
/// - Each column has at least 1 number and at most 3 numbers.
/// - Col 0: 1..9, Col 1: 10..19, ..., Col 7: 70..79, Col 8: 80..90.
/// - Numbers in each column are sorted ascending from top to bottom.
class CardGenerator {
  static final Random _rng = Random();

  static DabernaCard generateCard(int id) {
    // 1. Decide how many numbers each column gets (total = 15, each col 1..3)
    final colCounts = List<int>.filled(9, 1);
    int remaining = 15 - 9; // 6 more to distribute
    while (remaining > 0) {
      final col = _rng.nextInt(9);
      if (colCounts[col] < 3) {
        colCounts[col]++;
        remaining--;
      }
    }

    // 2. Assign row positions for each column so each row has exactly 5 numbers
    List<List<bool>> mask;
    while (true) {
      mask = List.generate(3, (_) => List<bool>.filled(9, false));
      final rowCounts = [0, 0, 0];

      // Place columns with 3 first, then 2, then 1
      final colOrder = List<int>.generate(9, (i) => i)
        ..sort((a, b) => colCounts[b].compareTo(colCounts[a]));

      bool valid = true;
      for (final col in colOrder) {
        final count = colCounts[col];
        final availableRows = [0, 1, 2].where((r) => rowCounts[r] < 5).toList()
          ..shuffle(_rng);

        // Prefer rows with fewer items to balance nicely
        availableRows.sort((a, b) => rowCounts[a].compareTo(rowCounts[b]));

        if (availableRows.length < count) {
          valid = false;
          break;
        }
        for (int i = 0; i < count; i++) {
          final r = availableRows[i];
          mask[r][col] = true;
          rowCounts[r]++;
        }
      }

      if (valid &&
          rowCounts[0] == 5 &&
          rowCounts[1] == 5 &&
          rowCounts[2] == 5) {
        break;
      }
    }

    // 3. Fill numbers in each column and sort ascending
    final grid = List.generate(3, (_) => List<int?>.filled(9, null));
    for (int col = 0; col < 9; col++) {
      final minVal = col == 0 ? 1 : col * 10;
      final maxVal = col == 8 ? 90 : (col * 10 + 9);
      final pool = List<int>.generate(maxVal - minVal + 1, (i) => minVal + i)
        ..shuffle(_rng);

      final count = colCounts[col];
      final picked = pool.take(count).toList()..sort();

      int idx = 0;
      for (int row = 0; row < 3; row++) {
        if (mask[row][col]) {
          grid[row][col] = picked[idx++];
        }
      }
    }

    return DabernaCard(id: id, grid: grid);
  }

  static List<DabernaCard> generateMultiple(int count) {
    return List.generate(count, (i) => generateCard(i + 1));
  }
}
