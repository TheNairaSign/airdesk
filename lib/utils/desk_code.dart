/// Parses the codes users type or scan. Mirrors the web client's rules.
///
/// - View code: 6 alphanumeric characters (e.g. `A1B2C3`).
/// - Edit code: a view code plus a two-digit suffix (e.g. `A1B2C3-12`).
/// - My Desk code: starts with `@`.
/// - Share links: `https://www.airdesk.me/view/<code>` or `/edit/<editCode>`.
enum DeskCodeType { view, edit, myDesk, unknown }

class DeskCode {
  final DeskCodeType type;
  final String value;

  const DeskCode(this.type, this.value);

  static final _viewCode = RegExp(r'^[A-Z0-9]{6}$');
  static final _editCode = RegExp(r'^[A-Z0-9]{4,8}-\d{2}$');
  static final _viewPath = RegExp(r'/view/([A-Za-z0-9]+)', caseSensitive: false);
  static final _editPath = RegExp(r'/edit/([A-Za-z0-9-]+)', caseSensitive: false);

  static bool isViewCode(String text) => _viewCode.hasMatch(text.trim().toUpperCase());

  static bool isEditCode(String text) => _editCode.hasMatch(text.trim().toUpperCase());

  static DeskCode parse(String raw) {
    final text = raw.trim();

    if (text.startsWith('@')) return DeskCode(DeskCodeType.myDesk, text);

    final uri = Uri.tryParse(text);
    if (uri != null && uri.hasScheme) {
      final viewMatch = _viewPath.firstMatch(uri.path);
      if (viewMatch != null) {
        return DeskCode(DeskCodeType.view, viewMatch.group(1)!.toUpperCase());
      }
      final editMatch = _editPath.firstMatch(uri.path);
      if (editMatch != null) {
        return DeskCode(DeskCodeType.edit, editMatch.group(1)!.toUpperCase());
      }
    }

    final upper = text.toUpperCase();
    if (_viewCode.hasMatch(upper)) return DeskCode(DeskCodeType.view, upper);
    if (_editCode.hasMatch(upper)) return DeskCode(DeskCodeType.edit, upper);

    return DeskCode(DeskCodeType.unknown, text);
  }
}
