import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import java.util.Properties

plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.kotlin.compose)
}

val proxyProperties =
    Properties().apply {
        val file = rootProject.file("tetherless.properties")
        check(file.exists()) { "Create tetherless.properties from tetherless.properties.example" }
        file.inputStream().use(::load)
    }

fun proxyProperty(key: String): String =
    requireNotNull(proxyProperties.getProperty(key)) { "tetherless.properties is missing $key" }

android {
    namespace = "io.github.seeeeeeong.tetherless.app"
    compileSdk = 35

    defaultConfig {
        applicationId = "io.github.seeeeeeong.tetherless"
        minSdk = 31
        targetSdk = 35
        versionCode = 2
        versionName = "0.1.1"
        buildConfigField("int", "PROXY_PORT", proxyProperty("proxy.port"))
        buildConfigField("String", "PROXY_USERNAME", "\"${proxyProperty("proxy.username")}\"")
        buildConfigField("String", "PROXY_PASSWORD", "\"${proxyProperty("proxy.password")}\"")
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    buildFeatures {
        compose = true
        buildConfig = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

kotlin {
    compilerOptions.jvmTarget.set(JvmTarget.JVM_17)
}

dependencies {
    implementation(project(":socks"))
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(platform(libs.compose.bom))
    implementation(libs.compose.ui)
    implementation(libs.compose.material3)
}
