import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class PushNotifications {
  PushNotifications({required this.onOpen, required this.onForeground});

  final void Function(Map<String, dynamic>) onOpen;
  final void Function(Map<String, dynamic>) onForeground;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  DocumentReference<Map<String, dynamic>>? _registration;
  String _language = '繁體中文';
  bool _initialized = false;
  bool _acceptTokens = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    _subscriptions.add(FirebaseMessaging.onMessageOpenedApp
        .listen((message) => onOpen(message.data)));
    _subscriptions.add(FirebaseMessaging.onMessage
        .listen((message) => onForeground(message.data)));
    _subscriptions.add(FirebaseMessaging.instance.onTokenRefresh.listen(
      (token) => _saveToken(token).catchError((_) {}),
      onError: (_) {},
    ));
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) onOpen(initial.data);
  }

  Future<AuthorizationStatus> permissionStatus() async =>
      (await FirebaseMessaging.instance.getNotificationSettings())
          .authorizationStatus;

  Future<void> register(String language) async {
    _language = language;
    if (FirebaseAuth.instance.currentUser == null ||
        FirebaseAuth.instance.currentUser!.isAnonymous) {
      return;
    }
    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied ||
        settings.authorizationStatus == AuthorizationStatus.notDetermined) {
      _acceptTokens = false;
      return;
    }
    // APNs may finish registering later; accept the subsequent token refresh.
    _acceptTokens = true;
    if (Platform.isIOS && await messaging.getAPNSToken() == null) return;
    final token = await messaging.getToken();
    if (token != null) await _saveToken(token);
  }

  Future<void> _saveToken(String token) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || !_acceptTokens) return;
    final ref = FirebaseFirestore.instance
        .collection('accounts')
        .doc(uid)
        .collection('devices')
        .doc(sha256.convert(utf8.encode(token)).toString());
    await ref.set({
      'token': token,
      'platform': Platform.isIOS ? 'ios' : 'android',
      'language': _language,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (!_acceptTokens || FirebaseAuth.instance.currentUser?.uid != uid) {
      await ref.delete();
      return;
    }
    _registration = ref;
  }

  Future<void> unregister() async {
    _acceptTokens = false;
    try {
      await _registration?.delete();
    } finally {
      _registration = null;
      await FirebaseMessaging.instance.deleteToken();
    }
  }

  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
  }
}
