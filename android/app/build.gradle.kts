import java.security.KeyStore
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseSigningProperties = Properties().apply {
    val propertiesFile = rootProject.file("key.properties")
    if (propertiesFile.isFile) {
        propertiesFile.inputStream().use { load(it) }
    }
}

fun releaseSigningProperty(name: String): String? =
    releaseSigningProperties.getProperty(name)?.takeIf { it.isNotBlank() }

android {
    namespace = "dev.dusitek.lab.mokapin"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "dev.dusitek.lab.mokapin"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            storeFile = releaseSigningProperty("storeFile")?.let { rootProject.file(it) }
            storePassword = releaseSigningProperty("storePassword")
            keyAlias = releaseSigningProperty("keyAlias")
            keyPassword = releaseSigningProperty("keyPassword")
            storeType = "JKS"
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

val validateReleaseSigning by tasks.registering {
    group = "verification"
    description = "Checks that the upload keystore can sign release builds."

    val propertiesFile = rootProject.file("key.properties")
    val storePath = releaseSigningProperty("storeFile")
    val keystoreFile = storePath?.let { rootProject.file(it) }
    val storePassword = releaseSigningProperty("storePassword")
    val keyAlias = releaseSigningProperty("keyAlias")
    val keyPassword = releaseSigningProperty("keyPassword")

    doLast {
        if (!propertiesFile.isFile) {
            throw GradleException("Release signing: android/key.properties was not found. Copy key.properties.example and fill it in.")
        }

        val missing = mapOf(
            "storePassword" to storePassword,
            "keyPassword" to keyPassword,
            "keyAlias" to keyAlias,
            "storeFile" to storePath,
        ).filterValues { it == null }.keys
        if (missing.isNotEmpty()) {
            throw GradleException("Release signing: missing or empty in android/key.properties: ${missing.joinToString()}.")
        }

        if (!keystoreFile!!.isFile) {
            throw GradleException("Release signing: keystore not found at android/$storePath.")
        }
        if (!keystoreFile.canRead()) {
            throw GradleException("Release signing: keystore at android/$storePath is not readable.")
        }

        val keyStore = KeyStore.getInstance("JKS")
        try {
            keystoreFile.inputStream().use { keyStore.load(it, storePassword!!.toCharArray()) }
        } catch (_: Exception) {
            throw GradleException("Release signing: cannot open the keystore. Check storePassword and the keystore file.")
        }
        if (!keyStore.isKeyEntry(keyAlias)) {
            throw GradleException("Release signing: no signing key with the configured keyAlias in the keystore.")
        }
        try {
            keyStore.getKey(keyAlias, keyPassword!!.toCharArray())
        } catch (_: Exception) {
            throw GradleException("Release signing: cannot read the signing key. Check keyPassword.")
        }
    }
}

tasks.matching { it.name == "preReleaseBuild" || it.name == "compileFlutterBuildRelease" }.configureEach {
    dependsOn(validateReleaseSigning)
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
