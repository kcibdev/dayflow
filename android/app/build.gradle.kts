import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
    println(">>> [DayFlow Build] Loaded signing properties from: ${keystorePropertiesFile.absolutePath}")
} else {
    println(">>> [DayFlow Build] WARNING: key.properties NOT found, fallback to debug signing")
}

android {
    namespace = "com.kcib.dayflow"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.kcib.dayflow"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            val keyAliasProp = keystoreProperties.getProperty("keyAlias")
            val keyPasswordProp = keystoreProperties.getProperty("keyPassword")
            val storeFileProp = keystoreProperties.getProperty("storeFile")
            val storePasswordProp = keystoreProperties.getProperty("storePassword")

            if (!keyAliasProp.isNullOrBlank() && !storeFileProp.isNullOrBlank()) {
                keyAlias = keyAliasProp
                keyPassword = keyPasswordProp
                
                val candidate1 = rootProject.file(storeFileProp)
                val candidate2 = project.file(storeFileProp)
                val candidate3 = file(storeFileProp)

                val resolvedStoreFile = when {
                    candidate1.exists() -> candidate1.absoluteFile
                    candidate2.exists() -> candidate2.absoluteFile
                    candidate3.exists() -> candidate3.absoluteFile
                    else -> candidate1.absoluteFile
                }

                storeFile = resolvedStoreFile
                storePassword = storePasswordProp
                println(">>> [DayFlow Build] Keystore resolved: ${resolvedStoreFile.absolutePath} (exists = ${resolvedStoreFile.exists()})")
            }
        }
    }

    buildTypes {
        release {
            val releaseSigning = signingConfigs.getByName("release")
            if (releaseSigning.storeFile != null && releaseSigning.storeFile!!.exists()) {
                signingConfig = releaseSigning
                println(">>> [DayFlow Build] Configured RELEASE build type with RELEASE signingConfig")
            } else {
                signingConfig = signingConfigs.getByName("debug")
                println(">>> [DayFlow Build] WARNING: Release keystore not found, using DEBUG signingConfig")
            }

            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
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
