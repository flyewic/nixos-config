force_reload=0
for arg in "$@"; do
  case "$arg" in
    --reload) force_reload=1 ;;
    -h|--help)
      echo "Usage: hjem-relink [--reload]"
      echo "Relink Hjem user files for @user@ and reload affected desktop services."
      exit 0
      ;;
    *)
      echo "hjem-relink: unknown argument: $arg" >&2
      exit 2
      ;;
  esac
done

if [ "$(id -un)" != "@user@" ]; then
  echo "hjem-relink: must be run as @user@" >&2
  exit 1
fi

manifest="@manifest@"
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/hjem"
state_file="$state_dir/relink-manifest.json"
sys_state="/var/lib/hjem/manifest-@user@.json"

is_valid_manifest() {
  [ -r "$1" ] && jq -e 'type == "object" and ((.files // []) | type == "array")' "$1" >/dev/null 2>&1
}

mkdir -p "$state_dir"

if [ -e "$state_file" ] && ! is_valid_manifest "$state_file"; then
  rm -f "$state_file"
fi

if is_valid_manifest "$sys_state"; then
  if [ ! -e "$state_file" ]; then
    install -m 644 "$sys_state" "$state_file"
  elif [ "$sys_state" -nt "$state_file" ]; then
    tmp_state="$(mktemp "$state_dir/.relink-state.XXXXXX")"
    jq -n --slurpfile relink "$state_file" --slurpfile sys "$sys_state" '
      def by_target: (.files // []) | map({(.target): .}) | add // {};
      ($sys[0] + {
        files: ((($relink[0] | by_target) * ($sys[0] | by_target)) | to_entries | map(.value))
      })
    ' > "$tmp_state"
    install -m 644 "$tmp_state" "$state_file"
    rm -f "$tmp_state"
  fi
fi

changed=""
if is_valid_manifest "$state_file"; then
  changed="$(jq -rn --slurpfile old "$state_file" --slurpfile new "$manifest" '
    def by_target: (.files // []) | map({(.target): .}) | add // {};
    ($old[0] | by_target) as $o |
    ($new[0] | by_target) as $n |
    (($o | keys) + ($n | keys) | unique)[] |
    select($o[.] != $n[.])
  ')"
else
  changed="$(jq -r '(.files // [])[].target' "$manifest")"
fi

if [ -z "$changed" ]; then
  echo "hjem-relink: no config file changes"
else
  echo "hjem-relink: updating:"
  printf '%s\n' "$changed" | sed 's|^|  |'
fi

"@hjemCli@" activate \
  --manifest "$manifest" \
  --state "$state_file" \
  --prefix @hjemPrefix@

@initHookVars@

if [ "$force_reload" -eq 1 ]; then
@forceHookVars@
elif [ -n "$changed" ]; then
  while IFS= read -r path; do
    case "$path" in
@matchHookCases@
      *) ;;
    esac
  done <<< "$changed"
fi

@runHooks@
