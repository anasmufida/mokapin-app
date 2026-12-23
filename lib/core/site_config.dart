final homeUrl = Uri.parse('https://app.mokapin.com/');

bool isAllowedUrl(String url) {
  final uri = Uri.tryParse(url);
  return uri != null &&
      uri.scheme == 'https' &&
      (uri.host == 'mokapin.com' || uri.host.endsWith('.mokapin.com'));
}
