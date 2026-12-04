# Kodi's NextPVR client, the theater's live TV add-on. nixpkgs packages
# other PVR clients but not this one, so it is built here the way nixpkgs
# builds pvr-hts. 21.3.2 is the last Omega release, Kodi 21's line.
{
  lib,
  rel,
  buildKodiBinaryAddon,
  fetchFromGitHub,
  pkg-config,
  tinyxml-2,
}:

buildKodiBinaryAddon rec {
  pname = "pvr-nextpvr";
  namespace = "pvr.nextpvr";
  version = "21.3.2";

  src = fetchFromGitHub {
    owner = "kodi-pvr";
    repo = "pvr.nextpvr";
    rev = "${version}-${rel}";
    hash = "sha256-SdnllQ32NaxdklE8h2Edo3Kh2QS/v7qOU3ckuVC+t9c=";
  };

  extraNativeBuildInputs = [ pkg-config ];
  extraBuildInputs = [ tinyxml-2 ];

  meta = {
    homepage = "https://github.com/kodi-pvr/pvr.nextpvr";
    description = "Kodi's NextPVR client add-on";
    platforms = lib.platforms.all;
    license = lib.licenses.gpl2Plus;
  };
}
