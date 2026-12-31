# Aggregator: imports every Home Manager module in this directory.
{...}: {
  imports = [
    ./mpd.nix
    ./mpdscribble.nix
    ./rmpc.nix
    ./niri.nix
    ./sway.nix
    ./kitty.nix
    ./foot.nix
    ./fuzzel.nix
    ./browsers.nix
    ./starship.nix
    ./fish.nix
    ./direnv.nix
    ./dirs.nix
    ./tmux.nix
    ./kanshi.nix
    ./swaylock.nix
    ./cursor.nix
    ./theme.nix
    ./polkit.nix
    ./blueman.nix
    ./ai-usagebar.nix
    ./toofan.nix
    ./gh-notify.nix
    ./nh.nix
    ./scripts.nix
    ./easyeffects.nix
  ];
}
