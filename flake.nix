{
  description = "Winamax Poker client packaged for NixOS";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    in
    {
      packages.${system} = {
        winamax = pkgs.callPackage ./winamax.nix { };
        default = self.packages.${system}.winamax;
      };

      apps.${system}.default = {
        type = "app";
        program = "${self.packages.${system}.winamax}/bin/winamax";
      };
    };
}
