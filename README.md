![license](https://img.shields.io/badge/License-Apache_2.0-green)

Welcome to ple and plec! This is a small programming language and its compiler.

> **Note**
>
> Ple and plec has many experimental features and hacks now, you might disregard them when you are using ple.

## Compile
You should install `git` and `opam` then you might execute the following commands.
```bash
$ git clone https://github.com/OpenUpace/plec.git
$ cd plec
$ opam install . --with-test --deps-only -y
$ dune exec plec -- examples/1.ple # Compile the example
```
> **Note:** you should add runtime/ to /path/to/include/ple/, otherwise you will get some errors.

> **Note:** you shall create the `cc` symbolic link as your **C compiler**, otherwise you will fail to compile.

## Features
- Simple semantic analysis and stack-based scope.
- Simple C-based backend.

---

## Acknowledgments
Many compiler implementations which are written in OCaml.

## Contributing
We thank you for contributing plec. Please read the CONTRIBUTING.md before contributing.

## License
Plec is licensed under the Apache 2.0 License.
