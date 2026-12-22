# Codex CLI

Installs the OpenAI Codex CLI via the official installer script.

```json
{
  "features": {
    "ghcr.io/cmu-sei/devcontainer-features/codex:1": {}
  }
}
```

| Option | Default | Meaning |
| --- | --- | --- |
| `version` | empty | Exact upstream tool version to pin at image build time. Leave empty to install the latest release. |

Each container start runs `codex update` in the background unless `version` pins a release;
see [Versions and updates](../../README.md#versions-and-updates).
After a successful CLI update, the feature runs `codex app-server daemon update`
for a separately installed latest-channel daemon with automatic updates enabled. This keeps the
daemon current even when you only use `codex exec`. An update can restart a running
daemon and interrupt active work. A stopped daemon stays stopped.
The updater runs with the container startup environment. Set a custom `CODEX_HOME` in
the container environment so the hook can find it. Legacy daemons share the CLI
package and pick up its update on their next launch.
After updating, it deletes installed Codex releases that neither `current` nor a running
`codex` uses, so old releases do not pile up on the persisted volume.

The bundled commercial `aws` profile defaults to GPT-6.2 Sol
(`us.openai.gpt-6.2-sol`) through Bedrock Runtime in `us-east-1`. Codex 0.171.0
added GPT-6.2 Sol to its model catalogs; use that version or newer
with this profile (0.177.3 or newer to also get GPT-6.3 Astra on Bedrock). Rebuild the container to install the updated CLI and regenerate
the model picker. Existing user model/provider settings still take precedence.
See the [Codex changelog](https://learn.chatgpt.com/docs/changelog) and
[AWS model card](https://docs.aws.amazon.com/bedrock/latest/userguide/model-card-openai-gpt-6-2-sol.html).

Codex keeps its packages in `~/.codex` (persisted at `~/.data/codex`) so `codex update`
works. Rebuilding resets Codex to the release installed in the image (the latest at build
time unless `version` pins one) and removes other saved releases.

See the [collection README](../../README.md) for the supported base, profiles, persistence, and release process.
