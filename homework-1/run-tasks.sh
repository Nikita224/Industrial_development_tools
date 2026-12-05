#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "$0")"
umask 077
work="$PWD/work"
evidence="$PWD/evidence"
mkdir -p "$evidence" "$work/download" "$work/v1.0.0" "$work/v1.0.1"

api=http://localhost:8081/artifactory
repo=myapp-local
file100=myapp-1.0.0.tar.gz
file101=myapp-1.0.1.tar.gz
path100="$repo/myapp/1.0.0/$file100"
path101="$repo/myapp/1.0.1/$file101"
checked="$repo/myapp/1.0.1-checked/$file101"

build() {
  local version=$1 greeting=$2 file=$3
  local source="$work/v$version"
  printf "print('%s')\n" "$greeting" > "$source/main.py"
  printf '%s\n' "$version" > "$source/VERSION"
  tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner \
    -czf "$work/$file" -C "$source" .
}

if [[ ${1:-} == build ]]; then
  build 1.0.0 'hello from myapp' "$file100"
  tar -tzf "$work/$file100" | tee "$evidence/task06.txt"
  exit
fi

: "${ARTIFACTORY_NETRC:?Set ARTIFACTORY_NETRC to the private netrc file}"
request() {
  curl -fsS --max-time 30 --netrc-file "$ARTIFACTORY_NETRC" "$@"
}

if [[ ${1:-} == publish ]]; then
  request "$api/api/repositories" | tee "$evidence/task05.json" |
    jq -e 'any(.[]; .key == "myapp-local" and .type == "LOCAL" and (.packageType | ascii_downcase) == "generic")'
  "$BASH" "$0" build
  request -T "$work/$file100" "$api/$path100" | tee "$evidence/task07.json"
  exit
fi

upload_sum=$(jq -er '.checksums.sha256' "$evidence/task07.json")
if [[ ${1:-} != finish ]]; then
  cd "$work/download"
  request -O "$api/$path100"
  ls -la -- "$file100" | tee "$evidence/task09.txt"
  local_sum=$(sha256sum "$file100" | cut -d' ' -f1)
  test "$local_sum" = "$upload_sum"
  cp -- "$file100" "$file100.modified"
  printf 'modified\n' >> "$file100.modified"
  modified_sum=$(sha256sum "$file100.modified" | cut -d' ' -f1)
  test "$modified_sum" != "$local_sum"
  printf 'Downloaded: %s\nUpload API: %s\nModified local copy: %s\n' \
    "$local_sum" "$upload_sum" "$modified_sum" | tee "$evidence/task10.txt"

  build 1.0.1 'hello from myapp v1.0.1' "$file101"
  request -T "$work/$file101" "$api/$path101" | tee "$evidence/task11.json"
  test "$(jq -er '.checksums.sha256' "$evidence/task11.json")" != "$local_sum"
fi

if [[ ${1:-} == versions ]]; then
  exit
fi

request "$api/api/storage/$path100" | tee "$evidence/task12.json"
request "$api/api/storage/$repo/myapp/" > "$evidence/task12-versions.json"
jq -e '([.children[].uri] | sort) == ["/1.0.0", "/1.0.1"] or
       ([.children[].uri] | sort) == ["/1.0.0", "/1.0.1", "/1.0.1-checked"]' \
  "$evidence/task12-versions.json"

sha256=$(request "$api/api/storage/$path100" | grep '"sha256"' | cut -d'"' -f4 | sort -u)
test "$sha256" = "$upload_sum"
printf '%s\n' "$sha256" | tee "$evidence/task13.txt"

upload_checked() {
  curl -sS --max-time 30 --netrc-file "$ARTIFACTORY_NETRC" -T "$work/$file101" \
    -H "X-Checksum-Sha256: $1" -o "$2" -w '%{http_code}' "$api/$checked"
}
sum101=$(sha256sum "$work/$file101" | cut -d' ' -f1)
accepted=$(upload_checked "$sum101" "$evidence/task14-accepted.json")
rejected=$(upload_checked 0000 "$evidence/task14-rejected.json")
if [[ "$rejected" == 400 ]]; then
  # Some versions validate the header length before comparing checksums.
  printf 'HTTP %s for the four-character header\n' "$rejected" > "$evidence/task14-short-header.txt"
  rejected=$(upload_checked "$(printf '%064d' 0)" "$evidence/task14-rejected.json")
fi
stored=$(request "$api/api/storage/$checked" | jq -er '.checksums.sha256')
printf 'Correct checksum: HTTP %s\nIncorrect checksum: HTTP %s\nStored SHA-256: %s\n' \
  "$accepted" "$rejected" "$stored" | tee "$evidence/task14.txt"
test "$accepted" = 201
test "$rejected" = 409
test "$stored" = "$sum101"

aql() {
  request -H 'Content-Type: text/plain' --data-binary "$1" "$api/api/search/aql"
}
aql 'items.find({"repo":"myapp-local","type":"file","name":{"$match":"myapp*"}})' \
  | tee "$evidence/task15-all.json" | jq -e '.results | length == 3'
query='items.find({"repo":"myapp-local","type":"file","path":{"$match":"myapp/1.0.0*"}})'
printf '%s\n' "$query" > "$evidence/task15-query.txt"
aql "$query" | tee "$evidence/task15-version.json" |
  jq -e '(.results | length == 1) and .results[0].path == "myapp/1.0.0" and
    .results[0].name == "myapp-1.0.0.tar.gz"'
