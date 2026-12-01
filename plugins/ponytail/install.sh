#!/usr/bin/env bash
# Installs or updates the third-party ponytail plugin
# (https://github.com/DietrichGebert/ponytail). Run by the root install.sh.
set -euo pipefail
# shellcheck source=../../scripts/install-lib.sh
source "$MYAGENTS_DIR/scripts/install-lib.sh"

# The HTTPS URL keeps Claude Code from cloning over SSH, which needs GitHub keys.
REPO_URL="https://github.com/DietrichGebert/ponytail.git"
CHECKOUT_DIR="$MYAGENTS_DIR/plugins/ponytail/checkout"

if ! command -v node &>/dev/null; then
  note "Requirements" "node is not installed, so ponytail's hooks will not run. Install it with: brew install node"
fi

has_claude_code && claude_marketplace_plugin "$REPO_URL" ponytail ponytail
has_codex && codex_marketplace_plugin "$REPO_URL" ponytail ponytail
has_copilot_cli && copilot_marketplace_plugin "$REPO_URL" ponytail ponytail

# Cursor has no ponytail plugin. Its hook installer adds two hooks to
# ~/.cursor/hooks.json that run node scripts from a checkout, and replaces its
# own entries on a rerun.
if has_cursor; then
  if quietly sync_checkout "$REPO_URL" "$CHECKOUT_DIR" \
    && command -v node &>/dev/null \
    && quietly node "$CHECKOUT_DIR/scripts/cursor-hooks.js" install; then
    ok "Cursor" "Installed. Start a new chat to load it."
  else
    fail "Cursor" "Could not add ponytail's hooks to ~/.cursor/hooks.json."
  fi
fi

# The Copilot plugin lists the ponytail skill, but its hooks never deliver the ruleset in
# Copilot CLI or in the Copilot agent of JetBrains AI chat. A hook file in ~/.copilot/hooks
# does, in both, so the same two scripts run from the checkout. COPILOT_PLUGIN_DATA tells
# ponytail it is running under Copilot, so it answers in Copilot's format. The Copilot
# JetBrains plugin has no hooks, so it gets the ruleset as a marked block in its global
# instructions instead, written at ponytail's default level.
if has_copilot; then
  COPILOT_DIR="${COPILOT_HOME:-$HOME/.copilot}"
  copilot_ok=true
  if ! quietly sync_checkout "$REPO_URL" "$CHECKOUT_DIR" || ! command -v node &>/dev/null; then
    fail "Copilot" "Could not set up ponytail's hooks. Check that node is installed."
    copilot_ok=false
  else
    if has_copilot_cli && ! quietly jq_set_file "$COPILOT_DIR/hooks/myagents-ponytail.json" \
      '{version: 1, hooks: {
         sessionStart: [{type: "command", bash: ("node \"" + $dir + "/hooks/ponytail-activate.js\" || exit 0"), env: {COPILOT_PLUGIN_DATA: $data}, timeoutSec: 15}],
         userPromptSubmitted: [{type: "command", bash: ("node \"" + $dir + "/hooks/ponytail-mode-tracker.js\" || exit 0"), env: {COPILOT_PLUGIN_DATA: $data}, timeoutSec: 15}]}}' \
      --arg dir "$CHECKOUT_DIR" --arg data "$COPILOT_DIR/plugin-data/ponytail"; then
      fail "Copilot" "Could not write ponytail's hooks to $COPILOT_DIR/hooks."
      copilot_ok=false
    fi
    if has_copilot_jetbrains; then
      rules_file="$(mktemp)"
      if ! node -e "process.stdout.write(require(process.argv[1]).getPonytailInstructions('full'))" "$CHECKOUT_DIR/hooks/ponytail-instructions.js" >"$rules_file" \
        || ! quietly instructions_block install "$(copilot_jetbrains_dir)/global-copilot-instructions.md" ponytail "$rules_file"; then
        fail "Copilot" "Could not write the ponytail rules to $(copilot_jetbrains_dir)."
        copilot_ok=false
      fi
      rm -f "$rules_file"
    fi
  fi
  if [ "$copilot_ok" = true ]; then
    ok "Copilot" "Hooks added. Start a new Copilot chat to load them."
  fi
fi

# OpenCode: ponytail's skills are linked from the checkout. Its hooks have no
# OpenCode form, so the skill's own description triggers it.
if has_opencode; then
  if quietly sync_checkout "$REPO_URL" "$CHECKOUT_DIR" \
    && quietly link_skills "$(opencode_dir)/skills" "$CHECKOUT_DIR"/skills/*/; then
    ok "OpenCode" "Installed. Start a new session to load it."
  else
    fail "OpenCode" "Could not link ponytail's skills into $(opencode_dir)/skills."
  fi
fi

finish
