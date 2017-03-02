# Building the project
Epigraph requires Java 8 or later, make sure it is installed.

Get the sources:
```
git clone git@github.com:SumoLogic/epigraph.git
cd epigraph
```

## Maven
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

<!--- vim: set spell foldlevel=3: -->
