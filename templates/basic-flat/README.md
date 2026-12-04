# my-project

> **Template: basic — flat layout.** Delete this quote block, rename
> `my_package`/`my-package`, and start writing code.

Linting, formatting and static typing, and nothing else — with the package
sitting at the repository root instead of under `src/`. Use it for small
single-package projects where the extra directory level is not worth it.

## What is included

| Tool               | Role                                       | Configured in               |
| ------------------ | ------------------------------------------ | --------------------------- |
| **uv**             | Python, virtualenv, dependencies, lockfile | `pyproject.toml`, `uv.lock` |
| **Ruff**           | Linting **and** formatting                 | `pyproject.toml`            |
| **Pyright**        | Static type checking, strict               | `pyproject.toml`            |
| **pre-commit**     | Runs the above on every commit             | `.pre-commit-config.yaml`   |
| **GitHub Actions** | The same checks, plus hygiene, on push/PR  | `.github/workflows/ci.yml`  |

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

| Group       | Contents         | CI job          |
| ----------- | ---------------- | --------------- |
| `lint`      | Ruff             | Lint and format |
| `typecheck` | Pyright          | Type check      |
| `hygiene`   | pre-commit       | File hygiene    |
| `dev`       | all of the above | —               |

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
└── my_package/
    ├── __init__.py
    ├── __main__.py           # python -m my_package
    └── greeting.py
```

The flat layout puts the package on `sys.path` whenever the repository root is
the working directory, so the code runs with no extra setup:

```bash
uv run python -m my_package
```

The trade-off is that imports succeed from the checkout even when packaging is
broken. Prefer `src/` for anything you intend to distribute.

## Everyday commands

| Task             | Command                             |
| ---------------- | ----------------------------------- |
| Lint             | `uv run ruff check .`               |
| Lint and autofix | `uv run ruff check --fix .`         |
| Format           | `uv run ruff format .`              |
| Check formatting | `uv run ruff format --check .`      |
| Type-check       | `uv run pyright`                    |
| Run every hook   | `uv run pre-commit run --all-files` |
| Update hook pins | `uv run pre-commit autoupdate`      |

Ruff is pinned twice: as the hook's `rev` and in the `lint` dependency
group. After `uv run pre-commit autoupdate`, run
`uv add --group lint ruff==<new version>`, so the hook and CI never disagree
about formatting.

## Renaming the package

Do this first, before `uv sync`:

```bash
git mv my_package your_package
git grep -l my_package | xargs sed -i 's/my_package/your_package/g'
git grep -l my-package | xargs sed -i 's/my-package/your-package/g'
```

`git grep` only touches files git tracks, so `.git/` itself and any
virtualenv are left alone. The `my-package` line renames the project in
`pyproject.toml` and `uv.lock` as well.
