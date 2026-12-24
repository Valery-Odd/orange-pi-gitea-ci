# Native Orange Pi CI demo

A small dependency-free native program tests disk threshold semantics. `make package` builds, tests, and produces a stripped static binary plus SHA256. The Gitea workflow verifies that the actual runner and binary are ARM64 and uploads the result. A negative case returns exit code 1, invalid input returns 2, healthy input returns 0.
