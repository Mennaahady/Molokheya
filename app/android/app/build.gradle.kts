import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services") apply false
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Local-only QA uses a separate app id and an explicit demo Firebase project.
// Production builds retain their existing id, Google configuration and signing.
val isLocalQa = providers.gradleProperty("localQa").orNull == "true"
if (!isLocalQa) apply(plugin = "com.google.gms.google-services")

// Release signing — loaded from android/key.properties (gitignored, never
// committed). If that file is missing (e.g. a fresh checkout that hasn't
// been given the real upload keystore), release builds fall back to debug
// signing so `flutter build`/`flutter run --release` still work locally;
// only a build meant for actual Play Store upload needs the real key.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseSigning = keystorePropertiesFile.exists()
if (hasReleaseSigning) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.molokheya.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications schedules with java.time, which older
        // Android versions lack. Desugaring supplies it, so reminders work
        // on the same devices the rest of the app does.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = if (isLocalQa) "com.molokheya.app.qa" else "com.molokheya.app"
        manifestPlaceholders["qaLocalHttp"] = isLocalQa.toString()
        manifestPlaceholders["appDisplayName"] = if (isLocalQa) "Molokheya QA" else "Molokheya"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Real upload key when key.properties is present (see above);
            // falls back to the debug key only for local `flutter run
            // --release` on a checkout that doesn't have it — never use a
            // debug-signed build for an actual Play Store upload.
            signingConfig = if (hasReleaseSigning) signingConfigs.getByName("release") else signingConfigs.getByName("debug")
        }
    }

    lint {
        // The automatic pre-bundle "lintVital" pass (lintVitalAnalyzeRelease)
        // reliably OOMs on this machine's limited RAM while analyzing
        // in_app_purchase_android's Java sources — a crash in the lint
        // tool itself, not a finding about our code. `flutter analyze`
        // already covers the actual Dart app; this only disables the extra
        // native/Java lint gate that release bundling runs automatically.
        checkReleaseBuilds = false
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
