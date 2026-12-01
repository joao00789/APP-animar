plugins {
    alias(libs.plugins.android.library)
    alias(libs.plugins.kotlin.android)
}

android {
    namespace = "com.atelie.studio.engine.color"
    compileSdk = 35
    defaultConfig { minSdk = 26 }
}
