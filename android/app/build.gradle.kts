plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")   // android/app/google-services.json(저장소 제외 — Doppler CHATLISH_GOOGLE_SERVICES_JSON_B64 에서 복원)
}

android {
    namespace = "com.talkverse.chatlish"
    compileSdk = 37   // androidx.core 1.19 가 37 이상을 요구(2026-12-11)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true   // flutter_local_notifications 요구
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.talkverse.chatlish"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // 플레이 업로드 키(2026-11-28): 환경변수 CHATLISH_UPLOAD_KEY_PASSWORD 가 있을 때만 정식 키로 서명한다(tools/android_release.sh).
    // 없으면 예전처럼 디버그 키 — Zealot 시험 빌드의 덮어 설치를 끊지 않으려고. 키 파일·비밀번호는 Doppler(SIGNKEY_CHATLISH_UPLOAD_B64).
    val uploadPw: String? = System.getenv("CHATLISH_UPLOAD_KEY_PASSWORD")
    signingConfigs {
        if (!uploadPw.isNullOrEmpty()) {
            create("upload") {
                storeFile = file(System.getProperty("user.home") + "/.android/chatlish-upload.jks")
                storePassword = uploadPw
                keyAlias = "upload"
                keyPassword = uploadPw
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (!uploadPw.isNullOrEmpty()) "upload" else "debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation(platform("com.google.firebase:firebase-bom:34.7.0"))
    implementation("com.google.firebase:firebase-messaging")
}
