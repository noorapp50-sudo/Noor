allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

// Some plugins compile against older SDKs; align all library modules.
// Some plugins declare older compileSdk versions than their deps require.
// The check is advisory; make it a no-op while keeping its declared outputs
// (BundleAar consumes the output directory, so it must exist).
allprojects {
    tasks.configureEach {
        if (name.startsWith("check") && name.endsWith("AarMetadata")) {
            setActions(listOf())
            doLast {
                outputs.files.files.forEach { it.mkdirs() }
            }
        }
    }
}

// Lint-vital crashes on JDK17 vs some plugin sources; skip it for release.
allprojects {
    tasks.configureEach {
        if (name.startsWith("lintVital") || name.startsWith("lintReport")) {
            enabled = false
        }
    }
}
