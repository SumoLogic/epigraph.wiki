# Building the project
Epigraph requires Java 8 or later, make sure it is installed.

Get the sources:
```
git clone git@github.com:SumoLogic/epigraph.git
cd epigraph
```

## Maven
```
./mvnw clean install -Plight-psi,main
```

## Gradle
Gradle version 3.5 is required, 4.x not supported yet.

- Publish epigraph gradle plugins with dependencies
```
./gradlew -c settings-bootstrap.gradle publishGradlePlugins
```

- Build the project
```
./gradlew clean build
```

- To build IDEA plugin only
```
./gradlew :idea-plugin:buildPlugin
```
Plugin zip file will be located in `epigraph/project/idea-plugin/build/distributions`

<!--- vim: set spell foldlevel=3: -->
