;; title: queue-length-oracle
;; version: 1.0.0
;; summary: Forecasts checkout lines based on planetary alignment
;; description: Provides predictions for checkout queue lengths using time-based heuristics and store congestion patterns

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-value (err u203))
(define-constant err-unauthorized (err u204))

(define-constant max-queue-length u100)
(define-constant min-queue-length u0)
(define-constant base-queue-estimate u10)
(define-constant alignment-multiplier u3)

;; Planetary cycle constants (in blocks)
(define-constant mercury-cycle u144) ;; ~1 day
(define-constant venus-cycle u360)   ;; ~2.5 days
(define-constant mars-cycle u1008)   ;; ~7 days

;; data vars
;;
(define-data-var total-stores uint u0)
(define-data-var total-predictions uint u0)
(define-data-var total-observations uint u0)
(define-data-var next-store-id uint u1)

;; data maps
;;
(define-map stores
  uint
  {
    name: (string-ascii 100),
    owner: principal,
    latitude: int,
    longitude: int,
    average-queue: uint,
    total-observations: uint,
    last-updated: uint,
    active: bool
  }
)

(define-map store-name-to-id
  (string-ascii 100)
  uint
)

(define-map queue-observations
  { store-id: uint, observation-id: uint }
  {
    queue-length: uint,
    timestamp: uint,
    hour-of-day: uint,
    day-of-week: uint,
    observer: principal
  }
)

(define-map store-observation-counter
  uint
  uint
)

(define-map hourly-averages
  { store-id: uint, hour: uint }
  { total-length: uint, count: uint }
)

(define-map prediction-cache
  { store-id: uint, timestamp: uint }
  uint
)

;; private functions
;;

(define-private (calculate-planetary-alignment (timestamp uint))
  (let
    (
      (mercury-phase (mod timestamp mercury-cycle))
      (venus-phase (mod timestamp venus-cycle))
      (mars-phase (mod timestamp mars-cycle))
      (alignment-score (+ 
        (/ (* mercury-phase u100) mercury-cycle)
        (/ (* venus-phase u100) venus-cycle)
        (/ (* mars-phase u100) mars-cycle)
      ))
      (normalized-score (/ alignment-score u3))
    )
    normalized-score
  )
)

(define-private (get-hour-from-block (height uint))
  (mod (/ height u6) u24)
)

(define-private (get-day-from-block (height uint))
  (mod (/ height u144) u7)
)

(define-private (calculate-time-factor (hour uint))
  (if (or (and (>= hour u11) (<= hour u13)) (and (>= hour u17) (<= hour u19)))
    u150
    (if (or (< hour u8) (> hour u21))
      u50
      u100
    )
  )
)

(define-private (update-store-average (store-id uint) (new-length uint))
  (let
    (
      (store-data (unwrap! (map-get? stores store-id) false))
      (current-avg (get average-queue store-data))
      (current-count (get total-observations store-data))
      (new-total (* current-avg current-count))
      (updated-total (+ new-total new-length))
      (new-count (+ current-count u1))
      (new-avg (/ updated-total new-count))
    )
    (map-set stores store-id
      (merge store-data {
        average-queue: new-avg,
        total-observations: new-count,
        last-updated: stacks-block-height
      })
    )
    true
  )
)

(define-private (update-hourly-average (store-id uint) (hour uint) (queue-length uint))
  (let
    (
      (key { store-id: store-id, hour: hour })
      (current-data (default-to { total-length: u0, count: u0 } (map-get? hourly-averages key)))
      (new-total (+ (get total-length current-data) queue-length))
      (new-count (+ (get count current-data) u1))
    )
    (map-set hourly-averages key { total-length: new-total, count: new-count })
    true
  )
)

(define-private (get-hourly-average (store-id uint) (hour uint))
  (let
    (
      (key { store-id: store-id, hour: hour })
      (data (map-get? hourly-averages key))
    )
    (match data
      stats
      (if (> (get count stats) u0)
        (/ (get total-length stats) (get count stats))
        base-queue-estimate
      )
      base-queue-estimate
    )
  )
)

;; public functions
;;

(define-public (register-store (name (string-ascii 100)) (latitude int) (longitude int))
  (let
    (
      (store-id (var-get next-store-id))
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? store-name-to-id name)) err-already-exists)
    
    (map-set stores store-id {
      name: name,
      owner: caller,
      latitude: latitude,
      longitude: longitude,
      average-queue: base-queue-estimate,
      total-observations: u0,
      last-updated: stacks-block-height,
      active: true
    })
    
    (map-set store-name-to-id name store-id)
    (var-set next-store-id (+ store-id u1))
    (var-set total-stores (+ (var-get total-stores) u1))
    (ok store-id)
  )
)

(define-public (record-queue-length (store-id uint) (queue-length uint))
  (let
    (
      (caller tx-sender)
      (observation-id (default-to u0 (map-get? store-observation-counter store-id)))
      (current-hour (get-hour-from-block stacks-block-height))
      (current-day (get-day-from-block stacks-block-height))
    )
    (asserts! (is-some (map-get? stores store-id)) err-not-found)
    (asserts! (and (>= queue-length min-queue-length) (<= queue-length max-queue-length)) err-invalid-value)
    
    (map-set queue-observations
      { store-id: store-id, observation-id: observation-id }
      {
        queue-length: queue-length,
        timestamp: stacks-block-height,
        hour-of-day: current-hour,
        day-of-week: current-day,
        observer: caller
      }
    )
    
    (map-set store-observation-counter store-id (+ observation-id u1))
    (update-store-average store-id queue-length)
    (update-hourly-average store-id current-hour queue-length)
    (var-set total-observations (+ (var-get total-observations) u1))
    (ok true)
  )
)

(define-public (predict-queue-length (store-id uint))
  (let
    (
      (store-data (unwrap! (map-get? stores store-id) err-not-found))
      (current-hour (get-hour-from-block stacks-block-height))
      (hourly-avg (get-hourly-average store-id current-hour))
      (time-factor (calculate-time-factor current-hour))
      (alignment (calculate-planetary-alignment stacks-block-height))
      (alignment-adjustment (/ (* alignment alignment-multiplier) u100))
      (base-prediction (/ (* hourly-avg time-factor) u100))
      (final-prediction (+ base-prediction alignment-adjustment))
      (bounded-prediction (if (> final-prediction max-queue-length)
        max-queue-length
        final-prediction
      ))
    )
    (asserts! (get active store-data) err-not-found)
    
    (map-set prediction-cache
      { store-id: store-id, timestamp: stacks-block-height }
      bounded-prediction
    )
    (var-set total-predictions (+ (var-get total-predictions) u1))
    (ok bounded-prediction)
  )
)

(define-public (toggle-store-status (store-id uint))
  (let
    (
      (store-data (unwrap! (map-get? stores store-id) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get owner store-data)) err-unauthorized)
    
    (map-set stores store-id
      (merge store-data { active: (not (get active store-data)) })
    )
    (ok true)
  )
)

;; read only functions
;;

(define-read-only (get-store-info (store-id uint))
  (ok (map-get? stores store-id))
)

(define-read-only (get-store-by-name (name (string-ascii 100)))
  (let
    (
      (store-id (map-get? store-name-to-id name))
    )
    (match store-id
      id
      (ok (map-get? stores id))
      (ok none)
    )
  )
)

(define-read-only (get-observation (store-id uint) (observation-id uint))
  (ok (map-get? queue-observations { store-id: store-id, observation-id: observation-id }))
)

(define-read-only (get-total-stores)
  (ok (var-get total-stores))
)

(define-read-only (get-total-predictions)
  (ok (var-get total-predictions))
)

(define-read-only (get-total-observations)
  (ok (var-get total-observations))
)

(define-read-only (calculate-alignment-factor (timestamp uint))
  (ok (calculate-planetary-alignment timestamp))
)

(define-read-only (get-cached-prediction (store-id uint) (timestamp uint))
  (ok (map-get? prediction-cache { store-id: store-id, timestamp: timestamp }))
)

(define-read-only (get-store-observation-count (store-id uint))
  (ok (default-to u0 (map-get? store-observation-counter store-id)))
)

