;;; nono-mode.el --- Work with nono profiles -*- lexical-binding: t; -*-

(defgroup nono nil
  "Edit and validate nono profiles."
  :group 'tools)

(defcustom nono-profile-file "~/.config/nono/profiles/pi.json"
  "Profile visited by `nono-open-profile'."
  :type 'file)

(defcustom nono-executable "nono"
  "Name or absolute path of the nono executable."
  :type 'string)

(defun nono-open-profile ()
  "Visit `nono-profile-file'."
  (interactive)
  (find-file nono-profile-file))

(defun nono-validate-profile (file &optional strict)
  "Validate the saved profile FILE with nono and display its output.
Interactively, use the visited file or prompt for one.  With a prefix
argument, treat deprecated schema warnings as errors."
  (interactive (list (or buffer-file-name (read-file-name "Profile: " nil nil t))
                     current-prefix-arg))
  (setq file (expand-file-name file))
  (when (file-remote-p file)
    (user-error "Choose a local profile"))
  (when-let* ((buffer (get-file-buffer file)))
    (when (buffer-modified-p buffer)
      (user-error "Save %s before validating" (buffer-name buffer))))
  (unless (file-readable-p file)
    (user-error "Cannot read %s" file))
  (let ((program (or (executable-find nono-executable)
                     (user-error "Cannot find %s" nono-executable)))
        (output (get-buffer-create "*nono validation*"))
        (default-directory (file-name-directory file)))
    (let ((status (with-current-buffer output
                    (let ((inhibit-read-only t))
                      (erase-buffer)
                      (apply #'call-process program nil '(t t) nil
                             "profile" "validate"
                             (if strict (list "--strict" file) (list file)))))))
      (with-current-buffer output
        (special-mode)
        (goto-char (point-min)))
      (display-buffer output)
      (unless (equal status 0)
        (user-error "nono validation failed (%s)" status)))))

(define-minor-mode nono-mode
  "Add nono profile commands to the current buffer."
  :lighter " nono"
  :keymap (let ((map (make-sparse-keymap)))
            (define-key map (kbd "C-c C-v") #'nono-validate-profile)
            map))

(defun nono-mode-maybe ()
  "Enable `nono-mode' in local nono profile files."
  (when (and buffer-file-name
             (not (file-remote-p buffer-file-name))
             (string-match-p "\\.json\\'" buffer-file-name))
    (let ((config (or (getenv "XDG_CONFIG_HOME") "~/.config")))
      (when (or (equal buffer-file-name (expand-file-name nono-profile-file))
                (member (file-name-directory buffer-file-name)
                        (list (expand-file-name "nono/profiles/" config)
                              (expand-file-name "nono/profile-drafts/" config))))
        (nono-mode 1)))))

(provide 'nono-mode)
;;; nono-mode.el ends here
