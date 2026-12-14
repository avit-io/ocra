# Migrazione: Ocra esce da bottega e intonaco

Da cancellare a migrazione finita. Ogni voce è un commit nel repo indicato.

La regola per i siti è una sola, così il cambio è lo stesso ovunque: il Makefile chiama
`-L $(OCRA) -l ocra -f ocra-batch css`, con `OCRA ?= ../ocra/lisp` (un clone accanto); il flake
prende `inputs.ocra = { url = "github:avit-io/ocra"; flake = false; }` e passa `OCRA=${ocra}/lisp`.
Chi vuole i file già scritti prende invece il pacchetto: `${ocra.packages.${system}.default}/share/ocra/…`.

## 0. ocra

- [ ] creare `avit-io/ocra`, spingere questo repo, `nix flake lock`, `nix flake check`
- [ ] (decisione) palette scura più viva per `syn-apply` e `syn-type`: vedi sotto

## 1. bottega (main)

- [ ] togliere `lisp/bottega-ocra.el`, `lisp/bottega-ocra.eld`, `tests/ocra-test.el`
- [ ] `tests/bottega-test.el`: togliere il `load` di `ocra-test.el` (riga 27) e la riga 14 del commento
- [ ] `Makefile`: `site` con `OCRA ?= ../ocra/lisp` e `-l ocra -f ocra-batch css`; togliere il bersaglio `ocra`
- [ ] `flake.nix`: input `ocra` (flake = false) per `site`; `source` non cambia
- [ ] `README.md` (riga 118), `lisp/README.md` (righe 24, 72, 91), `doc/lingua.scrbl`: Ocra sta in avit-io/ocra

## 2. bottega (storico)

- [ ] `ocra/main.rkt` è una seconda copia della tavolozza, in Racket (oggi uguale, domani no).
      Storico è fermo: o la si toglie e `affresco` legge `ocra.css` dal pacchetto, o resta come
      fotografia con un commento che lo dice. Da decidere insieme al repo aziendale (punto 9).

## 3. intonaco

- [ ] `flake.nix`: input `ocra` al posto di `bottega`; nell'overlay niente più `intonaco-ocra`
- [ ] `nix/intonaco.nix`: `ocra` tra i pacchetti di Emacs (`ocra.lib.emacsPackage epkgs`, o `epkgs.ocra` con
      l'overlay); niente più copia in `share/intonaco/ocra/`
- [ ] togliere `lisp/intonaco-ocra.el`; i suoi test sono già in `test/ocra-test.el` di ocra
- [ ] `lisp/intonaco-look.el`: `(require 'ocra-theme)`, `ocra-theme-activate`, `ocra-theme-variant-at-startup`;
      e `(require 'ocra-lisp) (ocra-lisp-setup)`
- [ ] `lisp/intonaco-code.el`: `(setq treesit-font-lock-level 4)`
- [ ] `lisp/intonaco-keys.el`: `C-z o` → `ocra-theme-toggle`
- [ ] `Makefile`: `OCRA ?= ../ocra/lisp`; `test` e `compile` senza `-L $(OCRA)` per intonaco-ocra
- [ ] `test/intonaco-test.el`: togliere la sezione Ocra (righe 121–157)
- [ ] `libro/08-intonaco.org`, `libro/10-parti-buone.org`: i nomi nuovi

## 4. scalpello

- [ ] `flake.nix`: input `ocra`; `nix/site.nix` riga 22 e `Makefile` riga 57: `-l ocra -f ocra-batch css`
- [ ] `nix/scalpello.nix`: `share/scalpello/tmux/ocra.conf` da `${ocra}/share/ocra/tmux/ocra.conf`
- [ ] `sdk/keys.bot` riga 140: `ocra-theme-toggle`
- [ ] `doc/elisp.rkt` riga 43: `ocra-theme` al posto di `intonaco-ocra`
- [ ] `doc/ricette.scrbl`, `doc/leggere.scrbl`, `doc/architettura.scrbl`: i nomi nuovi
- [ ] `doc/decisioni.scrbl`: una decisione nuova, «Ocra ha casa sua», che supera quella che la
      metteva in bottega e in intonaco

## 5. concione, sinopia, garzoncello

- [ ] `flake.nix`: input `ocra` (flake = false) al posto di `bottega`, `OCRA=${ocra}/lisp`
- [ ] `Makefile`: `OCRA ?= ../ocra/lisp`, `-l ocra -f ocra-batch css`

## 6. arriccio (Guix)

- [ ] `modules/arriccio/packages/intonaco.scm`: l'origin di Ocra è `avit-io/ocra`, non bottega
- [ ] `modules/arriccio/build/intonaco.scm`: `-L ocra/lisp -l ocra -f ocra-batch`, `ocra.eld`

## 7. Copie a mano dei colori (dopo, una alla volta)

- [ ] `brancaleone/lisp/brancaleone.el`: i pigmenti come escape ANSI scritti a mano
- [ ] `avit-io/tools/puntini.rkt`, `banner.rkt`, `cards.rkt`: `ocra-light`, `ocra-dark` a mano
- [ ] `tools/logo.el` di scalpello, intonaco, brancaleone: l'inchiostro scritto
- [ ] `garzoncello/libro/stile.css`: la vinaccia non è in Ocra. Se serve a più di un sito, è un pigmento.

## 8. Il terminale (da controllare, non nel codice)

- [ ] in Emacs dentro tmux: `M-: (display-color-cells)` deve dare 16777216. Se dà 256, i colori
      di Ocra sono arrotondati alla tavolozza xterm e le terre si confondono. Serve
      `set -as terminal-features ",*:RGB"` in tmux e `COLORTERM=truecolor` nell'ambiente di Emacs.

## 9. Il repo aziendale

- [ ] che cosa prende oggi da bottega: `packages.bottega` (Racket, `ocra/main.rkt`, da storico),
      `lisp/` (flake = false), o i file scritti? Qualunque sia, diventa `inputs.ocra`.
