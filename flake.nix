{
  description = "Configuración declarativa profesional de Nix + Home Manager para Jorge";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    # Pin dedicado de hyprshell 4.10.8 (compatible con Hyprland 0.55.2 de Debian).
    # Permite ejecutar `nix flake update` sobre nixpkgs sin romper hyprshell;
    # retirar este input y su overlay cuando Debian actualice Hyprland.
    nixpkgs-hyprshell.url = "github:nixos/nixpkgs/3ec636362e1816bc2f0888fa0fa2c69f1bc9e504";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, nixpkgs-hyprshell, home-manager, ... }:
    let
      system = "x86_64-linux";
      userConfig = import ./user.nix;
      hyprshellPkgs = import nixpkgs-hyprshell { inherit system; };
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        overlays = [
          (_final: _prev: {
            hyprshell = hyprshellPkgs.hyprshell;
          })
        ];
      };

      # Detección y generación declarativa dinámica de perfiles para todos los directorios en hosts/
      hostDirs = builtins.attrNames (
        nixpkgs.lib.filterAttrs (name: type:
          type == "directory" && builtins.pathExists (./hosts + "/${name}/default.nix")
        ) (builtins.readDir ./hosts)
      );

      mkHostConfig = hostName: home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        extraSpecialArgs = { inherit userConfig; };
        modules = [
          ./home.nix
          (./hosts + "/${hostName}")
        ];
      };

      generatedHosts = builtins.listToAttrs (map (hostName: {
        name = "${userConfig.username}@${hostName}";
        value = mkHostConfig hostName;
      }) hostDirs);
    in {
      homeConfigurations = generatedHosts // {
        # Alias por defecto para compatibilidad directa
        "${userConfig.username}" = mkHostConfig userConfig.defaultHost;
      };
    };
}
