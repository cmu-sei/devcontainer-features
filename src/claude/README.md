# Claude Code

Installs the Claude Code CLI via the official installer script.

```json
{
  "features": {
    "ghcr.io/cmu-sei/devcontainer-features/claude:1": {}
  }
}
```

| Option | Default | Meaning |
| --- | --- | --- |
| `version` | empty | Exact upstream tool version to pin at image build time. Leave empty to install the latest release. |
| `bedrock` | `false` | Use Amazon Bedrock. Writes `CLAUDE_CODE_USE_BEDROCK=1` into `~/.claude/settings.json` `env`. Bedrock still needs `AWS_REGION` and credentials from the container. |

Claude Code runs its Bash tool commands in bash, even when the login shell is zsh. The feature
seeds `CLAUDE_CODE_SHELL=/bin/bash` in the `env` block of `~/.claude/settings.json`, because
Claude writes bash and zsh handles some of it differently: unmatched globs fail, unquoted
`$VAR` does not split, and arrays start at 1. Claude then loads `~/.bashrc` rather than
`~/.zshrc`. A value already set in that file is kept. Set it to `/bin/zsh` to use zsh.

Each container start runs `claude update` in the background unless `version` pins a release;
see [Versions and updates](../../README.md#versions-and-updates).

## Bedrock models

The feature does not pin Bedrock models. Unpinned, Claude Code resolves each `/model` tier
to its own built-in Bedrock default, and those defaults move to newer models as Claude Code
updates. As of Claude Code 2.1.355 in `us-*` regions:

| Tier | Resolves to |
| --- | --- |
| Default model, `opus` | `us.anthropic.claude-opus-5-6` |
| `fable` | `us.anthropic.claude-fable-5-2` |
| `sonnet` | `us.anthropic.claude-sonnet-5-6` |
| `haiku` | `us.anthropic.claude-haiku-4-5-20251001-v1:0` |

Fable and Opus 5.6 run only when the account's Bedrock data retention mode in that region is
`aws_review`; the `bedrock` feature sets it on container create (see the bundle README's
Data retention section).

Background tasks such as session titles use the default Sonnet model unless
`ANTHROPIC_DEFAULT_HAIKU_MODEL` is set. When a default is not enabled in the account,
Claude Code falls back to an earlier model for that session. To pin a tier anyway, set
`ANTHROPIC_DEFAULT_<TIER>_MODEL` in a profile's `claude.json` or in the `env` block of
`~/.claude/settings.json`, where creates keep values you set. Pinning `sonnet` without
`opus` also makes Sonnet the default model. See [Claude Code on Amazon Bedrock](https://code.claude.com/docs/en/amazon-bedrock#4-pin-model-versions).

### GovCloud model pins

GovCloud profiles keep pinning models in their `claude.json`, using `us-gov.` IDs. Claude
Code does not need the pins to reach GovCloud: in `us-gov-*` regions its built-in defaults
switch to the `us-gov.` prefix. The pins exist because a GovCloud account must enable each
model separately, with an agreement made from the linked commercial account and an
entitlement in each region. The pins are the model list that the `bedrock` feature's
entitlement check and the bundle's `enable-govcloud-models.sh` (`.devcontainer/scripts/` in a
spawned project) read, so the models Claude Code calls are the models those scripts check
and enable. Unpinned, a Claude Code update could move a tier
to a model the account has not enabled. The pins also keep `sonnet` and `haiku` on
`us-gov.anthropic.claude-sonnet-5-6` and `us-gov.anthropic.claude-haiku-5-5`, where the
built-in defaults name the older 4.5 models. Update them when GovCloud adds a model.

See the [collection README](../../README.md) for the supported base, profiles, persistence, and release process.
