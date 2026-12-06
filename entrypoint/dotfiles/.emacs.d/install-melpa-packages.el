;; -*- lexical-binding: t; -*-
(require 'package)
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)
(package-initialize)

(setq package-selected-packages
      '(lsp-mode
        clang-format
        smalltalk-mode
        yasnippet
        helm-lsp
        projectile
        hydra
        flycheck
        company
        which-key
        helm-xref

        lsp-ui
        magit
        markdown-mode
        ))

(when (cl-find-if-not #'package-installed-p package-selected-packages)
  (package-refresh-contents)
  (mapc #'package-install package-selected-packages))
