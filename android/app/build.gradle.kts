plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.wizardscorekeeper.wizard_scorekeeper"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.wizardscorekeeper.wizard_scorekeeper"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // Minimum supported Android version: 8.0 (API 26).
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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

// Flutter's Gradle plugin expects app-release.apk in outputs/flutter-apk.
// Keep that file for Flutter and also create a distribution-friendly name.
val releaseApkFileName = "Wizard Scorekeeper - ${flutter.versionName}.apk"

tasks.register("nameReleaseApk") {
    dependsOn("copyFlutterApksRelease")

    doLast {
        val outputDirectory = layout.buildDirectory.dir("outputs/flutter-apk").get().asFile
        val sourceApk = outputDirectory.resolve("app-release.apk")
        if (!sourceApk.isFile) {
            throw GradleException("Expected release APK not found: $sourceApk")
        }

        val namedApk = outputDirectory.resolve(releaseApkFileName)
        sourceApk.copyTo(namedApk, overwrite = true)
        println("Named release APK: ${namedApk.absolutePath}")
    }
}

tasks.configureEach {
    if (name == "assembleRelease") {
        dependsOn("nameReleaseApk")
    }
}
