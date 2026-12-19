plugins {
    id("com.android.application")
}

android {
    namespace = "me.lesovoy.russianphonetic"
    compileSdk = 35

    defaultConfig {
        applicationId = "me.lesovoy.russianphonetic"
        minSdk = 21
        targetSdk = 35
        versionCode = 1
        versionName = "1.0"
    }
}