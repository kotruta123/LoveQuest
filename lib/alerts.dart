import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:home_widget/home_widget.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest.dart' as zones;
import 'package:timezone/timezone.dart' as tz;

import 'catalog.dart';
import 'store.dart';
import 'ui.dart';

bool get nativeMobile =>
    !kIsWeb &&
    [
      TargetPlatform.android,
      TargetPlatform.iOS,
    ].contains(defaultTargetPlatform);

const notices = [
  'Daily question',
  'Planned dates',
  'Anniversaries',
  'Letters & time capsules',
];
const widgetKinds = [
  'Time for two',
  'Days together',
  'Anniversary countdown',
  'Daily quote',
  'Pet & level',
  'Daily challenge',
  'Next planned date',
];
const quotes = [
  'Leave a little time for wonder.',
  'Small moments count.',
  'One story, two perspectives.',
  'Make room for a little play.',
  'Ask something new today.',
  'One kind surprise goes a long way.',
  'Time together can be simple.',
];
bool quiet(int hour, int start, int end) => start == end
    ? false
    : start < end
    ? hour >= start && hour < end
    : hour >= start || hour < end;
DateTime? nextBirthday(String? value, DateTime now) {
  final date = DateTime.tryParse(value ?? '');
  if (date == null) return null;
  var next = DateTime(now.year, date.month, date.day);
  if (next.isBefore(DateUtils.dateOnly(now))) {
    next = DateTime(now.year + 1, date.month, date.day);
  }
  return next;
}

List<DateTime> plans(Quest q) => [
  for (final row in q.data['adventurePlans'] ?? [])
    if (row['done'] != true &&
        row['when'] != null &&
        DateTime.parse(row['when']).isAfter(DateTime.now()))
      DateTime.parse(row['when']),
]..sort();
String widgetText(Quest q, int kind) {
  final start = q.data['anniversary'];
  final planned = plans(q);
  return switch (kind) {
    1 when start != null => '${daysSince(start)} days together',
    2 when start != null =>
      '${-daysSince(day(nextBirthday(start, DateTime.now())!))} days until our anniversary',
    3 => quotes[q.index % quotes.length],
    4 => '${q.data['pet']} • ${levels[q.level]}',
    5 => challenges[q.challenge].text,
    6 when planned.isNotEmpty => 'Next date • ${day(planned.first)}',
    _ => 'Time for two',
  };
}

/// Shift a wall-clock time to the first permitted hour. Use calendar math so
/// crossing midnight on a daylight saving transition stays in the same zone.
tz.TZDateTime afterQuiet(tz.TZDateTime when, int from, int until) {
  if (!quiet(when.hour, from, until)) return when;
  return tz.TZDateTime(
    when.location,
    when.year,
    when.month,
    when.day + (when.hour >= until ? 1 : 0),
    until,
  );
}

class Reminders {
  static final plugin = FlutterLocalNotificationsPlugin();
  static Future<void>? _init;
  static final pending = ValueNotifier<String?>(null);
  static Future<void> initialize() async {
    if (!nativeMobile) return;
    try {
      await (_init ??= _start());
    } catch (_) {
      _init = null;
      rethrow;
    }
  }

  static Future<void> _start() async {
    zones.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    await plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('notification_heart'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) => pending.value = r.payload,
    );
    final launch = await plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      pending.value = launch?.notificationResponse?.payload;
    }
    if (pushEnabled) {
      FirebaseMessaging.onMessageOpenedApp.listen(
        (_) => pending.value = '/connect',
      );
      if (_pushBox.get(_pushMarker) != null) {
        try {
          await startPush();
          final message = await FirebaseMessaging.instance.getInitialMessage();
          if (message != null) pending.value = '/connect';
        } catch (_) {
          // Failure of optional Firebase must not prevent local reminders.
        }
      }
    }
  }

  static Future<bool> authorize() async {
    await initialize();
    return await plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission() ??
        await plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: true, sound: true) ??
        false;
  }

  static Timer? timer;
  static Future<void> _chain = Future.value();
  static void refresh(Quest q) {
    if (!nativeMobile) return;
    timer?.cancel();
    timer = Timer(const Duration(milliseconds: 500), () {
      _chain = _chain.then((_) => sync(q)).catchError((Object _) {
        note('Check your reminder or widget permissions.');
      });
    });
  }

  static Future<void> sync(Quest q) async {
    if (!nativeMobile) return;
    if (defaultTargetPlatform == TargetPlatform.android ||
        const bool.fromEnvironment('IOS_WIDGET')) {
      try {
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          await HomeWidget.setAppGroupId('group.app.hugshuffle.couples');
        }
        await HomeWidget.saveWidgetData<String>(
          'widgetDetail',
          widgetText(q, q.data['widget'] ?? 0),
        );
        await HomeWidget.updateWidget(name: 'CoupleWidget');
      } catch (_) {
        if ((q.data['widget'] ?? 0) != 0) {
          note('Check the home screen widget setup.');
        }
      }
    }
    await initialize();
    // Do not clear already delivered partner notifications on local saves.
    final scheduled = await plugin.pendingNotificationRequests();
    for (final existing in scheduled) {
      if (existing.id >= 1 && existing.id <= 50) {
        await plugin.cancel(existing.id);
      }
    }
    final Map settings = q.data['notifications'] ?? {};
    final now = tz.TZDateTime.now(tz.local);
    int id = 0;
    Future<void> schedule(
      DateTime local,
      String title,
      String path, {
      bool repeat = false,
      DateTime? deadline,
    }) async {
      final when = afterQuiet(
        tz.TZDateTime.from(local, tz.local),
        settings['from'] ?? 22,
        settings['until'] ?? 8,
      );
      if (!when.isAfter(now) ||
          id >= 50 ||
          (deadline != null && !when.isBefore(deadline))) {
        return;
      }
      await plugin.zonedSchedule(
        ++id,
        'HugShuffle',
        settings['preview'] == true ? title : 'There’s something for you.',
        when,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'moments',
            'Moments',
            channelDescription: 'Optional reminders for two',
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: path,
        matchDateTimeComponents: repeat ? DateTimeComponents.time : null,
      );
    }

    final hour = settings['hour'] ?? 19;
    if (settings['0'] == true) {
      final effective =
          quiet(hour, settings['from'] ?? 22, settings['until'] ?? 8)
          ? settings['until'] ?? 8
          : hour;
      await schedule(
        DateTime(
          now.year,
          now.month,
          now.day + (effective <= now.hour ? 1 : 0),
          effective,
        ),
        'Your daily question is ready.',
        '/',
        repeat: true,
      );
    }
    if (settings['1'] == true) {
      for (final d in plans(q)) {
        await schedule(
          d.subtract(const Duration(hours: 1)),
          'Your date starts soon.',
          '/adventures',
          deadline: d,
        );
      }
    }
    final anniversary = nextBirthday(q.data['anniversary'], now);
    if (settings['2'] == true && anniversary != null) {
      await schedule(
        DateTime(anniversary.year, anniversary.month, anniversary.day, hour),
        'Happy anniversary!',
        '/us',
      );
    }
    if (settings['3'] == true) {
      for (final entry in q.data['memories']) {
        final at = DateTime.tryParse(entry['delivery'] ?? entry['opens'] ?? '');
        if (at != null && entry['opened'] != true) {
          await schedule(
            entry['delivery'] == null
                ? DateTime(at.year, at.month, at.day, hour)
                : at,
            'A surprise is ready.',
            '/memories',
          );
        }
      }
    }
  }
}

String calendarFile(List<DateTime> dates) {
  String stamp(DateTime d) {
    final value = d
        .toUtc()
        .toIso8601String()
        .split('.')
        .first
        .replaceAll(RegExp('[-:]'), '');
    return '${value}Z';
  }

  final uids = <String, int>{};
  String unique(DateTime t) {
    final time = stamp(t);
    final count = uids.update(time, (x) => x + 1, ifAbsent: () => 1);
    return '$time-$count@app.hugshuffle.couples';
  }

  return [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//HugShuffle//Private plans//EN',
    'CALSCALE:GREGORIAN',
    for (final t in dates) ...[
      'BEGIN:VEVENT',
      'UID:${unique(t)}',
      'DTSTAMP:${stamp(DateTime.now())}',
      'DTSTART:${stamp(t)}',
      'DTEND:${stamp(t.add(const Duration(hours: 1)))}',
      'SUMMARY:Time together',
      'CLASS:PRIVATE',
      'END:VEVENT',
    ],
    'END:VCALENDAR',
    '',
  ].join('\r\n');
}

class AlertsScreen extends ConsumerWidget {
  const AlertsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(quest);
    final Map prefs = q.data['notifications'] ??= <String, dynamic>{};
    final upcoming = plans(q);
    final kind = q.data['widget'] ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Reminders & widgets')),
      body: SafeArea(
        child: page([
          panel(context, [
            Text('Date calendar', style: font(20)),
            const SizedBox(height: 10),
            if (upcoming.isEmpty)
              const Text(
                'Schedule a date in Adventures to export it to your calendar.',
              ),
            if (upcoming.isNotEmpty) ...[
              Text(
                '${upcoming.length} upcoming plans • one-hour private blocks without names or notes.',
              ),
              FilledButton.icon(
                onPressed: () async {
                  final box = context.findRenderObject() as RenderBox;
                  try {
                    await SharePlus.instance.share(
                      ShareParams(
                        files: [
                          XFile.fromData(
                            Uint8List.fromList(
                              calendarFile(upcoming).codeUnits,
                            ),
                            mimeType: 'text/calendar',
                          ),
                        ],
                        fileNameOverrides: ['Dates.ics'],
                        sharePositionOrigin:
                            box.localToGlobal(Offset.zero) & box.size,
                      ),
                    );
                  } catch (_) {
                    note('Couldn’t export the calendar.');
                  }
                },
                icon: const Icon(Icons.event),
                label: const Text('Export calendar'),
              ),
            ],
          ]),
          const SizedBox(height: 18),
          panel(context, [
            Text('Local reminders', style: font(21)),
            if (!nativeMobile)
              const Text(
                'Scheduled alerts require the Android or iOS app. On the web, export your dates to use calendar alerts.',
              )
            else ...[
              for (int i = 0; i < notices.length; i++)
                SwitchListTile(
                  title: Text(notices[i]),
                  value: prefs['$i'] == true,
                  onChanged: (on) async {
                    try {
                      if (on && !await Reminders.authorize()) {
                        note('Enable alerts in system settings.');
                        return;
                      }
                      prefs['$i'] = on;
                      q.save();
                    } catch (_) {
                      note('Reminders are unavailable on this device.');
                    }
                  },
                ),
              for (final field in [
                ('hour', 'Daily reminder', 19),
                ('from', 'Quiet from', 22),
                ('until', 'Quiet until', 8),
              ])
                ListTile(
                  title: Text(field.$2),
                  trailing: DropdownButton<int>(
                    value: prefs[field.$1] ?? field.$3,
                    items: [
                      for (int i = 0; i < 24; i++)
                        DropdownMenuItem(
                          value: i,
                          child: Text(
                            TimeOfDay(hour: i, minute: 0).format(context),
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      prefs[field.$1] = v;
                      q.save();
                    },
                  ),
                ),
              const Text(
                'Matching quiet hours turn quiet time off. Alerts in quiet hours move to the end of that period.',
              ),
              SwitchListTile(
                title: const Text('Show alert topics'),
                value: prefs['preview'] == true,
                onChanged: (v) {
                  prefs['preview'] = v;
                  q.save();
                },
              ),
            ],
          ]),
          const SizedBox(height: 18),
          panel(context, [
            Text('Home widget', style: font(21, ink)),
            const SizedBox(height: 12),
            Text(widgetText(q, kind), style: font(19, ink, FontWeight.w700)),
          ], color: blush),
          const SizedBox(height: 12),
          if (nativeMobile &&
              (defaultTargetPlatform == TargetPlatform.android ||
                  const bool.fromEnvironment('IOS_WIDGET'))) ...[
            const Text(
              'Add HugShuffle through your home screen’s widget picker. Anyone who sees the widget can read this text. Updates when the app opens or you save.',
            ),
            for (int i = 0; i < widgetKinds.length; i++)
              ListTile(
                title: Text(widgetKinds[i]),
                trailing: Icon(
                  i == kind ? Icons.check_circle : Icons.circle_outlined,
                ),
                onTap: () {
                  q.data['widget'] = i;
                  q.save();
                },
              ),
          ] else
            const Text(
              'Install a mobile build with widget support to display this on your home screen.',
            ),
        ], width: 620),
      ),
    );
  }
}

const _options = FirebaseOptions(
  apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
  appId: String.fromEnvironment('FIREBASE_APP_ID'),
  messagingSenderId: String.fromEnvironment('FIREBASE_SENDER_ID'),
  projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
  iosBundleId: 'app.hugshuffle.couples',
);
bool get pushEnabled =>
    const bool.fromEnvironment('FIREBASE_PUSH') &&
    [
      _options.apiKey,
      _options.appId,
      _options.messagingSenderId,
      _options.projectId,
    ].every((part) => part.isNotEmpty);

// Store the opt-in marker separately from guest exports. Do not save a plaintext
// Firebase token in the diary or expose one in the account UI.
const _pushMarker = 'partnerAlertOwner';
Box<String> get _pushBox => Hive.box<String>('hugshuffle');
Future<void> startPush() async {
  if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: _options);
}

Future<void> _removeRegistration(SupabaseClient client) async {
  if (!nativeMobile || !pushEnabled || _pushBox.get(_pushMarker) == null) {
    return;
  }
  await startPush();
  final messaging = FirebaseMessaging.instance;
  await messaging.setAutoInitEnabled(false);
  final token = await messaging.getToken();
  if (token != null && client.auth.currentUser != null) {
    await client.rpc(
      'push_preference',
      params: {'device': token, 'enabled': false},
    );
  }
  await messaging.deleteToken();
  await _pushBox.delete(_pushMarker);
}

Future<void> forgetPush(SupabaseClient client) async {
  // Sign-out must still work when the phone is offline or Firebase is missing.
  try {
    await _removeRegistration(client).timeout(const Duration(seconds: 5));
  } catch (_) {
    if (nativeMobile && pushEnabled && Firebase.apps.isNotEmpty) {
      try {
        await FirebaseMessaging.instance.deleteToken().timeout(
          const Duration(seconds: 2),
        );
      } catch (_) {
        // The user may revoke all registrations from another signed-in device.
      }
    }
  }
}

class PartnerAlerts extends StatefulWidget {
  const PartnerAlerts({super.key, required this.client});
  final SupabaseClient client;
  @override
  State<PartnerAlerts> createState() => _PartnerAlertsState();
}

class _PartnerAlertsState extends State<PartnerAlerts> {
  String? message;
  bool waiting = false;
  int from = 22, until = 8;
  Future<void> setAlerts(bool on, {bool everywhere = false}) async {
    setState(() => waiting = true);
    try {
      final user = widget.client.auth.currentUser?.id;
      if (user == null) throw StateError('No active account');
      if (everywhere) {
        await widget.client.rpc('disable_all_push');
        if (nativeMobile && pushEnabled) await _pushBox.delete(_pushMarker);
        message = 'All partner notification registrations removed.';
      } else if (on) {
        await startPush();
        final messaging = FirebaseMessaging.instance;
        final s = await messaging.requestPermission();
        if (s.authorizationStatus != AuthorizationStatus.authorized) {
          throw StateError('Permission');
        }
        final token = await messaging.getToken();
        if (token == null) throw StateError('Missing token');
        final zone = await FlutterTimezone.getLocalTimezone();
        if (widget.client.auth.currentUser?.id != user) {
          throw StateError('Session changed');
        }
        await widget.client.rpc(
          'push_preference',
          params: {
            'device': token,
            'enabled': true,
            'time_zone': zone.identifier,
            'quiet_start': from,
            'quiet_end': until,
          },
        );
        await _pushBox.put(_pushMarker, user);
        message = 'Partner alerts enabled for 90 days on this device.';
      } else {
        await _removeRegistration(widget.client);
        message = 'Partner alerts disabled on this device.';
      }
    } catch (_) {
      message =
          'Couldn’t update alerts. Check your partner connection and device permissions and try again.';
    }
    if (mounted) setState(() => waiting = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Partner alerts')),
    body: SafeArea(
      child: page([
        Text('Optional push notifications', style: font(22)),
        const SizedBox(height: 12),
        if (nativeMobile && pushEnabled) ...[
          const Text(
            'Allow Firebase to deliver a generic alert when your partner answers a daily question or sends a postcard. We register a device token, time zone and quiet hours for 90 days. Your messages are never included.',
          ),
          for (final start in [true, false])
            ListTile(
              title: Text(start ? 'Quiet from' : 'Quiet until'),
              trailing: DropdownButton<int>(
                value: start ? from : until,
                items: [
                  for (int i = 0; i < 24; i++)
                    DropdownMenuItem(
                      value: i,
                      child: Text(
                        TimeOfDay(hour: i, minute: 0).format(context),
                      ),
                    ),
                ],
                onChanged: waiting
                    ? null
                    : (v) => setState(() {
                        if (start) {
                          from = v!;
                        } else {
                          until = v!;
                        }
                      }),
              ),
            ),
          const Text(
            'Set matching hours to allow alerts all day. Apply these settings again to renew your registration after changing time zones or devices.',
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: waiting ? null : () => setAlerts(true),
            child: const Text('Allow or renew partner alerts'),
          ),
          TextButton(
            onPressed: waiting ? null : () => setAlerts(false),
            child: const Text('Turn off on this device'),
          ),
        ] else
          const Text(
            'Partner alerts require a mobile build connected to Firebase. You can still check for updates in Play apart.',
          ),
        TextButton(
          onPressed: waiting
              ? null
              : () async {
                  if (await confirm(
                        context,
                        'Turn off alerts everywhere?',
                        'Remove every push registration for this account, including on other devices.',
                        'Turn off',
                      ) &&
                      mounted) {
                    await setAlerts(false, everywhere: true);
                  }
                },
          child: const Text('Turn off partner alerts on all devices'),
        ),
        if (message != null) Text(message!),
      ], width: 580),
    ),
  );
}
