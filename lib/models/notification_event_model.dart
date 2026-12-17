class NotificationEventModel {
  final String id;
  final String title;
  final String body;
  final String eventType;
  final int timestamp;

  NotificationEventModel({
    required this.id,
    required this.title,
    required this.body,
    required this.eventType,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'eventType': eventType,
      'timestamp': timestamp,
    };
  }

  factory NotificationEventModel.fromMap(Map<String, dynamic> map, String docId) {
    return NotificationEventModel(
      id: map['id'] ?? docId,
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      eventType: map['eventType'] ?? '',
      timestamp: map['timestamp'] ?? DateTime.now().millisecondsSinceEpoch,
    );
  }
}
