;; title: milk-forgotten-heuristic
;; version: 1.0.0
;; summary: Predicts the probability of forgetting the main item
;; description: Analyzes shopping patterns and user behavior to calculate the likelihood of forgetting essential items during errand runs

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-value (err u103))
(define-constant err-unauthorized (err u104))

(define-constant max-importance u100)
(define-constant min-importance u0)
(define-constant base-forgetfulness u50)

;; data vars
;;
(define-data-var total-users uint u0)
(define-data-var total-predictions uint u0)
(define-data-var global-accuracy uint u0)

;; data maps
;;
(define-map users
  principal
  {
    total-predictions: uint,
    correct-predictions: uint,
    forgetfulness-score: uint,
    registered-at: uint
  }
)

(define-map item-importance
  { user: principal, item-name: (string-ascii 50) }
  { importance: uint, times-forgotten: uint, times-remembered: uint }
)

(define-map prediction-history
  { user: principal, prediction-id: uint }
  {
    item-name: (string-ascii 50),
    predicted-probability: uint,
    actual-forgotten: bool,
    timestamp: uint
  }
)

(define-map user-prediction-counter
  principal
  uint
)

;; private functions
;;

(define-private (calculate-base-probability (user principal))
  (let
    (
      (user-data (unwrap! (map-get? users user) base-forgetfulness))
    )
    (get forgetfulness-score user-data)
  )
)

(define-private (adjust-probability-by-importance (base-prob uint) (importance uint))
  (let
    (
      (adjustment (/ (* importance u50) u100))
    )
    (if (> importance u50)
      (if (> base-prob adjustment)
        (- base-prob adjustment)
        u0
      )
      (let
        (
          (new-prob (+ base-prob adjustment))
        )
        (if (> new-prob u100)
          u100
          new-prob
        )
      )
    )
  )
)

(define-private (update-user-accuracy (user principal) (was-correct bool))
  (let
    (
      (user-data (unwrap! (map-get? users user) false))
      (new-correct (if was-correct (+ (get correct-predictions user-data) u1) (get correct-predictions user-data)))
      (new-total (+ (get total-predictions user-data) u1))
      (new-score (/ (* new-correct u100) new-total))
    )
    (map-set users user
      (merge user-data {
        total-predictions: new-total,
        correct-predictions: new-correct,
        forgetfulness-score: (- u100 new-score)
      })
    )
    true
  )
)

(define-private (calculate-item-history-factor (user principal) (item-name (string-ascii 50)))
  (let
    (
      (item-data (map-get? item-importance { user: user, item-name: item-name }))
    )
    (match item-data
      data
      (let
        (
          (total-attempts (+ (get times-forgotten data) (get times-remembered data)))
          (forgotten-rate (if (> total-attempts u0)
            (/ (* (get times-forgotten data) u100) total-attempts)
            u50
          ))
        )
        forgotten-rate
      )
      u50
    )
  )
)

;; public functions
;;

(define-public (register-user)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? users caller)) err-already-exists)
    (map-set users caller {
      total-predictions: u0,
      correct-predictions: u0,
      forgetfulness-score: base-forgetfulness,
      registered-at: stacks-block-height
    })
    (var-set total-users (+ (var-get total-users) u1))
    (ok true)
  )
)

(define-public (set-item-importance (item-name (string-ascii 50)) (importance uint))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-some (map-get? users caller)) err-not-found)
    (asserts! (and (>= importance min-importance) (<= importance max-importance)) err-invalid-value)
    
    (match (map-get? item-importance { user: caller, item-name: item-name })
      existing-data
      (map-set item-importance
        { user: caller, item-name: item-name }
        (merge existing-data { importance: importance })
      )
      (map-set item-importance
        { user: caller, item-name: item-name }
        { importance: importance, times-forgotten: u0, times-remembered: u0 }
      )
    )
    (ok true)
  )
)

(define-public (predict-forgetfulness (item-name (string-ascii 50)))
  (let
    (
      (caller tx-sender)
      (base-prob (calculate-base-probability caller))
      (item-data (map-get? item-importance { user: caller, item-name: item-name }))
      (importance (default-to u50 (get importance item-data)))
      (history-factor (calculate-item-history-factor caller item-name))
      (adjusted-prob (adjust-probability-by-importance base-prob importance))
      (final-prob (/ (+ adjusted-prob history-factor) u2))
      (prediction-id (default-to u0 (map-get? user-prediction-counter caller)))
    )
    (asserts! (is-some (map-get? users caller)) err-not-found)
    
    (map-set prediction-history
      { user: caller, prediction-id: prediction-id }
      {
        item-name: item-name,
        predicted-probability: final-prob,
        actual-forgotten: false,
        timestamp: stacks-block-height
      }
    )
    (map-set user-prediction-counter caller (+ prediction-id u1))
    (var-set total-predictions (+ (var-get total-predictions) u1))
    (ok final-prob)
  )
)

(define-public (record-outcome (item-name (string-ascii 50)) (was-forgotten bool))
  (let
    (
      (caller tx-sender)
      (item-key { user: caller, item-name: item-name })
      (item-data (map-get? item-importance item-key))
    )
    (asserts! (is-some (map-get? users caller)) err-not-found)
    
    (match item-data
      data
      (begin
        (if was-forgotten
          (map-set item-importance item-key
            (merge data { times-forgotten: (+ (get times-forgotten data) u1) })
          )
          (map-set item-importance item-key
            (merge data { times-remembered: (+ (get times-remembered data) u1) })
          )
        )
        (update-user-accuracy caller (not was-forgotten))
        (ok true)
      )
      (begin
        (map-set item-importance item-key
          {
            importance: u50,
            times-forgotten: (if was-forgotten u1 u0),
            times-remembered: (if was-forgotten u0 u1)
          }
        )
        (ok true)
      )
    )
  )
)

;; read only functions
;;

(define-read-only (get-user-score (user principal))
  (ok (map-get? users user))
)

(define-read-only (get-item-importance (user principal) (item-name (string-ascii 50)))
  (ok (map-get? item-importance { user: user, item-name: item-name }))
)

(define-read-only (get-prediction-history (user principal) (prediction-id uint))
  (ok (map-get? prediction-history { user: user, prediction-id: prediction-id }))
)

(define-read-only (get-total-users)
  (ok (var-get total-users))
)

(define-read-only (get-total-predictions)
  (ok (var-get total-predictions))
)

(define-read-only (get-global-accuracy)
  (ok (var-get global-accuracy))
)

(define-read-only (get-user-prediction-count (user principal))
  (ok (default-to u0 (map-get? user-prediction-counter user)))
)

