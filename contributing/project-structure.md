# Project structure overview
Epigraph project consists of the following groups:

- `jar-mavenizer-plugin`. Maven plugin for installing pre-built artifacts. Required for `light-psi` installation
- `light-psi`. PSI classes from IntelliJ required to run [GrammarKit](https://github.com/JetBrains/Grammar-Kit)-generated parsers in stand-alone mode
    - Depends on `jar-mavenizer-plugin` (for Maven builds)
- `java`. Java implementation of Epigraph data structures, clients and servers.
    - Some modules depend on `light-psi` for schema parsing
- `scala`. (incomplete) Scala implementation of Epigraph data structures, clients and servers.
- `compiler`. Epigraph schema compiler, builds in-memory representation of
    schema files.
    - Depends on a number of `java` modules for data structures and parsers
- `maven-plugin`. Maven plugin for compiling schema files
    - Depends on `compiler`
- `gradle-plugin`. Gradle plugin for compiling schema files
    - Depends on `compiler`
- `tests`. Test schemas and services.
    - Depends on `maven-plugin` or `gradle-plugin`
- `idea-plugin`.
    - Depends on `java` for data structures and parsers, but must not depend on
        `light-psi`, see below for details.

[[/img/structure.png]]

<!--- vim: set spell foldlevel=3: -->
