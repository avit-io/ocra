# A folder of Org as a site: lisp/ocra-libro.el, with an Emacs that knows the languages.
#
#   site = ocra.lib.libro pkgs { name = "taccuino"; src = ./guida; };
#
# Who takes Ocra as source, with flake = false, has it all the same:
#
#   site = import "${ocra}/nix/libro.nix" pkgs { name = "taccuino"; src = ./guida; };
pkgs:
{ name, src }:
pkgs.runCommand "${name}-site"
  {
    # The modes that Emacs has not: without one, its code is ink.
    nativeBuildInputs = [ (pkgs.emacs-nox.pkgs.withPackages (epkgs: [ epkgs.nix-mode epkgs.racket-mode ])) ];
  } ''
  export HOME=$TMPDIR
  emacs --batch -Q -L ${../lisp} -l ocra-libro -f ocra-libro-batch ${src} $out
''
