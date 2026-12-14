# Ocra

Il sistema visivo di avit-io: ocra e nero di vite, in due temi (Ocra, chiara; Ocra Scura). Una
tavolozza, `lisp/ocra.eld`, e tutto ciò che ne esce: il foglio di stile dei siti, il tema di
Tailwind, Emacs, Neovim, tmux, Ghostty, WezTerm, Claude Code, le sequenze OSC per il terminale
che gira.

Il codice si colora per quello che il valutatore ne fa, non per il tipo di parola: un valore
(stringa, numero, dato quotato) è terra verde, ciò che si applica è blu di Prussia, le forme
speciali e le macro sono inchiostro in grassetto, le parentesi stanno indietro.

Ocra è vissuta in bottega finché non ha avuto utenti suoi. Ora ha casa qui: un posto solo dove
si cambia un colore, una face, un'uscita.

## Che cosa c'è

| file | che cosa |
|---|---|
| `lisp/ocra.eld` | la tavolozza: `(NOME CHIARO SCURO USO)`, i ruoli e poi i pigmenti. La fonte unica |
| `lisp/ocra.el` | la legge e scrive le uscite: `css`, `tailwind`, `nvim`, `tmux`, `ghostty`, `wezterm`, `osc`, `claude` |
| `lisp/ocra-theme.el` | i due temi di Emacs, `ocra` e `ocra-scura`: una tabella face → ruolo |
| `lisp/ocra-lisp.el` | i ruoli nei modi Lisp classici, che da soli non li conoscono (vedi sotto) |
| `test/ocra-test.el` | il contrasto misurato (4.5:1 su ogni fondo), le uscite, i temi, i ruoli Lisp |

## Usarla

Da un flake:

```nix
inputs.ocra.url = "github:avit-io/ocra";

# i file già scritti: ${ocra.packages.${system}.default}/share/ocra/css/ocra.css, tmux/ocra.conf, …
# il pacchetto di Emacs, per qualunque Emacs:
emacs.pkgs.withPackages (epkgs: [ (ocra.lib.emacsPackage epkgs) ])
# oppure l'overlay: pkgs.ocra, e epkgs.ocra in ogni insieme di pacchetti di Emacs
nixpkgs.overlays = [ ocra.overlays.default ];
```

Con home-manager:

```nix
imports = [ ocra.homeManagerModules.default ];
programs.ocra.enable = true;      # variant = "light" per la chiara
```

mette i temi di Neovim, Ghostty, WezTerm e Claude Code dove ciascuno li cerca, fa leggere i
colori a tmux e dà il pacchetto a Emacs, se tmux ed Emacs sono gestiti da home-manager.

Senza Nix, un clone accanto:

```sh
emacs --batch -Q -L ../ocra/lisp -l ocra -f ocra-batch css > ocra.css
```

In Emacs:

```elisp
(require 'ocra-theme)
(ocra-theme-activate (ocra-theme-variant-at-startup))   ; C-z o: ocra-theme-toggle
(require 'ocra-lisp)
(ocra-lisp-setup)                                        ; i ruoli in Emacs Lisp, Racket, Scheme
(setq treesit-font-lock-level 4)                         ; i ruoli nei modi tree-sitter
```

## Perché `ocra-lisp`

In `emacs-lisp-mode` circa quattro caratteri di codice su cinque restano inchiostro: il modo non ha
una face per una chiamata, né per una parentesi, né per un numero, e conosce solo le macro della
sua lista. Il tema era giusto, ma non aveva niente da colorare. `ocra-lisp-mode` aggiunge, dopo le
regole del modo e mai sopra:

- la testa di una chiamata, se è una funzione: `font-lock-function-call-face` (blu di Prussia);
- se è una macro o una forma speciale, anche fuori dalla lista di Emacs: `font-lock-keyword-face`;
- `#'f`, una funzione nominata come valore; `'x`, numeri, `t`, `nil`: valori;
- le parentesi: `font-lock-bracket-face`, attenuate.

Una lista quotata è un dato e la sua testa non è chiamata, a meno che una virgola non riporti la
valutazione; una lista di legami (`let`, `dolist`, …) non è una chiamata. Lo stesso vale per i
modi tree-sitter, che i ruoli li sanno ma li dicono solo a `treesit-font-lock-level` 4 (il
predefinito è 3: chiamate, parentesi, proprietà e variabili restano inchiostro).

## Sviluppo

```sh
make            # compila lisp/ senza un warning, e i test
make out        # ogni uscita in _build/share/ocra, com'è nel pacchetto
make ocra O=nvim
nix flake check
```

## Ponytail

- Emacs Lisp sa solo ciò che è caricato: la funzione di una libreria non ancora richiesta resta
  inchiostro. Con Emacs 31 c'è `elisp-fontify-semantically`, che sa di più: quando c'è, vince.
- `lib.palette` per Nix (i colori come valori, per la configurazione di un programma) chiederebbe
  la tavolozza in un formato che Nix legge (JSON, TOML) o un IFD; per ora no.
- La tavolozza ANSI e le chiavi di Claude Code sono esadecimali scritti, non ruoli: dove coincidono
  con un ruolo (cinabro, terraverde, …) andrebbero nominati.
- Il `tokens.json` del design system e il `main.css` del blog sono ancora copiati a mano.
