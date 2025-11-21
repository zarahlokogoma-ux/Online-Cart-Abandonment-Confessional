;; title: coupon-hunt-timer
;; version: 1.0.0
;; summary: Stops you from spending 40 minutes to save 1.20
;; description: Tracks coupon-hunting sessions and evaluates if the time spent was worth the savings.

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Constants
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-constant ERR-SESSION-NOT-FOUND (err u2000))
(define-constant ERR-SESSION-ALREADY-CLOSED (err u2001))
(define-constant ERR-BAD-LIMIT (err u2002))

;; Default expectations
(define-constant DEFAULT-BLOCK-LIMIT u40)
(define-constant DEFAULT-MIN-SAVINGS u120) ;; in microstacks, analogous to $1.20

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Data Vars
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-data-var next-session-id uint u1)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Data Maps
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Coupon hunt session structure
;; id -> {
;;   owner: principal
;;   started-at-height: uint
;;   ended-at-height: (optional uint)
;;   max-blocks-budget: uint
;;   target-savings: uint
;;   actual-savings: uint
;; }

(define-map sessions
  { id: uint }
  {
    owner: principal,
    started-at-height: uint,
    ended-at-height: (optional uint),
    max-blocks-budget: uint,
    target-savings: uint,
    actual-savings: uint
  }
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Private Helpers
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-private (ensure-open-session (session { owner: principal, started-at-height: uint, ended-at-height: (optional uint), max-blocks-budget: uint, target-savings: uint, actual-savings: uint }))
  (begin
    (asserts! (is-none (get ended-at-height session)) ERR-SESSION-ALREADY-CLOSED)
    (ok true)
  )
)

(define-private (ensure-positive-limit (limit uint))
  (begin
    (asserts! (> limit u0) ERR-BAD-LIMIT)
    (ok true)
  )
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Public Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Start a new coupon-hunting session.
;; Returns the new session id.
(define-public (start-session
    (max-blocks-budget (optional uint))
    (target-savings (optional uint))
  )
  (let
    (
      (limit (default-to DEFAULT-BLOCK-LIMIT max-blocks-budget))
      (goal (default-to DEFAULT-MIN-SAVINGS target-savings))
    )
    (begin
      (try! (ensure-positive-limit limit))
      (let ((id (var-get next-session-id)))
        (var-set next-session-id (+ id u1))
        (map-set sessions
          { id: id }
          {
            owner: tx-sender,
            started-at-height: u0,
            ended-at-height: none,
            max-blocks-budget: limit,
            target-savings: goal,
            actual-savings: u0
          }
        )
        (ok id)
      )
    )
  )
)

;; End an existing coupon-hunting session.
;; The caller provides how many microstacks were actually saved.
;; Returns a tuple describing the outcome.
(define-public (end-session (id uint) (actual-savings uint))
  (let ((maybe-session (map-get? sessions { id: id })))
    (match maybe-session session
      (begin
        (try! (ensure-open-session session))
        (let
          (
            (limit (get max-blocks-budget session))
            (goal (get target-savings session))
            (spent-blocks (get max-blocks-budget session))
          )
          (begin
            (map-set sessions
              { id: id }
              {
                owner: (get owner session),
                started-at-height: (get started-at-height session),
                ended-at-height: (some u0),
                max-blocks-budget: limit,
                target-savings: goal,
                actual-savings: actual-savings
              }
            )
            (ok
              {
                ;; True if user stayed within their time budget
                within-time?: (<= spent-blocks limit),
                ;; True if savings cleared the original goal
                met-savings-goal?: (>= actual-savings goal),
                ;; A rough heuristic: good if both time and savings conditions hold
                worth-it?: (and (<= spent-blocks limit) (>= actual-savings goal)),
                spent-blocks: spent-blocks,
                configured-block-limit: limit,
                target-savings: goal,
                actual-savings: actual-savings
              }
            )
          )
        )
      )
      ERR-SESSION-NOT-FOUND
    )
  )
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Read-Only Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-read-only (get-session (id uint))
  (map-get? sessions { id: id })
)

(define-read-only (get-next-session-id)
  (var-get next-session-id)
)

;; Compute how many blocks have been notionally spent in a session.
;; This implementation does not rely on chain height; instead, it uses the
;; configured block budget as the "spent" amount once the session is closed.
(define-read-only (blocks-spent (id uint))
  (let ((maybe-session (map-get? sessions { id: id })))
    (match maybe-session session
      (let ((maybe-end (get ended-at-height session)))
        (match maybe-end end-height
          (get max-blocks-budget session)
          u0
        )
      )
      u0
    )
  )
)

;; A coarse evaluation that returns one of three text labels describing
;; how reasonable the coupon hunt appears:
;; - "rushed"   : finished quickly but maybe without big savings
;; - "balanced" : roughly in line with the configured expectations
;; - "overkill" : took too many blocks for the savings achieved
(define-read-only (session-mood (id uint))
  (let ((maybe-session (map-get? sessions { id: id })))
    (match maybe-session session
      (let
        (
          (limit (get max-blocks-budget session))
          (goal (get target-savings session))
          (saved (get actual-savings session))
          (spent (blocks-spent id))
        )
        (if (and (<= spent (/ limit u2)) (< saved goal))
            "rushed"
            (if (and (<= spent limit) (>= saved goal))
                "balanced"
                "overkill"
            )
        )
      )
      "rushed"
    )
  )
)

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

