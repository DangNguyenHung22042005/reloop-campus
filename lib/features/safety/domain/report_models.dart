enum ReportTargetType { listing, user, conversation }

enum ReportReason {
  misleading,
  prohibited,
  scam,
  harassment,
  duplicate,
  missedMeeting,
  unsafeBehavior,
  other,
}

extension ReportReasonLabel on ReportReason {
  String get label => switch (this) {
    ReportReason.misleading => 'Thông tin sai hoặc gây hiểu lầm',
    ReportReason.prohibited => 'Sản phẩm bị cấm hoặc nguy hiểm',
    ReportReason.scam => 'Có dấu hiệu lừa đảo',
    ReportReason.harassment => 'Nội dung xúc phạm hoặc không phù hợp',
    ReportReason.duplicate => 'Tin đăng trùng lặp',
    ReportReason.missedMeeting => 'Không đến điểm hẹn',
    ReportReason.unsafeBehavior => 'Hành vi không an toàn',
    ReportReason.other => 'Lý do khác',
  };
}

class SafetyReport {
  const SafetyReport({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.reason,
    required this.details,
    required this.attachmentPaths,
    required this.submittedAt,
  });

  final String id;
  final ReportTargetType targetType;
  final String targetId;
  final ReportReason reason;
  final String details;
  final List<String> attachmentPaths;
  final DateTime submittedAt;
}
