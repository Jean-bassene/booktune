plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}


android {
    namespace = "com.booktune.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_1_8
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = "1.8"
    }

    defaultConfig {
        applicationId = "com.booktune.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        // Configuration temporaire avec debug keys pour test
        getByName("debug") {
            // Utilisation des clés debug temporaires
        }
        create("release") {
            storeFile = file("keystore_production.jks")
            storePassword = "BookTune2024Production"
            keyAlias = "booktune_release"
            keyPassword = "BookTune2024Production"
        }
    }

    buildTypes {
        release {
            // Signé avec la clé debug pour installation directe sur le téléphone.
            // À remplacer par le keystore de production avant publication.
            signingConfig = signingConfigs.getByName("debug")
            // R8 désactivé pour ce build de test : évite de casser audio_service /
            // media3 tant que les règles ProGuard n'ont pas été validées.
            isMinifyEnabled = false
            isShrinkResources = false
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

dependencies {
    // Core library desugaring pour flutter_local_notifications
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")
}

flutter {
    source = "../.."
}
