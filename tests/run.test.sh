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
    printf '%q ' "$@" >>"$MOCK_CALL_LOG"
    printf '\n' >>"$MOCK_CALL_LOG"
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
    printf '%q ' "$@" >>"$MOCK_CALL_LOG"
    printf '\n' >>"$MOCK_CALL_LOG"
    if [[ "${2:-}" =~ ^[0-9a-fA-F-]{36}$ ]]; then
      printf '{"id":"%s"}\n' "$2"
    else
      printf '{"id":"11111111-1111-4111-8111-111111111111"}\n'
    fi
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
export MOCK_CALL_LOG="$test_root/iship-calls"

export GITHUB_OUTPUT="$test_root/mint-output"
export INPUT_OPERATION="mint"
export INPUT_APP="example-app"
export INPUT_BRANCH="feature/example"
export INPUT_PROVIDERS="github,slack,linear"
export INPUT_ENV_FILE="$test_root/.env.instaship"
scripts/run.sh
grep -Fqx 'environment-id=11111111-1111-4111-8111-111111111111' "$GITHUB_OUTPUT"
grep -Fqx 'environment-url=https://preview.example.com' "$GITHUB_OUTPUT"
grep -Fqx 'EXAMPLE=value' "$test_root/.env.instaship"
grep -Fqx 'mint --app example-app --branch feature/example --wait-till-done --json --providers github\,slack\,linear ' "$MOCK_CALL_LOG"
grep -Fq 'INPUT_PROVIDERS: ${{ inputs.providers }}' action.yml
grep -Fq 'default: 0.1.3' action.yml

export GITHUB_OUTPUT="$test_root/cleanup-output"
export INPUT_OPERATION="cleanup"
unset INPUT_ENVIRONMENT_ID
export INPUT_APP="example-app"
export INPUT_BRANCH="feature/example"
scripts/run.sh
grep -Fqx 'environment-id=11111111-1111-4111-8111-111111111111' "$GITHUB_OUTPUT"
grep -Fqx 'cleanup --app example-app --branch feature/example --wait-till-done --json ' "$MOCK_CALL_LOG"

export GITHUB_OUTPUT="$test_root/cleanup-id-output"
export INPUT_ENVIRONMENT_ID="11111111-1111-4111-8111-111111111111"
scripts/run.sh
grep -Fqx 'environment-id=11111111-1111-4111-8111-111111111111' "$GITHUB_OUTPUT"
grep -Fqx 'cleanup 11111111-1111-4111-8111-111111111111 --wait-till-done --json ' "$MOCK_CALL_LOG"

echo "Action runner tests passed."
