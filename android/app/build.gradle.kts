import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keyPropertiesFile = rootProject.file("key.properties")
if (!keyPropertiesFile.isFile) {
    throw GradleException(
        "android/key.properties fehlt. Release-Build ohne Upload-Key abgebrochen."
    )
}

val keyProperties = Properties().apply {
    keyPropertiesFile.inputStream().use { load(it) }
}

fun requiredSigningProperty(name: String): String =
    keyProperties.getProperty(name)?.takeIf { it.isNotBlank() }
        ?: throw GradleException(
            "Erforderlicher Signaturwert '$name' fehlt in android/key.properties."
        )

val releaseStoreFile = rootProject.file(requiredSigningProperty("storeFile"))
if (!releaseStoreFile.isFile) {
    throw GradleException(
        "Der in android/key.properties referenzierte Keystore wurde nicht gefunden."
    )
}

val releaseStorePassword = requiredSigningProperty("storePassword")
val releaseKeyAlias = requiredSigningProperty("keyAlias")
val releaseKeyPassword = requiredSigningProperty("keyPassword")

if (releaseKeyAlias != "kostuno-upload") {
    throw GradleException(
        "Der konfigurierte keyAlias entspricht nicht dem erwarteten Upload-Key-Alias."
    )
}

android {
    namespace = "de.kostuno.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "de.kostuno.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            storeFile = releaseStoreFile
            storePassword = releaseStorePassword
            keyAlias = releaseKeyAlias
            keyPassword = releaseKeyPassword
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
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
