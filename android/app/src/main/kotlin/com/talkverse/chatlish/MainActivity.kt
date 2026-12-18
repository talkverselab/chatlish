package com.talkverse.chatlish

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import com.google.firebase.messaging.FirebaseMessaging
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// 푸시 알림(2026-12-19): Flutter 의 Firebase 플러그인을 쓰지 않고 토큰만 채널로 넘긴다.
// 알림 표시는 FCM 이 한다(앱이 뒤에 있거나 꺼져 있을 때만 — 앱을 보고 있을 때는 화면이 스스로 새로 고친다).
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "chatlish/push").setMethodCallHandler { call, result ->
            when (call.method) {
                "getToken" -> {
                    try {
                        FirebaseMessaging.getInstance().token
                            .addOnSuccessListener { result.success(it) }
                            .addOnFailureListener { result.success(null) }
                    } catch (e: Exception) {
                        result.success(null)
                    }
                }
                // 채널 이름은 화면 언어로 받는다(폰 설정 > 알림에 보이는 이름). 서버가 보내는 channel_id 와 같아야 한다.
                "channels" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        val nm = getSystemService(NotificationManager::class.java)
                        val names = call.arguments as? Map<*, *> ?: emptyMap<String, String>()
                        for (kind in listOf("msg", "hello", "report")) {
                            val name = (names[kind] as? String) ?: kind
                            nm.createNotificationChannel(NotificationChannel("chatlish_$kind", name, NotificationManager.IMPORTANCE_HIGH))
                        }
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
