# windows-dev-shell: project jumper "p" - optional module.
# Loaded by config/bash/bashrc only on machines where $PROJECTS_ROOT exists
# (default /c/configuration-ide). Other folder on a machine: set PROJECTS_ROOT
# in ~/.bashrc.local.
#
#   p Miele_LTS14   jump into a project (its git/ subfolder if present)
#   p lts14         part of the name is enough when it matches only one project
#   p               pick a project with fzf
#   p <Tab>         complete project names

# Fills _p_names with the folder names under $PROJECTS_ROOT (no subshell, no external call).
_p_projects() {
  local d
  _p_names=()
  for d in "$PROJECTS_ROOT"/*/; do
    [[ -d $d ]] || continue
    d=${d%/}
    _p_names+=("${d##*/}")
  done
}

p() {
  local name='' n
  _p_projects
  # Exact name (case-insensitive) -> take the spelling of the folder.
  if [[ -n $1 ]]; then
    for n in "${_p_names[@]}"; do
      [[ ${n,,} == "${1,,}" ]] && { name=$n; break; }
    done
  fi
  if [[ -z $name ]]; then
    if ! command -v fzf > /dev/null 2>&1; then
      echo "p: no project '$1' in $PROJECTS_ROOT" >&2
      return 1
    fi
    # Unique match: taken without showing the picker; no match: nothing happens.
    name=$(printf '%s\n' "${_p_names[@]}" |
      fzf --exact --select-1 --exit-0 --query "$1" --height 40% --reverse --prompt 'project> ') || {
      [[ -n $1 ]] && echo "p: no project matches '$1' in $PROJECTS_ROOT" >&2
      return 1
    }
  fi
  if [[ -d $PROJECTS_ROOT/$name/git ]]; then
    cd "$PROJECTS_ROOT/$name/git"
  else
    cd "$PROJECTS_ROOT/$name"
  fi
}

_p_complete() {
  local cur=${COMP_WORDS[COMP_CWORD]} n q
  COMPREPLY=()
  _p_projects
  for n in "${_p_names[@]}"; do
    if [[ ${n,,} == "${cur,,}"* ]]; then
      printf -v q '%q' "$n"   # escapes spaces, e.g. "Onboarding M.Sales"
      COMPREPLY+=("$q")
    fi
  done
}
complete -F _p_complete p
