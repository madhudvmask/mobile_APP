enum NoticeCategory { meeting, maintenance, roads, general }

class Notice {
  final String id;
  final String title;
  final String summary;
  final String body;
  final String date;
  final NoticeCategory category;
  final String? location;

  const Notice({
    required this.id,
    required this.title,
    required this.summary,
    required this.body,
    required this.date,
    this.category = NoticeCategory.general,
    this.location,
  });

  bool get isMeeting => category == NoticeCategory.meeting;
}
