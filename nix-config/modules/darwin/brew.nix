_: {
  environment.variables.HOMEBREW_NO_ANALYTICS = "1";
  homebrew = {
    enable = true;
    onActivation = {
      cleanup = "zap"; # Remove all Homebrew packages not in the flake
      upgrade = true;
    };
    global = {
      autoUpdate = true;
      brewfile = true;
    };

    taps = [
      "aloth/tap"
      "netbirdio/tap"
    ];
    brews = [
      "aloth/tap/olcli"
      "asitop"
      "bitwarden-cli"
      "gnupg"
      "graphviz"
      "jcode"
      "netbirdio/tap/netbird"
      "rclone"
      "terminal-notifier"
      "tuicr"
    ];
    casks = [
      "adobe-acrobat-reader"
      "appcleaner"
      "brave-browser"
      "calibre"
      "chatgpt"
      "claude"
      "discord"
      "element"
      "firefox"
      "ghostty"
      "google-chrome"
      "helium-browser"
      "herdr-app"
      "insync"
      "kitty"
      "latexit"
      "linear"
      "logi-options+"
      "microsoft-teams"
      "monitorcontrol"
      "netbirdio/tap/netbird-ui"
      "notunes"
      "obs"
      "ollama-app"
      "orbstack"
      "ppsspp-emulator"
      "protonvpn"
      "qbittorrent"
      "raycast"
      "rex-app"
      "search-browser"
      "skim"
      "slack"
      "spotify"
      "t3-code"
      "tailscale-app"
      "telegram"
      "thunderbird"
      "tiles"
      "visual-studio-code"
      "vlc"
      "wealthfolio"
      "whatsapp"
      "zed"
      "zen"
      "zoom"
      "zotero"
    ];

    masApps = {
      "Keynote" = 409183694;
      "Numbers" = 409203825;
      "Pages" = 409201541;
      "iMovie" = 408981434;

      "Bitwarden" = 1352778147;
      "Coca" = 1000808993;
      "Dark Reader for Safari" = 1438243180;
      "Klack" = 6446206067;
      "SponsorBlock for Safari" = 1573461917;
    };
  };
}
