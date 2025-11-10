;; title: habitat-patch-registry
;; version: 1.0.0
;; summary: Registry for pollinator habitat patches with plant species and bloom tracking
;; description: Maps gardens, meadows, and corridors with plant species and bloom schedules

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))

;; data vars
(define-data-var patch-id-nonce uint u0)
(define-data-var total-habitat-area uint u0)
(define-data-var total-patches uint u0)

;; data maps
(define-map habitat-patches
  { patch-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    location-lat: int,
    location-lon: int,
    area-sqm: uint,
    habitat-type: (string-ascii 20),
    created-at: uint,
    active: bool,
    connectivity-score: uint
  }
)

(define-map plant-species
  { patch-id: uint, species-id: uint }
  {
    species-name: (string-ascii 50),
    plant-count: uint,
    bloom-start-month: uint,
    bloom-end-month: uint,
    native: bool,
    added-at: uint
  }
)

(define-map patch-species-count
  { patch-id: uint }
  { count: uint }
)

(define-map user-patches
  { user: principal, patch-id: uint }
  { exists: bool }
)

(define-map user-patch-count
  { user: principal }
  { count: uint }
)

(define-map bloom-schedule
  { patch-id: uint, month: uint }
  { blooming-species: uint }
)

;; private functions
(define-private (is-valid-month (month uint))
  (and (>= month u1) (<= month u12))
)

(define-private (is-valid-area (area uint))
  (> area u0)
)

(define-private (is-patch-owner (patch-id uint) (user principal))
  (match (map-get? habitat-patches { patch-id: patch-id })
    patch (is-eq (get owner patch) user)
    false
  )
)

(define-private (update-bloom-month (patch-id uint) (month uint))
  (map-set bloom-schedule
    { patch-id: patch-id, month: month }
    { blooming-species: (+ (default-to u0 (get blooming-species 
      (map-get? bloom-schedule { patch-id: patch-id, month: month }))) u1) }
  )
)

;; public functions
(define-public (register-habitat-patch 
    (name (string-ascii 50))
    (location-lat int)
    (location-lon int)
    (area-sqm uint)
    (habitat-type (string-ascii 20))
  )
  (let
    (
      (new-patch-id (var-get patch-id-nonce))
      (current-height stacks-block-height)
    )
    (asserts! (is-valid-area area-sqm) err-invalid-input)
    (map-set habitat-patches
      { patch-id: new-patch-id }
      {
        owner: tx-sender,
        name: name,
        location-lat: location-lat,
        location-lon: location-lon,
        area-sqm: area-sqm,
        habitat-type: habitat-type,
        created-at: current-height,
        active: true,
        connectivity-score: u0
      }
    )
    (map-set user-patches
      { user: tx-sender, patch-id: new-patch-id }
      { exists: true }
    )
    (map-set user-patch-count
      { user: tx-sender }
      { count: (+ (default-to u0 (get count (map-get? user-patch-count { user: tx-sender }))) u1) }
    )
    (map-set patch-species-count
      { patch-id: new-patch-id }
      { count: u0 }
    )
    (var-set patch-id-nonce (+ new-patch-id u1))
    (var-set total-habitat-area (+ (var-get total-habitat-area) area-sqm))
    (var-set total-patches (+ (var-get total-patches) u1))
    (ok new-patch-id)
  )
)

(define-public (add-plant-species
    (patch-id uint)
    (species-id uint)
    (species-name (string-ascii 50))
    (plant-count uint)
    (bloom-start-month uint)
    (bloom-end-month uint)
    (native bool)
  )
  (let
    (
      (current-count (default-to u0 (get count (map-get? patch-species-count { patch-id: patch-id }))))
    )
    (asserts! (is-patch-owner patch-id tx-sender) err-unauthorized)
    (asserts! (is-valid-month bloom-start-month) err-invalid-input)
    (asserts! (is-valid-month bloom-end-month) err-invalid-input)
    (asserts! (> plant-count u0) err-invalid-input)
    (map-set plant-species
      { patch-id: patch-id, species-id: species-id }
      {
        species-name: species-name,
        plant-count: plant-count,
        bloom-start-month: bloom-start-month,
        bloom-end-month: bloom-end-month,
        native: native,
        added-at: stacks-block-height
      }
    )
    (map-set patch-species-count
      { patch-id: patch-id }
      { count: (+ current-count u1) }
    )
    (update-bloom-month patch-id bloom-start-month)
    (if (not (is-eq bloom-start-month bloom-end-month))
      (update-bloom-month patch-id bloom-end-month)
      true
    )
    (ok true)
  )
)

(define-public (update-connectivity-score (patch-id uint) (score uint))
  (let
    (
      (patch (unwrap! (map-get? habitat-patches { patch-id: patch-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= score u100) err-invalid-input)
    (map-set habitat-patches
      { patch-id: patch-id }
      (merge patch { connectivity-score: score })
    )
    (ok true)
  )
)

(define-public (deactivate-patch (patch-id uint))
  (let
    (
      (patch (unwrap! (map-get? habitat-patches { patch-id: patch-id }) err-not-found))
    )
    (asserts! (is-patch-owner patch-id tx-sender) err-unauthorized)
    (asserts! (get active patch) err-invalid-input)
    (map-set habitat-patches
      { patch-id: patch-id }
      (merge patch { active: false })
    )
    (var-set total-habitat-area (- (var-get total-habitat-area) (get area-sqm patch)))
    (var-set total-patches (- (var-get total-patches) u1))
    (ok true)
  )
)

;; read only functions
(define-read-only (get-patch-details (patch-id uint))
  (ok (map-get? habitat-patches { patch-id: patch-id }))
)

(define-read-only (get-plant-species-info (patch-id uint) (species-id uint))
  (ok (map-get? plant-species { patch-id: patch-id, species-id: species-id }))
)

(define-read-only (get-patch-species-count (patch-id uint))
  (ok (default-to u0 (get count (map-get? patch-species-count { patch-id: patch-id }))))
)

(define-read-only (get-bloom-schedule (patch-id uint) (month uint))
  (ok (default-to u0 (get blooming-species (map-get? bloom-schedule { patch-id: patch-id, month: month }))))
)

(define-read-only (get-user-patch-count (user principal))
  (ok (default-to u0 (get count (map-get? user-patch-count { user: user }))))
)

(define-read-only (get-total-habitat-area)
  (ok (var-get total-habitat-area))
)

(define-read-only (get-total-patches)
  (ok (var-get total-patches))
)

(define-read-only (get-next-patch-id)
  (ok (var-get patch-id-nonce))
)

