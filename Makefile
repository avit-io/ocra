# Ocra: the palette, what it writes, and the Emacs themes. Everything runs in Emacs.
#
#   make            compile lisp/ (no warning let through) and run the tests
#   make test       the contrast, the outputs, the themes, the Lisp roles, the site built and read
#   make out        every output, written in _build/share/ocra (what the package carries)
#   make ocra O=css one output on stdout (css, tmux, nvim, …: `make ocra O=?' lists them)
#   make site       the site, in _build/site

EMACS ?= emacs
BATCH  = $(EMACS) --batch -Q -L lisp
OUT   ?= _build/share/ocra

LISP = $(wildcard lisp/*.el)

all: compile test

compile: $(LISP:.el=.elc)

lisp/%.elc: lisp/%.el
	@$(BATCH) --eval '(setq byte-compile-error-on-warn t load-prefer-newer t)' -f batch-byte-compile $<

test: compile
	$(BATCH) -l test/ocra-test.el -l test/sito-test.el -l test/libro-test.el -f ert-run-tests-batch-and-exit

ocra:
	@$(BATCH) -l ocra -f ocra-batch $(O)

# The files, where each program looks for them once linked or copied into place.
out:
	rm -rf $(OUT)
	mkdir -p $(OUT)/css $(OUT)/nvim/colors $(OUT)/tmux $(OUT)/ghostty/themes $(OUT)/wezterm/colors \
	         $(OUT)/claude/themes $(OUT)/osc $(OUT)/tokens
	$(BATCH) -l ocra -f ocra-batch css           > $(OUT)/css/ocra.css
	$(BATCH) -l ocra -f ocra-batch tailwind      > $(OUT)/css/ocra-tailwind.css
	$(BATCH) -l ocra -f ocra-batch nvim          > $(OUT)/nvim/colors/ocra.lua
	$(BATCH) -l ocra -f ocra-batch tmux          > $(OUT)/tmux/ocra.conf
	$(BATCH) -l ocra -f ocra-batch tmux-light    > $(OUT)/tmux/ocra-light.conf
	$(BATCH) -l ocra -f ocra-batch ghostty       > "$(OUT)/ghostty/themes/Ocra Scura"
	$(BATCH) -l ocra -f ocra-batch ghostty-light > $(OUT)/ghostty/themes/Ocra
	$(BATCH) -l ocra -f ocra-batch wezterm       > "$(OUT)/wezterm/colors/Ocra Scura.toml"
	$(BATCH) -l ocra -f ocra-batch wezterm-light > $(OUT)/wezterm/colors/Ocra.toml
	$(BATCH) -l ocra -f ocra-batch claude        > $(OUT)/claude/themes/ocra.json
	$(BATCH) -l ocra -f ocra-batch claude-dark   > $(OUT)/claude/themes/ocra-scura.json
	$(BATCH) -l ocra -f ocra-batch osc           > $(OUT)/osc/ocra-scura
	$(BATCH) -l ocra -f ocra-batch osc-light     > $(OUT)/osc/ocra
	$(BATCH) -l ocra -f ocra-batch tokens        > $(OUT)/tokens/ocra.tokens.json
	$(BATCH) -l ocra -f ocra-batch tokens-dark   > $(OUT)/tokens/ocra-scura.tokens.json
	cp lisp/ocra.eld lisp/ocra-forma.eld $(OUT)/

clean:
	rm -rf _build lisp/*.elc

.PHONY: all compile test ocra out site clean

# The site, in _build/site: the pages of sito/, with every figure computed from the data.
site: compile
	$(BATCH) -l tools/sito.el -f ocra-sito-build
