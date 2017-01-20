# Building the project
Epigraph requires Java 8 or later, make sure it is installed.

## Maven
- Install `light-psi` to local repo
```
mvn clean install -P jar-mavenizer && mvn clean install -P light-psi
```

- Build the project
```
mvn clean install
```

## Gradle
- Publish epigraph gradle plugins with dependencies
```
gradle -c settings-bootstrap.gradle publishGradlePlugins
```

- Build the project
```
gradle clean build
```

# IntelliJ IDEA project setup
Overview:
- Install latest Community or Ultimate version
- Install Scala plugin
- Install Epigraph plugin
- Import maven or gradle project

## Installing Epigraph plugin
Either download from [github](https://github.com/SumoLogic/epigraph/) or build with gradle:
```
gradle -c settings-bootstrap.gradle publishGradlePlugins   # if not performed already
gradle :idea-plugin:buildPlugin
```
Then install from zip found in `idea-plugin/build/distributions`

## Importing Maven project
- On new welcome screen: `Import project`
- Navigate to the checked out project
- `Import project from external model`, select `Maven`
- On `Import Project` screen:
    - Check `Import Maven projects automatically`
    - Check `Create module groups for multi-module Maven projects`
    - Add `epigraph` to `Dependency types`
- Select all profiles except `idea-plugin`
- When selecting SDK: ensure Java 8 is used
- After importing: enable `light-psi-dependent` profile in the `Maven Projects`
    tool window

## Importing Gradle project
- On new welcome screen: `Import project`
- Navigate to the checked out project
- `Import project from external model`, select `Gradle`
- On `Import Project` screen:
    - Check `Use auto-import`
    - Make sure Gradle 3.0 or later is used
    - Make sure Gradle JVM is set to Java 8
- Select all modules when asked which modules to include in the project


<!--- vim: set spell foldlevel=3: -->
