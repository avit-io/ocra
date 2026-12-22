# Ocra

Il linguaggio grafico di avit-io: ocra e nero di vite, in due temi (Ocra, chiara; Ocra Scura).
Una tavolozza di terre, tre forme, una regola per il codice, e tutto ciò che ne esce: il foglio di
stile e i componenti dei siti, i token nel formato del W3C, Emacs, Neovim, tmux, Ghostty,
WezTerm, Claude Code.

**Il sito:** https://avit-io.github.io/ocra/ (si costruisce con `nix build .#site`). Il sito è la
documentazione del linguaggio: principi, fondamenta, componenti, uscite. Ogni colore, misura e
rapporto di contrasto che mostra è calcolato dai dati mentre si costruisce.

## Le idee

- **Il codice si colora per quello che il valutatore ne fa**, non per il tipo di parola: un
  valore è terra verde, ciò che si applica è blu di Prussia, la struttura è inchiostro in
  grassetto, le parentesi fanno un passo indietro.
- **La forma dice che cosa fa una cosa**: quadrato si legge (eval), tondo si preme (apply), appena
  arrotondato si scrive.
- **La profondità è tono, mai ombra.** **Il colore non parla mai da solo.** **Quattro pixel sono
  l'unità.** **Niente si muove da solo.**
- **Il contrasto si misura**: ogni inchiostro legge almeno 4,5:1 su ogni superficie, nei due temi,
  e un test lo verifica.

## Che cosa c'è

| file | che cosa |
|---|---|
| `lisp/ocra.eld` | la tavolozza: `(NOME CHIARO SCURO USO :it USO)`, i ruoli e poi i pigmenti |
| `lisp/ocra-forma.eld` | la forma: famiglie, scala tipografica, spazio, raggi, bordi, elevazione, movimento, misure |
| `lisp/ocra-componenti.css` | i componenti: pulsanti, campi, schede, codice, esiti, navigazione, tabelle, badge e chip, dialoghi. Legge solo token |
| `lisp/ocra.el` | legge i dati e scrive le uscite: `css`, `tailwind`, `tokens`, `nvim`, `tmux`, `ghostty`, `wezterm`, `osc`, `claude` |
| `lisp/ocra-libro.el`, `ocra-libro.css` | una cartella di Org come sito: un libro, o una guida |
| `lisp/ocra-html.el` | ciò di cui è fatta una pagina: testo, codice colorato da Emacs, id |
| `lisp/ocra-theme.el` | i due temi di Emacs, `ocra` e `ocra-scura`: una tabella faccia → ruolo, Agda compreso |
| `lisp/ocra-lisp.el` | i ruoli nei modi Lisp classici, che da soli non li conoscono: Emacs Lisp, e Racket con `#lang sicp` e i linguaggi di HtDP |
| `sito/*.org`, `tools/sito.el` | il sito: le pagine in Org, e l'esportazione che vi calcola campioni, tabelle e contrasti |
| `test/` | il contrasto, la griglia, i componenti senza colori scritti, i token, i temi, i ruoli Lisp, il sito costruito e riletto |

## Usarla

Da un flake:

```nix
inputs.ocra.url = "github:avit-io/ocra";

# le uscite già scritte: ${ocra.packages.${system}.default}/share/ocra/css/ocra.css, tokens/, nvim/, tmux/, …
# il pacchetto di Emacs, per qualunque Emacs:
emacs.pkgs.withPackages (epkgs: [ (ocra.lib.emacsPackage epkgs) ])
# oppure l'overlay: pkgs.ocra, ed epkgs.ocra in ogni insieme di pacchetti di Emacs
nixpkgs.overlays = [ ocra.overlays.default ];
```

Con home-manager:

```nix
imports = [ ocra.homeManagerModules.default ];
programs.ocra.enable = true;      # variant = "light" per la chiara
```

Senza Nix, un clone accanto:

```sh
emacs --batch -Q -L ../ocra/lisp -l ocra -f ocra-batch css > ocra.css
```

In Emacs:

```elisp
(require 'ocra-theme)
(ocra-theme-activate (ocra-theme-variant-at-startup))
(require 'ocra-lisp)
(ocra-lisp-setup)                        ; i ruoli in Emacs Lisp, Racket, Scheme
(setq treesit-font-lock-level 4)         ; i ruoli nei modi tree-sitter
```

## Sviluppo

```sh
make            # compila lisp/ senza un warning, e i test (il sito compreso)
make site       # il sito in _build/site
make out        # ogni uscita in _build/share/ocra, com'è nel pacchetto
make ocra O=tokens
nix flake check
```

GitHub Pages va impostato su «GitHub Actions» (Settings → Pages): il workflow `site` costruisce e
pubblica a ogni push su `main`.

## Ponytail

- Emacs Lisp sa solo ciò che è caricato: la funzione di una libreria non ancora richiesta resta
  inchiostro. Con Emacs 31 c'è `elisp-fontify-semantically`, che sa di più: quando c'è, vince.
- I token sono un documento per tema; con il modulo Resolver del DTCG, quando gli strumenti lo
  leggono, sarebbero uno.
- La tavolozza ANSI e le chiavi di Claude Code sono esadecimali scritti, non ruoli: dove coincidono
  con un ruolo (cinabro, terraverde, …) andrebbero nominati.
- I caratteri vengono da Google Fonts; ospitarli col sito (sono OFL) toglierebbe una richiesta a
  terzi.
- `lib.palette` per Nix (i colori come valori, per la configurazione di un programma) chiederebbe
  la tavolozza in un formato che Nix legge o un IFD; per ora no.
- Il `main.css` del blog è ancora copiato a mano.
