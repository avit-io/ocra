;;; ocra-libro.el --- A folder of Org as a site, in Ocra  -*- lexical-binding: t; -*-

;;; Commentary:
;; A book, or a guide, is a folder of Org: README.org is its index, and
;; every other file a chapter, in the order of their names.  This writes
;; it as a site: a page a chapter, ocra.css, and libro.css, which says
;; where things go.
;;
;;   emacs --batch -Q -L lisp -l ocra-libro -f ocra-libro-batch FOLDER DEST
;;
;; Nothing is said twice, or outside the book: the name of the book is the
;; title of README.org, and two keywords more are read, if they are there:
;;
;;   #+repository: https://…    in README.org: a link on top of every page
;;   #+nav: Prenderne una       in a chapter: a link to it on top of every page
;;
;; A drawing in SVG is put in the page, so it reads the tokens and has the
;; theme.  A link to what the site has not stops the build.  Nothing
;; is evaluated: the answers under the examples are those in the files.

;;; Code:

(require 'ox-html)
(require 'seq)
(require 'subr-x)
(require 'url-parse)
(require 'ocra)
(require 'ocra-html)

;;;; The book, as a value

(defun ocra-libro--keywords (file)
  "The keywords of FILE that are read here: an alist, upper case names."
  (with-temp-buffer
    (insert-file-contents file)
    (delay-mode-hooks (org-mode))
    (org-collect-keywords '("TITLE" "NAV" "REPOSITORY"))))

(defun ocra-libro--page-of (file)
  "The name of the page of FILE, a chapter."
  (concat (if (equal (file-name-base file) "README") "index" (file-name-base file)) ".html"))

(defun ocra-libro-read (folder)
  "The book in FOLDER: (libro TITLE REPOSITORY CHAPTERS).
Each chapter is (FILE PAGE NAV): NAV is how it is called on top of the pages,
or nil.  The index is the first."
  (let* ((index (expand-file-name "README.org" folder))
         (said (lambda (keyword keywords) (cadr (assoc keyword keywords))))
         (keywords (if (file-readable-p index) (ocra-libro--keywords index)
                     (error "No README.org in %s: it is the index of the book" folder)))
         (title (or (funcall said "TITLE" keywords)
                    (error "%s has no title: it is the name of the book" index))))
    (list 'libro title (funcall said "REPOSITORY" keywords)
          (cons (list index "index.html" title)
                (seq-map (lambda (file)
                           (list file (ocra-libro--page-of file)
                                 (funcall said "NAV" (ocra-libro--keywords file))))
                         (remove index (directory-files folder t "\\`[^.].*\\.org\\'")))))))

;;;; A page

(defun ocra-libro--repository-name (url)
  "How the site at URL is called."
  (pcase (url-host (url-generic-parse-url url))
    ("github.com" "GitHub")
    (host host)))

(defun ocra-libro-nav (book page)
  "What is on top of PAGE of BOOK: the way to the index, the chapters, the source."
  (pcase-let ((`(libro ,_ ,repository ,chapters) book))
    (concat
     "<nav>"
     (mapconcat (pcase-lambda (`(,_ ,to ,name))
                  (if name
                      (format "<a href=\"%s\"%s>%s</a>" to
                              (if (equal to page) " aria-current=\"page\"" "")
                              (ocra-html-esc name))
                    ""))
                chapters "")
     (if repository
         (format "<a href=\"%s\">%s</a>" (ocra-html-esc repository)
                 (ocra-html-esc (ocra-libro--repository-name repository)))
       "")
     "</nav>")))

(defun ocra-libro--src-block (block _contents _info)
  "BLOCK, a piece of code, coloured by Emacs."
  (ocra-html-code (org-element-property :value block)
                  (or (org-element-property :language block) "text")))

(defun ocra-libro--place (path option)
  "The page of PATH, a chapter, and the section OPTION says, as an address.
OPTION is what a link has after ::, as \"*Title\", or nil."
  (unless (file-exists-p path)
    (error "A link to %s, which is not there" path))
  (concat (ocra-libro--page-of path)
          (pcase option
            ((rx bos "*" (let title (+ anything)))
             (concat "#" (with-temp-buffer
                           (insert-file-contents path)
                           (delay-mode-hooks (org-mode))
                           (ocra-html-ids)
                           (or (ocra-html-id-of title)
                               (error "A link to %s, which has no section %s" path title)))))
            ((rx bos "#" (+ anything)) option)
            (_ ""))))

(defun ocra-libro--file-link (link contents)
  "LINK to a file of the book: a chapter is its page, a drawing is put here.
Another file is not on the site, though it may be beside the book."
  (let ((path (org-element-property :path link)))
    (pcase (and (not (file-name-directory path)) (file-name-extension path))
      ("svg" (with-temp-buffer (insert-file-contents path) (string-trim (buffer-string))))
      ("org" (format "<a href=\"%s\">%s</a>"
                     (ocra-libro--place path (org-element-property :search-option link))
                     (or contents (ocra-html-esc path))))
      (_ (error "A link to %s, which the site has not: give its address" path)))))

(defun ocra-libro--link (link contents info)
  "LINK as Org writes it, but for a file of the book."
  (if (equal (org-element-property :type link) "file")
      (ocra-libro--file-link link contents)
    (org-html-link link contents info)))

(org-export-define-derived-backend 'ocra-libro 'html
  :translate-alist '((src-block . ocra-libro--src-block)
                     (link . ocra-libro--link)))

(defun ocra-libro--settled (html)
  "HTML as Org writes it, with what a page of Ocra has otherwise.
Org writes a bare <table> in html5, and Ocra's tables are .table; and it gives
a figure or a block an id by chance, that no link names: the same book would
be another site each time."
  (replace-regexp-in-string
   " id=\"org[0-9a-f]\\{7\\}\"" ""
   (string-replace "<table>" "<table class=\"table\">" html)))

(defconst ocra-libro--head
  (concat "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n"
          "<link rel=\"stylesheet\" href=\"ocra.css\">\n"
          "<link rel=\"stylesheet\" href=\"libro.css\">")
  "What every page has in its head.")

(defun ocra-libro-page (book chapter)
  "The page of CHAPTER, one of BOOK, as text."
  (pcase-let ((`(,file ,page ,_) chapter))
    (with-temp-buffer
      (insert-file-contents file)
      (let ((default-directory (file-name-directory file))
            (org-export-use-babel nil)
            (org-html-prefer-user-labels t))
        (delay-mode-hooks (org-mode))
        (ocra-html-ids)
        (ocra-libro--settled
         (org-export-as
          'ocra-libro nil nil nil
          (list :language "it"
                :html-doctype "html5"
                :html-html5-fancy t
                :html-head ocra-libro--head
                :html-head-include-default-style nil
                :html-head-include-scripts nil
                :html-preamble (ocra-libro-nav book page)
                :html-postamble nil
                :time-stamp-file nil
                :section-numbers nil
                :with-toc (if (equal page "index.html") nil 2))))))))

;;;; The site

(defun ocra-libro-css ()
  "The stylesheet of a book, beside this file, with its media queries filled."
  (with-temp-buffer
    (insert-file-contents (expand-file-name "ocra-libro.css" ocra--directory))
    (ocra-html-fill (buffer-string))))

(defun ocra-libro-build (folder dest)
  "Write the book in FOLDER as a site, in DEST."
  (let ((book (ocra-libro-read (file-name-as-directory (expand-file-name folder))))
        (coding-system-for-write 'utf-8-unix))
    (make-directory dest t)
    (seq-do (pcase-lambda (`(,name . ,text))
              (write-region text nil (expand-file-name name dest) nil 'silent)
              (message "%s" name))
            (append (seq-map (lambda (chapter) (cons (nth 1 chapter) (ocra-libro-page book chapter)))
                             (nth 3 book))
                    (list (cons "ocra.css" (ocra-css))
                          (cons "libro.css" (ocra-libro-css)))))))

(defun ocra-libro-batch ()
  "Build the site of the book the command line names: FOLDER DEST."
  (pcase command-line-args-left
    (`(,folder ,dest)
     (setq command-line-args-left nil)
     (condition-case failure (ocra-libro-build folder dest)
       (error (message "%s" (error-message-string failure)) (kill-emacs 1))))
    (_ (message "ocra-libro-batch FOLDER DEST") (kill-emacs 2))))

(provide 'ocra-libro)
;;; ocra-libro.el ends here
