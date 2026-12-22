{
  description = "Ocra: the visual system of avit-io. One palette, and what it writes: sites, Emacs, Neovim, tmux, terminals, Claude Code";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = { self, nixpkgs }:
    let
      # Everything here is Emacs in batch and files: it builds wherever Emacs does.
      # Not x86_64-darwin: nixpkgs 26.11 dropped it, and listing it breaks nix flake show.
      systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ];
      forAll = f: nixpkgs.lib.genAttrs systems (system: f (import nixpkgs { inherit system; overlays = [ self.overlays.default ]; }));

      # What a build reads: the lisp, the tests, the site's pages and its tool, the Makefile.
      # Not the whole repository.
      source = nixpkgs.lib.fileset.toSource {
        root = ./.;
        fileset = nixpkgs.lib.fileset.unions [ ./lisp ./test ./sito ./tools ./Makefile ];
      };

      # The Emacs that tests and builds: with racket-mode, so that the Racket roles are tested on
      # the real thing and the site's Racket is coloured by it; and nix-mode, for its Nix.
      emacsTest = pkgs: pkgs.emacs-nox.pkgs.withPackages (epkgs: [ epkgs.nix-mode epkgs.racket-mode ]);

      # The site, https://avit-io.github.io/ocra/: the pages of sito/, every figure computed from
      # the data while it is built. Emacs only.
      site = pkgs: pkgs.runCommand "ocra-site" { nativeBuildInputs = [ (emacsTest pkgs) pkgs.gnumake ]; } ''
        export HOME=$TMPDIR
        cp -r ${source} src && chmod -R u+w src && cd src
        make site
        cp -r _build/site $out
      '';
    in
    {
      # The Emacs package, for any Emacs's package set: (require 'ocra-theme), (require 'ocra-lisp).
      # The data go beside the code, where ocra.el reads them when it loads; they are installed with
      # the code, not after it, because with native compilation the builder compiles every .el in
      # its own postInstall, before ours, and loading ocra.el there already reads ocra.eld.
      lib.emacsPackage = epkgs: epkgs.trivialBuild {
        pname = "ocra";
        version = "0.1.0";
        src = ./lisp;
        installPhase = ''
          runHook preInstall
          LISPDIR=$out/share/emacs/site-lisp
          install -d $LISPDIR
          install -m 644 *.el *.elc ocra.eld ocra-forma.eld ocra-componenti.css ocra-libro.css $LISPDIR
          runHook postInstall
        '';
      };

      # A folder of Org as a site, in Ocra: `ocra.lib.libro pkgs { name; src; }`.
      lib.libro = import ./nix/libro.nix;

      # pkgs.ocra: every output, written (share/ocra/...). emacsPackages.ocra: the themes.
      #   css/ocra.css  css/ocra-tailwind.css  nvim/colors/ocra.lua  tmux/ocra{,-light}.conf
      #   ghostty/themes/Ocra{, Scura}  wezterm/colors/Ocra{, Scura}.toml
      #   claude/themes/ocra{,-scura}.json  osc/ocra{,-scura}  ocra.eld
      overlays.default = final: prev: {
        ocra = final.stdenvNoCC.mkDerivation {
          pname = "ocra";
          version = "0.1.0";
          src = source;
          nativeBuildInputs = [ final.emacs-nox final.gnumake ];
          buildPhase = ''
            export HOME=$TMPDIR
            make out OUT=$out/share/ocra
          '';
          dontInstall = true;
          meta = {
            description = "Ocra's outputs: the stylesheet, the themes of Neovim, tmux, Ghostty, WezTerm, Claude Code";
            homepage = "https://github.com/avit-io/ocra";
            platforms = final.lib.platforms.all;
          };
        };
        emacsPackagesFor = emacs: (prev.emacsPackagesFor emacs).overrideScope (efinal: eprev: {
          ocra = self.lib.emacsPackage efinal;
        });
      };

      packages = forAll (pkgs: {
        default = pkgs.ocra;
        emacs = pkgs.emacs-nox.pkgs.ocra;
        # nix build .#site → the site, as GitHub Pages serves it
        site = site pkgs;
      });

      # home-manager: imports = [ ocra.homeManagerModules.default ]; programs.ocra.enable = true;
      # The files go where each program looks for them; a program that is managed by
      # home-manager (tmux, Emacs) is also told to wear them.
      homeManagerModules.default = { config, lib, pkgs, ... }:
        let
          cfg = config.programs.ocra;
          ocra = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
          share = "${ocra}/share/ocra";
          light = cfg.variant == "light";
        in
        {
          options.programs.ocra = {
            enable = lib.mkEnableOption "Ocra, the colours of avit-io";
            variant = lib.mkOption {
              type = lib.types.enum [ "dark" "light" ];
              default = "dark";
              description = "Ocra Scura (dark) or Ocra (light), where a program takes one.";
            };
            files = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "The theme files of Neovim, Ghostty, WezTerm and Claude Code, in place: each still has to be chosen there.";
            };
            tmux = lib.mkOption {
              type = lib.types.bool;
              default = config.programs.tmux.enable;
              defaultText = lib.literalExpression "config.programs.tmux.enable";
              description = "tmux sources Ocra's colours.";
            };
            emacs = lib.mkOption {
              type = lib.types.bool;
              default = config.programs.emacs.enable;
              defaultText = lib.literalExpression "config.programs.emacs.enable";
              description = "Emacs has the package (ocra-theme, ocra-lisp).";
            };
          };

          config = lib.mkIf cfg.enable (lib.mkMerge [
            (lib.mkIf cfg.files {
              xdg.configFile."nvim/colors/ocra.lua".source = "${share}/nvim/colors/ocra.lua";
              xdg.configFile."ghostty/themes/Ocra".source = "${share}/ghostty/themes/Ocra";
              xdg.configFile."ghostty/themes/Ocra Scura".source = "${share}/ghostty/themes/Ocra Scura";
              xdg.configFile."wezterm/colors/Ocra.toml".source = "${share}/wezterm/colors/Ocra.toml";
              xdg.configFile."wezterm/colors/Ocra Scura.toml".source = "${share}/wezterm/colors/Ocra Scura.toml";
              home.file.".claude/themes/ocra.json".source = "${share}/claude/themes/ocra.json";
              home.file.".claude/themes/ocra-scura.json".source = "${share}/claude/themes/ocra-scura.json";
            })
            (lib.mkIf cfg.tmux {
              programs.tmux.extraConfig = ''
                source-file ${share}/tmux/${if light then "ocra-light" else "ocra"}.conf
              '';
            })
            (lib.mkIf cfg.emacs {
              programs.emacs.extraPackages = epkgs: [ (self.lib.emacsPackage epkgs) ];
            })
          ]);
        };

      checks = forAll (pkgs: {
        site = site pkgs;

        # No warning let through, and the tests: the contrast, the outputs, the themes, the Lisp
        # roles, the site built and read back.
        lisp = pkgs.runCommand "ocra-test-lisp" { nativeBuildInputs = [ (emacsTest pkgs) pkgs.gnumake ]; } ''
          export HOME=$TMPDIR
          cp -r ${source} src && chmod -R u+w src && cd src
          make test
          touch $out
        '';

        # A book, as another repository builds it.
        libro = self.lib.libro pkgs { name = "prova"; src = ./test/libro; };

        # Every output is there and not empty.
        outputs = pkgs.runCommand "ocra-test-outputs" { } ''
          for f in css/ocra.css nvim/colors/ocra.lua tmux/ocra.conf "ghostty/themes/Ocra Scura" \
                   "wezterm/colors/Ocra.toml" claude/themes/ocra.json ocra.eld; do
            test -s "${pkgs.ocra}/share/ocra/$f" || { echo "missing: $f"; exit 1; }
          done
          touch $out
        '';

        # The package, as another flake takes it: an Emacs that has it wears Ocra.
        package = pkgs.runCommand "ocra-test-package"
          { nativeBuildInputs = [ (pkgs.emacs-nox.pkgs.withPackages (epkgs: [ epkgs.ocra ])) ]; } ''
          export HOME=$TMPDIR
          emacs --batch --eval "(progn (require 'ocra-theme) (require 'ocra-lisp)
                                       (ocra-theme-activate 'dark)
                                       (unless (equal (face-attribute 'default :background) \"#2a2418\")
                                         (kill-emacs 1)))"
          touch $out
        '';
      });

      devShells = forAll (pkgs: {
        default = pkgs.mkShell { packages = [ pkgs.emacs-nox pkgs.gnumake ]; };
      });

      formatter = forAll (pkgs: pkgs.nixpkgs-fmt);
    };
}
