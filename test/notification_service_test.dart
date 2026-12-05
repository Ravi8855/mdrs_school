import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mdrs_mobile_app/services/notification_service.dart';

void main() {
  test('NotificationService exposes expected channel and topic constants and initializes safely offline', () async {
    expect(NotificationService.channelId, 'mdrs_daily_memories_v1');
    expect(NotificationService.dailyTopic, 'mdrs_daily_all');
    expect(NotificationService.richDailyTopic, 'mdrs_daily_rich_v2');
    expect(NotificationService.appVersion, '1.0.0+10');

    final navKey = GlobalKey<NavigatorState>();
    await NotificationService.initialize(navigatorKey: navKey);
    await NotificationService.onAppReady();
  });
}
