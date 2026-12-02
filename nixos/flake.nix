# The kitchen's Wallboard: the whole machine, declared (ADR 0027).
#
# Nothing on the controller builds this. `scripts/wallboard.sh` copies this
# directory to the Wallboard and the Wallboard builds it, so the controller
# needs only `ssh`. CI checks that it evaluates.
{
  description = "The kitchen's Wallboard";

  inputs = {
    # The stable release. Kodi's major version must match the theater's
    # (ADR 0027), so this never follows nixos-unstable.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    disko = {
      url = "github:nix-community/disko/v1.13.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, disko, ... }:
    {
      nixosConfigurations.wallboard-kitchen = nixpkgs.lib.nixosSystem {
        modules = [
          disko.nixosModules.disko
          ./wallboard-kitchen/configuration.nix
        ];
      };
    };
}
