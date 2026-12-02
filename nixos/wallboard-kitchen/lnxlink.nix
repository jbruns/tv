# LNXlink, the agent Home Assistant controls the Wallboard through (ADR 0028).
# nixpkgs has no package for it yet, so this one is pinned here by hash.
{ python3Packages, fetchPypi }:

python3Packages.buildPythonApplication rec {
  pname = "lnxlink";
  version = "2026.10.0";
  pyproject = true;

  src = fetchPypi {
    inherit pname version;
    hash = "sha256-ovR+ux83j2wmsPOaSo4vA4T33jHxz3P0fKaDQmA5608=";
  };

  build-system = [ python3Packages.setuptools ];
  dependencies = with python3Packages; [
    aiohttp
    beaupy
    distro
    inotify
    jeepney
    paho-mqtt
    psutil
    pyyaml
    requests
  ];

  pythonImportsCheck = [ "lnxlink" ];
}
