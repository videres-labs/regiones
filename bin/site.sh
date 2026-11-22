# Shared by bin/publish, bin/publish-issuers, bin/publish-municipalities and bin/publish-foi (sourced, not run): the `site` branch holds every
# dataset, so each publish replaces only its own folder and keeps the others as they are.

# Copies the published `site` branch's <path> (v1/issuers, v1/municipalities...) into <dir>/<path>.
# A branch that can't be fetched refuses the publish (it would drop the other datasets), unless
# this is a dry run.
keep_published() {
  local here="$1" dir="$2" dry_run="$3"; shift 3
  if ! git -C "$here" fetch -q origin site 2>/dev/null; then
    if [ "$dry_run" = "--dry-run" ]; then
      echo "Dry run: the published site branch can't be fetched, the other datasets left out" >&2; return 0
    fi
    echo "Refused: the published site branch can't be fetched, its other datasets would be lost" >&2; exit 1
  fi
  local path
  for path in "$@"; do
    if git -C "$here" cat-file -e "FETCH_HEAD:$path" 2>/dev/null; then
      git -C "$here" archive FETCH_HEAD "$path" | tar -x -C "$dir"
    fi
  done
}

# Nothing but JSON under <dir>.
only_json() {
  if find "$1" -type f ! -name '*.json' | grep -q .; then
    echo "Refused: a file that isn't JSON in $1" >&2; exit 1
  fi
}

# Replaces the `site` branch with <site> (one commit, no history: GitHub Pages serves it).
push_site() {
  local here="$1" site="$2" message="$3"
  cp "$here/site/index.html" "$site/index.html"
  cp "$here/LICENSE-DATA" "$site/LICENSE"
  touch "$site/.nojekyll"
  local remote
  remote="$(git -C "$here" remote get-url origin)"
  git -C "$site" init -q -b site
  git -C "$site" add -A
  git -C "$site" -c commit.gpgsign=false commit -q -m "$message"
  git -C "$site" push -q --force "$remote" site
}
