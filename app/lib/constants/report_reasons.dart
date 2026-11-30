// The reasons a person can choose when reporting someone (US11).
// This list must match REPORT_REASONS in backend/app/report_rules.py: the server refuses anything else.
const List<String> reportReasons = [
  'Unsafe driving',
  'Harassment or rude behaviour',
  'Did not turn up',
  'Asked for more money than agreed',
  'Other',
];

/// The longest note the server accepts.
const int maxReportNoteLength = 300;
