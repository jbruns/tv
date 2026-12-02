# The kitchen's Wallboard (ADR 0027). This slice boots into a full-screen
# browser showing the dashboard, and nothing else.
{ config, pkgs, ... }:

let
  # The administrator identity the Devices share (ADR 0016). This file states
  # the complete set of keys: one not listed here cannot log in.
  administrator = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJ+sLwJ95ZzaCFQi9TTiQmUTkoHy9gHa+/wl3BRfUL6+ coreelec-admin@jbmbp";

  # The dashboard's address is a Named Value, so no committed file holds it.
  # `scripts/wallboard.sh apply` writes it here from `.env`.
  dashboardAddress = "/var/lib/wallboard/dashboard-url";

  # Firefox restarts if it exits, because nobody in the kitchen can bring
  # it back otherwise.
  browser = pkgs.writeShellScript "wallboard-browser" ''
    while true; do
      address=$(cat ${dashboardAddress} 2>/dev/null) || address=about:blank
      firefox --kiosk "$address"
      sleep 2
    done
  '';

  swayConfig = pkgs.writeText "wallboard-sway-config" ''
    output * bg #000000 solid_color
    default_border none
    seat * hide_cursor 3000
    exec ${browser}
  '';
in
{
  imports = [
    ./hardware.nix
    ./disk.nix
  ];

  networking.hostName = "wallboard-kitchen";
  # Wired, with the address the router reserves for it. Wi-Fi and Bluetooth
  # stay off.
  time.timeZone = "America/Los_Angeles";

  boot.loader.systemd-boot = {
    enable = true;
    # Each generation's kernel lands on the 1 GB boot partition.
    configurationLimit = 10;
  };
  boot.loader.efi.canTouchEfiVariables = true;

  users.mutableUsers = false;
  users.users.root.openssh.authorizedKeys.keys = [ administrator ];
  # Owns the session, the browser and, later, Kodi. Riar connects as this
  # user (ADR 0027). It has no password: the session starts without one.
  users.users.wallboard = {
    isNormalUser = true;
    uid = 1000;
    extraGroups = [ "video" "input" ];
    openssh.authorizedKeys.keys = [ administrator ];
  };
  systemd.tmpfiles.rules = [ "d /var/lib/wallboard 0750 wallboard users -" ];

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "prohibit-password";
    };
  };

  programs.sway = {
    enable = true;
    # No terminal, launcher or lock screen on a wall.
    extraPackages = [ ];
  };
  # greetd starts the session as the Wallboard's user at boot, and again if
  # it ever exits.
  services.greetd = {
    enable = true;
    settings.default_session = {
      command = "${config.programs.sway.package}/bin/sway --config ${swayConfig}";
      user = "wallboard";
    };
  };

  programs.firefox = {
    enable = true;
    policies = {
      DisableTelemetry = true;
      DisableFirefoxStudies = true;
      DisablePocket = true;
      DontCheckDefaultBrowser = true;
      NoDefaultBookmarks = true;
      OverrideFirstRunPage = "";
      OverridePostUpdatePage = "";
      UserMessaging = {
        SkipOnboarding = true;
        ExtensionRecommendations = false;
        FeatureRecommendations = false;
        MoreFromMozilla = false;
      };
    };
    # A restore prompt after a crash would sit over the dashboard.
    preferences."browser.sessionstore.resume_from_crash" = false;
  };

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  system.stateVersion = "26.11";
}
