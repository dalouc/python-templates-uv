#!/usr/bin/env bash
#
# Copy a template into a new project directory, renaming the placeholder
# package on the way.
#
#   ./use-template.sh <template> <destination> [package-name]
#
# Examples:
#   ./use-template.sh testing-src ~/code/widgets
#   ./use-template.sh packaged-src ~/code/widgets widget_factory
#
# The package name defaults to the destination directory name with dashes
# turned into underscores.

set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

die() {
    echo "error: $*" >&2
    exit 1
}

usage() {
    sed -n '3,13p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' >&2
    echo >&2
    echo "Available templates:" >&2
    for dir in "$repo_root"/templates/*/; do
        echo "  $(basename "$dir")" >&2
    done
    exit 2
}

# GNU sed and BSD sed disagree about -i; support both.
if sed --version >/dev/null 2>&1; then
    sed_inplace=(sed -i)
else
    sed_inplace=(sed -i '')
fi

[ $# -ge 2 ] || usage

template=$1
destination=$2
source_dir="$repo_root/templates/$template"

[ -d "$source_dir" ] || { echo "error: unknown template '$template'" >&2; usage; }
if [ -e "$destination" ]; then
    die "'$destination' already exists"
fi

project_name=$(basename "$destination")
default_package=$(printf '%s' "$project_name" | tr '[:upper:]-' '[:lower:]_')
package_name=${3:-$default_package}
dist_name=$(printf '%s' "$package_name" | tr '_' '-')

# Validate every name before touching the filesystem, so a bad one never
# leaves a half-made project behind. The project name ends up in sed
# replacements and README titles; the package name has to be importable.
if ! [[ $project_name =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
    die "'$project_name' is not a valid project name: use letters, digits, '.', '_' and '-'"
fi
if ! [[ $package_name =~ ^[a-z_][a-z0-9_]*$ ]]; then
    if [ $# -ge 3 ]; then
        die "'$package_name' is not a valid package name: use lowercase letters, digits and '_', not starting with a digit"
    fi
    die "cannot derive a package name from '$project_name' (got '$package_name'); pass one as the third argument"
fi

mkdir -p "$destination"
# From here on, a failure removes the partial project instead of leaving it.
# Absolute, because the script changes into the project directory below.
destination_abs=$(cd -- "$destination" && pwd)
trap 'rm -rf -- "$destination_abs"' ERR

# Copy the template's files, but nothing git ignores: running the tools inside
# a template leaves caches, build output or a .venv behind, and none of that
# belongs in a new project. Untracked files that are not ignored are copied,
# so a template being worked on is copied as it stands on disk.
if command -v git >/dev/null 2>&1 &&
    git -C "$source_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    while IFS= read -r -d '' file; do
        # Listed by git but deleted on disk (not yet committed): skip it.
        [ -e "$source_dir/$file" ] || continue
        mkdir -p -- "$destination_abs/$(dirname -- "$file")"
        cp -p -- "$source_dir/$file" "$destination_abs/$file"
    done < <(git -C "$source_dir" ls-files -z --cached --others --exclude-standard)
else
    # Not a git checkout (e.g. a downloaded archive): there is no ignore
    # information to go by, so copy everything.
    cp -R "$source_dir/." "$destination_abs/"
fi
cd "$destination"

if [ -d "src/my_package" ]; then
    mv "src/my_package" "src/$package_name"
else
    mv "my_package" "$package_name"
fi

# uv.lock is included so the project's own entry in it is renamed as well.
find . -type f \( -name '*.py' -o -name '*.toml' -o -name '*.md' \
    -o -name '*.yml' -o -name '*.yaml' -o -name 'uv.lock' \) -print0 |
    xargs -0 "${sed_inplace[@]}" \
        -e "s/my_package/$package_name/g" \
        -e "s/my-package/$dist_name/g" \
        -e "s/my-project/$project_name/g"

# Fill in the license's copyright line, if the template has one. The holder
# comes from git; without it the placeholder stays and is flagged below.
license_holder=""
if [ -f LICENSE ]; then
    license_holder=$(git config user.name 2>/dev/null || true)
    "${sed_inplace[@]}" -e "s/\[year\]/$(date +%Y)/" LICENSE
    if [ -n "$license_holder" ]; then
        # Escape the characters that are special in a sed replacement.
        escaped_holder=$(printf '%s' "$license_holder" | sed 's/[\/&]/\\&/g')
        "${sed_inplace[@]}" -e "s/\[fullname\]/$escaped_holder/" LICENSE
    fi
fi

if command -v git >/dev/null 2>&1; then
    git init -q -b main
fi

trap - ERR

# The rename above already gave the project's entry in uv.lock its new name.
# `uv lock` confirms the result is still a valid lock for pyproject.toml; it
# changes nothing when it is, since uv keeps every locked version that still
# satisfies the requirements. A failure here (no network, say) is not fatal:
# the first `uv sync` re-locks if it has to.
uv_missing=""
if command -v uv >/dev/null 2>&1; then
    if ! uv lock --quiet; then
        echo "warning: 'uv lock' failed; run it yourself before committing uv.lock" >&2
    fi
else
    uv_missing=1
fi

cat <<NEXT

Created $project_name from the '$template' template.

Next steps:
  cd $destination
  uv sync
  uv run pre-commit install

Then delete the "Template:" note at the top of README.md.
NEXT
if [ -n "$uv_missing" ]; then
    echo "uv is not installed: see https://docs.astral.sh/uv/getting-started/installation/"
fi
if [ -f LICENSE ] && [ -z "$license_holder" ]; then
    echo "Also replace [fullname] in LICENSE: git has no user.name to fill it with."
fi
