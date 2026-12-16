"""Kodi on the Wallboard, where NixOS runs it as the session user's unit.

The Profile names Kodi's unit, because only the Profile knows it: CoreELEC's
is the system's `kodi.service`, and the Wallboard's is `wallboard-kodi.service`,
which belongs to the `wallboard` user Riar connects as (ADR 0027). Kodi
there runs only while asked for, so a Run leaves it as it found it. Its binary
add-ons come with the operating system, and a Run only enables them.
"""

from __future__ import annotations

from collections.abc import Callable

import pytest

from .conftest import FakeDevice, document_block
from .test_nixos_device import write_nixos_profile

KODI_UNIT = "wallboard-kodi.service"

# One setting no fake Device holds, so the Run has a Change Kodi must be
# stopped for.
A_KODI_SETTING = '      - setting: videolibrary.showemptytvshows\n        value: "0"\n'

# An add-on NixOS puts in the Nix store, where Riar never writes.
SUPPLIED = """\
channels: {}
addons:
  - id: pvr.nextpvr
    version: ~
    url: ~
    sha256: ~
    role: chosen
    channel: ~
    notes: Built with Kodi by the Wallboard's NixOS declaration.
"""


def addresses(device: FakeDevice) -> str:
    """The Wallboard's addresses, with Kodi's userdata on the fake Device."""

    return (
        "addresses:\n"
        "  timezone_cache: ~\n"
        "  sshd_conf: ~\n"
        f"  addons: {device.addons}\n"
        f"  addon_database: {device.addon_database}\n"
        "  addon_manifest: ~\n"
        f"  kodi_unit: {KODI_UNIT}\n"
    )


@pytest.fixture
def kodi(wallboard: FakeDevice, monkeypatch: pytest.MonkeyPatch) -> FakeDevice:
    """The Wallboard, declaring one Kodi setting it does not yet hold."""

    monkeypatch.setenv("FAKE_DEVICE_KODI_UNIT", KODI_UNIT)
    write_nixos_profile(
        wallboard,
        addresses=addresses(wallboard),
        documents=document_block(wallboard.guisettings, "guisettings", A_KODI_SETTING),
    )
    return wallboard


def test_a_run_stops_and_starts_the_unit_the_profile_names_as_its_user(
    kodi: FakeDevice, reconcile: Callable[..., int]
) -> None:
    assert reconcile("apply", "--room", "kitchen") == 0

    assert kodi.systemctl_calls == [
        f"--user is-active --quiet {KODI_UNIT}",
        f"--user stop {KODI_UNIT}",
        f"--user start {KODI_UNIT}",
    ]


def test_a_run_that_found_kodi_stopped_leaves_it_stopped(
    kodi: FakeDevice,
    reconcile: Callable[..., int],
    monkeypatch: pytest.MonkeyPatch,
    capsys: pytest.CaptureFixture[str],
) -> None:
    monkeypatch.setenv("FAKE_DEVICE_KODI_STOPPED", "1")

    assert reconcile("apply", "--room", "kitchen") == 0

    assert kodi.effects == [
        f"--user stop {KODI_UNIT}",
        f"--user start {KODI_UNIT}",
        f"--user stop {KODI_UNIT}",
    ]
    assert f"stopping {KODI_UNIT} again, as the Run found it" in capsys.readouterr().out


def test_a_run_that_found_the_theaters_kodi_running_leaves_it_running(
    device: FakeDevice, reconcile: Callable[..., int]
) -> None:
    device.write_profile(device.profile_body() + A_KODI_SETTING)

    assert reconcile("apply", "--room", "theater") == 0

    assert device.effects == ["stop kodi.service", "start kodi.service"]


def test_survey_asks_after_the_unit_the_profile_names(
    kodi: FakeDevice,
    reconcile: Callable[..., int],
    capsys: pytest.CaptureFixture[str],
) -> None:
    assert reconcile("survey", "--room", "kitchen") == 1

    err = capsys.readouterr().err
    assert f"{KODI_UNIT} is active on wallboard-kitchen" in err
    assert f"`systemctl --user stop {KODI_UNIT}`" in err


def test_a_platform_supplied_addon_is_only_enabled(
    wallboard: FakeDevice,
    reconcile: Callable[..., int],
    capsys: pytest.CaptureFixture[str],
) -> None:
    write_nixos_profile(wallboard, addresses=addresses(wallboard), addons=SUPPLIED)
    wallboard.create_addon_database()

    assert reconcile("apply", "--room", "kitchen") == 0

    out = capsys.readouterr().out
    assert "enable pvr.nextpvr" in out
    assert "fetching" not in out
    assert not (wallboard.addons / "pvr.nextpvr").exists()
    assert wallboard.addon_row("pvr.nextpvr") == (1, 0, "")

    assert reconcile("plan", "--room", "kitchen") == 0
    assert "plan: no changes" in capsys.readouterr().out


def test_a_pin_with_a_version_and_no_artifact_is_an_error(
    wallboard: FakeDevice,
    reconcile: Callable[..., int],
    capsys: pytest.CaptureFixture[str],
) -> None:
    write_nixos_profile(
        wallboard,
        addresses=addresses(wallboard),
        addons=SUPPLIED.replace("version: ~", 'version: "21.3.2"'),
    )

    assert reconcile("plan", "--room", "kitchen") == 1

    assert (
        "pvr.nextpvr states some of version, url and sha256 and not all"
        in capsys.readouterr().err
    )


def test_a_profile_with_kodi_settings_and_no_kodi_unit_is_an_error(
    wallboard: FakeDevice,
    reconcile: Callable[..., int],
    capsys: pytest.CaptureFixture[str],
) -> None:
    write_nixos_profile(
        wallboard,
        addresses=addresses(wallboard).replace(KODI_UNIT, "~"),
        documents=document_block(wallboard.guisettings, "guisettings", A_KODI_SETTING),
    )

    assert reconcile("plan", "--room", "kitchen") == 1

    assert "states the kodi_unit address as ~" in capsys.readouterr().err
