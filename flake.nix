{
  inputs.nix-eda.url = "github:fossi-foundation/nix-eda/8.1.1";

  outputs = {
    self,
    nix-eda,
    ...
  }: let
    nixpkgs = nix-eda.inputs.nixpkgs;
    lib = nixpkgs.lib;
  in {
    formatter = nix-eda.formatter;

    overlays = {
      default = lib.composeManyExtensions [
        (nix-eda.composePythonOverlay (pkgs': pkgs: pypkgs': pypkgs: let
          callPythonPackage = lib.callPackageWith (pkgs' // pypkgs');
        in {
          libparse = callPythonPackage ./nix/libparse.nix {};
          nl2bench = callPythonPackage ./nix/nl2bench.nix {};
        }))
        (pkgs': pkgs: let
          callPackage = lib.callPackageWith pkgs';
        in {
          atalanta = callPackage ./nix/atalanta.nix {};
          podem = callPackage ./nix/podem.nix {};
          fault = callPackage ./default.nix {};
        })
      ];
    };

    legacyPackages = nix-eda.forAllSystems (
      system:
        import nixpkgs {
          inherit system;
          overlays = [nix-eda.overlays.default self.overlays.default];
        }
    );

    packages = nix-eda.forAllSystems (system: {
      inherit (self.legacyPackages.${system}) atalanta podem fault;
      default = self.packages.${system}.fault;
    });

    devShells = nix-eda.forAllSystems (
      system: let
        pkgs = self.legacyPackages."${system}";
        callPackage = lib.callPackageWith pkgs;
      in {
        mac-testing = pkgs.stdenvNoCC.mkDerivation (with pkgs; let
          pyenv = python3.withPackages (ps: with ps; [pyverilog pyyaml pytest nl2bench]);
        in {
          # Use the host's Clang and Swift
          name = "shell";
          buildInputs = [
            yosys
            iverilog
            pkgs.quaigh
            pyenv
            gtkwave
          ];

          PYTHON_LIBRARY = "${pyenv}/lib/lib${python3.libPrefix}${stdenvNoCC.hostPlatform.extensions.sharedLibrary}";
          PYTHONPATH = "${pyenv}/${pyenv.sitePackages}";
          FAULT_IVL_BASE = "${iverilog}/lib/ivl";
        });
      }
    );
  };
}
