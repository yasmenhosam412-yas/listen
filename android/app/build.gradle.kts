plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.yasmen.liste"
    compileSdk = 36
    ndkVersion = "29.0.14206865"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_1_8
        isCoreLibraryDesugaringEnabled = true
    }

    kotlin {
        compilerOptions {
            jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_1_8)
        }
    }

    defaultConfig {
        applicationId = "com.yasmen.liste"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = "mykey"
            keyPassword = "123456789"
            storeFile = file("E:/improve/listen/android/app/release-key.jks")
            storePassword = "123456789"
        }
    }

    buildTypes {
        getByName("debug") {
            // Must match an Android OAuth SHA-1 registered in Firebase, otherwise
            // Google Sign-In fails with CredMan [16] Account reauth failed.
            signingConfig = signingConfigs.getByName("release")
        }
        getByName("release") {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            ndk {
                abiFilters.clear()
                abiFilters.add("armeabi-v7a")
                abiFilters.add("arm64-v8a")
            }
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation("org.jetbrains.kotlin:kotlin-stdlib:2.3.0")
    implementation("androidx.annotation:annotation:1.6.0");
    implementation("androidx.core:core-ktx:1.12.0");
    implementation("androidx.appcompat:appcompat:1.7.0");
    implementation("com.google.android.material:material:1.11.0");
    implementation("com.google.android.play:review-ktx:2.0.2")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
