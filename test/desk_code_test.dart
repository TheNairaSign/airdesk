import 'package:air_desk/utils/desk_code.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses view, edit and My Desk codes', () {
    expect(DeskCode.parse('a1b2c3').type, DeskCodeType.view);
    expect(DeskCode.parse('a1b2c3').value, 'A1B2C3');
    expect(DeskCode.parse('A1B2C3-12').type, DeskCodeType.edit);
    expect(DeskCode.parse('@myteam').type, DeskCodeType.myDesk);
    expect(DeskCode.parse('hello').type, DeskCodeType.unknown);
  });

  test('parses share links', () {
    final view = DeskCode.parse('https://www.airdesk.me/view/abc234');
    expect(view.type, DeskCodeType.view);
    expect(view.value, 'ABC234');

    final edit = DeskCode.parse('http://airdesk.me/edit/ABC234-45');
    expect(edit.type, DeskCodeType.edit);
    expect(edit.value, 'ABC234-45');
  });
}
