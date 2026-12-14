allprojects {
    // home_widget 0.8.1 declares Glance 1.+, which otherwise picks an
    // alpha that requires API 37 and AGP 9.1, beyond this Flutter SDK.
    configurations.configureEach {
        resolutionStrategy.force("androidx.glance:glance-appwidget:1.1.1")
    }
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
