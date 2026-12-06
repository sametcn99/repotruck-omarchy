#!/bin/bash
# Resolve only known local launchers. Output: executable, optional interpreter, PATH.
set -uo pipefail

config="${XDG_CONFIG_HOME:-$HOME/.config}/repotruck-omarchy"
selection="$config/executable"
override=${1:-}
if [[ "$override" == --reset ]]; then
  /usr/bin/rm -f -- "$selection" || exit 4
  override=
fi
[[ -z "$override" || "$override" == /* ]] || exit 2

if [[ -e "$config" || -L "$config" ]]; then
  [[ -d "$config" && -x "$config" ]] || exit 3
fi

selected=$override
failure=1
if [[ -n "$override" ]]; then
  failure=2
elif [[ -e "$selection" || -L "$selection" ]]; then
  failure=3
  [[ -f "$selection" && -r "$selection" ]] || exit 3
  # A successful read here means the file reached the byte limit or contained a NUL.
  if LC_ALL=C IFS= read -r -d '' -n 4097 selected < "$selection"; then exit 3; fi
  selected=${selected%$'\n'}
  [[ "$selected" == /* ]] || exit 3
fi

installer_bin=${REPOTRUCK_INSTALL_BIN:-$HOME/.local/bin}
bun_bin=${BUN_INSTALL:-$HOME/.bun}/bin
data_dir=${XDG_DATA_HOME:-$HOME/.local/share}
extra_dirs=(
  "$installer_bin" "$HOME/.local/bin" "$bun_bin" "$HOME/.npm-global/bin"
  "$HOME/.local/share/pnpm" "$HOME/.volta/bin" "${MISE_DATA_DIR:-$data_dir/mise}/shims"
  "${ASDF_DATA_DIR:-$HOME/.asdf}/shims" /usr/local/bin /usr/bin /home/linuxbrew/.linuxbrew/bin
)
[[ -z ${NPM_CONFIG_PREFIX:-${npm_config_prefix:-}} ]] || extra_dirs+=("${NPM_CONFIG_PREFIX:-${npm_config_prefix:-}}/bin")
[[ -z ${PNPM_HOME:-} ]] || extra_dirs+=("$PNPM_HOME")
[[ -z ${FNM_MULTISHELL_PATH:-} ]] || extra_dirs+=("$FNM_MULTISHELL_PATH/bin")

IFS=: read -r -a session_dirs <<< "${PATH:-/usr/bin:/bin}"
dirs=("${session_dirs[@]}" "${extra_dirs[@]}")
shopt -s nullglob
for node_dir in "${NVM_DIR:-$HOME/.nvm}"/versions/node/*/bin; do
  dirs+=("$node_dir")
done

effective_path=
candidates=()
declare -A seen_dirs seen_candidates
for dir in "${dirs[@]}"; do
  [[ "$dir" == /* && -d "$dir" && "$dir" != *$'\n'* && "$dir" != *:* ]] || continue
  [[ -z ${seen_dirs["$dir"]+set} ]] || continue
  seen_dirs["$dir"]=1
  effective_path+="${effective_path:+:}$dir"
  [[ -n "$selected" || ! -x "$dir/repotruck" ]] || candidates+=("$dir/repotruck")
done

probe() {
  local command_path=$1 version
  shift
  version=$(PATH="$command_path" /usr/bin/timeout -k 1 3 "$@" --version 2>/dev/null | /usr/bin/head -c 129) ||
    return 1
  [[ ${#version} -le 128 && "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+([+-][0-9A-Za-z.+-]+)?$ ]]
}

if [[ -n "$selected" ]]; then candidates=("$selected"); fi
for program in "${candidates[@]}"; do
  [[ "$program" == /* && "$program" != *$'\n'* && "$program" != *:* && -f "$program" && -x "$program" ]] || continue
  [[ -z ${seen_candidates["$program"]+set} ]] || continue
  seen_candidates["$program"]=1
  if (( failure == 1 )); then failure=2; fi
  program_dir=${program%/*}
  command_path="${program_dir:-/}:$effective_path"
  interpreter=
  if ! probe "$command_path" "$program"; then
    target=$(/usr/bin/readlink -f -- "$program") || continue
    [[ "$target" == *.js ]] || continue
    interpreter=$(PATH="$effective_path" type -P bun) || continue
    probe "$command_path" "$interpreter" "$program" || continue
  fi
  if [[ -n "$override" ]]; then
    /usr/bin/mkdir -p -- "$config" || exit 2
    staged=$(/usr/bin/mktemp -- "$config/.executable.XXXXXX") || exit 2
    if ! printf '%s\n' "$program" > "$staged" || ! /usr/bin/mv -fT -- "$staged" "$selection"; then
      /usr/bin/rm -f -- "$staged"
      exit 2
    fi
  fi
  printf '%s\n%s\n%s\n' "$program" "$interpreter" "$command_path"
  exit 0
done

exit "$failure"
