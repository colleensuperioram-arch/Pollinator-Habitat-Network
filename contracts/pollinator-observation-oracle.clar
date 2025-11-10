;; title: pollinator-observation-oracle
;; version: 1.0.0
;; summary: Oracle for aggregating pollinator observations from citizen scientists
;; description: Aggregates bee, butterfly, and hummingbird sightings with verification

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-verified (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-already-exists (err u105))

;; pollinator types
(define-constant pollinator-bee u1)
(define-constant pollinator-butterfly u2)
(define-constant pollinator-hummingbird u3)
(define-constant pollinator-other u4)

;; data vars
(define-data-var observation-id-nonce uint u0)
(define-data-var total-observations uint u0)
(define-data-var verified-observations uint u0)
(define-data-var total-observers uint u0)

;; data maps
(define-map observations
  { observation-id: uint }
  {
    observer: principal,
    pollinator-type: uint,
    species-name: (string-ascii 50),
    count: uint,
    location-lat: int,
    location-lon: int,
    observed-at: uint,
    submitted-at: uint,
    verified: bool,
    verifier: (optional principal),
    confidence-score: uint,
    has-photo: bool
  }
)

(define-map observer-stats
  { observer: principal }
  {
    total-observations: uint,
    verified-observations: uint,
    reputation-score: uint,
    joined-at: uint
  }
)

(define-map species-observations
  { species-name: (string-ascii 50) }
  {
    observation-count: uint,
    unique-observers: uint,
    first-sighted: uint,
    last-sighted: uint
  }
)

(define-map pollinator-type-count
  { pollinator-type: uint }
  { count: uint }
)

(define-map location-observations
  { location-lat: int, location-lon: int }
  { count: uint }
)

(define-map monthly-observations
  { year: uint, month: uint }
  { count: uint }
)

(define-map verifiers
  { verifier: principal }
  {
    verified-count: uint,
    authorized: bool
  }
)

(define-map observation-tags
  { observation-id: uint, tag-id: uint }
  { tag: (string-ascii 30) }
)

;; private functions
(define-private (is-valid-pollinator-type (p-type uint))
  (or
    (is-eq p-type pollinator-bee)
    (is-eq p-type pollinator-butterfly)
    (is-eq p-type pollinator-hummingbird)
    (is-eq p-type pollinator-other)
  )
)

(define-private (is-valid-count (count uint))
  (and (> count u0) (<= count u10000))
)

(define-private (is-valid-confidence (score uint))
  (<= score u100)
)

(define-private (is-authorized-verifier (verifier principal))
  (default-to false (get authorized (map-get? verifiers { verifier: verifier })))
)

(define-private (calculate-reputation (total uint) (verified uint))
  (if (is-eq total u0)
    u0
    (/ (* verified u100) total)
  )
)

(define-private (get-month-from-block (block uint))
  (mod (/ block u4320) u12)
)

(define-private (get-year-from-block (block uint))
  (/ block u52560)
)

;; public functions
(define-public (submit-observation
    (pollinator-type uint)
    (species-name (string-ascii 50))
    (count uint)
    (location-lat int)
    (location-lon int)
    (observed-at uint)
    (confidence-score uint)
    (has-photo bool)
  )
  (let
    (
      (new-observation-id (var-get observation-id-nonce))
      (current-height stacks-block-height)
      (observer-data (default-to
        { total-observations: u0, verified-observations: u0, reputation-score: u0, joined-at: current-height }
        (map-get? observer-stats { observer: tx-sender })
      ))
      (species-data (map-get? species-observations { species-name: species-name }))
      (month (get-month-from-block current-height))
      (year (get-year-from-block current-height))
    )
    (asserts! (is-valid-pollinator-type pollinator-type) err-invalid-input)
    (asserts! (is-valid-count count) err-invalid-input)
    (asserts! (is-valid-confidence confidence-score) err-invalid-input)
    (asserts! (<= observed-at current-height) err-invalid-input)
    
    (map-set observations
      { observation-id: new-observation-id }
      {
        observer: tx-sender,
        pollinator-type: pollinator-type,
        species-name: species-name,
        count: count,
        location-lat: location-lat,
        location-lon: location-lon,
        observed-at: observed-at,
        submitted-at: current-height,
        verified: false,
        verifier: none,
        confidence-score: confidence-score,
        has-photo: has-photo
      }
    )
    
    (map-set observer-stats
      { observer: tx-sender }
      (merge observer-data { total-observations: (+ (get total-observations observer-data) u1) })
    )
    
    (match species-data
      existing-data
        (map-set species-observations
          { species-name: species-name }
          {
            observation-count: (+ (get observation-count existing-data) u1),
            unique-observers: (get unique-observers existing-data),
            first-sighted: (get first-sighted existing-data),
            last-sighted: current-height
          }
        )
      (map-set species-observations
        { species-name: species-name }
        {
          observation-count: u1,
          unique-observers: u1,
          first-sighted: current-height,
          last-sighted: current-height
        }
      )
    )
    
    (map-set pollinator-type-count
      { pollinator-type: pollinator-type }
      { count: (+ (default-to u0 (get count (map-get? pollinator-type-count { pollinator-type: pollinator-type }))) u1) }
    )
    
    (map-set location-observations
      { location-lat: location-lat, location-lon: location-lon }
      { count: (+ (default-to u0 (get count (map-get? location-observations { location-lat: location-lat, location-lon: location-lon }))) u1) }
    )
    
    (map-set monthly-observations
      { year: year, month: month }
      { count: (+ (default-to u0 (get count (map-get? monthly-observations { year: year, month: month }))) u1) }
    )
    
    (var-set observation-id-nonce (+ new-observation-id u1))
    (var-set total-observations (+ (var-get total-observations) u1))
    
    (if (is-eq (get total-observations observer-data) u0)
      (var-set total-observers (+ (var-get total-observers) u1))
      true
    )
    
    (ok new-observation-id)
  )
)

(define-public (verify-observation (observation-id uint))
  (let
    (
      (observation (unwrap! (map-get? observations { observation-id: observation-id }) err-not-found))
      (observer (get observer observation))
      (observer-data (unwrap! (map-get? observer-stats { observer: observer }) err-not-found))
    )
    (asserts! (is-authorized-verifier tx-sender) err-unauthorized)
    (asserts! (not (get verified observation)) err-already-verified)
    
    (map-set observations
      { observation-id: observation-id }
      (merge observation { verified: true, verifier: (some tx-sender) })
    )
    
    (let
      (
        (new-verified-count (+ (get verified-observations observer-data) u1))
        (new-total (get total-observations observer-data))
      )
      (map-set observer-stats
        { observer: observer }
        (merge observer-data 
          { 
            verified-observations: new-verified-count,
            reputation-score: (calculate-reputation new-total new-verified-count)
          }
        )
      )
    )
    
    (map-set verifiers
      { verifier: tx-sender }
      { 
        verified-count: (+ (default-to u0 (get verified-count (map-get? verifiers { verifier: tx-sender }))) u1),
        authorized: true
      }
    )
    
    (var-set verified-observations (+ (var-get verified-observations) u1))
    (ok true)
  )
)

(define-public (authorize-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set verifiers
      { verifier: verifier }
      {
        verified-count: (default-to u0 (get verified-count (map-get? verifiers { verifier: verifier }))),
        authorized: true
      }
    )
    (ok true)
  )
)

(define-public (revoke-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set verifiers
      { verifier: verifier }
      {
        verified-count: (default-to u0 (get verified-count (map-get? verifiers { verifier: verifier }))),
        authorized: false
      }
    )
    (ok true)
  )
)

(define-public (add-observation-tag (observation-id uint) (tag-id uint) (tag (string-ascii 30)))
  (let
    (
      (observation (unwrap! (map-get? observations { observation-id: observation-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get observer observation)) err-unauthorized)
    (map-set observation-tags
      { observation-id: observation-id, tag-id: tag-id }
      { tag: tag }
    )
    (ok true)
  )
)

;; read only functions
(define-read-only (get-observation (observation-id uint))
  (ok (map-get? observations { observation-id: observation-id }))
)

(define-read-only (get-observer-stats (observer principal))
  (ok (map-get? observer-stats { observer: observer }))
)

(define-read-only (get-species-data (species-name (string-ascii 50)))
  (ok (map-get? species-observations { species-name: species-name }))
)

(define-read-only (get-pollinator-type-count (pollinator-type uint))
  (ok (default-to u0 (get count (map-get? pollinator-type-count { pollinator-type: pollinator-type }))))
)

(define-read-only (get-location-observations (location-lat int) (location-lon int))
  (ok (default-to u0 (get count (map-get? location-observations { location-lat: location-lat, location-lon: location-lon }))))
)

(define-read-only (get-monthly-observations (year uint) (month uint))
  (ok (default-to u0 (get count (map-get? monthly-observations { year: year, month: month }))))
)

(define-read-only (get-total-observations)
  (ok (var-get total-observations))
)

(define-read-only (get-verified-observations)
  (ok (var-get verified-observations))
)

(define-read-only (get-total-observers)
  (ok (var-get total-observers))
)

(define-read-only (is-verifier (verifier principal))
  (ok (is-authorized-verifier verifier))
)

(define-read-only (get-observation-tag (observation-id uint) (tag-id uint))
  (ok (map-get? observation-tags { observation-id: observation-id, tag-id: tag-id }))
)

