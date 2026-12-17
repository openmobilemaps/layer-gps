import org.gradle.internal.extensions.core.extra
import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import java.util.Properties

plugins {
	alias(libs.plugins.kotlin.multiplatform)
	alias(libs.plugins.android.multiplatform.library)
	alias(libs.plugins.vanniktech.publish)
}

fun moduleProperty(name: String): Provider<String> =
	providers.gradleProperty(name).orElse(
		providers.provider {
			val file = layout.projectDirectory.file("gradle.properties").asFile
			if (!file.isFile) null
			else Properties().run {
				file.inputStream().use(::load)
				getProperty(name)
			}
		}
	)

group = moduleProperty("GROUP").get()
version = moduleProperty("VERSION_NAME").getOrElse("unspecified")

val disableIosTargetsDuringIdeSync =
	providers.gradleProperty("kmp.disableIosTargetsDuringIdeSync")
		.map(String::toBoolean)
		.getOrElse(false)
val isIdeSync = System.getProperty("idea.sync.active")?.toBoolean() == true
val enableIosTargets = providers.gradleProperty("kmp.enableIosTargets")
	.map(String::toBoolean)
	.getOrElse(!(disableIosTargetsDuringIdeSync && isIdeSync))

val useRemoteSwiftPackages = providers.gradleProperty("useRemoteSwiftPackages")
	.map(String::toBoolean)
	.getOrElse(false)

val iosBinaryPackage = providers.gradleProperty("omm.ios.binaryPackage")
	.map { rootProject.layout.projectDirectory.dir(it) }
	.orNull
val iosBinaryVersion = providers.gradleProperty("omm.ios.binaryVersion").orNull

publishing {
	repositories {
		maven {
			val ubiqueMavenUrl: String by extra
			val ubiqueMavenUser: String by extra
			val ubiqueMavenPass: String by extra

			name = "UbiqueMaven"
			url = uri(ubiqueMavenUrl)
			credentials {
				username = ubiqueMavenUser
				password = ubiqueMavenPass
			}
			authentication {
				create<BasicAuthentication>("basic")
				create<DigestAuthentication>("digest")
			}
		}
	}
}

mavenPublishing {
	publishToMavenCentral(true)
	signAllPublications()
}

kotlin {
	compilerOptions {
		freeCompilerArgs.add("-Xexpect-actual-classes")
		optIn.add("kotlin.experimental.ExperimentalObjCName")
		optIn.add("kotlinx.cinterop.ExperimentalForeignApi")
	}

	android {
		namespace = "io.openmobilemaps.layergps.kmp"
		compileSdk = libs.versions.android.compileSdk.get().toInt()
		minSdk = libs.versions.android.minSdk.get().toInt()

		withJava()

		compilerOptions {
			jvmTarget.set(JvmTarget.JVM_21)
		}
	}

	if (enableIosTargets) {
		iosArm64()
		iosSimulatorArm64()
	}

	sourceSets {
		all {
			languageSettings.optIn("kotlin.experimental.ExperimentalObjCName")
			languageSettings.optIn("kotlinx.cinterop.ExperimentalForeignApi")
		}

		commonMain {
			kotlin.srcDir("bridging/kmp/commonMain/kotlin")
			kotlin.srcDir("kmp/commonMain/kotlin")

			dependencies {
				implementation(libs.kotlinx.coroutines)
			}
		}

		androidMain {
			kotlin.srcDir("bridging/kmp/androidMain/kotlin")
			kotlin.srcDir("kmp/androidMain/kotlin")

			dependencies {
				api(projects.layergps)
			}
		}

		if (enableIosTargets) {
			iosMain {
				kotlin.srcDir("bridging/kmp/iosMain/kotlin")
				kotlin.srcDir("kmp/iosMain/kotlin")
			}
		}
	}

	dependencies {
		api(projects.mapscoreKmp)
	}


	if (enableIosTargets) {
		swiftPMDependencies {
			discoverClangModulesImplicitly.set(false)

			if (iosBinaryVersion != null && iosBinaryPackage == null) {
				swiftPackage(
					url = url("ssh://git@github.com/UbiqueInnovation/openmobilemaps-ios-binary.git"),
					version = exact(iosBinaryVersion),
					products = listOf(product("LayerGps"), product("LayerGpsSharedModule")),
					importedClangModules = listOf("LayerGps", "LayerGpsSharedModule"),
				)
			} else if (useRemoteSwiftPackages && iosBinaryPackage == null) {
				swiftPackage(
					url = url("https://github.com/UbiqueInnovation/openmobilemaps.git"),
					version = exact(project.version.toString()),
					products = listOf(product("LayerGps"), product("LayerGpsSharedModule")),
					importedClangModules = listOf("LayerGps", "LayerGpsSharedModule"),
				)
			} else {
				localSwiftPackage(
					directory = iosBinaryPackage ?: project.layout.projectDirectory,
					products = listOf("LayerGps", "LayerGpsSharedModule"),
					importedClangModules = listOf("LayerGps", "LayerGpsSharedModule"),
				)
			}
		}
	}
}
