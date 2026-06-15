import java.util.Properties
import java.io.FileInputStream

val keystoreProperties = Properties()
val keystorePropertiesFile = File(rootDir, "key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.filcon.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion


    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.filcon.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
    }
    signingConfigs {
        create("release") {
            val storeFilePath = keystoreProperties["storeFile"]?.toString()
                ?: error("storeFile not found in key.properties")
            storeFile = file(storeFilePath)

            storePassword = keystoreProperties["storePassword"]?.toString()
                ?: error("storePassword missing in key.properties")

            keyAlias = keystoreProperties["keyAlias"]?.toString()
                ?: error("keyAlias missing in key.properties")

            keyPassword = keystoreProperties["keyPassword"]?.toString()
                ?: error("keyPassword missing in key.properties")
        }
    }
    buildTypes {
        getByName("release") {
            signingConfig = signingConfigs.getByName("release")

            //  Disable R8 (fix your error)
            isMinifyEnabled = false
            isShrinkResources = false
            isDebuggable = false
        }
    }
    externalNativeBuild {
        cmake {
            path = file("src/main/cpp/CMakeLists.txt")
            version = "3.22.1"
        }
    }
}


flutter {
    source = "../.."
}
dependencies {
    // This is the standard way to pull in Flutter dependencies in KTS
    implementation(kotlin("stdlib-jdk7"))
    implementation("androidx.window:window:1.0.0")
    implementation("androidx.window:window-java:1.0.0")
}
