# my-package

> **Template: packaged — `src` layout.** Delete this quote block, rename
> `my_package`/`my-package`, fill in `[project]`, and start writing code.

Everything in the testing `src` template, plus a complete packaging and release
setup: Hatchling as the build backend, a console-script entry point, PEP 561
typing metadata, and a tag-triggered PyPI release workflow using trusted
publishing.

## What is included

| Tool               | Role                                       | Configured in                   |
| ------------------ | ------------------------------------------ | ------------------------------- |
| **uv**             | Python, virtualenv, dependencies, lockfile | `pyproject.toml`, `uv.lock`     |
| **Ruff**           | Linting **and** formatting                 | `pyproject.toml`                |
| **Pyright**        | Static type checking, strict               | `pyproject.toml`                |
| **pytest**         | Test runner                                | `pyproject.toml`                |
| **coverage.py**    | Branch coverage, 100% threshold            | `pyproject.toml`                |
| **Hatchling**      | Build backend (sdist + wheel)              | `pyproject.toml`                |
| **pre-commit**     | Runs Ruff and Pyright on every commit      | `.pre-commit-config.yaml`       |
| **GitHub Actions** | Lint, type-check, test, build, hygiene     | `.github/workflows/ci.yml`      |
| **GitHub Actions** | Publish to PyPI on a `v*` tag              | `.github/workflows/release.yml` |

## Getting started

```bash
uv sync
uv run pre-commit install
```

`uv sync` creates `.venv` and installs exactly the versions pinned in
`uv.lock` — downloading Python 3.14 first, if you do not have it. `pre-commit
install` is what makes the hooks run on `git commit`. Everything else goes
through `uv run`, which uses `.venv` without your having to activate it; the
Pyright hook does the same.

uv installs the project itself in editable mode. That is what makes
`import my_package` and the `my-package` console script work in the
virtualenv, with no `PYTHONPATH` juggling.

## Dependency groups

`pyproject.toml` declares one [PEP 735](https://peps.python.org/pep-0735/)
dependency group per CI job, so each job installs only the tools it runs
instead of the whole toolchain:

| Group       | Contents                             | CI job             |
| ----------- | ------------------------------------ | ------------------ |
| `lint`      | Ruff                                 | Lint and format    |
| `test`      | pytest, coverage.py                  | Tests              |
| `typecheck` | Pyright, plus `test`                 | Type check         |
| `build`     | twine (`uv build` does the building) | Build distribution |
| `hygiene`   | pre-commit                           | File hygiene       |
| `dev`       | all of the above                     | —                  |

`dev` includes all of the others, and it is the group `uv sync` installs
by default.

## Dependencies and `uv.lock`

`uv.lock` pins every dependency, tools included, to an exact version and hash.
Commit it. CI installs from it with `uv sync --locked`, which fails if the lock
has fallen out of step with `pyproject.toml` instead of quietly re-resolving,
and the `uv-lock` pre-commit hook re-locks for you if you edit
`pyproject.toml` by hand.

| Task                       | Command                            |
| -------------------------- | ---------------------------------- |
| Add a runtime dependency   | `uv add <package>`                 |
| Add a tool to a group      | `uv add --group <group> <package>` |
| Upgrade everything         | `uv lock --upgrade && uv sync`     |
| Sync after pulling changes | `uv sync`                          |

## Layout

```
.
├── .github/workflows/
│   ├── ci.yml
│   └── release.yml
├── .pre-commit-config.yaml
├── CHANGELOG.md
├── LICENSE
├── pyproject.toml            # packaging metadata and every tool's config
├── uv.lock                   # exact versions of every dependency
├── src/
│   └── my_package/
│       ├── __init__.py       # holds __version__, read by Hatchling
│       ├── __main__.py       # python -m my_package / my-package
│       ├── greeting.py
│       └── py.typed          # PEP 561: ships the inline type information
└── tests/
    └── test_greeting.py
```

## Everyday commands

| Task                   | Command                                                   |
| ---------------------- | --------------------------------------------------------- |
| Lint                   | `uv run ruff check .`                                     |
| Format                 | `uv run ruff format .`                                    |
| Type-check             | `uv run pyright`                                          |
| Tests with coverage    | `uv run coverage run -m pytest && uv run coverage report` |
| Build sdist and wheel  | `uv build`                                                |
| Check the metadata     | `uv run twine check --strict dist/*`                      |
| Run the console script | `uv run my-package`                                       |
| Run every hook         | `uv run pre-commit run --all-files`                       |

## Before the first release

1. Set `name`, `description`, `authors` and `[project.urls]` in
   `pyproject.toml`, and check the `classifiers`.
2. Confirm the distribution name is free on PyPI — it is separate from the
   import name (`my-package` on the index, `my_package` in your code).
3. Register the repository as a
   [Trusted Publisher](https://docs.pypi.org/trusted-publishers/) on PyPI, and
   create a GitHub environment named `pypi`. No API token is stored anywhere.
4. Release by bumping `__version__` in `src/my_package/__init__.py`, updating
   `CHANGELOG.md`, then pushing the matching tag:

   ```bash
   git tag -a v0.1.0 -m "v0.1.0" && git push origin v0.1.0
   ```

The version has a single source of truth: `__version__` in the package.
Hatchling reads it at build time, so there is nothing to keep in sync.

## Renaming the package

Do this first, before `uv sync`:

```bash
git mv src/my_package src/your_package
git grep -l my_package | xargs sed -i 's/my_package/your_package/g'
git grep -l my-package | xargs sed -i 's/my-package/your-package/g'
```

`git grep` only touches files git tracks, so `.git/` itself and any
virtualenv are left alone. The `my-package` line renames the project in
`pyproject.toml` and `uv.lock` as well.
