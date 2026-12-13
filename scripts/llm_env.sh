# shellcheck shell=bash
# Sourced by scripts/*/run_agent.sh. It is the one place where the model and the
# provider meet, so the same wiring works for both paths:
#  - custom provider: llm_base_url (workflow input, or the repo variable LLM_BASE_URL)
#    + the LLM_API_KEY secret. Claude Code talks to that Anthropic-compatible API
#    (OpenRouter, DeepSeek, Kimi, GLM, MiniMax, Qwen...) and MODEL is the provider's
#    model name.
#  - default provider: no LLM_BASE_URL, so the workflow env already points Claude Code
#    at OpenRouter (ANTHROPIC_BASE_URL + OPENROUTER_API_KEY) with
#    ANTHROPIC_MODEL=${{ inputs.model }}. MODEL is mirrored into every model slot here
#    too, otherwise Claude Code's small background requests (titles, summaries) would
#    ask OpenRouter for a Claude model it does not serve.
# Results depend on how well that model reads screenshots and reasons:
# see docs/cheaper-models.md.
# Spend less with any model (docs/cheaper-models.md, "Where the money goes"):
# - an agent's turns come seconds apart, so the 5-minute prompt cache is enough;
#   the 1-hour one costs 2x the input price to write, the 5-minute one 1.25x
# - each request carries only the built-in tools the agents may use (AGENT_TOOLS),
#   not the dozen others Claude Code would describe on every turn
export FORCE_PROMPT_CACHING_5M="${FORCE_PROMPT_CACHING_5M:-1}"
AGENT_TOOLS="${AGENT_TOOLS:-Bash,Read,Write,Edit}"
# A Claude alias is not a provider model name: an empty MODEL means "the CLI default",
# and sonnet/opus/haiku only exist on Anthropic's own API.
is_claude_alias() {
  case "${1:-}" in "" | sonnet | opus | haiku | default) return 0 ;; *) return 1 ;; esac
}
if [ -n "${LLM_BASE_URL:-}" ]; then
  if [ -z "${LLM_API_KEY:-}" ]; then
    echo "llm_base_url is set, but the LLM_API_KEY secret is empty" >&2
    return 1
  fi
  if is_claude_alias "${MODEL:-}"; then
    echo "llm_base_url is set: put the provider's model name in the model input, not '${MODEL:-}'" >&2
    return 1
  fi
  export ANTHROPIC_BASE_URL="${LLM_BASE_URL%/}" ANTHROPIC_AUTH_TOKEN="$LLM_API_KEY" ANTHROPIC_API_KEY=""
  unset CLAUDE_CODE_OAUTH_TOKEN
  # Claude Code also sends small background requests (titles, summaries) to its
  # "haiku" slot: the provider only knows MODEL, so every slot uses it
  for v in ANTHROPIC_MODEL ANTHROPIC_DEFAULT_OPUS_MODEL ANTHROPIC_DEFAULT_SONNET_MODEL \
           ANTHROPIC_DEFAULT_HAIKU_MODEL CLAUDE_CODE_SUBAGENT_MODEL; do
    export "$v=$MODEL"
  done
  export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 API_TIMEOUT_MS="${API_TIMEOUT_MS:-600000}"
  llm_host=${LLM_BASE_URL#*://}; llm_host=${llm_host%%/*}
  echo "Model $MODEL through ${llm_host##*@}"
elif ! is_claude_alias "${MODEL:-}"; then
  # Default provider: the workflow env already set the base URL and the key. Only the
  # model slots are filled from the model input, so one input drives both paths.
  for v in ANTHROPIC_MODEL ANTHROPIC_DEFAULT_OPUS_MODEL ANTHROPIC_DEFAULT_SONNET_MODEL \
           ANTHROPIC_DEFAULT_HAIKU_MODEL CLAUDE_CODE_SUBAGENT_MODEL; do
    export "$v=$MODEL"
  done
  llm_host=${ANTHROPIC_BASE_URL#*://}; llm_host=${llm_host%%/*}
  echo "Model $MODEL through ${llm_host:-the workflow default provider}"
fi
