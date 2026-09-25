class ApiConfig {
  static const String baseUrl = 'https://airdeskserver-production.up.railway.app/api';

  /// Public web app — used for share links and QR codes.
  static const String webBaseUrl = 'https://www.airdesk.me';

  /// Server-side upload limit per file (1GB).
  static const int maxFileSizeBytes = 1024 * 1024 * 1024;

  // Define your endpoints
  static const String createData = '/api/desk/dynamic';
  static const String getData = '/api/desk/';

  static String viewUrl(String code) => '$webBaseUrl/view/$code';

  /// Desk-scoped download. The server resolves the stored file (Cloudinary or
  /// legacy S3) and sends it with its original filename.
  static String deskFileDownloadUrl(String code, int index) =>
      '$baseUrl/desk/${Uri.encodeComponent(code)}/files/$index/download';

  /// Download by storage public ID, for files not tied to a desk code.
  static String fileDownloadUrl(String publicId, {String? name}) =>
      Uri.parse('$baseUrl/desk/download').replace(queryParameters: {
        'publicId': publicId,
        if (name != null && name.isNotEmpty) 'name': name,
      }).toString();
}
