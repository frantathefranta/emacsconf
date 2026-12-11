;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Place your private configuration here! Remember, you do not need to run 'doom
;; sync' after modifying this file!


;; Some functionality uses this to identify you, e.g. GPG configuration, email
;; clients, file templates and snippets. It is optional.
(setq user-full-name "Franta Bartik"
      user-mail-address "fb@franta.us")
;; Doom exposes five (optional) variables for controlling fonts in Doom:
;;
;; - `doom-font' -- the primary font to use
;; - `doom-variable-pitch-font' -- a non-monospace font (where applicable)
;; - `doom-big-font' -- used for `doom-big-font-mode'; use this for
;;   presentations or streaming.
;; - `doom-unicode-font' -- for unicode glyphs
;; - `doom-serif-font' -- for the `fixed-pitch-serif' face
;;
;; See 'C-h v doom-font' for documentation and more examples of what they
;; accept. For example:
;;
(when (doom-font-exists-p "Aporetic Sans Mono")
  (setq doom-font                (font-spec :name "Aporetic Sans Mono" :width 'regular :size 18 :slant 'normal)))
;; Maximize new macOS frames without entering native fullscreen.
(when (eq system-type 'darwin)
  (setf (alist-get 'fullscreen default-frame-alist) 'maximized))

;; Daemon startup has no graphical frame in which to initialize icon fonts.
(defun franta/load-fonts-in-client (frame)
  "Reload Doom fonts when graphical client FRAME is created."
  (when (display-graphic-p frame)
    (with-selected-frame frame
      (setq doom-font (font-spec :name "Aporetic Sans Mono" :width 'regular :size 18 :slant 'normal))
      (doom/reload-font))))
(add-hook 'after-make-frame-functions #'franta/load-fonts-in-client)

(when (doom-font-exists-p "ETBembo")
  (setq doom-variable-pitch-font (font-spec :name "ETBembo")))

(setq shell-file-name (executable-find "bash"))

;;
;; If you or Emacs can't find your font, use 'M-x describe-font' to look them
;; up, `M-x eval-region' to execute elisp code, and 'M-x doom/reload-font' to
;; refresh your font settings. If Emacs still can't find your font, it likely
;; wasn't installed correctly. Font issues are rarely Doom issues!

;; There are two ways to load a theme. Both assume the theme is installed and
;; available. You can either set `doom-theme' or manually load a theme with the
;; `load-theme' function. This is the default:

(setq doom-theme 'ef-owl)

(setq-default display-line-numbers-grow-only   t
              display-line-numbers-type        'relative
              display-line-numbers-width-start t)

(setq flycheck-disabled-checkers '(proselint))
(setq ispell-personal-dictionary "~/.config/doom/ispell.dictionary")

(setq org-directory "~/syncthing/org/")
;; general org settings
(after! org
  (add-to-list 'org-tags-exclude-from-inheritance "project")
  (setq org-capture-templates
        `(
          ("i" "Inbox" entry  (file "~/syncthing/org/inbox.org")
           ,(concat "* TODO %?\n"
                    "/Entered on/ %U"))
          ("s" "Slipbox" entry  (file "~/syncthing/org/org-roam/inbox.org")
           ,(concat "* %?\n"
                    "/Entered on/ %U"))))
  (setq org-log-done 'time)
  (setq org-hide-emphasis-markers t)
  (with-eval-after-load 'org (global-org-modern-mode))
  (custom-set-variables '(org-modern-table t))
  )

;; Automatic table of contents
(if (require 'toc-org nil t)
    (progn
      (add-hook 'org-mode-hook 'toc-org-mode)
      (add-hook 'markdown-mode-hook 'toc-org-mode))
  (warn "toc-org not found"))

(after! org-element
  (setq org-element-use-cache nil))
;; Denote and org-roam supply their own headers; avoid duplicate title snippets.
(set-file-template! 'org-mode :ignore t)

(map! :leader
      :desc "Open Journelly" "n J"
      (cmd! (find-file "~/Library/Mobile Documents/iCloud~com~xenodium~Journelly/Documents/Journelly.org")))

;; Denote trial: new notes only; keep org-roam and GTD unchanged.
(use-package! denote
  :commands (denote denote-open-or-create denote-link denote-backlinks
             denote-rename-file)
  :init
  (setq denote-directory (expand-file-name "~/syncthing/org/denote/")
        denote-file-type 'org
        denote-known-keywords '("docs" "journal" "memo")
        denote-prompts '(title keywords template))
  (map! :leader
        (:prefix ("n D" . "denote")
         :desc "Find or create note" "f" #'denote-open-or-create
         :desc "Insert link"  "l" #'denote-link
         :desc "Backlinks"    "b" #'denote-backlinks
         :desc "Rename note"  "r" #'denote-rename-file
         :desc "Search notes" "s" (cmd! (consult-ripgrep denote-directory))))
  :config
  (setf (alist-get 'memo denote-templates)
        "* Context\n\n* Notes\n\n* Tasks\n\n* Links\n"
        (alist-get 'blank denote-templates) ""
        (alist-get 'journal denote-templates)
        "#+category: Journal\n\n* Tasks\n\n* Notes\n"))

;; Daily journal: unfinished scheduled tasks stay on subsequent days' agendas.
(use-package! denote-journal
  :commands (denote-journal-new-or-existing-entry)
  :init
  (setq denote-journal-directory
        (expand-file-name "journal/" denote-directory)
        denote-journal-interval 'daily
        denote-journal-title-format 'day-date-month-year)
  (map! :leader
        :desc "Today's journal" "n D j" #'denote-journal-new-or-existing-entry
        :desc "Daily agenda with carry-forward" "n D a" (cmd! (org-agenda nil "J"))))

(defun franta/journal-schedule-tasks ()
  "Schedule undated open tasks for this journal file's date before saving.
Never change an explicit schedule or deadline.  Documentation is unaffected."
  (when (and buffer-file-name
             (file-in-directory-p buffer-file-name denote-journal-directory)
             (string-match "\\`\\([0-9]\\{4\\}\\)\\([0-9]\\{2\\}\\)\\([0-9]\\{2\\}\\)T"
                           (file-name-nondirectory buffer-file-name)))
    (let ((date (format "%s-%s-%s"
                        (match-string 1 (file-name-nondirectory buffer-file-name))
                        (match-string 2 (file-name-nondirectory buffer-file-name))
                        (match-string 3 (file-name-nondirectory buffer-file-name)))))
      (save-excursion
        (save-restriction
          (widen)
          (org-map-entries
           (lambda ()
             (when (and (member (org-get-todo-state) org-not-done-keywords)
                        (not (org-entry-get nil "SCHEDULED"))
                        (not (org-entry-get nil "DEADLINE")))
               (org-schedule nil date)))
           nil nil))))))

(defun franta/journal-setup ()
  "Enable automatic scheduling in journal buffers."
  (when (and buffer-file-name
             (file-in-directory-p buffer-file-name denote-journal-directory))
    (add-hook 'before-save-hook #'franta/journal-schedule-tasks nil t)))

(defun franta/denote-category-from-title (category)
  "Replace filename fallback CATEGORY with the title in non-journal notes.
Leave custom categories and journal labels unchanged."
  (if (and buffer-file-name
           (file-in-directory-p buffer-file-name denote-directory)
           (not (file-in-directory-p buffer-file-name denote-journal-directory))
           (equal category (file-name-base buffer-file-name)))
      (let ((title (cadr (assoc "TITLE" (org-collect-keywords '("TITLE"))))))
        (if (and title (not (string-empty-p title))) title category))
    category))

(after! org
  (add-hook 'org-mode-hook #'franta/journal-setup)
  ;; Remove the earlier implementation when re-evaluating this configuration.
  (advice-remove 'org-refresh-category-properties #'franta/denote-category-from-title)
  (advice-add 'org-get-category :filter-return #'franta/denote-category-from-title)
  ;; Scan notes and journals separately: Org's directory scanning is not recursive.
  (add-to-list 'org-agenda-files denote-directory t)
  (add-to-list 'org-agenda-files denote-journal-directory t))

(after! org-agenda
  (add-to-list 'org-agenda-custom-commands
               '("J" "Daily agenda with carry-forward" agenda ""
                 ((org-agenda-span 1)
                  (org-agenda-start-day "0d")
                  (org-agenda-skip-scheduled-if-done t)
                  (org-agenda-skip-deadline-if-done t)
                  (org-agenda-skip-scheduled-if-deadline-is-shown nil)
                  (org-scheduled-past-days 365000)))))

;; org-roam settings
(setq org-roam-directory (file-truename "~/syncthing/org/org-roam"))
(after! org-roam
  (setq org-roam-db-location (file-truename "~/.org/org-roam.db"))
  (org-roam-db-autosync-mode) ;; Syncs the org-roam database on startup, will fail if emacs-sql doesn't exists yet. To fix, run the command manually

  (setq org-roam-capture-templates
        '(("d" "Docs Note" plain "%?"
           :if-new
           (file+head "docs/${slug}.org" "#+title: ${title}\n#+filetags: docs")
           :immediate-finish t
           :unnarrowed t)
          ("p" "Project Notes" plain "%?"
           :if-new
           (file+head "projects/${title}.org" "#+title: ${title}\n#+filetags: project")
           :immediate-finish t
           :unnarrowed t)
          ("w" "Work notes" plain "%?"
           :if-new
           (file+head "worknotes/${title}.org" "#+title: ${title}\n#+filetags: work")
           :immediate-finish t
           :unnarrowed t)
          ("n" "Personal Notes" plain "%?"
           :if-new
           (file+head "notes/${title}.org" "#+title: ${title}\n")
           :immediate-finish t
           :unnarrowed t)
          )
        )
  (setq org-roam-dailies-directory "daily/")

  (setq org-roam-dailies-capture-templates
        '(("d" "default" entry
           "* %?"
           :target (file+head "%<%Y-%m-%d>.org"
                              "#+title: %<%Y-%m-%d>\n"))))
  (cl-defmethod org-roam-node-type ((node org-roam-node))
    "Return the TYPE of NODE."
    (condition-case nil
        (file-name-nondirectory
         (directory-file-name
          (file-name-directory
           (file-relative-name (org-roam-node-file node) org-roam-directory))))
      (error "")))
  (setq org-roam-node-display-template
        (concat "${type:15} ${title:*} "
                (propertize "${tags:10}" 'face 'org-tag)
                )
        )
  )
(use-package! websocket
  :after org-roam)

(use-package! org-roam-ui
  :after org-roam ;; or :after org
  ;;         normally we'd recommend hooking orui after org-roam, but since org-roam does not have
  ;;         a hookable mode anymore, you're advised to pick something yourself
  ;;         if you don't care about startup time, use
  ;;  :hook (after-init . org-roam-ui-mode)
  :config
  (setq org-roam-ui-sync-theme t
        org-roam-ui-follow t
        org-roam-ui-update-on-save t
        org-roam-ui-open-on-start t))

;; consult-org-roam is a great utility that help search org-roam files
;; Settings are defaults with the exception of the keybinds
(use-package! consult-org-roam
  :after org-roam
  :init
  (require 'consult-org-roam)
  ;; Activate the minor mode
  (consult-org-roam-mode 1)
  :custom
  ;; Use `ripgrep' for searching with `consult-org-roam-search'
  (consult-org-roam-grep-func #'consult-ripgrep)
  ;; Configure a custom narrow key for `consult-buffer'
  (consult-org-roam-buffer-narrow-key ?r)
  ;; Display org-roam buffers right after non-org-roam buffers
  ;; in consult-buffer (and not down at the bottom)
  (consult-org-roam-buffer-after-buffers t)
  :config
  ;; Eventually suppress previewing for certain functions
  (consult-customize
   consult-org-roam-forward-links
   :preview-key "M-.")
  (map! :leader
        :desc "Search in org-roam dir" :n "n r S" #'consult-org-roam-search
        :desc "Find a file in org-roam dir" :n "n r e" #'consult-org-roam-file-find
        :desc "Consult backlinks" :n "n r b" #'consult-org-roam-backlinks
        :desc "Consult backlinks (recursively)" :n "n r B" #'consult-org-roam-backlinks-recursive
        :desc "Consult forward links" :n "n r l" #'consult-org-roam-forward-links))

(defun no-line-numbers-hook ()
  (display-line-numbers-mode -1))
;; Something breaks in org-mode when hl-line-mode is turned on and can't figure out why
;; Disabling it for now using this method, not sure if it's the best but it works
(defun no-hl-line-hook ()
  (hl-line-mode -1))

;; (add-hook! 'org-mode-hook 'writeroom-mode 'no-line-numbers-hook 'no-hl-line-hook)
(add-hook! 'yaml-mode-hook 'flymake-yamllint-setup)

;; Auto revert (refresh actually, I don't understand the language here) files when they change
;; Enable autorevert globally so that buffers update when files change on disk.
;; Very useful when used with file syncing (i.e. syncthing)
(global-auto-revert-mode 1)
(setq auto-revert-use-notify t)
(setq auto-revert-verbose nil)

;; Using this library https://github.com/zzkt/metabrainz
(defun franta/org-insert-heading-from-musicbrainz-url (url)
  "Insert an Org heading with a link from a MusicBrainz URL at point."
  (interactive "sEnter MusicBrainz URL: ")
  (let* ((mbid (franta/extract-mbid-from-musicbrainz-url url))
         (result (when mbid
                   (musicbrainz-lookup "release-group" mbid "artists")))
         (names (franta/extract-artist-and-album-names result))
         (artist (car names))
         (album (cadr names))
         (heading-text (format "%s - %s" artist album))
         (org-heading (format "** [[%s][%s]]" url heading-text)))
    (insert org-heading)))

(defun franta/extract-mbid-from-musicbrainz-url (url)
  "Extract the MBID from a MusicBrainz URL."
  (if (string-match "/release-group/\\([a-f0-9-]+\\)" url)
      (match-string 1 url)
    (message "Invalid MusicBrainz URL")))

(defun franta/extract-artist-and-album-names-from-url (url)
  "Extract and print the artist and album names from a MusicBrainz URL."
  (interactive "sEnter MusicBrainz URL: ")
  (let* ((mbid (franta/extract-mbid-from-musicbrainz-url url))
         (result (when mbid
                   (musicbrainz-lookup "release-group" mbid "artists")))
         (names (franta/extract-artist-and-album-names result)))
    (when names
      (message "Artist: %s\nAlbum: %s" (car names) (cadr names)))))

(defun franta/extract-artist-and-album-names (result)
  "Extract the artist and album names from the musicbrainz-lookup result."
  (when result
    (let* ((artist-credit (cdr (assoc 'artist-credit result)))
           (artist-name (franta/extract-artist-name artist-credit))
           (album-name (cdr (assoc 'title result))))
      (list artist-name album-name))))
(defun franta/extract-artist-name (artist-credit)
  "Extract the artist name from the artist-credit part of the result."
  (when artist-credit
    (cl-some (lambda (credit)
               (when-let ((artist-info (cdr (assoc 'artist credit)))
                          (name (cdr (assoc 'name artist-info))))
                 name))
             artist-credit)))

;; Example usage:
;; (franta/extract-artist-and-album-names-from-url "https://musicbrainz.org/release-group/242741bf-182e-45d9-9276-5af8d1b31ad9")
(after! eglot
  (setq-default eglot-workspace-configuration
                '(:nil (:nix (:flake (:autoArchive t
                                      :autoEvalInputs t))))))
(use-package! magit-todos
  :after magit
  :config (magit-todos-mode 1))

(require 'acp)
(require 'agent-shell)
(require 'agent-shell-pi)
(setq agent-shell-pi-acp-command
      '("nono" "wrap"
         "--silent"
         "--profile" "pi"
         "--allow" "."
         "--" "pi-acp"))

;; OpenWebUI configuration
(setq agent-shell-pi-environment
      (agent-shell-make-environment-variables
       "OPENWEBUI_BASE_URL" "https://pzs0708.ai-beta.osc.edu/api"))

(setq agent-shell-session-strategy 'prompt)
(use-package! agent-shell
  :config
  (setq agent-shell-preferred-agent-config (agent-shell-pi-make-agent-config))
  ;; Evil state-specific RET behavior: insert mode = newline, normal mode = send
  (evil-define-key 'insert agent-shell-mode-map (kbd "RET") #'newline)
  (evil-define-key 'normal agent-shell-mode-map (kbd "RET") #'comint-send-input)

  ;; Configure *agent-shell-diff* buffers to start in Emacs state
  (add-hook 'diff-mode-hook
	    (lambda ()
	      (when (string-match-p "\\*agent-shell-diff\\*" (buffer-name))
		(evil-emacs-state)))))

;; Add keybinding for launching agent-shell
(map! :leader
      (:prefix ("2" . "window")
       :desc "Launch agent-shell" "s" #'agent-shell))

;; Whenever you reconfigure a package, make sure to wrap your config in an
;; `after!' block, otherwise Doom's defaults may override your settings. E.g.
;;
;;   (after! PACKAGE
;;     (setq x y))
;;
;; The exceptions to this rule:
;;   - Setting file/directory variables (like `org-directory')
;;   - Setting variables which explicitly tell you to set them before their
;;     package is loaded (see 'C-h v VARIABLE' to look up their documentation).
;;   - Setting doom variables (which start with 'doom-' or '+').
;;
;; Here are some additional functions/macros that will help you configure Doom.
;;
;; - `load!' for loading external *.el files relative to this one
;; - `use-package!' for configuring packages
;; - `after!' for running code after a package has loaded
;; - `add-load-path!' for adding directories to the `load-path', relative to
;;   this file. Emacs searches the `load-path' when you load packages with
;;   `require' or `use-package'.
;; - `map!' for binding new keys
;;
;; To get information about any of these functions/macros, move the cursor over
;; the highlighted symbol at press 'K' (non-evil users must press 'C-c c k').
;; This will open documentation for it, including demos of how they are used.
;; Alternatively, use `C-h o' to look up a symbol (functions, variables, faces,
;; etc).
;;
;; You can also try 'gd' (or 'C-c c d') to jump to their definition and see how
;; they are implemented.

;; Necessary because semgrep sends a message everytime it starts
(add-to-list 'warning-suppress-log-types '(lsp-mode)) 
(add-to-list 'warning-suppress-types '(lsp-mode))

(setq +evil-want-o/O-to-continue-comments nil)

;; mu4e
(add-to-list 'load-path "~/.nix-profile/share/emacs/site-lisp/mu4e")

(after! mu4e
  (setq mu4e-maildir "~/.mail")

  ;; Use msmtp for sending; --read-envelope-from lets msmtp select the right
  ;; account based on the From header automatically.
  (setq sendmail-program (executable-find "msmtp")
        send-mail-function #'smtpmail-send-it
        message-sendmail-f-is-evil t
        message-sendmail-extra-arguments '("--read-envelope-from")
        message-send-mail-function #'message-send-mail-with-sendmail)

  ;; Exclude [Gmail]/All Mail and Junk from unread/inbox views to avoid
  ;; duplicates (Gmail labels every Inbox message into All Mail too).
  (setq mu4e-bookmarks
        `((:name "Inbox"
           :query "maildir:/icloud/Inbox OR maildir:/gmail-fb/Inbox OR maildir:/gmail-oz/Inbox"
           :key ?i)
          (:name "Unread"
           :query "flag:unread AND NOT flag:trashed AND NOT maildir:\"/gmail-fb/Archive\" AND NOT maildir:\"/gmail-oz/Archive\" AND NOT maildir:\"/gmail-oz/Spam\" AND NOT maildir:\"/gmail-fb/Spam\""
           :key ?u)
          (:name "Today"
           :query "date:today..now"
           :key ?t)
          (:name "Last 7 days"
           :query "date:7d..now"
           :key ?w))))

;; Sign email
(setq mml-secure-openpgp-sign-with-sender t)

;; iCloud — primary/default account (t = default context)
(set-email-account! "icloud"
                    '((mu4e-sent-folder       . "/icloud/Sent")
                      (mu4e-drafts-folder     . "/icloud/Drafts")
                      (mu4e-trash-folder      . "/icloud/Deleted Messages")
                      (mu4e-refile-folder     . "/icloud/Archive")
                      (smtpmail-smtp-user     . "fb@franta.us")
                      (user-mail-address      . "fb@franta.us"))
                    t)

;; Gmail — frantabart
(set-email-account! "gmail-fb"
                    '((mu4e-sent-folder       . "/gmail-fb/Sent")
                      (mu4e-drafts-folder     . "/gmail-fb/Drafts")
                      (mu4e-trash-folder      . "/gmail-fb/Trash")
                      (mu4e-refile-folder     . "/gmail-fb/Archive")
                      (smtpmail-smtp-user     . "frantabart@gmail.com")
                      (user-mail-address      . "frantabart@gmail.com")))

;; Gmail — ozzfranta
(set-email-account! "gmail-oz"
                    '((mu4e-sent-folder       . "/gmail-oz/Sent")
                      (mu4e-drafts-folder     . "/gmail-oz/Drafts")
                      (mu4e-trash-folder      . "/gmail-oz/Trash")
                      (mu4e-refile-folder     . "/gmail-oz/Archive")
                      (smtpmail-smtp-user     . "ozzfranta@gmail.com")
                      (user-mail-address      . "ozzfranta@gmail.com")))

(load! "nono-mode")
(add-hook 'find-file-hook #'nono-mode-maybe)
(map! :leader
      :desc "Open nono profile" "f N" #'nono-open-profile)

(load! "~/git/bird-mode/bird-mode.el")
(add-hook 'bird-mode-hook #'eglot-ensure)

(when (eq system-type 'darwin)
  (load! "~/git/emacs-eruby-mode/eruby-mode.el"))

(use-package markdown-indent-mode :hook (markdown-mode . markdown-indent-mode))

(use-package! org-gtd
  :after org
  :init
  ;; Suppress upgrade warnings (must be set before package loads)
  (setq org-gtd-update-ack "4.0.0")
  ;; Set GTD directory before package loads
  (setq org-gtd-directory "~/syncthing/org/gtd/")

  :custom
  (org-todo-keywords '((sequence "TODO(t)" "NEXT(n)" "WAIT(w)" "|" "DONE(d)" "CNCL(c)")))
  (org-gtd-keyword-mapping '((todo . "TODO")
                             (next . "NEXT")
                             (wait . "WAIT")
                             (done . "DONE")
                             (canceled . "CNCL")))
  ;; Enable per-type refile prompting (recommended)
  ;; Without this, all items auto-refile to first target without prompting
  (org-gtd-refile-to-any-target nil)
  ;; GTD Horizon 2 areas of focus, prompted for during organize
  (org-gtd-areas-of-focus '("Work" "Learning" "Homelab" "DN42" "Emacs" "Nix"))
  ;; Widened to fit "Area ▸ Project" once both are combined below (default is 12)
  (org-gtd-prefix-width 24)
  ;; Predetermined effort estimates offered when prompted (still editable/free-form)
  (org-global-properties '(("Effort_ALL" . "0:15 0:30 1:00 2:00 4:00 8:00")))
  ;; Sort by effort (low first) within org-gtd's next-action/delegated blocks,
  ;; which are compiled as `tags-todo' blocks and read the `tags' strategy key.
  (org-agenda-sorting-strategy '((agenda habit-down time-up urgency-down category-keep)
                                 (todo   urgency-down category-keep)
                                 (tags   effort-up urgency-down category-keep)
                                 (search category-keep)))

  :config
  (org-edna-mode)
  ;; Prompt for tags, area of focus, and effort when organizing an item.
  ;; Effort is only prompted for actions/projects, not calendar/delegated/etc.
  (defun franta/org-gtd-set-effort ()
    (when (org-gtd-organize-type-member-p '(single-action project-heading))
      (org-set-effort)))
  (setq org-gtd-organize-hooks
        '(org-gtd-set-area-of-focus
          org-set-tags-command
          franta/org-gtd-set-effort))
  ;; Keep GTD, Denote notes, and daily journals in the agenda when org-gtd loads.
  (setq org-agenda-files
        (list org-gtd-directory denote-directory denote-journal-directory))
  (setq org-gtd-save-after-organize t)

  ;; Show effort estimates in org-gtd agenda views (e.g. org-gtd-engage).
  ;; org-gtd's prefix DSL (project/area-of-focus fallback chain) has no
  ;; "effort" element, so append the standard org-agenda %e specifier to
  ;; whatever prefix string org-gtd builds for every view.
  (advice-add 'org-gtd-view-lang--expand-prefix :filter-return
              (lambda (format-string) (concat format-string "%-6e ")))

  ;; Show project name alongside (not instead of) area-of-focus. org-gtd's
  ;; prefix chain tries `project' before `area-of-focus' and stops at the
  ;; first non-nil result, so once a project resolves, area-of-focus is
  ;; never even checked. Combine both into one string at the source so the
  ;; chain still short-circuits correctly but returns "Area ▸ Project".
  (advice-add 'org-gtd-agenda--resolve-project :filter-return
              (lambda (project)
                (when project
                  (if-let ((area (org-gtd-agenda--resolve-area-of-focus)))
                      (format "%s ▸ %s" area project)
                    project))))

  ;; Fix org-gtd's area-of-focus lookup for project tasks: when a project
  ;; heading has no explicit CATEGORY set, plain `org-entry-get' silently
  ;; falls back to the file's base name (standard org behavior for the
  ;; special CATEGORY property), which org-gtd's project-lookup branch
  ;; doesn't guard against the way it guards the item's own category. That
  ;; makes a task look like it belongs to an area named after its file
  ;; (e.g. "org-gtd-tasks") instead of correctly resolving to nil.
  ;; (advice-add 'org-gtd-agenda--resolve-area-of-focus :override
  ;;             (lambda ()
  ;;               (cond
  ;;                ((org-gtd-agenda--has-explicit-category-p)
  ;;                 (let ((category (org-entry-get (point) "CATEGORY")))
  ;;                   (unless (string= category "???") category)))
  ;;                ((when-let* ((project-ids (org-entry-get-multivalued-property
  ;;                                            (point) org-gtd-prop-project-ids))
  ;;                             (first-id (car project-ids))
  ;;                             (project-marker (org-id-find first-id 'marker)))
  ;;                   (org-with-point-at project-marker
  ;;                     (when (org-gtd-agenda--has-explicit-category-p)
  ;;                       (org-entry-get (point) "CATEGORY")))))
  ;;                (t nil))))

  ;; Split the default engage view's "All actions ready to be executed"
  ;; block into effort-based sections (quick/medium/long/unestimated),
  ;; leaving the calendar/tickler/delegated blocks untouched.
  (advice-add 'org-gtd-engage-view-spec :filter-return
              (lambda (spec)
                (let ((new-blocks
                       (mapcan
                        (lambda (block)
                          (if (equal (alist-get 'name block)
                                     "All actions ready to be executed")
                              (list
                               '((name . "Quick wins (< 30 min)")
                                 (type . next-action)
                                 (effort . (< "0:30")))
                               '((name . "Medium (30 min - 2 hr)")
                                 (type . next-action)
                                 (effort . (between "0:30" "2:00")))
                               '((name . "Long (> 2 hr)")
                                 (type . next-action)
                                 (effort . (> "2:00")))
                               '((name . "No effort estimate")
                                 (type . next-action)
                                 (effort . nil)))
                            (list block)))
                        (alist-get 'blocks spec))))
                  (setf (alist-get 'blocks spec) new-blocks)
                  spec)))

  ;; Fix someday-review's window jumping between left/right on every "d"
  ;; (defer). --display-current-item calls plain `pop-to-buffer' with no
  ;; placement rule, and no popup rule matches its buffer name, so Emacs'
  ;; default window-selection heuristics pick inconsistently across the
  ;; kill-old/create-new buffer cycle on each item. Force it to always
  ;; reuse the current window instead.
  (advice-add 'org-gtd-someday-review--display-current-item :around
              (lambda (orig-fn &rest args)
                (cl-letf* ((real-pop-to-buffer (symbol-function 'pop-to-buffer))
                           ((symbol-function 'pop-to-buffer)
                            (lambda (buf &rest _)
                              (funcall real-pop-to-buffer
                                       buf '((display-buffer-reuse-window
                                              display-buffer-same-window))))))
                  (apply orig-fn args))))

  ;; Fix the actual root cause behind "c" (and possibly "d"): the WIP
  ;; buffer someday-review displays is a raw org-copy-subtree/paste of the
  ;; real heading, so it retains the SAME :ID: property as the original.
  ;; org-id-find's fallback (org-id.el, org-id-find-id-file), when an id
  ;; isn't yet in the org-id-locations cache, resolves it to whatever
  ;; org-mode buffer is CURRENTLY SELECTED -- and since the WIP buffer is
  ;; both current and contains a copy of that same id, org-id-find (used
  ;; by both org-gtd-someday-review-clarify and -defer) can silently
  ;; resolve to the disposable WIP copy instead of the real heading.
  ;; Stripping the copied :ID: prevents that buffer from ever matching.
  (advice-add 'org-gtd-someday-review--initialize-buffer :after
              (lambda (_marker buffer)
                (with-current-buffer buffer
                  (let ((inhibit-read-only t))
                    (goto-char (point-min))
                    (org-entry-delete (point) "ID")))))

  ;; Fix someday-review's "c" (clarify) colliding with itself. When an item
  ;; has no PREVIOUS_ORG_GTD (i.e. it was captured directly as someday,
  ;; never previously clarified into another GTD type -- the common case),
  ;; org-gtd-restore-state hands off to org-gtd-clarify-item, which fetches
  ;; a WIP buffer keyed by the item's org-id from the SAME cache
  ;; (org-gtd-wip--get-buffer) that someday-review is using to display that
  ;; exact item -- reusing/hijacking the review's own buffer mid-session.
  ;; The original org-gtd-someday-review-clarify then immediately calls
  ;; --advance regardless, racing its own redisplay against the clarify
  ;; window that was just opened. Fix: detect the hand-off case up front,
  ;; detach this item's buffer from org-gtd's cache before reactivating (so
  ;; clarify-item creates its own instead of colliding), and end the review
  ;; session instead of advancing, since the user now needs to interact
  ;; with the full clarify flow rather than a case that finishes on its own.
  (defun franta/org-gtd-someday-review-clarify ()
    "Clarify (reactivate) the current item.
For items with saved prior GTD state, restores it and advances the
review as normal. For items with no prior state, hands off to a full
org-gtd-clarify-item session and ends the review, since that flow needs
further interactive input rather than completing synchronously."
    (interactive)
    (let* ((queue (plist-get org-gtd-someday-review--state :queue))
           (pos (plist-get org-gtd-someday-review--state :position))
           (item-id (nth pos queue))
           (marker (org-id-find item-id 'marker))
           (needs-full-clarify
            (and marker
                 (org-with-point-at marker
                   (null (org-entry-get (point) "PREVIOUS_ORG_GTD"))))))
      (when marker
        (let ((detached-buffer (current-buffer))
              (detached-file (gethash item-id org-gtd-wip--temp-files)))
          (when needs-full-clarify
            ;; Detach so org-gtd-clarify-item's buffer-by-id lookup can't
            ;; find (and reuse) the buffer we're currently displaying.
            (remhash item-id org-gtd-wip--temp-files))
          (org-with-point-at marker
            (org-gtd-reactivate))
          (when needs-full-clarify
            ;; org-gtd-clarify-item has switched to its own buffer/window
            ;; by now, so the detached buffer is no longer current -- safe
            ;; to clean it up directly here instead of via the normal
            ;; hash-lookup-based cleanup path (which can't find it anymore).
            (when (buffer-live-p detached-buffer)
              (with-current-buffer detached-buffer
                (set-buffer-modified-p nil))
              (kill-buffer detached-buffer))
            (when (and detached-file (file-exists-p detached-file))
              (delete-file detached-file)))))
      ;; Update statistics
      (plist-put org-gtd-someday-review--state :clarified
                 (1+ (plist-get org-gtd-someday-review--state :clarified)))
      (if needs-full-clarify
          (progn
            (message "Item needs full clarification -- continue in the new buffer. Review session ended.")
            (org-gtd-someday-review--end-session))
        (org-gtd-someday-review--advance))))
  (advice-add 'org-gtd-someday-review-clarify :override
              #'franta/org-gtd-someday-review-clarify)

  ;; Engage view excluding items tagged "work". org-gtd's tag filter DSL is
  ;; inclusion-only (OR match), so exclusion is done via org-agenda's own
  ;; org-agenda-tag-filter-preset, let-bound around the (block) agenda call.
  (defun franta/org-gtd-engage-no-work ()
    "Show the org-gtd engage view excluding items tagged \"work\"."
    (interactive)
    (let ((org-agenda-tag-filter-preset '("-work")))
      (org-gtd-engage)))

  ;; Work-only next actions, sorted by priority first (overrides the global
  ;; effort-based `tags' sort strategy just for this call).
  (defun franta/org-gtd-work-projects ()
    "Show all active Work next actions, sorted by priority."
    (interactive)
    (let ((org-agenda-sorting-strategy '((tags priority-down category-keep))))
      (org-gtd-view-show
       '((name . "My Work Items")
         (type . next-action)
         (area-of-focus . "Work")))))

  ;; Doom-style leader key bindings
  (map! :leader
        (:prefix ("1" . "org-gtd")
         :desc "Capture"                "c"  #'org-gtd-capture
         :desc "Engage"                 "e"  #'org-gtd-engage
         :desc "Engage (no work)"       "N"  #'franta/org-gtd-engage-no-work
         :desc "Engage (Work)"          "w"  #'franta/org-gtd-work-projects
         :desc "Command center"         "m"  #'org-gtd-command-center
         :desc "Process inbox"          "p"  #'org-gtd-process-inbox
         :desc "Show all next"          "n"  #'org-gtd-show-all-next
         :desc "Stuck projects"         "s"  #'org-gtd-reflect-stuck-projects))
  ;; Clarify map binding
  (map! :map org-gtd-clarify-mode-map
        :desc "Organize this item" "C-c c" #'org-gtd-organize)
  ;; Quick task actions in agenda view
  (map! :map org-agenda-mode-map
        :desc "GTD quick actions" "C-c ." #'org-gtd-agenda-transient))

(setq projectile-project-search-path '("~/projects" "~/work"))

(use-package! auth-source-1password
  :config
  (auth-source-1password-enable))

(setq circe-channel-users-count-threshold 0)
(setq circe-network-options
      '(("ZNC"
         :host "znc.franta.us"
         :port 6697
         :tls t
         :user "znc-admin@emacs/hackint"
         :pass (lambda (_)
                 (auth-source-pick-first-password
                  :host "ZNC"
                  :user "password")))))

;; Thought I needed this because of /WHO spam but it was just another client causing it
;; (after! circe
;;   (circe-set-display-handler "354" 'circe-display-ignore))

(add-to-list 'auto-mode-alist '("\\.just\\'" . just-mode))
(use-package! justl
  :config
  ;; justl doesn't support evil-mode yet: https://github.com/psibi/justl.el/issues/15
  (evil-define-key 'normal justl-mode-map
    (kbd "g") #'justl--refresh-buffer
    (kbd "e") #'justl-exec-recipe
    (kbd "E") #'justl-exec-shell
    (kbd "w") #'justl--exec-recipe-with-args
    (kbd "W") #'justl-no-exec-shell
    (kbd "m") #'justl--show-modules
    (kbd "?") #'justl-help-popup
    (kbd "h") #'justl-help-popup
    (kbd "RET") #'justl-go-to-recipe)
  (evil-define-key 'normal justl-module-mode-map
    (kbd "g") #'justl--module-refresh-buffer
    (kbd "e") #'justl-exec-module
    (kbd "o") #'justl--module-open-justl
    (kbd "?") #'justl-module-help-popup
    (kbd "h") #'justl-module-help-popup
    (kbd "RET") #'justl--go-to-module)
  (map! :leader (:prefix ("m" . "justl") :desc "exec-recipe" "e" #'justl-exec-recipe))
  (map! :map just-mode-map
        :leader
        "j" #'justl))

(use-package! ghostel
  :commands (ghostel ghostel-new)
  :init
  (map! :leader
        :desc "Open Ghostel"     "o t" #'ghostel
        :desc "New Ghostel"      "o T" #'ghostel-new))

(use-package! evil-ghostel
  :after (ghostel evil)
  :hook (ghostel-mode . evil-ghostel-mode))

(use-package! puppet-ts-mode)


(defun my/mu4e-save-to-isuzu ()
    "Copy the message at point to the Isuzu knowledge base."
    (interactive)
    (let* ((directory (expand-file-name "~/projects/org-isuzu-rodeo/mail"))
        (msg (mu4e-message-at-point))
        (date (mu4e-message-field msg :date))
        (subject (or (mu4e-message-field msg :subject) "untitled"))
        (slug (string-trim
                (replace-regexp-in-string
                "[^[:alnum:]]+" "-" (downcase subject))
                "-+" "-+"))
        (slug (if (string-empty-p slug) "untitled"
                (substring slug 0 (min 50 (length slug)))))
        (basename (concat (format-time-string "%Y-%m-%d" date)
                            "_" slug))
        (destination (expand-file-name
                        (concat basename ".eml") directory))
        (number 2))
    (while (file-exists-p destination)
        (setq destination
            (expand-file-name
            (format "%s-%d.eml" basename number) directory)
            number (1+ number)))
    (copy-file (mu4e-message-readable-path) destination nil)
    (message "Saved email to %s" destination)
    destination))

;; Disable mouse highlighting
(setq mouse-highlight nil)

(after! literate-calc-mode
  (add-hook 'org-mode-hook #'literate-calc-minor-mode))
