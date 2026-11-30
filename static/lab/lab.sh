# lab: tutorial projects in ~/projects/<you>/, tools per folder, nothing installed system-wide.
# Packaged by modules/nixos/features/student-env.nix (LAB_USER, LAB_WIPE). Guide: docs/STUDENTS.md
PROJECTS="$HOME/projects"
export UV_PYTHON_PREFERENCE=only-managed # uv init/venv: uv's Python, not Nix's
LAB_PYTHON=3.12 # when a repo doesn't say: ML wheels lag new Python releases

die() {
  gum log --level error "$*"
  exit 1
}
info() { gum log --level info "$*"; }

usage() {
  cat <<'EOF'
lab                  menu
lab clone <git-url>  download a tutorial (GitHub, GitLab, Codeberg...) and set up its tools
lab new [name]       empty project (Python, R/C++/CUDA, conda-style or blank)
lab open             go to one of your projects
lab box [name]       your Ubuntu where sudo/apt work (home: ~/boxes/<name>, ~/projects inside)
lab gpu              GPU memory and who uses it
lab logout           sign out of GitHub, Claude, browsers... before you leave
EOF
}

name_ok() { [[ $1 =~ ^[A-Za-z0-9_-][A-Za-z0-9._-]*$ ]]; }

# Your folder under ~/projects: pick it or make it
who() {
  local names=() pick
  mapfile -t names < <(find "$PROJECTS" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' 2>/dev/null | sort)
  pick="+ new"
  [ ${#names[@]} -eq 0 ] || pick=$(gum choose --header "Your folder" "${names[@]}" "+ new") || exit 1
  [ "$pick" != "+ new" ] || pick=$(gum input --placeholder "your name (letters, numbers, - _)") || exit 1
  name_ok "$pick" || die "name: letters, numbers, - _ only"
  mkdir -p "$PROJECTS/$pick"
  echo "$pick"
}

# .envrc for the kind of project in $1; a repo's own .envrc is never trusted
setup() {
  local d=$1 kind=${2:-} ex=(.envrc .envrc.orig .direnv/)
  if [ -z "$kind" ]; then
    if [ -f "$d/pixi.toml" ] || grep -qs '^\[tool\.pixi' "$d/pyproject.toml"; then
      kind=pixi
    elif [ -f "$d/environment.yml" ] || [ -f "$d/environment.yaml" ]; then
      kind=conda
    elif compgen -G "$d/requirements*.txt" >/dev/null || [ -f "$d/pyproject.toml" ] || [ -f "$d/setup.py" ]; then
      kind=python
    elif [ -f "$d/package.json" ]; then
      kind=node
    elif [ -f "$d/Cargo.toml" ]; then
      kind="pixi:rust c-compiler" # cargo links with cc; NixOS has none on PATH
    elif [ -f "$d/go.mod" ]; then
      kind=pixi:go
    elif [ -f "$d/DESCRIPTION" ] || [ -f "$d/renv.lock" ] || compgen -G "$d/*.Rproj" >/dev/null; then
      kind=pixi:r-base
    else
      info "No Python/conda/node/Rust/Go/R files found: plain folder"
      return 0
    fi
  fi
  if [ "$kind" = conda ]; then
    local c
    c=$(gum choose --header "environment.yml found. Set it up with:" \
      "recommended (locked, rebuilds exactly)" "conda-style (conda commands, ./env)") || exit 1
    if [[ $c == conda* ]]; then
      gum spin --show-error --title "Creating ./env from environment.yml..." -- \
        micromamba create -y -q -p "$d/env" -f "$d/$(cd "$d" && compgen -G 'environment.y*ml' | head -1)" ||
        die "conda environment failed, read the error above"
      kind=mamba
    fi
  fi
  if [ "$kind" = conda ] || [[ $kind == pixi:* ]]; then # pixi workspace made here, not the repo's
    local f
    for f in .gitignore .gitattributes; do [ -e "$d/$f" ] || ex+=("$f"); done # pixi init adds them
    if [ "$kind" = conda ]; then
      (cd "$d" && pixi init -q --import "$(compgen -G 'environment.y*ml' | head -1)") || die "pixi import failed"
    else
      local pk
      read -ra pk <<<"${kind#pixi:}"
      (cd "$d" && pixi init -q && pixi add -q "${pk[@]}") || die "pixi setup failed"
    fi
    ex+=(pixi.toml pixi.lock)
    kind=pixi
  fi
  [ -f "$d/.envrc" ] && mv "$d/.envrc" "$d/.envrc.orig"
  {
    echo "# Made by \`lab\` ($kind)"
    case $kind in
      python)
        ex+=(.venv/)
        if [ ! -f "$d/.python-version" ] && ! grep -qs requires-python "$d/pyproject.toml"; then
          echo "$LAB_PYTHON" >"$d/.python-version"
          ex+=(.python-version)
        fi
        cat <<'EOF'
# pip/uv install into .venv; uv's Python runs prebuilt wheels through nix-ld
export UV_PYTHON_PREFERENCE=only-managed
[ -d .venv ] || uv venv -q --seed
export VIRTUAL_ENV="$PWD/.venv"
PATH_add .venv/bin
EOF
        ;;
      pixi)
        ex+=(.pixi/)
        cat <<'EOF'
watch_file pixi.lock
eval "$(pixi shell-hook)"
EOF
        ;;
      mamba)
        ex+=(env/)
        cat <<'EOF'
# conda-style: `conda install` and `pip install` go into ./env
export CONDA_PREFIX="$PWD/env"
PATH_add env/bin
EOF
        ;;
      node) echo "layout node" ;;
    esac
  } >"$d/.envrc"
  if [ -d "$d/.git" ]; then # keep lab files out of the tutorial's history
    local p
    for p in "${ex[@]}"; do
      grep -qxF "$p" "$d/.git/info/exclude" 2>/dev/null || echo "$p" >>"$d/.git/info/exclude"
    done
    if git -C "$d" ls-files --error-unmatch .envrc >/dev/null 2>&1; then
      git -C "$d" update-index --skip-worktree .envrc # the repo's own one, set aside
    fi
  fi
  direnv allow "$d"
  gum spin --show-error --title "Preparing tools (first time can take a few minutes)..." -- \
    direnv exec "$d" true || die "setup failed, read the error above"
}

# Commit identity for this repo only: alle has no global one
identity() {
  local n e
  n=$(gum input --header "Name for your commits in this project (Esc: skip)") || return 0
  e=$(gum input --header "Email for your commits") || return 0
  if [ -z "$n" ] || [ -z "$e" ]; then return 0; fi
  git -C "$1" config user.name "$n"
  git -C "$1" config user.email "$e"
}

enter() {
  info "Ready: $1"
  if [ -t 0 ] && [ -t 1 ]; then
    info "Opening a shell there (exit to go back)"
    cd "$1" && exec "${SHELL:-bash}"
  fi
  echo "cd $1"
}

cmd_clone() {
  local url=${1:-} me name d
  [ -n "$url" ] || url=$(gum input --placeholder "git link: https://github.com/..., gitlab.com, codeberg.org...") || exit 0
  [ -n "$url" ] || die "need a git URL"
  name=$(basename "${url%/}" .git)
  name_ok "$name" || die "can't name a folder after $url"
  me=$(who)
  d="$PROJECTS/$me/$name"
  [ ! -e "$d" ] || die "$d already exists: lab open"
  gum spin --show-error --title "Downloading $name..." -- git clone --recurse-submodules "$url" "$d" ||
    die "git clone failed"
  setup "$d"
  identity "$d"
  info "Skip the tutorial's 'git clone', 'cd' and venv/conda steps; 'pip install' works as written"
  enter "$d"
}

cmd_new() {
  local name=${1:-} me d kind
  me=$(who)
  [ -n "$name" ] || name=$(gum input --placeholder "project name") || exit 0
  name_ok "$name" || die "name: letters, numbers, . _ - only"
  d="$PROJECTS/$me/$name"
  [ ! -e "$d" ] || die "$d already exists: lab open"
  kind=$(gum choose --header "Tools" "Python" "R, C++ or CUDA libraries" \
    "conda-style (conda commands, ./env)" blank) || exit 0
  mkdir -p "$d"
  git -C "$d" init -q
  case $kind in
    Python) (cd "$d" && uv init -q --app --python "$LAB_PYTHON") && setup "$d" python ;;
    R*) (cd "$d" && pixi init -q) && setup "$d" pixi ;;
    conda*)
      gum spin --show-error --title "Creating ./env..." -- \
        micromamba create -y -q -p "$d/env" -c conda-forge python="$LAB_PYTHON" pip || die "conda environment failed"
      setup "$d" mamba
      ;;
  esac
  identity "$d"
  enter "$d"
}

cmd_open() {
  local me p
  me=$(who)
  [ -n "$(ls -A "$PROJECTS/$me")" ] || die "no projects yet: lab clone <url> or lab new"
  p=$(find "$PROJECTS/$me" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort | gum filter) || exit 0
  [ -n "$p" ] || exit 0
  enter "$PROJECTS/$me/$p"
}

# One box per student (default: your folder's name); kept until `distrobox rm <name>`
cmd_box() {
  local name=${1:-} args
  [ -n "$name" ] || name=$(who)
  name_ok "$name" || die "name: letters, numbers, . _ - only"
  if ! distrobox list --no-color 2>/dev/null | awk -F'|' '{ gsub(/ /, "", $2); print $2 }' | grep -qxF "$name"; then
    gum confirm "Create Ubuntu 24.04 box '$name'? sudo/apt work inside; home ~/boxes/$name, projects in ~/projects" || exit 0
    mkdir -p "$PROJECTS"
    args=(--volume "$PROJECTS:$PROJECTS")
    [ ! -e /dev/nvidiactl ] || args+=(--additional-flags "--device nvidia.com/gpu=all")
    distrobox create --yes --name "$name" --image docker.io/library/ubuntu:24.04 \
      --home "$HOME/boxes/$name" "${args[@]}" || die "box creation failed"
  fi
  info "Your projects: $PROJECTS"
  exec distrobox enter "$name"
}

cmd_gpu() {
  command -v nvidia-smi >/dev/null || die "no NVIDIA GPU on this machine"
  nvidia-smi --query-gpu=name,memory.used,memory.total,utilization.gpu --format=csv
  echo
  nvidia-smi --query-compute-apps=pid,used_memory,process_name --format=csv
  local s
  for s in ollama edge0 comfyui; do
    if systemctl -q is-active "$s" 2>/dev/null; then echo "service $s is running (holds GPU memory)"; fi
  done
}

cmd_logout() {
  [ "$(id -un)" = "$LAB_USER" ] || die "lab logout only runs as $LAB_USER, the shared account"
  gum confirm "Sign out of GitHub, Claude, pi, Hugging Face, VSCodium and the browsers? Projects stay." || exit 0
  local b='firefox|\.firefox-wrappe|chrome|chromium|codium|kwalletd6' p f
  pkill -u "$USER" -x "$b" || true
  for _ in $(seq 20); do pgrep -u "$USER" -x "$b" >/dev/null || break; sleep 0.5; done
  git credential-cache exit 2>/dev/null || true
  shopt -s nullglob
  while IFS= read -r p; do
    case $p in "" | /* | *..*) continue ;; esac # never $HOME itself or outside it
    # shellcheck disable=SC2086 # $p is a glob on purpose
    for f in "${HOME:?}"/$p; do rm -rf -- "$f"; done
  done <<<"$LAB_WIPE"
  info "Signed out. Now log out of the desktop."
}

menu() {
  local c
  c=$(gum choose --header "Lab — pick one" \
    "Start from a git link" "Start an empty project" "Open a project" \
    "Ubuntu box (sudo apt works)" "GPU status" "Sign out (before leaving)" "Help") || exit 0
  case $c in
    "Start from a git link") cmd_clone ;;
    "Start an empty project") cmd_new ;;
    "Open a project") cmd_open ;;
    "Ubuntu box"*) cmd_box ;;
    "GPU status") cmd_gpu && read -rp "Enter to close" _ ;;
    "Sign out"*) cmd_logout ;;
    Help) usage && read -rp "Enter to close" _ ;;
  esac
}

case ${1:-} in
  "") menu ;;
  clone | new | open | box | gpu | logout)
    c=$1
    shift
    "cmd_$c" "$@"
    ;;
  *) usage ;;
esac
