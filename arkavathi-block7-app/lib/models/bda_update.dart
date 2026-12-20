class BdaUpdate {
  final String id;
  final String circularNo;
  final String title;
  final String category;
  final String summary;
  final String body;
  final String issuedDate;
  final String sourceUrl;
  final String priority;
  final String status;

  const BdaUpdate({
    required this.id,
    required this.circularNo,
    required this.title,
    required this.category,
    required this.summary,
    required this.body,
    required this.issuedDate,
    this.sourceUrl = '',
    this.priority = 'Normal',
    this.status = 'Active',
  });

  bool get isImportant => priority.toLowerCase() == 'important';

  factory BdaUpdate.fromJson(Map<String, dynamic> m) => BdaUpdate(
    id: (m['id'] ?? '').toString(),
    circularNo: (m['circularNo'] ?? '').toString(),
    title: (m['title'] ?? '').toString(),
    category: (m['category'] ?? 'BDA Circular').toString(),
    summary: (m['summary'] ?? '').toString(),
    body: (m['body'] ?? '').toString(),
    issuedDate: (m['issuedDate'] ?? '').toString(),
    sourceUrl: (m['sourceUrl'] ?? '').toString(),
    priority: (m['priority'] ?? 'Normal').toString(),
    status: (m['status'] ?? 'Active').toString(),
  );
}
