# Building the project: maven
- Install `light-psi` to local repo
```
mvn clean install -P jar-mavenizer && mvn clean install -P light-psi
```

- Build the project
```
mvn clean install
```

# Building the project: gradle
- Publish epigraph gradle plugins with dependencies
```
gradle -c settings-bootstrap.gradle publishGradlePlugins
```

- Build the project
```
gradle clean build
```

<!--- vim: set spell foldlevel=3: -->
