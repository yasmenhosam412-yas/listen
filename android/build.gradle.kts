allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

// fluttertoast 8.2.14 still compiles against Android 33. Register this before
// evaluationDependsOn, which evaluates :app immediately.
subprojects {
    if (state.executed) {
        bumpCompileSdkIfNeeded()
    } else {
        afterEvaluate { bumpCompileSdkIfNeeded() }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

fun Project.bumpCompileSdkIfNeeded() {
    val android = extensions.findByName("android") ?: return
    val current = android.javaClass.methods
        .firstOrNull { it.name == "getCompileSdk" && it.parameterCount == 0 }
        ?.invoke(android) as? Int
    if (current != null && current >= 36) return
    val setCompileSdk = android.javaClass.methods.firstOrNull {
        it.name == "setCompileSdk" && it.parameterCount == 1
    } ?: android.javaClass.methods.firstOrNull {
        it.name == "compileSdkVersion" && it.parameterCount == 1
    } ?: return
    setCompileSdk.invoke(android, 36)
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
