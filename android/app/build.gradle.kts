plugins {
    id("com.android.application")
    id("com.google.gms.google-services") // Firebase services plugin
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin") // Flutter plugin must come after others
}

android {
    namespace = "com.example.functions_management" // ✅ Use your actual package name
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    defaultConfig {
        applicationId = "com.example.functions_management" // ✅ Match Firebase & package name
        minSdk = 23 // Firebase Auth & Google Sign-In requires API 23+
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug") // Replace with release config if needed
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }
}

flutter {
    source = "../.."
}

dependencies {
    // implementation("com.google.android.gms:play-services-auth:20.7.0") // ✅ Required for Google Sign-In
    implementation("com.google.firebase:firebase-firestore:25.0.0")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")

    // Other dependencies can be added here, if needed
}
