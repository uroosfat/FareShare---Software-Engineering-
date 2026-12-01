import 'package:flutter_test/flutter_test.dart';
import 'package:fareshare/widgets/booking_card.dart';

void main() {
  test('rupees rounds the share to whole rupees', () {
    expect(rupees(450), 'Rs 450');
    expect(rupees(333.33), 'Rs 333');
  });

  test('the note limit matches the server (200 characters)', () {
    expect(maxBookingNoteLength, 200);
  });
}
