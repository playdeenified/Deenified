import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseProperties = Properties()
val releasePropertiesFile = rootProject.file("key.properties")
if (releasePropertiesFile.exists()) {
    releasePropertiesFile.inputStream().use { releaseProperties.load(it) }
}

android {
    namespace = "com.deenified.deenified"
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
        applicationId = "com.deenified.deenified"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = releaseProperties.getProperty("keyAlias")
            keyPassword = releaseProperties.getProperty("keyPassword")
            storePassword = releaseProperties.getProperty("storePassword")
            storeFile = releaseProperties.getProperty("storeFile")?.let {
                rootProject.file(it)
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

val validateReleaseConfiguration by tasks.registering {
    doLast {
        listOf("keyAlias", "keyPassword", "storePassword", "storeFile").forEach {
            require(!releaseProperties.getProperty(it).isNullOrBlank()) {
                "Missing $it in android/key.properties. Release builds require the existing upload key."
            }
        }
        require(rootProject.file(releaseProperties.getProperty("storeFile")).isFile) {
            "The upload keystore in android/key.properties does not exist."
        }
        val environmentFile = rootProject.file("../.env")
        val hasGoogleKey = environmentFile.isFile && environmentFile.readLines().any {
            it.trim().matches(Regex("REVENUECAT_GOOGLE_API_KEY\\s*=\\s*[\"']?goog_[A-Za-z0-9]+[\"']?\\s*"))
        }
        require(hasGoogleKey) {
            "Set REVENUECAT_GOOGLE_API_KEY in .env before building a release."
        }
    }
}

tasks.configureEach {
    if (name == "preReleaseBuild") {
        dependsOn(validateReleaseConfiguration)
    }
}

flutter {
    source = "../.."
}
