set -o pipefail
false | cat
status=$?
printf "Pipeline exit code: %s\n" "$status"
exit "$status"
