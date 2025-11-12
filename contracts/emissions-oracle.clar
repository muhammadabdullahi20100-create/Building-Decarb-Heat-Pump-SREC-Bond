;; Emissions Oracle Contract
;; Tracks hourly site CO2e emissions from fuel use and grid intensity
;; Provides verified emissions reduction calculations for bond amortization

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-data (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-timestamp (err u105))

;; Data Variables
(define-data-var oracle-admin principal tx-sender)
(define-data-var total-sites uint u0)
(define-data-var total-readings uint u0)

;; Site registration data
(define-map sites
  { site-id: uint }
  {
    owner: principal,
    location: (string-ascii 100),
    baseline-emissions: uint,
    registered-at: uint,
    active: bool
  }
)

;; Hourly emissions data
(define-map emissions-data
  { site-id: uint, timestamp: uint }
  {
    fuel-consumption: uint,
    grid-intensity: uint,
    total-co2e: uint,
    data-source: (string-ascii 50),
    verified: bool,
    recorded-at: uint
  }
)

;; Grid carbon intensity data (gCO2e/kWh)
(define-map grid-carbon-intensity
  { region: (string-ascii 50), timestamp: uint }
  {
    intensity: uint,
    source: (string-ascii 100),
    verified: bool
  }
)

;; Cumulative emissions reductions per site
(define-map emissions-reductions
  { site-id: uint }
  {
    total-reduction: uint,
    last-updated: uint,
    verification-count: uint
  }
)

;; Authorized data providers
(define-map authorized-providers
  { provider: principal }
  { authorized: bool, added-at: uint }
)

;; Read-only functions

(define-read-only (get-site-info (site-id uint))
  (map-get? sites { site-id: site-id })
)

(define-read-only (get-emissions-data (site-id uint) (timestamp uint))
  (map-get? emissions-data { site-id: site-id, timestamp: timestamp })
)

(define-read-only (get-grid-intensity (region (string-ascii 50)) (timestamp uint))
  (map-get? grid-carbon-intensity { region: region, timestamp: timestamp })
)

(define-read-only (get-emissions-reductions (site-id uint))
  (map-get? emissions-reductions { site-id: site-id })
)

(define-read-only (is-provider-authorized (provider principal))
  (default-to false
    (get authorized (map-get? authorized-providers { provider: provider }))
  )
)

(define-read-only (get-total-sites)
  (var-get total-sites)
)

(define-read-only (get-total-readings)
  (var-get total-readings)
)

(define-read-only (calculate-reduction (site-id uint) (current-emissions uint))
  (let
    (
      (site (unwrap! (map-get? sites { site-id: site-id }) err-not-found))
      (baseline (get baseline-emissions site))
    )
    (if (> baseline current-emissions)
      (ok (- baseline current-emissions))
      (ok u0)
    )
  )
)

;; Public functions

(define-public (register-site (location (string-ascii 100)) (baseline-emissions uint))
  (let
    (
      (site-id (+ (var-get total-sites) u1))
    )
    (asserts! (> baseline-emissions u0) err-invalid-data)
    (asserts! (is-none (map-get? sites { site-id: site-id })) err-already-exists)
    
    (map-set sites
      { site-id: site-id }
      {
        owner: tx-sender,
        location: location,
        baseline-emissions: baseline-emissions,
        registered-at: stacks-block-height,
        active: true
      }
    )
    
    (map-set emissions-reductions
      { site-id: site-id }
      {
        total-reduction: u0,
        last-updated: stacks-block-height,
        verification-count: u0
      }
    )
    
    (var-set total-sites site-id)
    (ok site-id)
  )
)

(define-public (record-emissions 
    (site-id uint)
    (timestamp uint)
    (fuel-consumption uint)
    (grid-intensity uint)
    (data-source (string-ascii 50))
  )
  (let
    (
      (site (unwrap! (map-get? sites { site-id: site-id }) err-not-found))
      (total-co2e (+ fuel-consumption (* grid-intensity u1)))
    )
    (asserts! (or (is-eq tx-sender (get owner site)) 
                  (is-provider-authorized tx-sender)) err-unauthorized)
    (asserts! (get active site) err-invalid-data)
    (asserts! (> timestamp u0) err-invalid-timestamp)
    
    (map-set emissions-data
      { site-id: site-id, timestamp: timestamp }
      {
        fuel-consumption: fuel-consumption,
        grid-intensity: grid-intensity,
        total-co2e: total-co2e,
        data-source: data-source,
        verified: (is-provider-authorized tx-sender),
        recorded-at: stacks-block-height
      }
    )
    
    (var-set total-readings (+ (var-get total-readings) u1))
    (ok total-co2e)
  )
)

(define-public (update-grid-intensity
    (region (string-ascii 50))
    (timestamp uint)
    (intensity uint)
    (source (string-ascii 100))
  )
  (begin
    (asserts! (is-provider-authorized tx-sender) err-unauthorized)
    (asserts! (> intensity u0) err-invalid-data)
    
    (map-set grid-carbon-intensity
      { region: region, timestamp: timestamp }
      {
        intensity: intensity,
        source: source,
        verified: true
      }
    )
    (ok true)
  )
)

(define-public (verify-emissions-reduction (site-id uint) (timestamp uint))
  (let
    (
      (site (unwrap! (map-get? sites { site-id: site-id }) err-not-found))
      (emissions (unwrap! (map-get? emissions-data { site-id: site-id, timestamp: timestamp }) err-not-found))
      (current-reductions (unwrap! (map-get? emissions-reductions { site-id: site-id }) err-not-found))
      (baseline (get baseline-emissions site))
      (current-co2e (get total-co2e emissions))
      (reduction (if (> baseline current-co2e) (- baseline current-co2e) u0))
    )
    (asserts! (is-provider-authorized tx-sender) err-unauthorized)
    (asserts! (get active site) err-invalid-data)
    
    (map-set emissions-reductions
      { site-id: site-id }
      {
        total-reduction: (+ (get total-reduction current-reductions) reduction),
        last-updated: stacks-block-height,
        verification-count: (+ (get verification-count current-reductions) u1)
      }
    )
    
    (ok reduction)
  )
)

;; Admin functions

(define-public (authorize-provider (provider principal))
  (begin
    (asserts! (is-eq tx-sender (var-get oracle-admin)) err-owner-only)
    (map-set authorized-providers
      { provider: provider }
      { authorized: true, added-at: stacks-block-height }
    )
    (ok true)
  )
)

(define-public (revoke-provider (provider principal))
  (begin
    (asserts! (is-eq tx-sender (var-get oracle-admin)) err-owner-only)
    (map-set authorized-providers
      { provider: provider }
      { authorized: false, added-at: stacks-block-height }
    )
    (ok true)
  )
)

(define-public (deactivate-site (site-id uint))
  (let
    (
      (site (unwrap! (map-get? sites { site-id: site-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get owner site))
                  (is-eq tx-sender (var-get oracle-admin))) err-unauthorized)
    
    (map-set sites
      { site-id: site-id }
      (merge site { active: false })
    )
    (ok true)
  )
)

(define-public (transfer-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get oracle-admin)) err-owner-only)
    (var-set oracle-admin new-admin)
    (ok true)
  )
)