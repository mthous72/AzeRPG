import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing (#251). The key and its passwords never enter the repository. They are in a
// properties file that every checkout and the release build worktree (C:\azerpg-build) can
// reach: the path in AZERPG_ANDROID_KEY_PROPERTIES, else ~/.azerpg/android-key.properties.
// See docs/operations/android-release.md.
val keyPropertiesFromEnv: String? =
    System.getenv("AZERPG_ANDROID_KEY_PROPERTIES")?.takeIf { it.isNotBlank() }
val keyPropertiesFile: File =
    if (keyPropertiesFromEnv != null) File(keyPropertiesFromEnv)
    else File(System.getProperty("user.home"), ".azerpg/android-key.properties")
if (keyPropertiesFromEnv != null && !keyPropertiesFile.isFile) {
    throw GradleException("AZERPG_ANDROID_KEY_PROPERTIES names $keyPropertiesFile, which does not exist.")
}
val releaseKey: Properties? =
    if (keyPropertiesFile.isFile) Properties().apply { keyPropertiesFile.inputStream().use { load(it) } }
    else null

fun releaseKeyValue(name: String): String =
    releaseKey?.getProperty(name)?.trim()?.takeIf { it.isNotEmpty() }
        ?: throw GradleException("$keyPropertiesFile has no $name.")

android {
    namespace = "io.github.mthous72.azerpg"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Permanent once the app is on Google Play: Android treats another ID as another app (#251).
        applicationId = "io.github.mthous72.azerpg"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // The on-device voice's native libraries (sherpa_onnx, #898) ship in every build, one set
        // per ABI, so only the ABIs the platform table names are packaged: the 32-bit x86 set is
        // dropped.
        ndk {
            abiFilters += listOf("arm64-v8a", "armeabi-v7a", "x86_64")
        }
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    packaging {
        jniLibs {
            excludes += "**/libsherpa-onnx-cxx-api.so"
            useLegacyPackaging = true
        }
    }

    signingConfigs {
        if (releaseKey != null) {
            create("release") {
                // A relative storeFile is next to the properties file.
                storeFile = keyPropertiesFile.parentFile.resolve(releaseKeyValue("storeFile"))
                storePassword = releaseKeyValue("storePassword")
                keyAlias = releaseKeyValue("keyAlias")
                keyPassword = releaseKeyValue("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (releaseKey != null) {
                signingConfigs.getByName("release")
            } else {
                // No key on this computer, so `flutter run --release` still works.
                // tools/check.ps1 -Release refuses to build without the key.
                logger.warn("No Android release key at $keyPropertiesFile; release builds are signed with the debug key.")
                signingConfigs.getByName("debug")
            }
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
