"""A guisettings address below the root, not a `<setting>`.

`guisettings.xml` keeps more than `<setting id>` nodes. Kodi's default video
settings, its one audio offset among them, sit in `<defaultvideosettings>`,
an element of their own. A name with a slash addresses such an element by its
path below the root; setting ids use dots and never slashes.
"""

from __future__ import annotations

import xml.etree.ElementTree as ElementTree
from collections.abc import Callable

import pytest

from .conftest import FakeDevice, write_document

OFFSET = """\
- setting: defaultvideosettings/audiodelay
  value: "1.200000"
"""

ON_DEVICE = """\
<settings version="2">
    <defaultvideosettings>
        <interlacemethod>1</interlacemethod>
        <audiodelay>0.000000</audiodelay>
    </defaultvideosettings>
</settings>
"""


def element_text(device: FakeDevice, path: str) -> str | None:
    node = ElementTree.parse(device.guisettings).getroot().find(path)
    return None if node is None else node.text


def test_a_nested_element_converges_and_then_plans_clean(
    device: FakeDevice,
    reconcile: Callable[..., int],
    capsys: pytest.CaptureFixture[str],
) -> None:
    write_document(device.guisettings, ON_DEVICE)
    device.write_room_settings(OFFSET)

    assert reconcile("apply", "--room", "theater") == 0

    assert element_text(device, "defaultvideosettings/audiodelay") == "1.200000"
    assert element_text(device, "defaultvideosettings/interlacemethod") == "1"
    capsys.readouterr()

    assert reconcile("plan", "--room", "theater") == 0

    assert "no changes" in capsys.readouterr().out


def test_a_document_without_the_element_gains_it(
    device: FakeDevice,
    reconcile: Callable[..., int],
) -> None:
    write_document(device.guisettings, '<settings version="2" />\n')
    device.write_room_settings(OFFSET)

    assert reconcile("apply", "--room", "theater") == 0

    assert element_text(device, "defaultvideosettings/audiodelay") == "1.200000"
