# python-templates-uv

Ready-to-use starting points for Python projects, managed with
[uv](https://docs.astral.sh/uv/). Every template is a complete, working
project: copy one out, rename the package, and start writing code.

> Prefer plain `pip` and `venv`? The same templates without uv live in
> [python-templates](https://github.com/dalouc/python-templates).

All four are verified in CI — linted, formatted, type-checked, hygiene-checked,
tested and (where relevant) built.

## The templates

| Template                                     | Layout | Lint + format | Type check | Tests | Packaging |
| -------------------------------------------- | ------ | ------------- | ---------- | ----- | --------- |
| [`basic-flat`](templates/basic-flat)         | flat   | ✅            | ✅         | —     | —         |
| [`basic-src`](templates/basic-src)           | `src/` | ✅            | ✅         | —     | —         |
| [`testing-src`](templates/testing-src)       | `src/` | ✅            | ✅         | ✅    | —         |
| [`packaged-src`](templates/packaged-src)     | `src/` | ✅            | ✅         | ✅    | ✅        |

Each one is a strict superset of the one above it, so moving up later is a
matter of copying in the sections you are missing, not rewriting what you have.

**Which one do I want?**

- Publishing to PyPI, or importing this from another project? → `packaged-src`
- An application or service with a test suite? → `testing-src`
- A script or experiment you want kept tidy? → `basic-src`
- The same, small enough that `src/` is ceremony? → `basic-flat`

When in doubt, take `testing-src`.

## Using a template

```bash
git clone https://github.com/dalouc/python-templates-uv.git
cd python-templates-uv
./use-template.sh testing-src ~/code/widgets
```

The script copies the template, renames the `my_package`
placeholder after the destination directory (or after a third argument, if you
pass one) in the code, `pyproject.toml` and `uv.lock`, fills in `LICENSE` from
your `git config user.name` where there is one, runs `git init`, and prints the
next steps. Names are validated before anything is written, so an invalid
package name fails cleanly instead of leaving a half-made project.

Doing it by hand is equally fine:

```bash
cp -R python-templates-uv/templates/testing-src ~/code/widgets
cd ~/code/widgets
mv src/my_package src/widgets
grep -rl my_package . | xargs sed -i 's/my_package/widgets/g'
grep -rl my-package . | xargs sed -i 's/my-package/widgets/g'
```

Either way, the first steps inside the new project are the same:

```bash
uv sync
uv run pre-commit install
```

This needs [uv](https://docs.astral.sh/uv/getting-started/installation/).
`uv sync` creates `.venv`, downloads Python 3.14 if you lack it, and installs
the exact versions pinned in the template's `uv.lock` (plus the project itself,
editable, for `packaged-src`). Nothing in the templates is uv-specific beyond
the lockfile, though: `python -m pip install --group dev` in a virtualenv you
made yourself works too, minus the pins.

Each template's own `README.md` documents its layout and commands.

## What every template gives you

| Tool                                              | Role                                       |
| ------------------------------------------------- | ------------------------------------------ |
| [uv](https://docs.astral.sh/uv/)                  | Python, virtualenv, dependencies, lockfile |
| [Ruff](https://docs.astral.sh/ruff/)              | Linting **and** formatting, one dependency |
| [Pyright](https://microsoft.github.io/pyright/)   | Static type checking in strict mode        |
| [pre-commit](https://pre-commit.com/)             | Both of the above, on every commit         |
| [GitHub Actions](https://docs.github.com/actions) | The same checks on every push and PR       |

Alongside Ruff and Pyright, pre-commit runs a set of
[file-hygiene hooks](https://github.com/pre-commit/pre-commit-hooks) —
trailing whitespace, missing final newlines, mixed line endings, unresolved
merge conflicts, malformed TOML and YAML, oversized blobs — and a `uv-lock`
hook keeps `uv.lock` in step with `pyproject.toml`. CI runs those in a
`hygiene` job that skips the Ruff and Pyright hooks, since each has its own
job, and Ruff's has inline annotations the hook cannot produce.

Every CI job installs from `uv.lock` with `uv sync --locked`, so CI runs the
same versions you do, and fails if the lock is stale. Dependabot keeps the
lockfiles, the hook revisions and the workflow actions up to date.

`testing-src` adds [pytest](https://docs.pytest.org/) and
[coverage.py](https://coverage.readthedocs.io/); `packaged-src` adds
[Hatchling](https://hatch.pypa.io/latest/config/build/) plus a PyPI release
workflow that publishes with `uv publish` through trusted publishing, with
PEP 740 attestations.

## License

[MIT](LICENSE).
