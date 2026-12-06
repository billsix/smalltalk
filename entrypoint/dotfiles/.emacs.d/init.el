;; -*- lexical-binding: t; -*-
(package-initialize)
;; Byte-compile each vendored package that has no .elc yet, through package.el's own
;; compile (package-recompile), the same path package-install uses. The .elc land in
;; the bind-mounted elpa/ and persist, so later starts find them and compile nothing;
;; a package whose files cannot all compile (compat's compat-2x.el backports on a
;; newer Emacs) still gets its other .elc and is not retried on every start.
(dolist (entry package-alist)
  (let ((desc (cadr entry)))
    (unless (directory-files-recursively (package-desc-dir desc) "\\.elc\\'")
      (with-demoted-errors "Error while compiling: %S"
        (package-recompile desc)))))

(load-file "~/.emacs.d/helm.el")
(load-file "~/.emacs.d/preferences.el")

;; theme
(load-theme 'modus-vivendi t)

(global-auto-revert-mode)
(setq auto-revert-avoid-polling t)

;; This project is a C VM (libgst/) plus a Smalltalk kernel/packages (*.st).
;; The modernization work edits the C, so LSP is wired for C via clangd; .st
;; files get smalltalk-mode for syntax + indentation (no standard LSP server).

(require 'lsp-mode)

;; Show parameter names (and other inlay hints) at call sites.
(setq lsp-inlay-hint-enable t)
;; rust-analyzer: lsp-mode sends parameterHints false unless this is set.
(setq lsp-rust-analyzer-display-parameter-hints t)

(setq lsp-auto-guess-root nil)

(defun my-lsp-root (&rest _)
  "~/smalltalk")

(advice-add 'lsp--calculate-root :override #'my-lsp-root)

;; clangd LSP for the C sources. clangd reads build/compile_commands.json
;; (generated at image-build time with bear); if absent it still works with
;; reduced accuracy.
(use-package lsp-mode
  :hook ((c-mode c++-mode) . lsp)
  :commands lsp
  :init
  (setq lsp-clients-clangd-executable "clangd"
        lsp-enable-snippet nil
        lsp-prefer-capf t))

(use-package lsp-ui :commands lsp-ui-mode)

(use-package company
  :hook (after-init . global-company-mode)
  :config
  (setq company-minimum-prefix-length 1
        company-idle-delay 0.0))

(use-package clang-format
  :after cc-mode               ; c-mode-base-map is defined by cc-mode; wait for it
  :bind (:map c-mode-base-map
              ("C-c f" . clang-format-buffer)))

;; Smalltalk source files.
(use-package smalltalk-mode
  :mode ("\\.st\\'" . smalltalk-mode))
