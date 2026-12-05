#!/bin/bash
# Resolve only known local launchers. Output: executable, optional interpreter, PATH.
set -u

config="${XDG_CONFIG_HOME:-$HOME/.config}/repotruck-omarchy"
configured=
if [[ -r "$config/executable" ]]; then
  IFS= read -r configured < "$config/executable"
fi
override=${1:-}
[[ -z "$override" || "$override" == /* ]] || exit 2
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
  [[ ! -x "$dir/repotruck" ]] || candidates+=("$dir/repotruck")
done

found=0
probe() {
  local program=$1 interpreter=$2 command_path=$3 version
  if [[ -n "$interpreter" ]]; then
    version=$(PATH="$command_path" timeout -k 1 3 "$interpreter" "$program" --version 2>/dev/null) || return 1
  else
    version=$(PATH="$command_path" timeout -k 1 3 "$program" --version 2>/dev/null) || return 1
  fi
  [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+([+-][0-9A-Za-z.+-]+)?$ ]]
}

if [[ -n "$override" ]]; then
  candidates=("$override")
elif [[ -n "$configured" ]]; then
  candidates=("$configured" "${candidates[@]}")
fi
for program in "${candidates[@]}"; do
  [[ "$program" == /* && "$program" != *$'\n'* && "$program" != *:* && -f "$program" && -x "$program" ]] || continue
  [[ -z ${seen_candidates["$program"]+set} ]] || continue
  seen_candidates["$program"]=1
  found=1
  command_path="${program%/*}:$effective_path"
  interpreter=
  if ! probe "$program" "$interpreter" "$command_path"; then
    target=$(readlink -f -- "$program")
    [[ "$target" == *.js ]] || continue
    interpreter=$(PATH="$command_path" type -P bun) || continue
    probe "$program" "$interpreter" "$command_path" || continue
  fi
  if [[ -n "$override" ]]; then
    mkdir -p -- "$config" || exit 2
    staged=$(mktemp -- "$config/.executable.XXXXXX") || exit 2
    if ! printf '%s\n' "$program" > "$staged" || ! mv -f -- "$staged" "$config/executable"; then
      rm -f -- "$staged"
      exit 2
    fi
  fi
  printf '%s\n%s\n%s\n' "$program" "$interpreter" "$command_path"
  exit 0
done

if [[ -n "$override" || -n "$configured" || "$found" == 1 ]]; then exit 2; fi
exit 1
