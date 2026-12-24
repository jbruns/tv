# The kitchen's Wallboard (ADR 0027): a browser showing the dashboard above
# a bar, and an agent Home Assistant controls it through (ADR 0028).
{ config, lib, pkgs, ... }:

let
  # The administrator identity the Devices share (ADR 0016). This file states
  # the complete set of keys: one not listed here cannot log in.
  administrator = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJ+sLwJ95ZzaCFQi9TTiQmUTkoHy9gHa+/wl3BRfUL6+ coreelec-admin@jbmbp";

  # Where each thing is shown, and where the session records it, stated once
  # for sway, the Bar and the scripts: the
  # dashboard browser on sway's first workspace, Browse on the second, and
  # Kodi on the third, each known by its window's name. The dashboard browser
  # keeps Firefox's own name; Browse is given one. TV_COVERED is the file, in
  # the session's runtime directory, that says a page Home Assistant asked
  # for covers TV.
  places = {
    DASHBOARD_WORKSPACE = "1";
    BROWSE_WORKSPACE = "2";
    TV_WORKSPACE = "3";
    DASHBOARD_APP_ID = "firefox";
    BROWSE_APP_ID = "wallboard-browse";
    KODI_APP_ID = "Kodi";
    KODI_UNIT = "wallboard-kodi.service";
    TV_COVERED = "wallboard-tv-covered";
    # What the Bar shows, kept in the same directory by the commands that
    # change it: the page Browser address asked for, empty for the
    # dashboard; whether the keyboard is up, ON or OFF; anything but empty
    # while TV is starting; and Appearance, Light or Dark. Each is rewritten
    # in place and never removed, because the Bar watches it and a watch
    # needs a file to hold.
    PAGE_ADDRESS = "wallboard-address";
    KEYBOARD_UP = "wallboard-keyboard-up";
    TV_BUSY = "wallboard-tv-busy";
    LIGHT_OR_DARK = "wallboard-light-or-dark";
    # Sound, Room Speaker or Wallboard Speakers, which the Bar watches
    # too, and the PipeWire sink each one is.
    SOUND = "wallboard-sound";
    ROOM_SPEAKER_SINK = "wallboard-room-speaker";
    WALLBOARD_SPEAKERS_SINK = "wallboard-speakers";
  };

  # Music Assistant, which plays the Room Speaker. The Wallboard connects out
  # to it, so nothing on the Wallboard listens (spike #196).
  musicAssistant = "ws://192.168.10.10:8927/sendspin";

  # The USB DAC the Wallboard Speakers are wired to, as PipeWire names it.
  usbDac = "alsa_output.usb-I_want_it._USB_Composite_Device_GL326-20260525-00.analog-stereo";

  # How long the Room Speaker takes to play what it is sent, measured by eye
  # in spike #196. Kodi's audio offset, which Riar owns in the kitchen's Room
  # Overlay (config/rooms/kitchen/room.yaml), delays the picture by this
  # much; the Wallboard Speakers are delayed by the same, so one offset is
  # right for either Sound. Change both together.
  soundDelay = 1.2;

  # How long Kodi has to finish quitting, by itself or when stopped, before
  # it is killed (kodi.sh says why).
  quitGrace = 10;

  browser = pkgs.writeShellApplication {
    name = "wallboard-browser";
    runtimeInputs = [ page config.programs.firefox.package pkgs.coreutils ];
    text = builtins.readFile ./browser.sh;
  };
  sway = config.programs.sway.package;

  screen = pkgs.writeShellApplication {
    name = "wallboard-screen";
    runtimeInputs = [ sway pkgs.jq ];
    text = builtins.readFile ./screen.sh;
  };
  touchWatcher = pkgs.writeShellApplication {
    name = "wallboard-touch";
    runtimeInputs = [ sway screen pkgs.libinput pkgs.coreutils ];
    text = builtins.readFile ./touch.sh;
  };
  page = pkgs.writeShellApplication {
    name = "wallboard-page";
    runtimeInputs = [ sway showing config.programs.firefox.package pkgs.procps pkgs.coreutils pkgs.gnused pkgs.jq pkgs.systemd ];
    runtimeEnv = places;
    text = builtins.readFile ./page.sh;
  };
  browse = pkgs.writeShellApplication {
    name = "wallboard-browse";
    runtimeInputs = [ sway config.programs.firefox.package pkgs.coreutils pkgs.jq ];
    runtimeEnv = places;
    text = builtins.readFile ./browse.sh;
  };
  keyboard = pkgs.writeShellApplication {
    name = "wallboard-keyboard";
    runtimeInputs = [ pkgs.procps pkgs.coreutils ];
    runtimeEnv = { inherit (places) KEYBOARD_UP; };
    text = builtins.readFile ./keyboard.sh;
  };
  appearance = pkgs.writeShellApplication {
    name = "wallboard-appearance";
    runtimeInputs = [ pkgs.dconf pkgs.coreutils ];
    runtimeEnv = { inherit (places) LIGHT_OR_DARK; };
    text = builtins.readFile ./appearance.sh;
  };
  showing = pkgs.writeShellApplication {
    name = "wallboard-showing";
    runtimeInputs = [ sway pkgs.jq pkgs.systemd ];
    runtimeEnv = places;
    text = builtins.readFile ./showing.sh;
  };

  # Kodi 21, the theater's major version, with the add-ons the theater's
  # Profile pins: both inputstreams, and NextPVR, which nixpkgs lacks.
  # They sit in the Nix store, where Kodi finds them disabled until they
  # are enabled.
  kodi = pkgs.kodi-wayland.withPackages (addons: [
    addons.inputstream-adaptive
    addons.inputstream-ffmpegdirect
    (addons.callPackage ./nextpvr.nix { })
  ]);

  # Kodi, killed if it has not finished quitting QUIT_GRACE seconds after
  # it began (kodi.sh says why).
  kodiLauncher = pkgs.writeShellApplication {
    name = "wallboard-kodi";
    runtimeInputs = [ kodi sound pkgs.coreutils pkgs.gnugrep pkgs.systemd ];
    runtimeEnv = { inherit (places) KODI_UNIT; QUIT_GRACE = toString quitGrace; };
    text = builtins.readFile ./kodi.sh;
  };

  windowed = pkgs.writeShellApplication {
    name = "wallboard-windowed";
    runtimeInputs = [ sway pkgs.jq ];
    runtimeEnv = places;
    text = builtins.readFile ./windowed.sh;
  };
  fallback = pkgs.writeShellApplication {
    name = "wallboard-fallback";
    runtimeInputs = [ screen page showing pkgs.iproute2 pkgs.coreutils ];
    text = builtins.readFile ./fallback.sh;
  };

  sound = pkgs.writeShellApplication {
    name = "wallboard-sound";
    runtimeInputs = [ pkgs.pipewire pkgs.coreutils ];
    runtimeEnv = { inherit (places) SOUND ROOM_SPEAKER_SINK WALLBOARD_SPEAKERS_SINK; USB_DAC = usbDac; };
    text = builtins.readFile ./sound.sh;
  };

  # Sends what the Room Speaker's sink plays to Music Assistant.
  sendspin = pkgs.callPackage ./sendspin.nix { };

  restart = pkgs.writeShellApplication {
    name = "wallboard-restart";
    runtimeInputs = [ sway pkgs.systemd ];
    runtimeEnv = { inherit (places) KODI_UNIT; };
    text = builtins.readFile ./restart.sh;
  };

  # The Bar along the bottom: Home, Browse, Keyboard, TV, and More, which
  # opens the Drawer (bar.qml).
  bar = pkgs.replaceVars ./bar.qml {
    inherit (places) DASHBOARD_WORKSPACE BROWSE_WORKSPACE PAGE_ADDRESS KEYBOARD_UP TV_BUSY LIGHT_OR_DARK SOUND;
    PAGE = "${page}/bin/wallboard-page";
    KEYBOARD = "${keyboard}/bin/wallboard-keyboard";
    SHOWING = "${showing}/bin/wallboard-showing";
    RESTART = "${restart}/bin/wallboard-restart";
    SOUND_COMMAND = "${sound}/bin/wallboard-sound";
  };

  agent = pkgs.callPackage ./lnxlink.nix { };
  # LNXlink names a module after its file, and Home Assistant's topics after
  # the module, so the file keeps its own name in a directory of its own.
  agentModule = pkgs.writeTextDir "wallboard.py" (builtins.readFile ./wallboard.py);
  # Every key LNXlink's own template has, so it finds nothing to add and
  # never tries to write this file back. The login comes from the
  # environment: LNXLINK_MQTT_* in the document Riar delivers.
  agentConfig = pkgs.writeText "lnxlink.yaml" (builtins.toJSON {
    mqtt = {
      transport = "mqtt";
      prefix = "lnxlink";
      clientId = "wallboard-kitchen";
      server = "";
      port = 1883;
      auth = {
        user = "";
        pass = "";
        tls = false;
        tls_allow_insecure = false;
        keyfile = "";
        certfile = "";
        ca_certs = "";
      };
      discovery = { enabled = true; prefix = "homeassistant"; };
      lwt = { enabled = true; qos = 1; };
      clear_on_off = true;
      homeassistant = {
        url = "";
        token = "";
        timeout = 20;
        verify_ssl = true;
        subscribe_commands = true;
      };
    };
    update_interval = 5;
    update_on_change = false;
    modules = [ "brightness" ];
    custom_modules = [ "${agentModule}/wallboard.py" ];
    exclude = [ ];
    settings.brightness.autodiscovery = false;
  });

  # Sway hands its socket to the user's systemd and starts the session's
  # units, restarting any a previous session left behind.
  swayConfig = pkgs.writeText "wallboard-sway-config" ''
    output * bg #000000 solid_color
    # The screen's one mode at this size. Kodi cannot change the refresh
    # rate while it shares the session with the browser.
    output HDMI-A-1 mode 2560x1440@59.951Hz
    default_border none
    # Kodi's workspace, wherever it was started from (wallboard-showing).
    # Kodi names its window after it appears, so assign would miss it; a
    # rule runs again when the name arrives.
    for_window [app_id="${places.KODI_APP_ID}"] move container to workspace ${places.TV_WORKSPACE}
    # The dashboard browser's, likewise. Started again while TV is in front,
    # it would otherwise open beside Kodi and split the screen.
    for_window [app_id="${places.DASHBOARD_APP_ID}"] move container to workspace ${places.DASHBOARD_WORKSPACE}
    # Browse's, likewise, so the one waiting stays out of sight.
    for_window [app_id="${places.BROWSE_APP_ID}"] move container to workspace ${places.BROWSE_WORKSPACE}
    seat * hide_cursor 3000
    # The session's units get sway's environment, the desktop portal among
    # them: with XDG_CURRENT_DESKTOP, which NixOS's sway sets to sway, the
    # portal uses sway's portals, not a fallback.
    # The session starts Dark, whatever was set before. The dashboard
    # browser starts after, so the portal it asks for has that environment.
    exec sh -c 'systemctl --user import-environment SWAYSOCK WAYLAND_DISPLAY XDG_CURRENT_DESKTOP && ${appearance}/bin/wallboard-appearance dark; systemctl --user restart wallboard-session.target; exec ${browser}/bin/wallboard-browser'
  '';

  # A unit of the session: started with it, stopped with it, and brought
  # back if it exits, because nobody in the kitchen can.
  sessionUnit = description: execStart: {
    inherit description;
    wantedBy = [ "wallboard-session.target" ];
    partOf = [ "wallboard-session.target" ];
    serviceConfig = {
      ExecStart = execStart;
      Restart = "always";
      RestartSec = 10;
    };
  };
in
{
  imports = [
    ./hardware.nix
    ./disk.nix
  ];

  networking.hostName = "wallboard-kitchen";
  # Wired, with the address the router reserves for it. Wi-Fi and Bluetooth
  # stay off.
  # Kodi's own timezone setting takes the same zone, from the Profile.
  time.timeZone = "America/Los_Angeles";

  # Home Assistant's Kodi integration, and through it the Remote's keys, reach
  # Kodi's web server, which the Profile turns on. Kodi listens only while it
  # runs.
  networking.firewall.allowedTCPPorts = [ 8080 ];

  # What Riar needs to manage Kodi's userdata (ADR 0027): sqlite3 for the
  # add-on database, and Kodi's own list of the add-ons it ships with, at an
  # address that does not move when Kodi's build does.
  environment.systemPackages = [ pkgs.sqlite ];
  environment.etc."kodi/addon-manifest.xml".source =
    "${kodi}/share/kodi/system/addon-manifest.xml";

  boot.loader.systemd-boot = {
    enable = true;
    # Each generation's kernel lands on the 1 GB boot partition.
    configurationLimit = 10;
  };
  boot.loader.efi.canTouchEfiVariables = true;

  users.mutableUsers = false;
  users.users.root.openssh.authorizedKeys.keys = [ administrator ];
  # Owns the session, the browser and Kodi. Riar connects as this
  # user (ADR 0027). It has no password: the session starts without one.
  users.users.wallboard = {
    isNormalUser = true;
    uid = 1000;
    # input: the touch watcher reads the overlay. i2c: the agent sets the
    # screen's brightness over DDC/CI.
    extraGroups = [ "video" "input" "i2c" ];
    openssh.authorizedKeys.keys = [ administrator ];
  };
  systemd.tmpfiles.rules = [
    "d /var/lib/wallboard 0750 wallboard users -"
    # Kodi's userdata, at the theater's address (KODI_DATA, below).
    "d /storage 0755 wallboard users -"
  ];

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
  #
  # Ending the session ends everything it started. Otherwise a restarted
  # session leaves the old browser loop running, and each launch of it opens
  # another window over the dashboard. logind reads this only as it starts.
  services.logind.settings.Login.KillUserProcesses = true;
  # NixOS leaves a display manager running across a rebuild, to spare a
  # desktop. Here the session is the appliance: its unit names the sway
  # config, and through it the browser launcher, so a rebuild that changes
  # either restarts the session and nothing else does.
  systemd.services.greetd.restartIfChanged = lib.mkForce true;
  # The dashboard is the first thing the browser loads. Opened before the
  # network is up, Home Assistant's page waits a minute before trying again.
  systemd.services.greetd.wants = [ "network-online.target" ];
  systemd.services.greetd.after = [ "network-online.target" ];
  # The session's units are the session's too.
  systemd.services.greetd.restartTriggers = map (name: config.systemd.user.units.${name}.unit) [
    "wallboard-session.target"
    "wallboard-agent.service"
    "wallboard-touch.service"
    "wallboard-fallback.service"
    "wallboard-bar.service"
    "wallboard-keyboard.service"
    "wallboard-windowed.service"
    "wallboard-browse.service"
    "wallboard-room-speaker.service"
    places.KODI_UNIT
  ];
  services.greetd = {
    enable = true;
    settings.default_session = {
      command = "${config.programs.sway.package}/bin/sway --config ${swayConfig}";
      user = "wallboard";
    };
  };

  hardware.i2c.enable = true;

  systemd.user.targets.wallboard-session = {
    description = "The Wallboard's session";
    bindsTo = [ "graphical-session.target" ];
    wants = [ "graphical-session-pre.target" ];
    after = [ "graphical-session-pre.target" ];
  };
  systemd.user.services.wallboard-agent =
    lib.recursiveUpdate
      (sessionUnit "The agent Home Assistant controls the Wallboard through"
        "${agent}/bin/lnxlink --config ${agentConfig} --ignore-systemd --log-directory %S/wallboard-agent --registry-path %S/wallboard-agent/registry.json")
      {
        path = [ screen page keyboard showing appearance sound restart pkgs.systemd ];
        serviceConfig = {
          # The MQTT login, and the dashboard's address.
          EnvironmentFile = "/var/lib/wallboard/wallboard.env";
          StateDirectory = "wallboard-agent";
        };
      };
  systemd.user.services.wallboard-touch =
    sessionUnit "A touch wakes the Wallboard's screen" "${touchWatcher}/bin/wallboard-touch";
  systemd.user.services.wallboard-fallback =
    lib.recursiveUpdate
      (sessionUnit "The Wallboard's rule while the agent is disconnected" "${fallback}/bin/wallboard-fallback")
      # For the broker's port. It works without the document, on the default.
      { serviceConfig.EnvironmentFile = "-/var/lib/wallboard/wallboard.env"; };
  # The Bar's icons.
  fonts.packages = [ pkgs.material-design-icons ];
  systemd.user.services.wallboard-bar =
    lib.recursiveUpdate
      (sessionUnit "The Wallboard's bar" "${pkgs.quickshell}/bin/quickshell --path ${bar}")
      # Its files exist before it watches them (places).
      { serviceConfig.ExecStartPre = "${pkgs.coreutils}/bin/touch %t/${places.PAGE_ADDRESS} %t/${places.KEYBOARD_UP} %t/${places.TV_BUSY} %t/${places.LIGHT_OR_DARK} %t/${places.SOUND}"; };
  systemd.user.services.wallboard-keyboard =
    lib.recursiveUpdate
      (sessionUnit "The Wallboard's on-screen keyboard" "${pkgs.wvkbd}/bin/wvkbd-mobintl -L 380 --hidden")
      # It starts hidden, so whatever was recorded as shown no longer is.
      { serviceConfig.ExecStartPre = "${pkgs.bash}/bin/sh -c 'echo OFF >%t/${places.KEYBOARD_UP}'"; };
  systemd.user.services.wallboard-windowed =
    sessionUnit "Keeps the Wallboard's windows out of full screen" "${windowed}/bin/wallboard-windowed";
  # Each Browse runs once; Home restarts it, and the next starts at once.
  # Home can come many times a minute, so systemd never gives up on it.
  systemd.user.services.wallboard-browse =
    lib.recursiveUpdate
      (sessionUnit "Browse, waiting out of sight" "${browse}/bin/wallboard-browse")
      {
        serviceConfig.RestartSec = 1;
        unitConfig.StartLimitIntervalSec = 0;
      };

  # Kodi runs only while asked for: entering TV starts it, leaving quits it,
  # so nothing holds a tuner or the GPU behind the dashboard. It can run
  # behind the browser, as a Riar Run starts it (ADR 0027).
  systemd.user.services.wallboard-kodi = {
    description = "Kodi, while the Wallboard is a television";
    partOf = [ "wallboard-session.target" ];
    environment = {
      # Kodi's userdata at /storage/.kodi, the theater's address, so Riar
      # reaches the same paths on both Devices (ADR 0027).
      KODI_DATA = "/storage/.kodi";
    };
    serviceConfig = {
      ExecStart = "${kodiLauncher}/bin/wallboard-kodi";
      # Kodi's own Exit, and a stop, both come back to the browser, and
      # give the browser back its own sound (wallboard-sound).
      ExecStopPost = [
        "-${showing}/bin/wallboard-showing browser"
        "-${sound}/bin/wallboard-sound release"
      ];
      # SIGTERM is a clean exit that saves Kodi's settings. A stop is given
      # the same grace as a quit, for the same hang (kodi.sh). Kodi's
      # launcher script reports the signal as its own exit status.
      TimeoutStopSec = quitGrace;
      SuccessExitStatus = 143;
    };
  };

  # TV sound goes to the USB speakers, which PipeWire already prefers over
  # the screen's HDMI audio. WirePlumber starts a new output at 0.4, which
  # its cube-law curve makes a quiet -24 dB on the DAC itself; the speakers
  # have their own volume, so the Wallboard sends them full scale.
  services.pipewire.wireplumber.extraConfig.wallboard-volume = {
    "wireplumber.settings"."device.routes.default-sink-volume" = 1.0;
  };

  # The two Sounds, each a sink Kodi can play to (wallboard-sound).
  #
  # The Room Speaker's is a null sink: it plays nowhere, and the service below
  # sends what reaches it to Music Assistant, which plays it on the Room
  # Speaker. The Wallboard Speakers' passes to the USB DAC, delayed by as
  # long as the Room Speaker takes, so Kodi's one offset suits both.
  #
  # PipeWire reads this only as it starts. A switch does not restart it, so a
  # change here waits for the next reboot.
  services.pipewire.extraConfig.pipewire.wallboard-sound = {
    "context.objects" = [{
      factory = "adapter";
      args = {
        "factory.name" = "support.null-audio-sink";
        "node.name" = places.ROOM_SPEAKER_SINK;
        "node.description" = "Room Speaker";
        "media.class" = "Audio/Sink";
        "audio.position" = [ "FL" "FR" ];
        "audio.rate" = 48000;
      };
    }];
    "context.modules" = [{
      name = "libpipewire-module-loopback";
      args = {
        "node.description" = "Wallboard Speakers";
        "target.delay.sec" = soundDelay;
        "capture.props" = {
          "node.name" = places.WALLBOARD_SPEAKERS_SINK;
          "media.class" = "Audio/Sink";
          "audio.position" = [ "FL" "FR" ];
        };
        "playback.props" = {
          "node.name" = "${places.WALLBOARD_SPEAKERS_SINK}-out";
          "target.object" = usbDac;
          "node.passive" = true;
          "audio.position" = [ "FL" "FR" ];
        };
      };
    }];
  };

  # Sends the Room Speaker's sink to Music Assistant as Wallboard TV. Music
  # Assistant starts the Room Speaker when sound arrives, and a silent sink
  # sends nothing, so this runs for the whole session. Its first connection
  # asks for a pairing code, printed only in this unit's log, and the pairing
  # is kept in ~/.config/sendspin (docs/home-assistant/wallboard.md).
  #
  # FLAC at 48 kHz: the Room Speaker takes FLAC or PCM, not Opus. The ALSA
  # device `pipewire` captures what PipeWire is told to: the sink's monitor.
  systemd.user.services.wallboard-room-speaker =
    lib.recursiveUpdate
      (sessionUnit "TV sound for the Room Speaker, sent to Music Assistant"
        "${sendspin}/bin/sendspin source --url ${musicAssistant} --name \"Wallboard TV\" --input linein --audio-device pipewire --codec flac --sample-rate 48000 --channels 2")
      {
        environment = {
          PIPEWIRE_NODE = places.ROOM_SPEAKER_SINK;
          PIPEWIRE_PROPS = "{ stream.capture.sink = true }";
        };
      };

  # Kodi's power menu offers what logind lets this user do. The Wallboard is
  # never shut down from its screen, so only Exit is left.
  #
  # Home Assistant's Reboot and Power off buttons, for maintenance, start the
  # two units below instead. The agent and Kodi run as the same user, so
  # polkit cannot give the agent logind's power actions without putting them
  # in Kodi's menu. This user may start those two units and nothing else.
  security.polkit.extraConfig = ''
    polkit.addRule(function (action, subject) {
      if (subject.user == "wallboard" &&
          /^org\.freedesktop\.login1\.(power-off|reboot|halt|suspend|hibernate)/.test(action.id)) {
        return polkit.Result.NO;
      }
      if (subject.user == "wallboard" &&
          action.id == "org.freedesktop.systemd1.manage-units" &&
          action.lookup("verb") == "start" &&
          ["wallboard-reboot.service", "wallboard-poweroff.service"].indexOf(action.lookup("unit")) >= 0) {
        return polkit.Result.YES;
      }
    });
  '';
  systemd.services.wallboard-reboot = {
    description = "Reboot the Wallboard, for Home Assistant";
    serviceConfig.ExecStart = "${pkgs.systemd}/bin/systemctl reboot";
  };
  # Bringing it back is a press of the SER5's power button.
  systemd.services.wallboard-poweroff = {
    description = "Power the Wallboard off, for Home Assistant";
    serviceConfig.ExecStart = "${pkgs.systemd}/bin/systemctl poweroff";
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
    # Links, popups and wallboard-page's remote commands all open in the
    # current tab, so the dashboard browser keeps one window and one tab,
    # and Home has nothing open to leave behind. They are defaults, not
    # locked, so Browse can put Firefox's own back (browse.sh).
    preferencesStatus = "default";
    preferences."browser.link.open_newwindow" = 1;
    preferences."browser.link.open_newwindow.restriction" = 0;
    preferences."browser.link.open_newwindow.override.external" = 1;
  };

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  system.stateVersion = "26.11";
}
