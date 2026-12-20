# Captures Antigravity CLI's live JSON statusLine payload (including quota)
# atomically for Herdr's provider-usage mod. Prints nothing so stack_with_default
# keeps agy's native status line untouched.

OUT_DIR="${HERDR_APP_HOME:-$HOME/.config/herdr-app}/data"
OUT_FILE="$OUT_DIR/gemini-quota.json"
mkdir -p "$OUT_DIR"

INPUT="$(cat || true)"
[ -z "$INPUT" ] && exit 0

TMP_FILE="$OUT_FILE.tmp.$$"
if printf '%s' "$INPUT" | jq -c --argjson now "$(date +%s%3N)" '{
  updatedAt: $now,
  model: (.model // null),
  quota: (.quota // .quotas // .limits // null),
  credits: (.credits // .ai_credits // .aiCredits // null),
  context_window: (.context_window // .contextWindow // null),
  cost: (.cost // null),
  agent_state: (.agent_state // .agentState // null),
  version: (.version // null),
  raw_keys: (keys_unsorted // [])
}' > "$TMP_FILE" 2>/dev/null; then
  mv -f "$TMP_FILE" "$OUT_FILE"
else
  rm -f "$TMP_FILE"
fi

# Sync Antigravity conversation title to herdr-core terminal label (agy.title)
# so herdr-app pane headers, tabs, and the agent list can display it.
# Fast-pathed with pure bash + file mtime checks so normal ticks do zero work.
if [ -n "${HC_TERMINAL_ID:-}" ] && [[ "$INPUT" =~ \"conversation_id\"[[:space:]]*:[[:space:]]*\"([^\"]+)\" ]]; then
  CONV_ID="${BASH_REMATCH[1]}"
  APP_DATA="${ANTIGRAVITY_APP_DATA_DIR:-$HOME/.gemini/antigravity-cli}"
  PBTXT="$APP_DATA/annotations/$CONV_ID.pbtxt"
  CACHE_DIR="$OUT_DIR/agy-titles"
  CACHE_FILE="$CACHE_DIR/$HC_TERMINAL_ID"

  PREV_CONV=""
  PREV_TITLE=""
  LAST_CHECK=0
  if [ -r "$CACHE_FILE" ]; then
    {
      IFS= read -r PREV_CONV || true
      IFS= read -r PREV_TITLE || true
      IFS= read -r LAST_CHECK || true
    } < "$CACHE_FILE"
    [[ "$LAST_CHECK" =~ ^[0-9]+$ ]] || LAST_CHECK=0
  fi

  NOW_SEC="$(printf '%(%s)T' -1)"
  NEED_CHECK=0
  if [ "$CONV_ID" != "$PREV_CONV" ]; then
    NEED_CHECK=1
  elif [ -n "$PREV_TITLE" ]; then
    # Re-check only if the annotation file was modified after our last cache write.
    [ -r "$PBTXT" ] && [ "$PBTXT" -nt "$CACHE_FILE" ] && NEED_CHECK=1
  else
    # Untitled conversation: check immediately once pbtxt appears, otherwise at most every 15s.
    if [ -r "$PBTXT" ] || (( NOW_SEC - LAST_CHECK >= 15 )); then
      NEED_CHECK=1
    fi
  fi

  if [ "$NEED_CHECK" -eq 1 ]; then
    HC_BIN="$(command -v hc 2>/dev/null || ([ -x "$HOME/.local/bin/hc" ] && printf '%s' "$HOME/.local/bin/hc") || true)"
    if [ -n "$HC_BIN" ]; then
      TITLE=""
      if [ -r "$PBTXT" ]; then
        TITLE="$(sed -n 's/.*title:"\(\([^"\\]\|\\.\)*\)".*/\1/p' "$PBTXT" | head -n 1 | sed 's/\\"/"/g; s/\\\\/\\/g' || true)"
      fi
      if [ -z "$TITLE" ] && [ -r "$APP_DATA/conversation_summaries.db" ] && command -v sqlite3 >/dev/null 2>&1; then
        SAFE_ID="${CONV_ID//\'/\'\'}"
        TITLE="$(sqlite3 -readonly "$APP_DATA/conversation_summaries.db" "SELECT title FROM conversation_summaries WHERE conversation_id = '$SAFE_ID' LIMIT 1;" 2>/dev/null || true)"
      fi
      mkdir -p "$CACHE_DIR"
      if [ "$TITLE" = "$PREV_TITLE" ] || "$HC_BIN" label "$HC_TERMINAL_ID" "agy.title=$TITLE" >/dev/null 2>&1; then
        printf '%s\n%s\n%s\n' "$CONV_ID" "$TITLE" "$NOW_SEC" > "$CACHE_FILE"
      fi
    fi
  fi
fi
