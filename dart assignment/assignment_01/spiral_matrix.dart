// Problem Statement: Write a function generateSpiral(int n) that creates an n x n matrix and fills it with integers from 1 to n squared in clockwise spiral order.

class SpiralMatrix {
  List<List<int>> generateSpiral(int n) {
    List<List<int>> matrix = List.generate(n, (_) => List.filled(n, 0));
    int left = 0, right = n - 1, top = 0, bottom = n - 1;
    int num = 1;

    while (left <= right && top <= bottom) {
      for (int i = left; i <= right; i++) {
        matrix[top][i] = num++;
      }
      top++;

      for (int i = top; i <= bottom; i++) {
        matrix[i][right] = num++;
      }
      right--;

      if (top <= bottom) {
        for (int i = right; i >= left; i--) {
          matrix[bottom][i] = num++;
        }
        bottom--;
      }

      if (left <= right) {
        for (int i = bottom; i >= top; i--) {
          matrix[i][left] = num++;
        }
        left++;
      }
    }

    return matrix;
  }
}

void main() {
  SpiralMatrix spiral = SpiralMatrix();
  List<List<int>> result = spiral.generateSpiral(3);
  for (var row in result) {
    print(row);
  }
}
