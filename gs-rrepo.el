;;; gs-rrepo.el --- Grid select for Rrepo          -*- lexical-binding: t; -*-

;; Copyright (C) 2025  Erica Lina Qi (Zenie) <EricaLinaQi@posteo.com>

;; Author: Erica Lina Qi (Zenie) <EricaLinaQi@posteo.com> <ericalinaqi@posteo.com>
;; Package-Requires: ((emacs "29.1") (grid-select "0.9") (rrepo "1.24"))
;; Keywords: convenience
;; URL: https://codeberg.org/ZeniesQis/gs-rrepo.git.el
;; Version: v3
;; SPDX-License-Identifier: GPL-2.0-or-later
;; Separator: -

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; Grid selects for common Rrepo functions so they are easy to
;; to do from anywhere.


;;; Code:

(defvar gs-rrepo-auto-select t
  "Set the default value for grid select's auto-select.")

(defvar gs-rrepo-column-size 16
  "Set the default size for grid select's column size.")

(defvar gs-rrepo-grid-face 'gs-rrepo-grid-face
  "The face for the populated parts of the grid.")

(defvar gs-rrepo-current-face 'gs-rrepo-current-face
  "The face for the current item in the grid.")

(defvar gs-rrepo-empty-face 'gs-rrepo-empty-face
  "The face for empty cells.")

(defvar gs-rrepo-select-by-category t
  "Select installations by category.
When true, a grid select of installed categories will
be the first choice, followed by a grid select of installations within
the chosen category.")

;;(persp . rrepo-pt-perspective) will be added by rrepo-pt.
(defvar gs-rrepo-action-list '((new . rrepo-add-new)
                       (ag . gs-rrepo-ag-this)
                       (dired . gs-rrepo-dired-this)
                       (eshell . gs-rrepo-eshell-this)
                       (run . gs-rrepo-run-emacs)
                       (update-dev . gs-rrepo-update-dev)
                       (stable-update . gs-rrepo-update-stable)
                       (rrepo . rrepo-installed-list))
  "The action list for the main gs-rrepo grid-select.")

(defvar gs-rrepo-prefix-key "C-c C-r"
  "Prefix key for a gs-rrepo keymap.")

(defvar gs-rrepo-rrepo-prefix-key "g"
  "Prefix key for the rrepo keymap.")

(require 'grid-select)
(require 'rrepo)

(defvar-keymap gs-rrepo-map
  :doc "A keymap of gs-rrepo actions."
  :name "gs-rrepo"
  "r" #'gs-rrepo
  "a" #'gs-rrepo-ag-this
  "d" #'gs-rrepo-dired-this
  "e" #'gs-rrepo-eshell-this
  "R" #'gs-rrepo-run-emacs
  "u d" #'gs-rrepo-update-dev
  "u s" #'gs-rrepo-update-stable)

(when gs-rrepo-prefix-key
  (global-set-key (kbd gs-rrepo-prefix-key) gs-rrepo-map))

(when gs-rrepo-rrepo-prefix-key
  (define-key rrepo-map (kbd gs-rrepo-rrepo-prefix-key) gs-rrepo-map))

;;------------------------------------------------------------
;; Add an action to the persp-topics action list.
;;-----------------------------------------------------------

(defun gs-rrepo-ensure-action (action)
  "Given an ACTION, ensure that it has an entry in the `gs-rrepo-action-list'."
  (setq gs-rrepo-action-list
        (grid-select-ensure-action gs-rrepo-action-list action)))

;;-----------------------------------------------------------
;; Grid select functions
;;-----------------------------------------------------------

(defun gs-rrepo ()
  "A grid select for the most common Rrepo actions."
  (interactive)
  (gs-rrepo-grid-select :action-list gs-rrepo-action-list))

(defun gs-rrepo-ag-this ()
  "Run ag against an installed repo."
  (interactive)
  (if gs-rrepo-select-by-category
      (gs-rrepo-action-by-category 'rrepo-ag-this)
    (gs-rrepo-grid-select :items (rrepo-install-ids)
                  :action 'rrepo-ag-this)))

(defun gs-rrepo-dired-this ()
  "Open Dired on an installed repo."
  (interactive)
  (if gs-rrepo-select-by-category
      (gs-rrepo-action-by-category 'rrepo-dired-this)
    (gs-rrepo-grid-select :items (rrepo-install-ids)
                  :action 'rrepo-dired-this)))

(defun gs-rrepo-eshell-this ()
  "Open eshell in an installed repo."
  (interactive)
  (if gs-rrepo-select-by-category
      (gs-rrepo-action-by-category 'rrepo-eshell-this)
    (gs-rrepo-grid-select :items (rrepo-install-ids)
                  :action 'rrepo-eshell-this)))

(defun gs-rrepo-run-emacs ()
  "Run Emacs with an installed repo."
  (interactive)
  (gs-rrepo-grid-select :items (rrepo-install-ids-in-category)
                :action 'rrepo-run-emacs))

(defun gs-rrepo-update-stable ()
  "Run the update command on the stable Emacs install."
  (interactive)
  (rrepo-update-this-? "stable"))

(defun gs-rrepo-update-dev ()
  "Run the update command on the dev Emacs install."
  (interactive)
  (rrepo-update-this-? "dev"))

(defun gs-rrepo-action-by-category (final-action)
  "A grid select to choose a repo by category.
Passes FINAL-ACTION on to the next grid-select."
  (gs-rrepo-grid-select :items (rrepo-categories-of-installations)
                :action (apply-partially
                         'gs-rrepo-action-in-category final-action)))

(defun gs-rrepo-action-in-category (action category)
  "A grid select of the installed repos in CATEGORY.
The function given in ACTION is used for the grid-select action."
  (gs-rrepo-grid-select :items (rrepo-installations-in-category category)
                :action action))

(cl-defun gs-rrepo-grid-select (&key items action action-list
                             history-key column-width
                             grid-face current-face empty-face
                             auto-select)
  "A grid select with all the gs-rrepo defaults set.
This way we only really need ITEMS, ACTION and ACTION-LIST as desired.
See the documentation for the function `grid-select' for all the details
on the rest. HISTORY-KEY, CURRENT-ITEM, COLUMN-WIDTH, GRID-FACE, CURRENT-FACE,
EMPTY-FACE and AUTO-SELECT."
  (interactive)
  (grid-select :items items
               :action action
               :action-list action-list
               :history-key (or history-key :rrepo)
               :column-width (or column-width gs-rrepo-column-size)
               :grid-face (or grid-face gs-rrepo-grid-face)
               :current-face (or current-face gs-rrepo-current-face)
               :empty-face (or empty-face gs-rrepo-empty-face)
               :auto-select (or auto-select gs-rrepo-auto-select)))

;;---------------------------------------------------------
;; Faces
;;---------------------------------------------------------

(defface gs-rrepo-current-face
  '((((background dark)) (:background "#262660"
                          :foreground "cyan"
                          :weight extra-bold
                          :height 1.2))
    (t                   (:background "MediumAquamarine")))
  "*Face used for cell at current position in Grid-select."
  :group 'gs-rrepo)


(defface gs-rrepo-grid-face
  '( (((class color) (min-colors 88) (background light))
      :background "#ccccff"
      :height 1.2)
     (((class color) (min-colors 88) (background dark))
      :background "#222270"
      :foreground "turquoise"
      :height 1.2))
  "Face (Larger) used for cell values in Grid-select."
  :group 'gs-rrepo)

(defface gs-rrepo-empty-face
  '((t :inherit default :height 1.2))
  "Face (Larger) for the empty cells in Grid-select."
  :group 'gs-rrepo)


(provide 'gs-rrepo)
;;; gs-rrepo.el ends here
