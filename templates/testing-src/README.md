# my-project

> **Template: testing — `src` layout.** Delete this quote block, rename
> `my_package`/`my-package`, and start writing code.

Everything in the basic `src` template, plus a test suite. Use it for
applications and services that are run from a checkout — if you also need to
publish the project to an index, start from `packaged-src` instead.

## What is included

| Tool               | Role                                       | Configured in               |
| ------------------ | ------------------------------------------ | --------------------------- |
| **uv**             | Python, virtualenv, dependencies, lockfile | `pyproject.toml`, `uv.lock` |
| **Ruff**           | Linting **and** formatting                 | `pyproject.toml`            |
| **Pyright**        | Static type checking, strict               | `pyproject.toml`            |
| **pytest**         | Test runner                                | `pyproject.toml`            |
| **coverage.py**    | Branch coverage, 100% threshold            | `pyproject.toml`            |
| **pre-commit**     | Runs Ruff and Pyright on every commit      | `.pre-commit-config.yaml`   |
| **GitHub Actions** | Lint, type-check, test, hygiene on push/PR | `.github/workflows/ci.yml`  |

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

## Dependency groups

`pyproject.toml` declares one [PEP 735](https://peps.python.org/pep-0735/)
dependency group per CI job, so each job installs only the tools it runs
instead of the whole toolchain:

| Group       | Contents             | CI job          |
| ----------- | -------------------- | --------------- |
| `lint`      | Ruff                 | Lint and format |
| `test`      | pytest, coverage.py  | Tests           |
| `typecheck` | Pyright, plus `test` | Type check      |
| `hygiene`   | pre-commit           | File hygiene    |
| `dev`       | all of the above     | —               |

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
├── .github/workflows/ci.yml
├── .pre-commit-config.yaml
├── pyproject.toml            # every tool is configured here
├── uv.lock                   # exact versions of every dependency
├── src/
│   └── my_package/
│       ├── __init__.py
│       ├── __main__.py       # python -m my_package
│       └── greeting.py
└── tests/
    └── test_greeting.py
```

The package is not installed. `tool.pytest.ini_options.pythonpath = ["src"]`
puts it on the path for the test run, and
`PYTHONPATH=src uv run python -m my_package` does the same when you want to run
it by hand. `tests/` deliberately has no
`__init__.py`: pytest's `importlib` import mode does not need one.

## Everyday commands

| Task                | Command                                                   |
| ------------------- | --------------------------------------------------------- |
| Lint                | `uv run ruff check .`                                     |
| Lint and autofix    | `uv run ruff check --fix .`                               |
| Format              | `uv run ruff format .`                                    |
| Type-check          | `uv run pyright`                                          |
| Tests               | `uv run pytest`                                           |
| Tests with coverage | `uv run coverage run -m pytest && uv run coverage report` |
| Coverage as HTML    | `uv run coverage html` then open `htmlcov/index.html`     |
| Run every hook      | `uv run pre-commit run --all-files`                       |

Coverage is wired to run coverage.py directly rather than through a pytest
plugin: `coverage run -m pytest` measures the interpreter from the outside, so
it also sees code that runs at import time.

`fail_under = 100` in `pyproject.toml` is deliberate. The template starts at
100%, which makes every drop a visible decision rather than a slow slide.
Lower it if that is not the bargain you want.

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
