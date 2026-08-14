# Instaship Preview Action

Mint an isolated Instaship environment for a pull request and clean it up by its exact app and branch when the pull request closes.

This repository is a GitHub template. Use **Use this template** for a customized action, or call the published action directly from your workflow.

## Quick start

1. Add an `INSTASHIP_API_KEY` repository secret.
2. Add an `INSTASHIP_APP_NAME` repository variable containing the exact app name shown in the Instaship Console.
3. Copy [`examples/deploy-preview.yml`](examples/deploy-preview.yml) to `.github/workflows/deploy-preview.yml`.
4. Add the `deploy-preview` label to a pull request.

Removing the label or closing the pull request cleans up the environment selected by the same exact app name and pull-request branch used to mint it.

## Mint an environment

```yaml
- name: Mint preview
  id: preview
  uses: cyrusagents/instaship-preview-action@v1
  with:
    api-key: ${{ secrets.INSTASHIP_API_KEY }}
    app: ${{ vars.INSTASHIP_APP_NAME }}
    branch: ${{ github.head_ref }}
    providers: github,slack,linear
    env-file: .env.instaship

- name: Deploy your application
  run: |
    set -a
    source .env.instaship
    set +a
    # Run migrations and deploy the application here.
```

If `environment-url` is omitted, Instaship resolves the URL from the app's configured URL pattern. The action deliberately does not contain a Vercel team, Supabase directory, application name, or infrastructure cleanup script.

## Clean up an environment

```yaml
- name: Clean up preview
  uses: cyrusagents/instaship-preview-action@v1
  with:
    operation: cleanup
    api-key: ${{ secrets.INSTASHIP_API_KEY }}
    app: ${{ vars.INSTASHIP_APP_NAME }}
    branch: ${{ github.event.pull_request.head.ref }}
```

Cleanup accepts the exact app and branch pair used by minting. An immutable `environment-id` is also accepted when a workflow already has it. Instaship refuses an ambiguous app/branch match instead of guessing.

## Inputs

| Input             | Default                     | Description                                   |
| ----------------- | --------------------------- | --------------------------------------------- |
| `operation`       | `mint`                      | `mint` or `cleanup`.                          |
| `api-key`         | —                           | Required Instaship API key.                   |
| `api-url`         | `https://www.instaship.app` | Instaship API origin.                         |
| `app`             | —                           | Exact Console app name for mint or cleanup.   |
| `branch`          | PR head branch              | Branch to mint or clean up.                   |
| `providers`       | CLI provider defaults       | Optional comma-separated providers to mint.   |
| `environment-url` | App URL pattern             | Optional URL override.                        |
| `sinks`           | —                           | Optional comma-separated sinks.               |
| `environment-id`  | —                           | Optional cleanup selector instead of app/branch. |
| `env-file`        | —                           | Optional environment export path.             |
| `cli-version`     | `0.1.3`                     | Published `@instaship/cli` version.           |

## Outputs

| Output            | Description                                          |
| ----------------- | ---------------------------------------------------- |
| `environment-id`  | Immutable environment ID returned by Instaship.      |
| `environment-url` | Resolved environment URL when returned by Instaship. |

## Lifecycle guarantees

- Provisioning and cleanup for the same branch should share a non-cancelling concurrency group.
- A failed mint should remain available for diagnosis; do not schedule cleanup from the mint job's failure path.
- Cleanup should use the same exact app and branch as minting, or the immutable environment ID returned by a successful mint.
- Provider-specific migrations and deployment belong in the consuming repository after the mint step.

## Development

```bash
bash -n scripts/run.sh tests/run.test.sh
tests/run.test.sh
```
