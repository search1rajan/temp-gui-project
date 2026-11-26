/* 
Task 1:
 Second Largest Number Topic:
  List, Single For Loop, If-Else 
  Bina list.sort() ka istemal kiye, 
  di gayi integers ki list mein se doosra sabse bada number nikalo.
   Input:  [12, 35, 1, 10, 34, 1] 
   Output: Second Largest is 34 
   Note: Duplicate maximum values ko kaise handle karna hai,
   is baat ko clearly define karein. Is example mein distinct second-largest value 34 hai.
*/

class LargestNumber {
  static int? findSecondLargest(List<int> numbers) {
    int? largest;
    int? secondLargest;

    for (final number in numbers) {
      if (largest == null || number > largest) {
        secondLargest = largest;
        largest = number;
      } else if (number < largest &&
          (secondLargest == null || number > secondLargest)) {
        secondLargest = number;
      }
    }

    return secondLargest;
  }
}

void main() {
  final secondLargest = LargestNumber.findSecondLargest([12, 35, 1, 10, 34, 1]);
  print('Second Largest is ${secondLargest ?? 'not available'}');
}
