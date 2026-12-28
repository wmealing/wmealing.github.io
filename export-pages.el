;;; export-pages.el --- Export many org files from one Emacs  -*- lexical-binding: t; -*-

;; Loaded by export-pages.sh, after canonical.el.

(require 'ox-html)

;; Ignore broken links so the export finishes.  prefer-user-labels matches
;; init.el, so headings keep their stable ID-... anchors instead of fresh
;; random org... ones on every build.
(setq org-export-with-broken-links t
      org-html-prefer-user-labels t
      make-backup-files nil
      ;; No build date in the pages, so unchanged pages stay identical.
      org-export-time-stamp-file nil
      ;; Never stop to ask about .dir-locals.el.
      enable-local-variables :safe
      enable-local-eval nil)

(defun wm/export-pages ()
  "Export each org file left on the command line to HTML, then exit.
An error on one page is reported and the rest still run.  The exit
status is 1 if any page failed."
  (let ((files command-line-args-left)
        (failed nil))
    (setq command-line-args-left nil)
    (dolist (file files)
      (condition-case err
          (let ((buffer (find-file-noselect (expand-file-name file))))
            (unwind-protect
                (with-current-buffer buffer
                  ;; Org makes up random org... IDs.  Seeding from the file
                  ;; name gives each page the same ones on every build.
                  (random (file-name-nondirectory file))
                  (org-html-export-to-html))
              (with-current-buffer buffer (set-buffer-modified-p nil))
              (kill-buffer buffer)))
        (error
         (setq failed t)
         (message "EXPORT FAILED: %s: %s" file (error-message-string err)))))
    (kill-emacs (if failed 1 0))))

;;; export-pages.el ends here
