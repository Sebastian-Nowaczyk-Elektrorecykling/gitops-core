#!/usr/bin/env sh
set -eu

if [ "$#" -ne 1 ]; then
  echo "usage: $0 <git-repo-url>" >&2
  exit 2
fi

repo_url=$1
find . -type f \( -name '*.yaml' -o -name '*.yml' -o -name '*.md' \) -print | while IFS= read -r file; do
  sed -i "s|REPLACE_WITH_YOUR_GIT_REPO_URL|$repo_url|g" "$file"
done
