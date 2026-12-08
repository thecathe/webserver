{
  description = "Server dots: ddm, the site spec, and the server's toolchains";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    # The droplet's disk layout, applied by nixos-anywhere at install.
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Secrets, encrypted in this repo (secrets/), decrypted on the droplet.
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    self,
    nixpkgs,
    disko,
    agenix,
    ...
  }: let
    pkgs = nixpkgs.legacyPackages.x86_64-linux;
    ddm = pkgs.callPackage ./nix/package.nix {};

    mkdocsTools = with pkgs.python3Packages; [mkdocs mkdocs-material];

    # Caddy with the Cloudflare DNS plugin, for the wildcard certificates the
    # generated Caddyfile asks for (acme_dns cloudflare). The server (M5) uses
    # the same package, so `caddy validate` here checks what will run there.
    caddy = pkgs.caddy.withPlugins {
      plugins = ["github.com/caddy-dns/cloudflare@v0.2.4"];
      hash = "sha256-dQvk6ezY6TQ1J7PjhCXnThF/SqVgPwBO8/RXzHCY+js=";
    };

    # services.ddm, with this repo's ddm, Caddy and spec. The spec sits in
    # the flake's own source, so workflows find {{system}}#<shell> there.
    ddmModule = {
      imports = [./nix/modules/ddm.nix];
      services.ddm = {
        package = ddm;
        caddyPackage = caddy;
        spec = "${self}/sites.yaml";
      };
    };

    # The server, less its disk and boot loader (shared with the VM test).
    droplet = [ddmModule agenix.nixosModules.default ./nix/hosts/droplet];
  in {
    packages.x86_64-linux = {
      inherit caddy ddm;
      default = ddm;
    };

    nixosModules.ddm = ddmModule;

    # `nix fmt` formats the .nix files with alejandra, the formatter of the
    # author's other Nix repositories (dots, hosts), at the version this flake's
    # nixpkgs pins. It skips .ddm/: ddm's own clones of the devlog and the forest
    # are in there (git-ignored, reset by ddm at every build), and alejandra does
    # not read .gitignore. It matches an exclusion against the path as it walks
    # it, so the `./` form is for `nix fmt` with no arguments (it walks `.`), the
    # absolute one for a target given in full.
    formatter.x86_64-linux = pkgs.writeShellScriptBin "alejandra" ''
      exec ${pkgs.alejandra}/bin/alejandra --exclude ./.ddm --exclude "$PWD/.ddm" "$@"
    '';

    # Installed with nixos-anywhere, then updated by ddm-rebuild.service.
    nixosConfigurations.droplet = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = droplet ++ [disko.nixosModules.disko ./nix/hosts/droplet/hardware.nix];
    };

    # nix build .#checks.x86_64-linux.droplet -L
    checks.x86_64-linux.droplet = pkgs.testers.runNixOSTest {
      imports = [./nix/tests/droplet.nix];
      nodes.droplet.imports = droplet;
    };

    devShells.x86_64-linux = {
      # Working on this repo: ddm (Go), the docs site, and every workflow tool.
      default = pkgs.mkShell {
        buildInputs = with pkgs;
          [
            go
            gopls
            gotools
            git
            caddy # with the Cloudflare plugin, above
            python3 # scripts/generate_docs.py
          ]
          ++ mkdocsTools;
      };

      # Workflow environments (sites.yaml `env: { flake: "{{system}}#<name>" }`),
      # for site repos that don't ship a devShell of their own. Kept small so a
      # build doesn't pull in this repo's Go toolchain.
      mkdocs = pkgs.mkShell {
        buildInputs = [pkgs.python3] ++ mkdocsTools;
      };

      # opam itself plus what opam packages commonly need from the system, for
      # workflows that build an opam switch (the OCaml docs pool): exact
      # versions from the projects' own lockfiles, which nixpkgs can't match.
      ocaml-opam = pkgs.mkShell {
        buildInputs = with pkgs; [
          opam
          git
          gnumake
          pkg-config
          gmp # conf-gmp: zarith -> rocq-runtime
          m4
          perl
          unzip
          curl
          rsync
          patch
          which
        ];
      };

      # xsltproc, for rendering a forest's XSLT at build time (forest-html).
      xslt = pkgs.mkShell {
        buildInputs = [pkgs.libxslt pkgs.findutils];
      };

      ocaml-docs = pkgs.mkShell {
        buildInputs = with pkgs.ocamlPackages; [
          ocaml
          dune_3
          findlib
          odoc
          ppx_deriving
          yojson
        ];
      };
    };
  };
}
