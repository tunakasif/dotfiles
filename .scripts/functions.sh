# functions
update-all() {
    if type dnf &>/dev/null; then
        figlet "dnf"
        sudo dnf upgrade -y
    fi
    if type flatpak &>/dev/null; then
        figlet "flatpak"
        flatpak update -y
    fi
    if type snap &>/dev/null; then
        figlet "snap"
        sudo snap refresh
    fi
    if type brew &>/dev/null; then
        figlet "brew"
        brew update && brew upgrade
    fi
}

cds() {
    if [ -z "$1" ]; then
        cd "$HOME" || return
    elif [[ -d $1 ]]; then
        cd "$1" || return
    elif [[ -f $1 ]]; then
        cd "$(dirname "$1")" || return
    else
        cd "$@" || return
    fi
}

trash-can() {
    cd "$HOME/.local/share/Trash" || exit
}

my-mail() {
    mw -Y
    neomutt
}

brightness() {
    xrandr --output DP-0 --brightness $1
}

kitty-force-ssh() {
    infocmp -a xterm-kitty | ssh $1 tic -x -o \~/.terminfo /dev/stdin
}

kitty-update() {
    # Update kitty
    curl -L https://sw.kovidgoyal.net/kitty/installer.sh | sh /dev/stdin

    # Icon paths
    icon_path="$HOME/.local/kitty.app/share/icons"
    repo_name="kitty-icon"
    dinkdonk_path="${icon_path}/DinkDonk/${repo_name}"
    k0nserv_path="${icon_path}/k0nserv/${repo_name}"
    mkdir -pv $dinkdonk_path
    mkdir -pv $k0nserv_path

    # Download icon repos
    dinkdonk_repo="https://github.com/DinkDonk/kitty-icon.git"
    k0nserv_repo="https://github.com/k0nserv/kitty-icon.git"
    git clone $dinkdonk_repo $dinkdonk_path
    git clone $k0nserv_repo $k0nserv_path
}

compress-pdf() {
    dir_name="$(dirname $1)"
    file_name="$(basename $1)"
    out_file_name="compressed_$file_name"
    out_file_path="$dir_name/$out_file_name"
    gs -sDEVICE=pdfwrite -dPDFSETTINGS=/default -dNOPAUSE -dQUIET -dBATCH -sOutputFile=$out_file_path $1
}

lfcd() {
    tmp="$(mktemp)"
    lf -last-dir-path="$tmp" "$@"
    if [ -f "$tmp" ]; then
        dir="$(cat "$tmp")"
        rm -f "$tmp"
        if [ -d "$dir" ]; then
            if [ "$dir" != "$(pwd)" ]; then
                cd "$dir" || exit
            fi
        fi
    fi
}

wifi-pass() {
    nmcli device wifi show-password
}

kittytrans() {
    kitty @set-background-opacity "${1:-0.7}"
}

bw-unlock() {
    session="$(bw unlock $(doppler secrets get --plain BITWARDEN_PASSWORD) | grep export | awk -F '"' '{print $2}')"
    export BW_SESSION="$session"
}

epfl-vpn() {
    vpn_url="vpn.epfl.ch"
    vpn_user="tuna.alikasifoglu@epfl.ch"

    echo "Unlocking BitWarden session ..."
    current_bw_session="$(echo $BW_SESSION)"
    export BW_SESSION="$(bw unlock $(doppler secrets get --plain BITWARDEN_PASSWORD) | grep export | awk -F '"' '{print $2}')"

    echo "Retrieving VPN credentials ..."
    vpn_password="$(doppler secrets get EPFL_PASSWORD --plain)"
    vpn_totp="$(bw get totp 'EPFL Microsoft')"

    echo "Connecting to EPFL VPN ..."
    cookie=$(echo "$vpn_password\n$vpn_totp\n" | openconnect $vpn_url --cookieonly --user $vpn_user --passwd-on-stdin)
    sudo openconnect $vpn_url --cookie="$cookie"
}

lintgit() {
    # check if a `.gitlint` config file exists in the directory,
    # if not, use the default config file provided in the dotfiles
    # repo. If even the repo does not exist, then use the without
    # config file option.
    default_config_file="$HOME/dotfiles/.gitlint"
    if [ ! -f "$default_config_file" ] || [ -f ".gitlint" ]; then
        gitlint "$@"
    else
        gitlint --config "$default_config_file" "$@"
    fi
}

kill-wp() {
    wp_pids="$(pidof whatsapp-desktop-linux)"

    if [ -n "$wp_pids" ]; then
        echo "$wp_pids" | xargs kill
    else
        echo "No whatsapp-desktop-linux process found"
    fi
}

rte() {
    rustureng_exe="$HOME/repos/rustureng/target/release/rustureng"
    if [ ! -f "$rustureng_exe" ]; then
        echo "rustureng executable does not exist"
        return
    fi

    content="$($rustureng_exe "$@")"
    echo $content | less -F
}

install-nerd-font() {
    # list all the nerd fonts available in the latest release
    # Use GitHub CLI to get the `*.zip` files in the latest release.
    # The use `fzf` to provide an interactive interface for selecting.
    selected_font="$(gh release view --json assets \
        --jq '.assets[] | select(.contentType == "application/zip") | .name' \
        -R ryanoasis/nerd-fonts | awk -F . '{print $1}' | fzf)"

    # download the nerd font
    zip_file="$selected_font.zip"
    gh release download -p "$zip_file" -R ryanoasis/nerd-fonts
    echo "Download complete."

    # extract `*.ttf` files to `~/.local/share/fonts` and delete the zip file
    echo "Extracting fonts ..."
    unzip -o "$zip_file" "*.ttf" -d "$HOME/.local/share/fonts"
    rm "$zip_file"
}

gitignore-download() {
    TREE_BASE_URL="https://api.github.com/repos/github/gitignore/git/trees/main"
    DOWNLOAD_BASE_URL="https://raw.githubusercontent.com/github/gitignore/main"

    name=$(
        curl --silent $TREE_BASE_URL |
            jq '.tree[].path' |                  # get the name of `.gitignore` files
            sed 's/"//g' |                       # remove the quotes
            awk '/\.gitignore$/ { print }' |     # select only the `.gitignore` files
            awk -F '.gitignore' '{ print $1 }' | # remove the `.gitignore` extension
            fzf                                  # interactive interface for selecting
    )
    if [[ -n "$name" ]]; then
        curl --silent --url "$DOWNLOAD_BASE_URL/$name.gitignore" >>.gitignore
    fi
}

get-mtype-lang-file() {
    TREE_BASE_URL="https://api.github.com/repos/monkeytypegame/monkeytype/git/trees/master?recursive=1"
    DOWNLOAD_BASE_URL="https://raw.githubusercontent.com/monkeytypegame/monkeytype/master"

    name=$(
        curl --silent $TREE_BASE_URL |
            jq '.tree[].path' |                                  # get the path of all files
            sed 's/"//g' |                                       # remove the quotes
            awk '/^frontend\/static\/languages\// { print }' |   # select languages
            awk -F 'frontend/static/languages/' '{ print $2 }' | # remove prefix
            awk '/\.json$/ { print }' |                          # select only the `.json` files
            awk -F '.json' '{ print $1 }' |                      # remove the `.json` extension
            awk '!/^_/ { print }' |                              # ignore the ones that start with `_`
            fzf                                                  # interactive interface for selecting
    )
    target_url="$DOWNLOAD_BASE_URL/frontend/static/languages/$name.json"
    words=$(curl --silent $target_url | jq -r '.words[]')
    tmpfile=$(mktemp)
    echo $words | tr ' ' '\n' >$tmpfile
    echo $tmpfile
}

function yy() {
    local tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
    yazi "$@" --cwd-file="$tmp"
    if cwd="$(cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
        builtin cd -- "$cwd"
    fi
    rm -f -- "$tmp"
}

function toggle-venv() {
    if [[ -z "$VIRTUAL_ENV" ]]; then
        # If not in a virtual environment, check if the activate script exists
        if [[ -f ".venv/bin/activate" ]]; then
            source .venv/bin/activate
            echo "Activated virtual environment."
        else
            echo "Error: .venv/bin/activate not found. Please create a virtual environment."
        fi
    else
        # If in a virtual environment, deactivate it
        deactivate
        echo "Deactivated virtual environment."
    fi
}

function unique-extentions() {
    fd -t file . | awk -F '.' '{print $NF}' | sort | uniq
}

function gh-clone-interactive() {
    username="$(gh api /user | jq -r '.login')"
    orgs="$(gh api /user/orgs | jq -r '.[].login' | sort)"
    owner="$(printf '%s\n%s' "$username" "$orgs" | gum choose)"
    if [[ -z "$owner" ]]; then
        return 1
    fi
    repo=$(gh repo list -L 10000 --json name,description,visibility,updatedAt "$owner" |
        jq -r '.[] | [
            .name,
            .description,
            (.visibility | ascii_downcase),
            (.updatedAt | fromdate | localtime | strftime("%Y-%m-%d %H:%M:%S"))
        ] | @csv' |
        gum table -c "Name,Description,Visibility,Last Updated" -w 20,60,15,25 | cut -d ',' -f 1)
    if [[ -z "$repo" ]]; then
        return 1
    fi
    gum confirm "Clone $owner/$repo to $(pwd)?" || return 1
    gh repo clone "$owner/$repo"
}

function docker-clean-none() {
    docker images | grep none | awk '{print $3}' | xargs docker rmi -f
}

function docker-pull-interactive() {
    for image in $(docker images --format '{{.Repository}}:{{.Tag}}' | sort | gum choose --no-limit); do
        echo "Pulling $image ..."
        docker pull "$image"
        echo
    done
}

function runai-list-job-interactive() {
    runai list jobs | fzf --header-lines=2 | awk '{print $1}'
}

function runai-bash-job-interactive() {
    job_id=$(runai-list-job-interactive)
    runai bash "$job_id"
}

function rcp-select-pod() {
    local pods name

    pods="$(kubectl get pod --no-headers)" || return 1
    [ -z "$pods" ] && return 1

    if [ "$#" -eq 1 ]; then
        echo "$pods" | awk '{print $1}' | grep -Fx "$1" || {
            echo "No pod with name: $1" >&2
            # list pods as comma separated values for better readability
            echo "Available pods: [$(echo "$pods" | awk '{print $1}' | paste -sd ", " -)]" >&2
            return 1
        }
        return 0
    elif [ "$#" -ne 0 ]; then
        echo "Usage: rcp-select-pod [pod-name]" >&2
        return 1
    fi

    selected_pod=$(echo "$pods" | gum filter --header="Select Pod:" --select-if-one | awk '{print $1}')
    echo "$selected_pod"
}

function rcp-auth-pod() {
    # interactive selection of a pod
    selected_pod="$(rcp-select-pod "$@")"
    if [ $? -ne 0 ]; then
        return 1
    fi

    # copy the ssh keys to the pod, for git signing etc.
    pod_home="$(kubectl exec "$selected_pod" -- sh -c 'printf %s "$HOME"')"
    kubectl exec $selected_pod -- sh -c 'mkdir -p "$HOME/.ssh/"'
    kubectl cp "$HOME/.ssh/id_rsa" "$selected_pod:$pod_home/.ssh/id_rsa"
    kubectl cp "$HOME/.ssh/id_rsa.pub" "$selected_pod:$pod_home/.ssh/id_rsa.pub"

    # login to github cli
    kubectl exec "$selected_pod" -- "$pod_home/.nix-profile/bin/zsh" -lic '
        doppler secrets get GH_CLI_PAT --plain --project dotfiles | gh auth login --with-token

        # symlink agent and vscode-server to home
        ln -s $HAAS_HOME/.pi/ $HOME/
        ln -s $HAAS_HOME/.codex $HOME/
        ln -s $HAAS_HOME/.claude $HOME/
        ln -s $HAAS_HOME/.claude.json $HOME/
        ln -s $HAAS_HOME/.config/ponytail $HOME/.config
        ln -s $HAAS_HOME/.vscode-server $HOME/
        ln -s $HAAS_HOME/.t3-rcp $HOME/.t3
    '
}

function rcp-nix-shell() {
    # interactive selection of a pod
    selected_pod="$(rcp-select-pod "$@")"
    if [ $? -ne 0 ]; then
        return 1
    fi

    # open a nix-shell in the pod
    pod_home="$(kubectl exec "$selected_pod" -- sh -c 'printf %s "$HOME"')"
    kubectl exec --stdin --tty $selected_pod -- "$pod_home/.nix-profile/bin/zsh" -l
}

function rcp-nix-shell-with-auth() {
    # interactive selection of a pod
    selected_pod="$(rcp-select-pod "$@")"
    if [ $? -ne 0 ]; then
        return 1
    fi

    rcp-auth-pod "$selected_pod" && rcp-nix-shell "$selected_pod"
}

function rcp-notify() (
    local pods selected_pod row ready pod_status age frame waiter=
    pods=$(kubectl get pods --no-headers) || return
    if [[ -z "$pods" ]]; then
        printf 'No pods in the current namespace.\n' >&2
        return 1
    fi
    selected_pod=$(gum filter --header="Select Pod:" --select-if-one <<<"$pods") || return
    [[ -n "$selected_pod" ]] || return 1
    read -r selected_pod row <<<"$selected_pod"

    trap 'if [[ -n "$waiter" ]]; then kill "$waiter" 2>/dev/null; wait "$waiter" 2>/dev/null; fi
          if [[ -t 2 ]]; then printf "\r\033[K\033[?25h" >&2; fi' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM

    kubectl wait --timeout=-1s --for=condition=Ready "pod/$selected_pod" >/dev/null &
    waiter=$!
    [[ ! -t 2 ]] || printf '\033[?25l' >&2

    # A watch emits only pod changes; poll to refresh AGE even when nothing changes.
    while kill -0 "$waiter" 2>/dev/null; do
        row=$(kubectl get pods "$selected_pod" --no-headers) || return
        read -r row ready pod_status age <<<"$row"
        age=${age##* }
        for frame in ⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏; do
            kill -0 "$waiter" 2>/dev/null || break
            if [[ -t 2 ]]; then
                printf '\r\033[35m%s\033[0m %s · %s \033[2m· %s\033[0m\033[K' \
                    "$frame" "$selected_pod" "$pod_status" "$age" >&2
            fi
            sleep 0.1
        done
    done
    wait "$waiter" || return
    waiter=

    [[ ! -t 2 ]] || printf '\r\033[K' >&2
    printf '%s\n' "$selected_pod"
    if command -v terminal-notifier >/dev/null 2>&1; then
        terminal-notifier -message "$selected_pod is ready!" -title RCP -sound default \
            -contentImage "$HOME/Pictures/epfl/epfl.png" >/dev/null
    fi
)

rcp-code() { # kcode <pod> [path] [namespace] [container]
    local pod=$1 dir=${2:-/} ctx ns ctr hex
    ctx=$(kubectl config current-context)
    ns=${3:-$(kubectl config view --minify -o jsonpath='{..namespace}')}
    ns=${ns:-default}
    ctr=${4:-$(kubectl get pod "$pod" -n "$ns" -o jsonpath='{.spec.containers[0].name}')}
    hex=$(jq -nc --arg c "$ctx" --arg p "$pod" --arg n "$ns" --arg k "$ctr" \
        '{context:$c, podname:$p, namespace:$n, name:$k}' | tr -d '\n' | od -An -tx1 | tr -d ' \n')
    code --folder-uri "vscode-remote://k8s-container+${hex}${dir}"
}

function ocrun() {
    PROVIDER='opencode'

    # model selection
    model_list=$(opencode models $PROVIDER | awk -F "$PROVIDER/" '{print $2}')
    selected_model="$(gum filter --placeholder "Select a model" <<<"$model_list")"
    if [ -z "$selected_model" ]; then # if no model is selected, exit
        return 1
    fi

    # variant selection
    escaped=$(echo "$PROVIDER/$selected_model" | sed 's/\//\\\//g')
    beginning='print "$&\n" while /'
    end='\s*(\{(?:[^{}]|(?1))*\})/gs'

    verbose_model_output=$(opencode models opencode --verbose | perl -0777 -ne "$beginning$escaped$end")
    variants=$(echo "$verbose_model_output" | tail -n +2 | jq -r '.variants | keys[]')

    if [ -z "$variants" ]; then
        selected_variant="default"
    else
        # if response is negative, set variant to default with gum confirm
        if ! gum confirm "Do you want to select a variant for $selected_model?" --default=No; then
            selected_variant="default"
        else
            selected_variant="$(gum filter --placeholder "Select a variant for $selected_model" <<<$variants)"
            if [ -z "$selected_variant" ]; then
                return 1
            fi
        fi
    fi

    # run
    gum log -l info "using model: $PROVIDER/$selected_model (variant: $selected_variant)"
    opencode run \
        --model "$PROVIDER/$selected_model" \
        --variant "$selected_variant" \
        "$(gum write --placeholder 'Enter your prompt...')" |
        glow -
}

ytd() {
    local url=${1:?usage: ytd <url> [yt-dlp args…]}
    local metadata menu choice container format
    shift

    metadata=$(gum spin --show-output --title "Fetching formats…" -- yt-dlp -J "$url") || return
    menu=$(jq -r '
        def format_size:
            if . >= 1e9 then "\(. / 1e9 * 10 | round / 10)GB"
            else "\(. / 1e6 | round)MB"
            end;

        def file_size: .filesize // .filesize_approx // 0;
        def dynamic_range: .dynamic_range // "SDR";
        def video_only: (.acodec // "none") == "none";
        def columns:
            map(tostring | . + " " * ([8 - length, 0] | max)) | add;

        def format_label($audio; $container):
            [
                $container,
                "\(.height)p",
                (.vcodec // "?" | split(".")[0]),
                dynamic_range,
                "\(.fps // 0 | round)fps",
                (file_size + (if video_only then ($audio | file_size) else 0 end) | format_size)
            ] | columns;

        # gum displays the label and returns the value after the tab.
        def selection($audio; $container):
            "\t\($container) \(.format_id)\(if video_only and $audio then "+\($audio.format_id)" else "" end)";

        [.formats[] | select(.vcodec != "none" and .height != null)] as $all_videos
        # Prefer non-HLS streams, falling back to HLS when necessary.
        | ($all_videos
            | map(select((.protocol // "") | startswith("m3u8") | not))
            | if length > 0 then . else $all_videos end
        ) as $videos
        | [.formats[] | select(.acodec != "none" and (.vcodec // "none") == "none")] as $audio
        | ($audio | max_by([.language_preference // 0, .abr // .tbr // 0])) as $best_audio
        | (($audio | map(select(.ext == "m4a")) | max_by(.abr // .tbr // 0)) // $best_audio) as $m4a_audio
        # The compatibility preset uses H.264 in MP4, at most 1080p.
        | ($videos
            | map(select(.ext == "mp4" and ((.vcodec // "") | startswith("avc1")) and .height <= 1080))
            | max_by([.height, .fps // 0, .tbr // 0])
        ) as $compatible_video
        # At each resolution, prefer HDR, then bitrate; list highest resolution first.
        | ($videos
            | group_by(.height)
            | reverse
            | map(max_by([(dynamic_range != "SDR"), .tbr // 0]))
        ) as $best_videos
        | ($compatible_video | select(.)
            | format_label($m4a_audio; "mp4") + "most compatible (WhatsApp etc.), no subs" + selection($m4a_audio; "mp4")),
          ($best_videos[0]
            | format_label($best_audio; "mkv") + "best quality, thumbnail + all subs" + selection($best_audio; "mkv")),
          (["mkv", "choose resolution…"] | columns) + "\tpick",
          "",
          ($best_videos[] | format_label($best_audio; "mkv") + selection($best_audio; "mkv"))
    ' <<<"$metadata") || return

    # A blank line separates the presets from the resolution choices.
    choice=$(gum choose --label-delimiter $'\t' \
        --header "$(jq -r '.title' <<<"$metadata")" <<<"${menu%%$'\n\n'*}") || return
    if [[ $choice == pick ]]; then
        choice=$(gum choose --label-delimiter $'\t' \
            --header "Resolution (mkv)" <<<"${menu#*$'\n\n'}") || return
    fi

    read -r container format <<<"$choice"
    case $container in
    mp4) set -- --merge-output-format mp4 --no-embed-subs "$@" ;;
    mkv) set -- --merge-output-format mkv --embed-thumbnail --embed-subs --sub-langs all,-live_chat "$@" ;;
    esac
    yt-dlp -f "$format" --embed-metadata "$@" -- "$url"
}
