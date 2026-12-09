import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// ملف android/key.properties مش بيتعملّه commit (شوف android/.gitignore).
// لو موجود، البناء بيستخدم اسم الحزمة ومفتاح التوقيع اللي جواه.
// لو مش موجود، البناء بيكمّل زي الأول باسم الحزمة الحالي ومفتاح debug.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

android {
    namespace = "com.example.seba"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO(owner): ده اسم الحزمة الافتراضي ولسه com.example، وجوجل بلاي بيرفض
        // أي باكدج بيبدأ بـ com.example. حدّد الاسم النهائي قبل أول نشر، وبعد أول
        // نشر ما ينفعش يتغير أبدًا.
        // أسهل طريقة: حط applicationId في android/key.properties (شوف
        // android/key.properties.example) وبكده ما تحتاجش تلمس الملف ده.
        applicationId = keystoreProperties.getProperty("applicationId")
            ?: "com.example.seba"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // بمفتاحك الحقيقي لو android/key.properties موجود. لو مش موجود،
            // بيرجع لمفتاح debug عشان flutter run --release يشتغل محليًا،
            // لكن النسخة دي مش صالحة للنشر على جوجل بلاي.
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
