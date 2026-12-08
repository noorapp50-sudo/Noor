plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.noor.noor"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Test builds keep the .flutter suffix; the ship build passes
        // -PshipId=true so the APK updates the original app in place.
        applicationId = if (project.hasProperty("shipId")) "com.noor.noor" else "com.noor.noor.flutter"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // The ship build injects the release keystore with the standard
    // -Pandroid.injected.signing.* properties (same secrets the original
    // app's workflow used, so the certificate matches the installed app).
    if (project.hasProperty("android.injected.signing.store.file")) {
        signingConfigs {
            create("release") {
                storeFile = file(project.property("android.injected.signing.store.file") as String)
                storePassword = project.property("android.injected.signing.store.password") as String
                keyAlias = project.property("android.injected.signing.key.alias") as String
                keyPassword = project.property("android.injected.signing.key.password") as String
            }
        }
    }

    buildTypes {
        release {
            // R8 OOMs on the small build box; skip minification.
            isMinifyEnabled = false
            isShrinkResources = false
            signingConfig = if (project.hasProperty("android.injected.signing.store.file"))
                signingConfigs.getByName("release") else signingConfigs.getByName("debug")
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
    implementation("com.batoulapps.adhan:adhan:1.2.1")
    implementation("androidx.core:core-ktx:1.13.1")
}
