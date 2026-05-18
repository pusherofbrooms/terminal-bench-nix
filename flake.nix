{
  description = "External Nix flake for terminal-bench from GitHub HEAD";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    terminal-bench-src = {
      url = "github:harbor-framework/terminal-bench";
      flake = false;
    };

    pyproject-nix.url = "github:pyproject-nix/pyproject.nix";
    uv2nix.url = "github:pyproject-nix/uv2nix";
    pyproject-build-systems.url = "github:pyproject-nix/build-system-pkgs";
  };

  outputs =
    inputs@{ self, nixpkgs, terminal-bench-src, pyproject-nix, uv2nix, pyproject-build-systems, ... }:
    let
      lib = nixpkgs.lib;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = f: lib.genAttrs systems (system: f system);
    in
    {
      packages = forAllSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          python = pkgs.python312;

          workspace = uv2nix.lib.workspace.loadWorkspace {
            workspaceRoot = terminal-bench-src;
          };

          pyprojectOverlay = workspace.mkPyprojectOverlay {
            # Prefer wheels where available. This keeps the external flake practical,
            # especially for large deps pulled in by litellm/streamlit/etc.
            sourcePreference = "wheel";
          };

          pythonSet =
            (pkgs.callPackage pyproject-nix.build.packages {
              inherit python;
            }).overrideScope (
              lib.composeManyExtensions [
                pyproject-build-systems.overlays.default
                pyprojectOverlay
              ]
            );

          terminalBenchEnv = pythonSet.mkVirtualEnv "terminal-bench-env" workspace.deps.default;
        in
        {
          default = terminalBenchEnv;
          terminal-bench = terminalBenchEnv;
        });

      apps = forAllSystems (system: {
        default = self.apps.${system}.tb;
        tb = {
          type = "app";
          program = "${self.packages.${system}.terminal-bench}/bin/tb";
        };
        terminal-bench = {
          type = "app";
          program = "${self.packages.${system}.terminal-bench}/bin/terminal-bench";
        };
      });

      devShells = forAllSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            packages = [
              self.packages.${system}.terminal-bench
              pkgs.asciinema
              pkgs.git
              pkgs.tmux
              pkgs.uv
            ] ++ lib.optionals pkgs.stdenv.isLinux [
              pkgs.docker-client
            ] ++ lib.optionals pkgs.stdenv.isDarwin [
              pkgs.docker
            ];

            shellHook = ''
              echo "terminal-bench flake shell"
              echo "Try: tb --help"
              echo "Docker must be available separately for benchmark runs."
            '';
          };
        });
    };
}
