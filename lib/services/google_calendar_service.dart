// lib/services/google_calendar_service.dart

import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/calendar/v3.dart' as gcal;
import 'package:http/http.dart' as http;

import '../models/goal.dart';
import '../models/task.dart';
import '../utils/date_utils.dart';
import 'secure_token_storage.dart';

class CalendarInfo {
  final String id;
  final String summary;

  CalendarInfo({required this.id, required this.summary});
}

class GoogleCalendarService {
  final SecureTokenStorage _tokenStorage;

  final _googleSignIn = GoogleSignIn(
    scopes: [gcal.CalendarApi.calendarScope],
  );

  GoogleCalendarService(this._tokenStorage);

  Future<bool> isSignedIn() async {
    final account = await _googleSignIn.signInSilently();
    return account != null;
  }

  Future<String?> getSignedInEmail() async {
    final account = _googleSignIn.currentUser ??
        await _googleSignIn.signInSilently();
    return account?.email;
  }

  Future<void> signIn() async {
    final account = await _googleSignIn.signIn();
    if (account == null) throw Exception('サインインがキャンセルされました');

    final auth = await account.authentication;
    if (auth.accessToken != null) {
      await _tokenStorage.writeAccessToken(auth.accessToken!);
    }
    if (auth.idToken != null) {
      await _tokenStorage.writeRefreshToken(auth.idToken!);
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _tokenStorage.deleteAll();
  }

  Future<gcal.CalendarApi> _calendarApi() async {
    final account = _googleSignIn.currentUser ??
        await _googleSignIn.signInSilently();
    if (account == null) throw Exception('未認証です');

    final auth = await account.authentication;
    final client = _AuthClient(auth.accessToken ?? '');
    return gcal.CalendarApi(client);
  }

  Future<List<CalendarInfo>> listCalendars() async {
    final api = await _calendarApi();
    final list = await api.calendarList.list();
    return (list.items ?? [])
        .where((c) => c.id != null && c.summary != null)
        .map((c) => CalendarInfo(id: c.id!, summary: c.summary!))
        .toList();
  }

  Future<String> insertEvent(
      Task task, Goal goal, String calendarId) async {
    final api = await _calendarApi();
    final event = _buildEvent(task, goal);
    final created = await api.events.insert(event, calendarId);
    return created.id ?? '';
  }

  Future<void> patchEvent(Task task, Goal goal) async {
    if (task.gcalEventId == null) return;
    final api = await _calendarApi();

    // まず Primary カレンダーで試みる（仕様上はDBにカレンダーIDを持たないため）
    const calendarId = 'primary';
    try {
      final event = _buildEvent(task, goal);
      await api.events.patch(event, calendarId, task.gcalEventId!);
    } on gcal.DetailedApiRequestError catch (e) {
      if (e.status == 404) {
        // 404 のときは insert にフォールバック（呼び出し元でIDを更新）
        rethrow;
      }
      rethrow;
    }
  }

  gcal.Event _buildEvent(Task task, Goal goal) {
    final summary = '【${goal.name}】${task.title}';
    final description =
        (task.memo != null && task.memo!.isNotEmpty) ? task.memo : null;

    if (task.taskType == TaskType.period) {
      return gcal.Event(
        summary: summary,
        description: description,
        start: gcal.EventDateTime(date: _toDate(task.startDate!)),
        end: gcal.EventDateTime(
            date: _toDate(AppDateUtils.calendarEndDate(task.endDate!))),
      );
    } else {
      final endDate = AppDateUtils.calendarEndDate(task.deadlineDate!);
      return gcal.Event(
        summary: summary,
        description: description,
        start: gcal.EventDateTime(date: _toDate(task.deadlineDate!)),
        end: gcal.EventDateTime(date: _toDate(endDate)),
      );
    }
  }

  DateTime _toDate(String s) => DateTime.parse(s);
}

/// Bearer トークンを付与するシンプルな HTTP クライアント
class _AuthClient extends http.BaseClient {
  final String _accessToken;
  final _inner = http.Client();

  _AuthClient(this._accessToken);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers['Authorization'] = 'Bearer $_accessToken';
    return _inner.send(request);
  }
}
