import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

/* 🔐 Load keystore properties */
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.microfinsoft.app"
    compileSdk = 36
    ndkVersion = "27.0.12077973"

    packagingOptions {
        // SmartPOS native libs
        pickFirst("**/libSmartPosSys.so")
        pickFirst("**/libSmartPosJni.so")
    }

    defaultConfig {
        applicationId = "com.microfinsoft.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true

        ndk {
            abiFilters += listOf("armeabi-v7a", "arm64-v8a")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = "11"
    }

    buildFeatures {
        aidl = true
    }

    /* 🔐 Signing config (ADDED) */
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }

    buildTypes {
        getByName("debug") {
            isMinifyEnabled = false
            isShrinkResources = false
            signingConfig = signingConfigs.getByName("debug")
        }

        getByName("release") {
            isMinifyEnabled = false
            isShrinkResources = false
            signingConfig = signingConfigs.getByName("release") // ✅ FIXED
        }
    }

    sourceSets {
        getByName("main") {
            java.srcDirs("src/main/kotlin")
            aidl.srcDirs("src/main/aidl")
            jniLibs.srcDirs("src/main/jniLibs")
            // If .aar extracts JNI libs, this folder will read them
        }
    }
}

flutter {
    source = "../.."
}

repositories {
    google()
    mavenCentral()

    // Local AARs folder (for extraction only)
    flatDir {
        dirs("libs")
    }
}

dependencies {
    implementation("org.jetbrains.kotlin:kotlin-stdlib-jdk7:1.9.22")
    implementation("androidx.annotation:annotation:1.7.1")
    implementation("androidx.multidex:multidex:2.0.1")

    // SmartPOS SDK
    implementation(files("libs/SmartPos_2.0.1_fixed.aar"))
}

tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile> {
    dependsOn(":app:compileDebugAidl")
    dependsOn(":app:compileReleaseAidl")
}

configurations.all {
    resolutionStrategy {
        force("androidx.browser:browser:1.8.0")
        force("androidx.core:core:1.13.1")
        force("androidx.core:core-ktx:1.13.1")
    }
}
