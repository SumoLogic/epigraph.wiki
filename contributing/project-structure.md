# Project structure overview
Epigraph project consists of the following groups:

- `jar-mavenizer-plugin`. Maven plugin for installing pre-built artifacts. Required for `light-psi` installation
- `light-psi`. PSI classes from IntelliJ required to run [GrammarKit](https://github.com/JetBrains/Grammar-Kit)-generated parsers in stand-alone mode
    - Required `jar-mavenizer-plugin` (for Maven builds)

<!--- vim: set spell foldlevel=3: -->
