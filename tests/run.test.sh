#!/usr/bin/env bash
set -euo pipefail

test_root="$(mktemp -d)"
trap 'rm -rf "$test_root"' EXIT
mkdir -p "$test_root/bin"

cat >"$test_root/bin/iship" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
case "${1:-}" in
  mint)
    printf '{"id":"11111111-1111-4111-8111-111111111111","environmentUrl":"https://preview.example.com"}\n'
    ;;
  env-file)
    while [[ $# -gt 0 ]]; do
      if [[ "$1" == "--file" ]]; then
        printf 'EXAMPLE=value\n' >"$2"
        exit 0
      fi
      shift
    done
    exit 1
    ;;
  cleanup)
    printf '{"id":"%s"}\n' "$2"
    ;;
  *)
    exit 1
    ;;
esac
MOCK
chmod +x "$test_root/bin/iship"
export PATH="$test_root/bin:$PATH"
export RUNNER_TEMP="$test_root"
export INPUT_API_KEY="test-key"
export INPUT_API_URL="https://www.instaship.app"

export GITHUB_OUTPUT="$test_root/mint-output"
export INPUT_OPERATION="mint"
export INPUT_APP="example-app"
export INPUT_BRANCH="feature/example"
export INPUT_ENV_FILE="$test_root/.env.instaship"
scripts/run.sh
grep -Fqx 'environment-id=11111111-1111-4111-8111-111111111111' "$GITHUB_OUTPUT"
grep -Fqx 'environment-url=https://preview.example.com' "$GITHUB_OUTPUT"
grep -Fqx 'EXAMPLE=value' "$test_root/.env.instaship"

export GITHUB_OUTPUT="$test_root/cleanup-output"
export INPUT_OPERATION="cleanup"
export INPUT_ENVIRONMENT_ID="11111111-1111-4111-8111-111111111111"
scripts/run.sh
grep -Fqx 'environment-id=11111111-1111-4111-8111-111111111111' "$GITHUB_OUTPUT"

echo "Action runner tests passed."
