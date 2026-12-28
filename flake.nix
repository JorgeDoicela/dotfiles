{
  description = "Configuración declarativa profesional de Nix + Home Manager para Jorge";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, ... }:
    let
      system = "x86_64-linux";
      userConfig = import ./user.nix;
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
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
