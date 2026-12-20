# sendspin, which sends TV sound to Music Assistant for the Room Speaker
# (spike #196, docs/research/2026-12-17-tv-sound-through-the-satellite1.md).
#
# Its `source` command exists only on sendspin-cli's unreleased main, so a
# commit is pinned here by hash. That commit needs aiosendspin 12.0.0 and
# aiosendspin-mpris 3.0.0, newer than nixpkgs carries, so both are overridden
# too. When a sendspin release has `source`, nixpkgs' own package replaces
# all of this.
#
# nixpkgs' version-patch hook stops a build whose version already matches
# pyproject.toml, and has no opt-out; each override replaces it with nothing.
{ python3, fetchPypi, fetchFromGitHub }:

let
  noVersionPatch = "pyprojectVersionPatchPhase() { :; }";
  python = python3.override {
    self = python;
    packageOverrides = final: prev: {
      aiosendspin = prev.aiosendspin.overridePythonAttrs (old: rec {
        version = "12.0.0";
        src = fetchPypi {
          pname = "aiosendspin";
          inherit version;
          hash = "sha256-ypNjnGC6ZopL0t//vfQq6YLFfNp/oynB4UzQaMSGjdU=";
        };
        dependencies = (old.dependencies or [ ]) ++ [ final.cpace final.noiseprotocol final.cryptography ];
        doCheck = false;
        prePatch = noVersionPatch;
      });
      aiosendspin-mpris = prev.aiosendspin-mpris.overridePythonAttrs (old: rec {
        version = "3.0.0";
        src = fetchPypi {
          pname = "aiosendspin_mpris";
          inherit version;
          hash = "sha256-j2GloOrjEPKUGEfHGtWwT74Is3bfhnKcZtCyUTkLJvI=";
        };
        doCheck = false;
        prePatch = noVersionPatch;
      });
      sendspin = prev.sendspin.overridePythonAttrs (old: {
        version = "0.0.0";
        src = fetchFromGitHub {
          owner = "Sendspin";
          repo = "sendspin-python-cli";
          rev = "92a1d34a5c709c1ee12c9e56dd97035d368bdcf4";
          hash = "sha256-d8RsJ+4h74BXjmpsP/Mn8z7g2l3KgIBZ71PCx4NCTqA=";
        };
        doCheck = false;
        prePatch = noVersionPatch;
      });
    };
  };
in
python.pkgs.sendspin
