;; title: late-night-risk-detector
;; version: 1.0.0
;; summary: Flags impulse buys with buyer's remorse probability
;; description: Keeps a diary of potential late-night purchases and classifies their regret risk.

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Constants
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-constant ERR-BAD-PROBABILITY (err u1000))
(define-constant ERR-NOT-OWNER (err u1001))
(define-constant ERR-NOT-FOUND (err u1002))

(define-constant MAX-PROBABILITY u100)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Data Vars
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Next confession id (monotonically increasing)
(define-data-var next-confession-id uint u1)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Data Maps
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; A single diary entry for an almost-purchase.
;;
;; id -> {
;;   owner: principal
;;   item: (string-ascii 100)
;;   price: uint                      ;; price in microstacks
;;   category: (string-ascii 32)
;;   created-at-height: uint          ;; block height when temptation happened
;;   remorse-probability: uint        ;; 0-100
;; }

(define-map confessions
  { id: uint }
  {
    owner: principal,
    item: (string-ascii 100),
    price: uint,
    category: (string-ascii 32),
    created-at-height: uint,
    remorse-probability: uint
  }
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Helper Functions (private)
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-private (validate-probability (p uint))
  (begin
    (asserts! (<= p MAX-PROBABILITY) ERR-BAD-PROBABILITY)
    (ok true)
  )
)

(define-private (ensure-owner (entry { owner: principal, item: (string-ascii 100), price: uint, category: (string-ascii 32), created-at-height: uint, remorse-probability: uint }))
  (begin
    (asserts! (is-eq tx-sender (get owner entry)) ERR-NOT-OWNER)
    (ok true)
  )
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Public Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Confess a new almost-purchase. Returns the id of the new entry.
(define-public (confess
    (item (string-ascii 100))
    (price uint)
    (category (string-ascii 32))
    (remorse-probability uint)
  )
  (begin
    (try! (validate-probability remorse-probability))
    (let ((id (var-get next-confession-id)))
      (var-set next-confession-id (+ id u1))
      (map-set confessions
        { id: id }
        {
          owner: tx-sender,
          item: item,
          price: price,
          category: category,
          created-at-height: u0,
          remorse-probability: remorse-probability
        }
      )
      (ok id)
    )
  )
)

;; Update the remorse probability for an existing entry.
;; Only the original owner may update their own diary entry.
(define-public (update-remorse
    (id uint)
    (new-remorse-probability uint)
  )
  (let ((maybe-entry (map-get? confessions { id: id })))
    (match maybe-entry entry
      (begin
        (try! (ensure-owner entry))
        (try! (validate-probability new-remorse-probability))
        (map-set confessions
          { id: id }
          {
            owner: (get owner entry),
            item: (get item entry),
            price: (get price entry),
            category: (get category entry),
            created-at-height: (get created-at-height entry),
            remorse-probability: new-remorse-probability
          }
        )
        (ok true)
      )
      ERR-NOT-FOUND
    )
  )
)

;; Soft-delete an entry by setting remorse probability to 0.
(define-public (soft-clear (id uint))
  (let ((maybe-entry (map-get? confessions { id: id })))
    (match maybe-entry entry
      (begin
        (try! (ensure-owner entry))
        (map-set confessions
          { id: id }
          {
            owner: (get owner entry),
            item: (get item entry),
            price: (get price entry),
            category: (get category entry),
            created-at-height: (get created-at-height entry),
            remorse-probability: u0
          }
        )
        (ok true)
      )
      ERR-NOT-FOUND
    )
  )
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Read-Only Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Get a single confession by id, if present.
(define-read-only (get-confession (id uint))
  (map-get? confessions { id: id })
)

;; Returns the current next-confession-id (useful to know upper bound for ids).
(define-read-only (get-next-confession-id)
  (var-get next-confession-id)
)

;; Determine if a confession is considered "high risk" based on a supplied
;; threshold. If the entry is missing, return false.
(define-read-only (is-high-risk
    (id uint)
    (threshold uint)
  )
  (let ((maybe-entry (map-get? confessions { id: id })))
    (match maybe-entry entry
      (> (get remorse-probability entry) threshold)
      false
    )
  )
)

;; Convenience: classify risk into three simple bands using the stored
;; remorse probability.
;;
;; - 0-33  => "low"
;; - 34-66 => "medium"
;; - 67-100 => "high"
(define-read-only (risk-band (id uint))
  (let ((maybe-entry (map-get? confessions { id: id })))
    (match maybe-entry entry
      (let ((p (get remorse-probability entry)))
        (if (<= p u33)
            (some "low")
            (if (<= p u66)
                (some "medium")
                (some "high")
            )
        )
      )
      none
    )
  )
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Private Functions (placeholders for future extension)
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-private (noop)
  (ok true)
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

