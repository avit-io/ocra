;;; ocra-theme.el --- The colours of Ocra as two Emacs themes  -*- lexical-binding: t; -*-

;;; Commentary:
;; Ocra (ocra.el, ocra.eld) is the visual system of avit-io.  This module
;; makes two Emacs themes out of it: `ocra' (light) and `ocra-scura'
;; (dark), named as Ocra names them.  It was intonaco-ocra.el; it lives
;; here now, beside the palette, so that a change of colour and a change
;; of face are made in the same place.
;;
;; The idea of Ocra is that code is coloured by what the evaluator does
;; with it, not by the kind of word: a value (string, number, quoted
;; datum) is green earth, what gets applied is Prussian blue, special
;; forms and macros are bold ink, parentheses are muted.  Where a major
;; mode cannot say those roles (the classic Lisp modes), `ocra-lisp-mode'
;; says them; where a tree-sitter mode can, it says them at
;; `treesit-font-lock-level' 4.
;;
;; For beginners -- what reading this file teaches:
;;
;; - A "face" is the way Emacs draws a piece of text: colour, background,
;;   bold.  Everything on screen has one: `default' for normal text,
;;   `font-lock-string-face' for strings, `region' for the selection.
;;   M-x describe-face tells you all about a face.
;; - A theme is a named set of face settings.  It is turned on with
;;   `enable-theme' and off with `disable-theme'.
;; - The colours are not written in the code: they are read from a data
;;   file (ocra.eld) with `read'.  In Lisp a data file and a code file have
;;   the same shape: lists.
;; - The table `ocra-theme-faces' is data in its turn, and a function
;;   translates it into what Emacs wants.  To change a colour one changes
;;   a line of the table, not the code.
;;
;; A library: loading it only defines functions; the themes are born when
;; you call `ocra-theme-activate'.

;;; Code:

(require 'subr-x)
(require 'ocra)

;;;; Which role colours which face

(defconst ocra-theme-groups
  ;; ((TEXT BACKGROUND STYLES...) FACE...)
  '(;; Where one is
    ((ink selection)
     shr-selected-link tty-menu-selected-face tab-line-tab-current org-date-selected
     speedbar-selected-face shr-mark custom-button-pressed ido-only-match
     icomplete-vertical-selected-prefix-indicator-face ediff-current-diff-Ancestor
     magit-diff-lines-heading org-dispatcher-highlight smerge-base magit-diff-base-heading)
    ((ink selection bold)
     ediff-fine-diff-A ediff-fine-diff-B ediff-fine-diff-C ediff-fine-diff-Ancestor)
    ;; Under the pointer, or of the moment
    ((ink surface-sunken)
     tab-bar-tab-highlight tab-line-highlight tab-line-tab custom-button custom-button-mouse
     icon-button todo-button mode-line-highlight speedbar-highlight-face
     line-number-major-tick custom-comment widget-field widget-single-line-field todo-prefix-string
     eww-form-checkbox eww-form-file eww-form-select eww-form-submit eww-form-text
     eww-form-textarea nxml-glyph org-clock-overlay org-column org-column-title
     org-table-header table-cell message-separator ediff-even-diff-A ediff-even-diff-B
     ediff-even-diff-C ediff-even-diff-Ancestor)
    ((nil surface-sunken)
     diff-changed-unspecified pulse-highlight-face pulse-highlight-start-face
     magit-blame-highlight semantic-highlight-edits-face magit-diff-base-highlight
     org-agenda-restriction-lock todo-sorted-column)
    ((nil surface-raised)
     elisp-symbol-at-mouse semantic-highlight-func-current-tag-face
     semantic-decoration-on-private-members-face semantic-decoration-on-protected-members-face
     whitespace-hspace whitespace-space whitespace-tab whitespace-newline)
    ((ink surface-raised)
     tooltip tool-bar tty-menu-enabled-face edebug-disabled-breakpoint diary-button
     gnus-splash mm-uu-extract doc-view-svg-face ruler-mode-default ruler-mode-column-number
     ediff-odd-diff-A ediff-odd-diff-B ediff-odd-diff-C ediff-odd-diff-Ancestor)
    ((ink-muted surface-raised)
     tab-line tab-line-tab-inactive tab-line-tab-inactive-alternate tty-menu-disabled-face
     line-number-minor-tick diff-header log-view-message ruler-mode-fringes ruler-mode-margins
     ruler-mode-pad smerge-markers eshell-ls-unreadable)
    ;; Fields to tell apart, in a search or by hand
    ((ink search) gnus-emphasis-highlight-words hi-yellow
     hi-green todo-search reb-match-0 magit-diff-base)
    ((ink surface-lead)
     isearch-group-1 hi-blue hi-aquamarine reb-match-1 custom-changed custom-modified custom-set
     custom-themed)
    ((ink surface-lead-strong) isearch-group-2 hi-pink hi-salmon reb-match-2 reb-match-3)
    ;; What went wrong, or will not be undone
    ((on-primary cinabro)
     isearch-fail custom-invalid dired-broken-symlink ert-test-result-unexpected whitespace-trailing
     whitespace-big-indent whitespace-missing-newline-at-eof transient-disabled-suffix ido-indicator)
    ((nil cinabro) whitespace-space-before-tab whitespace-space-after-tab makefile-space)
    ((cinabro nil)
     confusingly-reordered diff-indicator-removed magit-diff-removed-indicator
     magit-diffstat-removed magit-bisect-bad magit-reflog-reset magit-sequence-drop
     magit-signature-revoked llama-deleted-argument org-mode-line-clock-overrun
     org-scheduled-previously org-upcoming-deadline eww-invalid-certificate epa-mark todo-mark
     erc-error-face eshell-ls-missing image-dired-thumb-flagged proced-memory-high-usage
     proced-uninterruptible-sleep-status-code racket-debug-break-expression-face
     package-mark-delete-line tab-line-close-highlight transient-key-exit elisp-condition
     ruler-mode-comment-column ruler-mode-fill-column ruler-mode-goal-column rcirc-server-prefix)
    ((cinabro nil bold)
     diff-error custom-rogue minibuffer-nonselected magit-process-ng magit-signature-bad
     magit-diff-our-heading todo-diary-expired)
    ((cinabro surface-sunken)
     diff-refine-removed smerge-refined-removed ediff-current-diff-A)
    ((cinabro surface-raised) smerge-upper)
    ;; What went well, or is new
    ((on-primary terraverde) ert-test-result-expected transient-enabled-suffix)
    ((terraverde nil)
     diff-indicator-added magit-diff-added-indicator magit-diffstat-added magit-bisect-good
     magit-reflog-cherry-pick magit-reflog-commit magit-reflog-merge magit-sequence-stop
     magit-signature-good org-agenda-done org-headline-done org-scheduled org-scheduled-today
     eww-valid-certificate epa-validity-high custom-state package-mark-install-line
     proced-memory-low-usage proced-run-status-code eshell-ls-executable transient-key-stay
     todo-done)
    ((terraverde nil bold) magit-process-ok magit-diff-their-heading)
    ((terraverde surface-sunken)
     diff-refine-added smerge-refined-added ediff-current-diff-B)
    ((terraverde surface-raised) smerge-lower)
    ;; What is to be noticed
    ((syn-special surface-sunken) diff-refine-changed ediff-current-diff-C whitespace-line)
    ((syn-special nil)
     bookmark-face diff-indicator-changed magit-diff-base-indicator magit-bisect-skip
     magit-cherry-equivalent magit-reflog-amend magit-reflog-rebase magit-signature-expired
     magit-signature-untrusted magit-signature-error magit-sequence-part magit-tag
     magit-diff-file-heading-selection magit-diff-hunk-heading-selection
     magit-section-heading-selection diary holiday escape-glyph homoglyph nobreak-hyphen
     nobreak-space elisp-rx sh-quoted-exec widget-button-pressed custom-button-pressed-unraised
     epa-validity-medium hi-red-b ibuffer-locked-buffer image-dired-thumb-mark info-menu-star
     org-ellipsis org-formula org-headline-todo org-time-grid proced-memory-medium-usage
     proced-emacs-pid eshell-ls-backup eshell-ls-special transient-key-return
     transient-mismatched-key transient-nonstandard-key transient-key-stack todo-top-priority
     ruler-mode-current-column ruler-mode-tab-stop rcirc-nick-in-message
     erc-direct-msg-face erc-nick-msg-face whitespace-empty whitespace-indentation
     gnus-summary-normal-ticked)
    ;; Names: what is applied, followed, opened
    ((syn-apply nil)
     epa-field-name org-date org-sexp-date org-footnote org-table ido-subdir racket-doc-link-face
     speedbar-tag-face magit-reflog-checkout magit-sequence-head hi-blue-b proced-pid
     proced-executable proced-session-leader-pid message-header-newsgroups
     gnus-header-newsgroups erc-my-nick-face
     rcirc-my-nick transient-key-recurse elisp-unknown-call gnus-summary-normal-ancient)
    ((syn-apply nil bold)
     custom-group-tag custom-variable-tag org-agenda-structure which-func edmacro-label
     speedbar-directory-face eshell-prompt rcirc-prompt erc-prompt-face message-header-to
     info-title-1 info-title-2)
    ((syn-type nil italic) elisp-major-mode-name elisp-symbol-role)
    ((syn-type nil bold) custom-group-tag-1 elisp-symbol-role-definition)
    ((syn-type nil underline) link-visited)
    ((syn-type nil)
     magit-cherry-unmatched magit-reflog-other magit-reflog-remote hi-green-b
     message-header-cc message-mml mm-command-output todo-category-string proced-ppid proced-pgrp
     proced-sess rcirc-other-nick eshell-ls-archive makefile-makepp-perl)
    ((syn-member nil)
     magit-log-author gnus-header-name gnus-header-content message-header-name
     message-header-other message-header-xheader
     erc-input-face speedbar-button-face proced-cpu proced-mem)
    ((syn-value nil) sh-heredoc epa-string epa-field-body org-latex-and-related)
    ((syn-value surface-sunken) racket-doc-litchar-face)
    ((ink nil bold)
     message-header-subject gnus-header-subject gnus-header-from info-node
     diff-file-header log-view-file speedbar-file-face
     rcirc-bright-nick)
    ;; What steps back
    ((ink-muted nil)
     completion-preview-common custom-comment-tag custom-variable-obsolete widget-documentation
     icomplete-vertical-unselected-prefix-indicator-face image-dired-thumb-header-file-size
     magit-diff-context magit-dimmed magit-log-date magit-log-graph magit-refname
     org-agenda-dimmed-todo-face org-drawer eshell-ls-clutter eshell-ls-product eshell-ls-readonly
     proced-interruptible-sleep-status-code proced-time-colon erc-notice-face rcirc-server
     todo-archived-only todo-done-sep todo-nondiary transient-higher-level transient-key-noop
     gnus-group-mail-1-empty gnus-group-mail-2-empty gnus-group-mail-3-empty
     gnus-group-mail-low-empty gnus-group-news-1-empty gnus-group-news-2-empty
     gnus-group-news-low-empty gnus-summary-cancelled gnus-summary-normal-read
     gnus-summary-normal-undownloaded message-cited-text-1 message-cited-text-2
     message-cited-text-3 message-cited-text-4)
    ((syn-comment nil italic) todo-comment)
    ((surface nil) org-hide)
    ;; Lines drawn, not read
    ((syn-paren nil)
     separator-line speedbar-separator-face window-divider window-divider-first-pixel
     window-divider-last-pixel)
    ((nil ink-muted) corfu-bar))
  "The faces that come with colours of their own, by the role they wear.
Nothing in Emacs is left in the colours of another palette: a test looks for
the face that would be.")

(defconst ocra-theme-faces
  ;; (FACE TEXT BACKGROUND STYLES...)
  ;; TEXT and BACKGROUND are Ocra names, (ansi N) for one of the sixteen
  ;; terminal colours, or nil for "leave as it is".  The STYLES are
  ;; words: bold, italic, underline, or (wave COLOUR) for the wavy
  ;; underline of errors.
  (append
   '(;; The page
    (default                         ink            surface)
    ;; Where one is, as in tmux: the cursor is focus, the current tab or row ink on selection.
    ;; Not primary, which on the light ground is ink: a black bar.
    (cursor                          nil            focus)
    (region                          ink            selection)
    (secondary-selection             nil            surface-sunken)
    (highlight                       nil            surface-raised)
    (hl-line                         nil            surface-raised)
    (shadow                          ink-muted      nil)
    (fringe                          ink-muted      surface)
    (vertical-border                 syn-paren      nil)
    (line-number                     syn-paren      surface)
    (line-number-current-line        ink            surface      bold)
    (fill-column-indicator           syn-paren      nil)
    (trailing-whitespace             nil            cinabro)
    (link                            syn-apply      nil          underline)
    (minibuffer-prompt               syn-keyword    nil          bold)
    (header-line                     ink            surface-lead)
    (mode-line                       ink            surface-raised)
    (mode-line-active                ink            surface-raised)
    (mode-line-inactive              ink-muted      surface)
    (mode-line-buffer-id             ink            nil          bold)
    (tab-bar                         ink-muted      surface-raised)
    (tab-bar-tab                     ink            selection    bold)
    (tab-bar-tab-inactive            ink-muted      surface-raised)
    (help-key-binding                ink            surface-sunken)
    ;; Outcomes: always with a word next to them, never colour alone
    (error                           cinabro        nil          bold)
    (warning                         syn-special    nil          bold)
    (success                         terraverde     nil          bold)
    ;; Searching: a pale green field, so search and selection do not blur
    (isearch                         on-primary     primary      bold)
    (lazy-highlight                  ink            search)
    (match                           ink            search)
    (show-paren-match                ink            surface-sunken bold)
    (show-paren-mismatch             on-primary     cinabro      bold)
    ;; Code, according to eval/apply
    (font-lock-comment-face          syn-comment    nil          italic)
    (font-lock-comment-delimiter-face syn-comment   nil          italic)
    (font-lock-doc-face              syn-comment    nil          italic)
    (font-lock-doc-markup-face       syn-special    nil          italic)
    (font-lock-string-face           syn-value      nil)
    (font-lock-constant-face         syn-value      nil)
    (font-lock-number-face           syn-value      nil)
    (font-lock-keyword-face          syn-keyword    nil          bold)
    (font-lock-builtin-face          syn-keyword    nil          bold)
    (font-lock-function-name-face    syn-apply      nil          bold)
    (font-lock-function-call-face    syn-apply      nil)
    (font-lock-variable-name-face    ink            nil          bold)
    (font-lock-variable-use-face     ink            nil)
    (font-lock-property-name-face    syn-member     nil)
    (font-lock-property-use-face     syn-member     nil)
    (font-lock-type-face             syn-type       nil          italic)
    (font-lock-warning-face          syn-special    nil          bold)
    (font-lock-preprocessor-face     syn-special    nil)
    (font-lock-escape-face           syn-special    nil)
    (font-lock-negation-char-face    syn-special    nil)
    (font-lock-regexp-grouping-backslash syn-special nil)
    (font-lock-regexp-grouping-construct syn-special nil         bold)
    (font-lock-operator-face         ink            nil)
    (font-lock-bracket-face          syn-paren      nil)
    (font-lock-delimiter-face        syn-paren      nil)
    (font-lock-punctuation-face      syn-paren      nil)
    (font-lock-misc-punctuation-face syn-paren      nil)
    (elisp-shorthand-font-lock-face  syn-special    nil)
    ;; Racket: its own faces, for what the evaluator does there too
    (racket-keyword-argument-face    syn-special    nil)
    (racket-selfeval-face            syn-value      nil)
    (racket-reader-quoted-symbol-face syn-value     nil)
    (racket-reader-syntax-quoted-symbol-face syn-value nil)
    (racket-here-string-face         syn-value      nil)
    (racket-xp-def-face              nil            surface-sunken)
    (racket-xp-use-face              nil            surface-sunken)
    (racket-xp-unused-face           ink-muted      nil          italic)
    (racket-xp-error-face            nil            nil          (wave cinabro))
    (ocra-lisp-clause-face           syn-special    nil)
    ;; Agda: its colouring is semantic, sent by the type checker, so every
    ;; name has its role for sure. A function is applied; a constructor
    ;; makes a value, as a quoted datum does; datatypes, records and modules
    ;; are types; a postulate is the exceptional case. Agda's own colours
    ;; (orange, purple, medium blue) are replaced, all of them. Problems are
    ;; wavy lines, as in Flymake; an unsolved meta is ink on ochre, as the
    ;; selection, where Agda puts yellow; what is being checked leads.
    (agda2-highlight-keyword-face                syn-keyword nil     bold)
    (agda2-highlight-string-face                 syn-value   nil)
    (agda2-highlight-number-face                 syn-value   nil)
    (agda2-highlight-symbol-face                 syn-paren   nil)
    (agda2-highlight-primitive-type-face         syn-type    nil     italic)
    (agda2-highlight-bound-variable-face         ink         nil)
    (agda2-highlight-generalizable-variable-face ink         nil)
    (agda2-highlight-inductive-constructor-face  syn-value   nil)
    (agda2-highlight-coinductive-constructor-face syn-value  nil     italic)
    (agda2-highlight-datatype-face               syn-type    nil     italic)
    (agda2-highlight-record-face                 syn-type    nil     italic)
    (agda2-highlight-module-face                 syn-type    nil     italic)
    (agda2-highlight-field-face                  syn-member  nil)
    (agda2-highlight-function-face               syn-apply   nil)
    (agda2-highlight-primitive-face              syn-apply   nil)
    (agda2-highlight-macro-face                  syn-keyword nil     bold)
    (agda2-highlight-postulate-face              syn-special nil)
    (agda2-highlight-pragma-face                 syn-special nil)
    (agda2-highlight-dotted-face                 ink-muted   nil)
    (agda2-highlight-operator-face               nil         nil)
    (agda2-highlight-error-face                  cinabro     nil     (wave cinabro))
    (agda2-highlight-error-warning-face          nil         nil     (wave cinabro))
    (agda2-highlight-unsolved-meta-face          ink         selection)
    (agda2-highlight-unsolved-constraint-face    ink         selection)
    (agda2-highlight-termination-problem-face    nil         nil     (wave syn-special))
    (agda2-highlight-positivity-problem-face     nil         nil     (wave syn-special))
    (agda2-highlight-coverage-problem-face       nil         nil     (wave syn-special))
    (agda2-highlight-incomplete-pattern-face     nil         nil     (wave syn-special))
    (agda2-highlight-confluence-problem-face     nil         nil     (wave syn-special))
    (agda2-highlight-instance-problem-face       nil         nil     (wave syn-special))
    (agda2-highlight-missing-definition-face     nil         nil     (wave syn-special))
    (agda2-highlight-shadowing-in-telescope-face nil         nil     (wave ink-muted))
    (agda2-highlight-cosmetic-problem-face       nil         nil     (wave ink-muted))
    (agda2-highlight-deadcode-face               ink-muted   nil     italic)
    (agda2-highlight-catchall-clause-face        nil         surface-raised)
    (agda2-highlight-typechecks-face             nil         surface-lead)
    ;; Headings: Ocra's Title is bold ink; the levels below take the code
    ;; roles in turn, so that a level is told by colour and by weight.
    (outline-1                       syn-keyword    nil          bold)
    (outline-2                       syn-apply      nil          bold)
    (outline-3                       syn-type       nil          bold)
    (outline-4                       syn-special    nil          bold)
    (outline-5                       syn-keyword    nil)
    (outline-6                       syn-apply      nil)
    (outline-7                       syn-type       nil)
    (outline-8                       syn-special    nil)
    (org-document-title              syn-keyword    nil          bold)
    (org-document-info               syn-comment    nil)
    (org-meta-line                   syn-comment    nil)
    (org-block                       nil            surface-sunken)
    (org-block-begin-line            syn-comment    surface-sunken)
    (org-block-end-line              syn-comment    surface-sunken)
    (org-code                        syn-value      nil)
    (org-verbatim                    syn-value      nil)
    (org-link                        syn-apply      nil          underline)
    (org-todo                        cinabro        nil          bold)
    (org-done                        terraverde     nil          bold)
    (markdown-header-face            syn-keyword    nil          bold)
    (markdown-code-face              nil            surface-sunken)
    (markdown-inline-code-face       syn-value      nil)
    ;; Completion (the place of Telescope)
    (completions-common-part         syn-apply      nil          bold)
    (completions-first-difference    syn-special    nil          bold)
    (completions-annotations         ink-muted      nil          italic)
    (vertico-current                 ink            selection)
    (corfu-default                   ink            surface-raised)
    (corfu-current                   ink            selection)
    (corfu-border                    nil            ink-muted)
    (orderless-match-face-0          syn-apply      nil          bold)
    (orderless-match-face-1          syn-type       nil          bold)
    (orderless-match-face-2          syn-special    nil          bold)
    (orderless-match-face-3          terraverde     nil          bold)
    (marginalia-documentation        ink-muted      nil          italic)
    (which-key-key-face              syn-apply      nil          bold)
    ;; Diagnostics, compilation, diffs, git
    (flymake-error                   nil            nil          (wave cinabro))
    (flymake-warning                 nil            nil          (wave syn-special))
    (flymake-note                    nil            nil          (wave ink-muted))
    (eglot-highlight-symbol-face     nil            surface-sunken bold)
    (eglot-inlay-hint-face           ink-muted      surface-raised italic)
    (eglot-diagnostic-tag-unnecessary-face ink-muted nil         italic)
    ;; The language server's semantic tokens (Emacs 31): Eglot lays them over
    ;; the mode's own colours, so a word here has the role it has there. A call
    ;; is applied, not born, and is not bold: what is born is bold because the
    ;; server says definition or declaration, whatever its kind. The other
    ;; modifiers say nothing of the role, and leave the kind as it is.
    (eglot-semantic-function         syn-apply      nil)
    (eglot-semantic-method           syn-apply      nil)
    (eglot-semantic-macro            syn-keyword    nil          bold)
    (eglot-semantic-keyword          syn-keyword    nil          bold)
    (eglot-semantic-modifier         syn-keyword    nil          bold)
    (eglot-semantic-decorator        syn-special    nil)
    (eglot-semantic-variable         ink            nil)
    (eglot-semantic-parameter        ink            nil)
    (eglot-semantic-event            ink            nil)
    (eglot-semantic-operator         ink            nil)
    (eglot-semantic-property         syn-member     nil)
    (eglot-semantic-enumMember       syn-value      nil)
    (eglot-semantic-string           syn-value      nil)
    (eglot-semantic-number           syn-value      nil)
    (eglot-semantic-regexp           syn-value      nil)
    (eglot-semantic-comment          syn-comment    nil          italic)
    (eglot-semantic-namespace        syn-type       nil          italic)
    (eglot-semantic-type             syn-type       nil          italic)
    (eglot-semantic-class            syn-type       nil          italic)
    (eglot-semantic-enum             syn-type       nil          italic)
    (eglot-semantic-interface        syn-type       nil          italic)
    (eglot-semantic-struct           syn-type       nil          italic)
    (eglot-semantic-typeParameter    syn-type       nil          italic)
    (eglot-semantic-definition       nil            nil          bold)
    (eglot-semantic-declaration      nil            nil          bold)
    (eglot-semantic-readonly         nil            nil)
    (eglot-semantic-static           nil            nil)
    (eglot-semantic-abstract         nil            nil)
    (eglot-semantic-async            nil            nil)
    (eglot-semantic-modification     nil            nil)
    (eglot-semantic-documentation    nil            nil)
    (eglot-semantic-defaultLibrary   nil            nil)
    (compilation-error               cinabro        nil          bold)
    (compilation-warning             syn-special    nil          bold)
    (compilation-info                terraverde     nil)
    (compilation-line-number         syn-paren      nil)
    (compilation-mode-line-fail      cinabro        nil          bold)
    (compilation-mode-line-exit      terraverde     nil          bold)
    (diff-added                      terraverde     nil)
    (diff-removed                    cinabro        nil)
    (diff-changed                    syn-special    nil)
    (magit-section-highlight         nil            surface-raised)
    (magit-section-heading           syn-special    nil          bold)
    (magit-branch-local              syn-apply      nil)
    (magit-branch-remote             terraverde     nil)
    (magit-hash                      ink-muted      nil)
    (magit-diff-file-heading         ink            nil          bold)
    (magit-diff-hunk-heading         ink-muted      surface-sunken)
    (magit-diff-hunk-heading-highlight ink          surface-sunken bold)
    (magit-diff-context-highlight    nil            surface-raised)
    (magit-diff-added                terraverde     nil)
    (magit-diff-removed              cinabro        nil)
    (magit-diff-added-highlight      terraverde     surface-raised)
    (magit-diff-removed-highlight    cinabro        surface-raised)
    (dired-directory                 ink            nil          bold)
    ;; The sixteen colours of the terminal, for what the commands print
    ;; (compilation buffers, shells): the same Ocra gives tmux and Ghostty.
    (ansi-color-black                (ansi 0)       (ansi 0))
    (ansi-color-red                  (ansi 1)       (ansi 1))
    (ansi-color-green                (ansi 2)       (ansi 2))
    (ansi-color-yellow               (ansi 3)       (ansi 3))
    (ansi-color-blue                 (ansi 4)       (ansi 4))
    (ansi-color-magenta              (ansi 5)       (ansi 5))
    (ansi-color-cyan                 (ansi 6)       (ansi 6))
    (ansi-color-white                (ansi 7)       (ansi 7))
    (ansi-color-bright-black         (ansi 8)       (ansi 8))
    (ansi-color-bright-red           (ansi 9)       (ansi 9))
    (ansi-color-bright-green         (ansi 10)      (ansi 10))
    (ansi-color-bright-yellow        (ansi 11)      (ansi 11))
    (ansi-color-bright-blue          (ansi 12)      (ansi 12))
    (ansi-color-bright-magenta       (ansi 13)      (ansi 13))
    (ansi-color-bright-cyan          (ansi 14)      (ansi 14))
    (ansi-color-bright-white         (ansi 15)      (ansi 15)))
   (seq-mapcat (pcase-lambda (`(,roles . ,faces))
                 (seq-map (lambda (face) (cons face roles)) faces))
               ocra-theme-groups))
  "For each Emacs face, the roles of Ocra that colour it.
It is the same table Ocra keeps for Neovim (`ocra-nvim-groups'), with
the names of Emacs's faces.")

;;;; From the table to Emacs's specs

(defun ocra-theme--color (spec variant)
  "The colour of SPEC in VARIANT: an Ocra name, or (ansi N)."
  (pcase spec
    (`(ansi ,n) (nth n (ocra-ansi-of variant)))
    ((pred symbolp) (or (ocra-color spec variant)
                        (error "Ocra has no colour `%s'" spec)))
    (_ (error "Not a colour of Ocra: %S" spec))))

(defun ocra-theme--attributes (row variant)
  "Translate a ROW of the table into face attributes for VARIANT.
Return a plist, for instance (:foreground \"#15130f\" :weight bold)."
  ;; `pcase-let' takes the row apart, like a Racket `match': the first
  ;; element is ignored (_), then text, background and the rest.
  (pcase-let ((`(,_ ,text ,background . ,styles) row))
    (let ((color (lambda (spec) (ocra-theme--color spec variant))))
      ;; `append' glues lists together; a nil piece disappears.
      (append
       (and text       (list :foreground (funcall color text)))
       (and background (list :background (funcall color background)))
       ;; `seq-mapcat' applies the function to each style and glues the results.
       (seq-mapcat (lambda (style)
                     (pcase style
                       ('bold      (list :weight 'bold))
                       ('italic    (list :slant 'italic))
                       ('underline (list :underline t))
                       (`(wave ,name) (list :underline
                                            (list :style 'wave
                                                  :color (funcall color name))))
                       (_ (error "Unknown style: %S" style))))
                   styles)))))

(defun ocra-theme-specs (variant)
  "Every face spec of the theme in the VARIANT `light' or `dark'.
The result has the shape `custom-theme-set-faces' wants:
\((FACE ((t ATTRIBUTES))) ...)."
  (mapcar (lambda (row)
            ;; The backquote (`) builds a list with holes; ,x fills a
            ;; hole with the value of x.
            `(,(car row) ((t ,@(ocra-theme--attributes row variant)))))
          ocra-theme-faces))

;;;; The two themes

(defconst ocra-theme-names
  '((light . ocra) (dark . ocra-scura))
  "Variant → name of the theme, as Ocra names them.")

(defun ocra-theme--define (variant)
  "Create (or recreate) the theme of VARIANT and return its name."
  (let ((theme (alist-get variant ocra-theme-names)))
    ;; These three calls are what the `deftheme' macro does for us when
    ;; the name is written in the code; here the name is a value.
    (custom-declare-theme theme (custom-make-theme-feature theme)
                          (format "Ocra %s, from avit-io/ocra." variant))
    ;; `apply' calls the function with the elements of the list as
    ;; arguments: (f theme s1 s2 ...) instead of (f theme (s1 s2 ...)).
    (apply #'custom-theme-set-faces theme (ocra-theme-specs variant))
    (provide-theme theme)
    theme))

(defvar ocra-theme-variant nil
  "The variant turned on: `light', `dark' or nil.")

(defun ocra-theme-state-file ()
  "Where Ocra is kept light or dark: $XDG_STATE_HOME/ocra/mode."
  (expand-file-name "ocra/mode" (or (getenv "XDG_STATE_HOME") "~/.local/state")))

(defun ocra-theme-variant-at-startup ()
  "The variant to start with: what the file ocra/mode says, or `dark'.
It is where Ocra is kept light or dark for everything that wears it,
the terminal and tmux as well as the editors: whoever changes it writes
`light' or `dark' there."
  (let ((file (ocra-theme-state-file)))
    (if (and (file-readable-p file)
             (equal (string-trim (with-temp-buffer
                                   (insert-file-contents file)
                                   (buffer-string)))
                    "light"))
        'light
      'dark)))

;;;###autoload
(defun ocra-theme-activate (variant)
  "Turn on the Ocra theme in the VARIANT `light' or `dark'.
Turn the other themes off first, because themes in Emacs add up."
  (interactive
   (list (intern (completing-read "Ocra: " '("dark" "light") nil t))))
  (mapc #'disable-theme custom-enabled-themes)
  (enable-theme (ocra-theme--define variant))
  (setq ocra-theme-variant variant))

;;;###autoload
(defun ocra-theme-toggle ()
  "Switch from dark Ocra to light Ocra and back."
  (interactive)
  (ocra-theme-activate (if (eq ocra-theme-variant 'dark) 'light 'dark)))

(provide 'ocra-theme)
;;; ocra-theme.el ends here
