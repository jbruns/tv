"""A Device whose operating system is declared somewhere else.

The Wallboard runs NixOS, which owns the machine: who may log in, the
timezone, `sshd`, and Kodi's binary add-ons (ADR 0027). Its Profile states
each of those as `~`, and Riar then asks nothing about them and writes
nothing there. Omitting one is still an error, because a key somebody forgot
must not read as a key nobody needs.
"""

from __future__ import annotations

import shlex
from collections.abc import Callable
from pathlib import Path

import pytest

from .conftest import ADMINISTRATOR_ENTRY, FakeDevice, document_block, write_document

# What the Wallboard's `/etc/os-release` says, abridged.
NIXOS_RELEASE = """\
ANSI_COLOR="0;38;2;126;186;228"
BUILD_ID="26.11.20261202.ddb397f"
ID=nixos
NAME=NixOS
PRETTY_NAME="NixOS 26.11 (Zokor)"
VERSION="26.11 (Zokor)"
VERSION_ID="26.11"
"""

PROFILE_NAME = "beelink-ser5/nixos-26.11"

PLATFORM = """\
platform:
  id: nixos
  version: "26.11"
  device: ~
  release_contains: ~
  sound_card: ~
"""

ADDRESSES = """\
addresses:
  timezone_cache: ~
  sshd_conf: ~
  addons: ~
  addon_database: ~
  addon_manifest: ~
"""

DASHBOARD = "https://home.example/kitchen-wallboard/0?kiosk"


def write_nixos_profile(
    device: FakeDevice,
    platform: str = PLATFORM,
    addresses: str = ADDRESSES,
    authorized_keys: str = "authorized_keys: ~\n",
    smart_playlists: str = "smart_playlists: ~\n",
    addons: str = "channels: {}\naddons: []\n",
) -> Path:
    """The Wallboard's Profile and Room Overlay, and the document it declares.

    Returns where the Device holds that document.
    """

    held = device.root / "var" / "lib" / "wallboard" / "wallboard.env"
    directory = device.config_root / "shared" / PROFILE_NAME
    directory.mkdir(parents=True)
    (directory / "profile.yaml").write_text(
        f"profile: {PROFILE_NAME}\n"
        + platform
        + "constants: {}\n"
        + addresses
        + "transport:\n  user: wallboard\n  port: 22\n"
        + f"  identity: {device.identity}\n"
        + authorized_keys,
        encoding="utf-8",
    )
    (directory / "playlists.yaml").write_text(smart_playlists, encoding="utf-8")
    (directory / "shortcuts.yaml").write_text("shortcut_nodes: []\n", encoding="utf-8")
    (directory / "documents.yaml").write_text("documents: []\n", encoding="utf-8")
    (directory / "addons.yaml").write_text(addons, encoding="utf-8")
    (directory / "settings.yaml").write_text(
        "settings_documents:\n"
        + document_block(
            held,
            "shell_vars",
            "      - setting: WALLBOARD_DASHBOARD_URL\n"
            "        from_env: WALLBOARD_DASHBOARD_URL\n",
        ),
        encoding="utf-8",
    )
    room = device.config_root / "rooms" / "kitchen"
    room.mkdir(parents=True)
    (room / "room.yaml").write_text(
        f"room: kitchen\nhostname: wallboard-kitchen\nprofile: {PROFILE_NAME}\n"
        "settings_documents: []\n",
        encoding="utf-8",
    )
    device.write_env(f"WALLBOARD_DASHBOARD_URL='{DASHBOARD}'\n")
    return held


@pytest.fixture
def wallboard(device: FakeDevice, monkeypatch: pytest.MonkeyPatch) -> FakeDevice:
    """The fake Device, saying what the Wallboard says about itself.

    It holds none of CoreELEC's files, so a Guard that still asked about one
    would refuse here.
    """

    monkeypatch.setenv("FAKE_DEVICE_HOSTNAME", "wallboard-kitchen")
    write_document(device.os_release, NIXOS_RELEASE)
    device.release.unlink()
    device.sound_cards.unlink()
    device.authorized_keys.unlink()
    device.addon_manifest.unlink()
    return device


def test_a_nixos_device_converges_its_document_and_nothing_else(
    wallboard: FakeDevice,
    reconcile: Callable[..., int],
    capsys: pytest.CaptureFixture[str],
) -> None:
    held = write_nixos_profile(wallboard)

    assert reconcile("apply", "--room", "kitchen") == 0

    out = capsys.readouterr().out
    assert "verification: converged" in out
    assert held.read_text(encoding="utf-8") == (
        f"WALLBOARD_DASHBOARD_URL='{DASHBOARD}'\n"
    )
    # A Named Value is named, never printed.
    assert DASHBOARD not in out
    assert "named by WALLBOARD_DASHBOARD_URL" in out
    # No service reads the document while it runs, so nothing was stopped.
    assert wallboard.effects == []
    # Who may log in is the operating system's, so Riar wrote nothing there.
    assert not wallboard.authorized_keys.exists()

    assert reconcile("plan", "--room", "kitchen") == 0
    assert "plan: no changes" in capsys.readouterr().out


def test_the_guard_refuses_a_coreelec_device_for_a_nixos_profile(
    device: FakeDevice,
    reconcile: Callable[..., int],
    capsys: pytest.CaptureFixture[str],
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    """The Ugoos answering to the Wallboard's name is still not the Wallboard."""

    monkeypatch.setenv("FAKE_DEVICE_HOSTNAME", "wallboard-kitchen")
    held = write_nixos_profile(device)

    assert reconcile("apply", "--room", "kitchen") == 1

    err = capsys.readouterr().err
    assert "ID=coreelec" in err
    assert "nixos" in err
    assert not held.exists()


def test_the_guard_refuses_a_nixos_device_for_the_coreelec_profile(
    wallboard: FakeDevice,
    reconcile: Callable[..., int],
    capsys: pytest.CaptureFixture[str],
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("FAKE_DEVICE_HOSTNAME", "ugoos-theater")

    assert reconcile("plan", "--room", "theater") == 1

    err = capsys.readouterr().err
    assert "ID=nixos" in err
    assert "coreelec" in err
    assert wallboard.effects == []


@pytest.mark.parametrize("key", ["device", "release_contains", "sound_card"])
def test_a_platform_key_left_out_is_still_an_error(
    wallboard: FakeDevice,
    reconcile: Callable[..., int],
    capsys: pytest.CaptureFixture[str],
    key: str,
) -> None:
    """`~` says the platform has none. Silence says nothing."""

    write_nixos_profile(
        wallboard,
        platform="".join(
            line for line in PLATFORM.splitlines(keepends=True) if key not in line
        ),
    )

    assert reconcile("plan", "--room", "kitchen") == 1

    assert f"missing key in platform: {key}" in capsys.readouterr().err


def test_an_address_left_out_is_still_an_error(
    wallboard: FakeDevice,
    reconcile: Callable[..., int],
    capsys: pytest.CaptureFixture[str],
) -> None:
    write_nixos_profile(
        wallboard,
        addresses=ADDRESSES.replace("  sshd_conf: ~\n", ""),
    )

    assert reconcile("plan", "--room", "kitchen") == 1

    assert "missing key in addresses: sshd_conf" in capsys.readouterr().err


def test_authorized_keys_left_out_is_still_an_error(
    wallboard: FakeDevice,
    reconcile: Callable[..., int],
    capsys: pytest.CaptureFixture[str],
) -> None:
    write_nixos_profile(wallboard, authorized_keys="")

    assert reconcile("plan", "--room", "kitchen") == 1

    assert "missing key in the Profile: authorized_keys" in capsys.readouterr().err


def test_some_of_the_add_on_addresses_load_with_no_add_ons_pinned(
    wallboard: FakeDevice,
    reconcile: Callable[..., int],
) -> None:
    """Without Kodi's manifest there is no stray check, and nothing else needs it."""

    write_nixos_profile(
        wallboard,
        addresses=ADDRESSES.replace("  addons: ~\n", f"  addons: {wallboard.addons}\n"),
    )

    assert reconcile("plan", "--room", "kitchen") == 0


PINNED = (
    "channels: {}\n"
    "addons:\n"
    "  - id: script.module.six\n"
    '    version: "1.16.0+matrix.1"\n'
    "    url: https://mirrors.kodi.tv/six.zip\n"
    f'    sha256: "{"0" * 64}"\n'
    "    role: dependency\n"
    "    channel: ~\n"
    "    notes: ~\n"
)


@pytest.mark.parametrize("missing", ["addons", "addon_database"])
def test_a_lock_that_pins_add_ons_needs_where_they_go_and_what_enables_them(
    wallboard: FakeDevice,
    reconcile: Callable[..., int],
    capsys: pytest.CaptureFixture[str],
    missing: str,
) -> None:
    stated = {"addons": wallboard.addons, "addon_database": wallboard.addon_database}
    del stated[missing]
    addresses = ADDRESSES
    for key, path in stated.items():
        addresses = addresses.replace(f"  {key}: ~\n", f"  {key}: {path}\n")
    write_nixos_profile(wallboard, addresses=addresses, addons=PINNED)

    assert reconcile("plan", "--room", "kitchen") == 1

    assert f"states the {missing} address as ~" in capsys.readouterr().err


def test_sshd_conf_without_declared_keys_loads(
    wallboard: FakeDevice,
    reconcile: Callable[..., int],
) -> None:
    """Nothing restarts `sshd` unless a document at that address changes."""

    write_nixos_profile(
        wallboard,
        addresses=ADDRESSES.replace(
            "  sshd_conf: ~\n", "  sshd_conf: /etc/ssh/sshd.conf\n"
        ),
    )

    assert reconcile("plan", "--room", "kitchen") == 0


def test_first_contact_is_refused_where_the_operating_system_states_the_keys(
    wallboard: FakeDevice,
    reconcile: Callable[..., int],
    capsys: pytest.CaptureFixture[str],
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    write_nixos_profile(wallboard)
    log = wallboard.root / "ssh.log"
    monkeypatch.setenv("FAKE_DEVICE_SSH_LOG", str(log))

    assert reconcile("bootstrap", "--room", "kitchen") == 1

    assert "no First Contact to make" in capsys.readouterr().err
    assert not log.exists()
    assert not wallboard.authorized_keys.exists()


def test_an_empty_list_of_smart_playlists_is_still_an_error(
    wallboard: FakeDevice,
    reconcile: Callable[..., int],
    capsys: pytest.CaptureFixture[str],
) -> None:
    """An empty list is what a block whose entries were lost looks like."""

    write_nixos_profile(
        wallboard,
        smart_playlists=(
            "smart_playlists:\n"
            "  directory: /storage/.kodi/userdata/playlists/video\n"
            "  kodi_directory: special://profile/playlists/video\n"
            "  playlists: []\n"
        ),
    )

    assert reconcile("plan", "--room", "kitchen") == 1

    assert "smart_playlists declares no playlists" in capsys.readouterr().err


def test_the_coreelec_profile_still_holds_its_administrator_key(
    device: FakeDevice,
    reconcile: Callable[..., int],
) -> None:
    """Stating none is per Profile: the theater's keys are untouched."""

    device.authorized_keys.write_text("", encoding="utf-8")

    assert reconcile("apply", "--room", "theater") == 0

    assert ADMINISTRATOR_ENTRY in device.authorized_keys.read_text(encoding="utf-8")


def test_a_key_left_blank_is_an_error_naming_it(
    wallboard: FakeDevice,
    reconcile: Callable[..., int],
    capsys: pytest.CaptureFixture[str],
) -> None:
    """YAML reads a blank value as `~`. Here only `~` says none.

    A value deleted with its key left behind is a slip, and reading it as
    "this platform has none" would quietly drop the Guard it held.
    """

    write_nixos_profile(
        wallboard, platform=PLATFORM.replace("  sound_card: ~\n", "  sound_card:\n")
    )

    assert reconcile("plan", "--room", "kitchen") == 1

    err = capsys.readouterr().err
    assert "sound_card" in err
    assert "state ~" in err


def test_a_blank_timezone_cache_on_the_theater_is_an_error(
    device: FakeDevice,
    reconcile: Callable[..., int],
    capsys: pytest.CaptureFixture[str],
) -> None:
    """Read as none, the timezone would be written with no unit to apply it.

    The document would converge and Verification pass while the Device kept
    yesterday's zone, the failure ADR 0013 exists to prevent.
    """

    device.write_profile(
        device.profile_body().replace(
            "timezone_cache: /storage/.cache/timezone", "timezone_cache:"
        )
    )

    assert reconcile("plan", "--room", "theater") == 1

    assert "timezone_cache" in capsys.readouterr().err


SHIPPED = Path(__file__).resolve().parents[2] / "config"

# The agent's login, as `.env` holds it. The agent reads these names from the
# environment its unit loads from the document (LNXlink's own variables).
MQTT_LOGIN = {
    "WALLBOARD_MQTT_SERVER": ("LNXLINK_MQTT_SERVER", "broker.home.example"),
    "WALLBOARD_MQTT_PORT": ("LNXLINK_MQTT_PORT", "1883"),
    "WALLBOARD_MQTT_USER": ("LNXLINK_MQTT_USER", "wallboard-kitchen"),
    "WALLBOARD_MQTT_PASSWORD": ("LNXLINK_MQTT_PASS", "s3cret-not-printed"),
}


def test_the_shipped_profile_delivers_the_agents_login(
    wallboard: FakeDevice,
    reconcile: Callable[..., int],
    capsys: pytest.CaptureFixture[str],
) -> None:
    """The committed Wallboard Profile and kitchen Room, applied as they are.

    Only the document's address moves, under the fake Device's root.
    """

    held = wallboard.root / "var" / "lib" / "wallboard" / "wallboard.env"
    profile = wallboard.config_root / "shared" / PROFILE_NAME
    profile.mkdir(parents=True)
    for source in (SHIPPED / "shared" / PROFILE_NAME).iterdir():
        text = source.read_text(encoding="utf-8")
        text = text.replace("/var/lib/wallboard/wallboard.env", str(held))
        text = text.replace("~/.ssh/coreelec_admin_ed25519", str(wallboard.identity))
        (profile / source.name).write_text(text, encoding="utf-8")
    room = wallboard.config_root / "rooms" / "kitchen"
    room.mkdir(parents=True)
    (room / "room.yaml").write_text(
        (SHIPPED / "rooms" / "kitchen" / "room.yaml").read_text(encoding="utf-8"),
        encoding="utf-8",
    )
    wallboard.write_env(
        f"WALLBOARD_DASHBOARD_URL='{DASHBOARD}'\n"
        + "".join(f"{name}='{value}'\n" for name, (_, value) in MQTT_LOGIN.items())
    )

    assert reconcile("apply", "--room", "kitchen") == 0

    # Each line read as one shell word, which undoes the renderer's quoting.
    delivered = dict(
        shlex.split(line)[0].split("=", 1)
        for line in held.read_text(encoding="utf-8").splitlines()
    )
    for variable, value in MQTT_LOGIN.values():
        assert delivered[variable] == value
    assert "s3cret-not-printed" not in capsys.readouterr().out


def test_the_env_example_names_the_agents_login() -> None:
    """Whoever fills `.env` from the example is asked for every value."""

    example = (SHIPPED.parent / ".env.example").read_text(encoding="utf-8")
    for name in MQTT_LOGIN:
        assert f"\n{name}=" in example
