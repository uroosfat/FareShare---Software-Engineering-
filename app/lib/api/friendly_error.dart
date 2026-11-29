// All user-facing error wording lives here, so messages are plain, consistent and written once.
// Rule: say what went wrong and what to do next, with no codes or technical words.

/// Shown when the phone could not talk to the server at all.
const String serverUnreachableMessage =
    'We could not reach the server. Check your internet. If it is fine, wait a minute and try again, because the server sleeps when nobody uses it.';

/// A plain-words message for an HTTP status code the server did not explain itself.
String plainMessageForStatus(int statusCode) {
  if (statusCode == 400 || statusCode == 422) {
    return 'Some details are missing or not valid. Check the form and try again.';
  }
  if (statusCode == 401) return 'Your login has expired. Please sign in again.';
  if (statusCode == 403) return 'You are not allowed to do that.';
  if (statusCode == 404) return 'We could not find that. It may have been removed.';
  if (statusCode == 409) return 'This just changed. Go back, refresh the list and try again.';
  if (statusCode == 429) return 'Too many tries in a row. Wait a minute and try again.';
  if (statusCode >= 500) return 'The server had a problem; it is not your fault. Wait a moment and try again.';
  return 'Something went wrong. Please try again.';
}

/// Turns a field name and the server's note into a readable line, e.g. "Cost per person: ...".
String plainFieldMessage(String fieldName, String serverMessage) {
  final spaced = fieldName.replaceAll('_', ' ');
  final label = spaced.isEmpty ? spaced : '${spaced[0].toUpperCase()}${spaced.substring(1)}';
  return '$label: $serverMessage';
}
