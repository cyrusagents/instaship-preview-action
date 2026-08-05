#!/usr/bin/env bash
set -euo pipefail

operation="${INPUT_OPERATION:-mint}"
export INSTASHIP_API_KEY="${INPUT_API_KEY:-}"
export INSTASHIP_API_URL="${INPUT_API_URL:-https://www.instaship.app}"

if [[ -z "$INSTASHIP_API_KEY" ]]; then
  echo "The api-key input is required." >&2
  exit 1
fi

output_file="$(mktemp "${RUNNER_TEMP:-/tmp}/instaship-preview.XXXXXX")"
trap 'rm -f "$output_file"' EXIT

case "$operation" in
  mint)
    app="${INPUT_APP:-}"
    branch="${INPUT_BRANCH:-${DEFAULT_BRANCH:-}}"

    if [[ -z "$app" ]]; then
      echo "The app input is required when operation is mint." >&2
      exit 1
    fi
    if [[ -z "$branch" ]]; then
      echo "The branch input is required outside a pull request or branch event." >&2
      exit 1
    fi

    args=(mint --app "$app" --branch "$branch" --wait-till-done --json)
    if [[ -n "${INPUT_PROVIDERS:-}" ]]; then
      args+=(--providers "$INPUT_PROVIDERS")
    fi
    if [[ -n "${INPUT_ENVIRONMENT_URL:-}" ]]; then
      args+=(--env-url "$INPUT_ENVIRONMENT_URL")
    fi
    if [[ -n "${INPUT_SINKS:-}" ]]; then
      args+=(--sinks "$INPUT_SINKS")
    fi

    iship "${args[@]}" >"$output_file"
    environment_id="$(jq -er '.id | select(type == "string" and test("^[0-9a-fA-F-]{36}$"))' "$output_file")"
    environment_url="$(jq -r '.environmentUrl // .environment_url // empty' "$output_file")"

    if [[ -n "${INPUT_ENV_FILE:-}" ]]; then
      iship env-file "$environment_id" --file "$INPUT_ENV_FILE" --json
    fi
    ;;

  cleanup)
    environment_id="${INPUT_ENVIRONMENT_ID:-}"
    environment_url=""
    if [[ -n "$environment_id" ]]; then
      if [[ ! "$environment_id" =~ ^[0-9a-fA-F-]{36}$ ]]; then
        echo "The environment-id input must be a valid UUID." >&2
        exit 1
      fi
      cleanup_args=(cleanup "$environment_id" --wait-till-done --json)
    else
      app="${INPUT_APP:-}"
      branch="${INPUT_BRANCH:-${DEFAULT_BRANCH:-}}"
      if [[ -z "$app" || -z "$branch" ]]; then
        echo "Cleanup requires environment-id, or both app and branch." >&2
        exit 1
      fi
      cleanup_args=(cleanup --app "$app" --branch "$branch" --wait-till-done --json)
    fi

    iship "${cleanup_args[@]}" >"$output_file"
    cleaned_id="$(jq -er '.id | select(type == "string" and test("^[0-9a-fA-F-]{36}$"))' "$output_file")"
    if [[ -n "$environment_id" && "$cleaned_id" != "$environment_id" ]]; then
      echo "Instaship cleanup returned an unexpected environment ID." >&2
      exit 1
    fi
    environment_id="$cleaned_id"
    ;;

  *)
    echo "Unsupported operation '$operation'. Use mint or cleanup." >&2
    exit 1
    ;;
esac

{
  echo "environment-id=$environment_id"
  echo "environment-url=$environment_url"
} >>"$GITHUB_OUTPUT"
