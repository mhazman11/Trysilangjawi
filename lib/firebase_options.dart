// Konfigurasi Firebase bagi SilangJawi.
//
// Isi nilai di bawah daripada Firebase console:
//   Project settings → General → Your apps.
// - Web     : salin objek `firebaseConfig` (apiKey, appId, ...).
// - Android : nilai daripada google-services.json (api_key, mobilesdk_app_id, ...).
//
// Nilai ini bukan kata laluan; ia hanya mengenal pasti projek. Keselamatan
// data dijaga oleh peraturan Firestore (firestore.rules).
//
// Selagi apiKey kosong, aplikasi menggunakan Papan Markah dalam peranti sahaja.

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class KonfigFirebase {
  KonfigFirebase._();

  static const web = FirebaseOptions(
    apiKey: 'AIzaSyAv5rmoQkj8B6efxQaXTLpLkVBZ2NwN-3k',
    appId: '1:63458618180:web:49074e46d0332d6c5dc511',
    messagingSenderId: '63458618180',
    projectId: 'silangjawi-8d4f1',
    databaseURL: 'https://silangjawi-8d4f1-default-rtdb.asia-southeast1.firebasedatabase.app',
    authDomain: 'silangjawi-8d4f1.firebaseapp.com',
    storageBucket: 'silangjawi-8d4f1.firebasestorage.app',
  );

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyDhAY77tbz5FQJmq0ou3CIG3ZheRNIDbDE',
    appId: '1:63458618180:android:c2d2bb834d48d28c5dc511',
    messagingSenderId: '63458618180',
    projectId: 'silangjawi-8d4f1',
    databaseURL: 'https://silangjawi-8d4f1-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'silangjawi-8d4f1.firebasestorage.app',
  );

  /// Konfigurasi bagi platform semasa, atau null jika belum diisi /
  /// platform tidak disokong (cth. Windows) → Papan Markah tempatan sahaja.
  static FirebaseOptions? get semasa {
    final FirebaseOptions o;
    if (kIsWeb) {
      o = web;
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      o = android;
    } else {
      return null;
    }
    return o.apiKey.isEmpty ? null : o;
  }
}
