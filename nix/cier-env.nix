# Everything the configs in ../config run, installed into the user's nix
# profile. Root-only, pre-login and Hyprland-process pieces stay in /etc/nixos.
{ pkgs, inputs }:
let
  sys = pkgs.stdenv.hostPlatform.system;
in
pkgs.buildEnv {
  name = "cier-env";
  extraOutputsToInstall = [ "man" ];
  paths = with pkgs; [
    # Hyprland session (hypr/): autostart, binds, screenshot helpers
    inputs.noctalia.packages.${sys}.default
    # inputs.quickshell.packages.${sys}.default
    kitty
    thunar
    thunar-archive-plugin
    file-roller # backend for thunar-archive-plugin
    thunar-volman
    hyprlauncher
    hypridle
    hyprpicker
    hyprsunset
    clipse
    cliphist
    wl-clipboard
    grim
    slurp
    grimblast
    inputs.hyprscreenshot.packages.${sys}.default
    swappy
    wf-recorder
    playerctl
    brightnessctl
    nwg-look
    rofi
    dunst
    wlogout
    udiskie

    # Qt/QML modules for quickshell configs (found through QML2_IMPORT_PATH)
    qt6.qtwayland
    qt6.qtmultimedia
    qt6.qtbase
    qt6.qtsvg
    qt6.qtdeclarative
    qt6.qt5compat
    qt6.qtimageformats
    qt6.qtshadertools
    qt6.qttools
    qt6.qtpositioning
    qt6.qtsensors
    kdePackages.qqc2-desktop-style
    kdePackages.syntax-highlighting
    kdePackages.kirigami.unwrapped
    kdePackages.qt6ct
    kdePackages.qtstyleplugin-kvantum

    # Shell widget helpers
    libsecret
    libqalculate
    cava
    nodejs_22
    translate-shell
    tesseract

    # Look: cursors, icons, GTK themes, colour generation
    rose-pine-hyprcursor
    rose-pine-cursor
    rose-pine-icon-theme
    adwaita-icon-theme
    whitesur-gtk-theme
    glib
    matugen
    wallust

    # Shell (fish/): prompt plugins and the tools config.fish expects
    fishPlugins.pure
    fishPlugins.async-prompt
    lsd
    bat
    ripgrep
    fd
    fzf
    zoxide
    tree
    jq
    tmux
    fastfetch
    superfile
    rmpc

    # Editors and dev
    neovim
    zed-editor
    gh
    git-xet
    gcc
    patchelf
    ghc
    cabal-install
    haskell-language-server
    (python3.withPackages (
      ps: with ps; [
        python-ffmpeg
        rich
        uv
      ]
    ))
    inputs.tg.packages.${sys}.default

    # Apps and utilities
    chromium
    mpv
    imv
    sioyek
    qbittorrent
    localsend
    ffmpeg
    unzip
    p7zip
    rar
    scrcpy
    android-tools
    distrobox
    virt-manager
    btop-cuda
    inputs.hyprsm.packages.${sys}.default
    ddcutil
    pavucontrol

    # Gaming userland
    mangohud
    gamescope
    vulkan-tools
    mesa-demos
    libva-utils
    dxvk
    lutris
    protonplus
    nvitop
    umu-launcher
  ];
}
