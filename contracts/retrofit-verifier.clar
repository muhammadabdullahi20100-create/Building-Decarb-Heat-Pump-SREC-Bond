;; Retrofit Verifier Contract
;; Device attestation, MAC address tracking, and installation GPS proofs
;; Ensures authenticity of heat pump installations for bond verification

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-data (err u202))
(define-constant err-already-registered (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-not-verified (err u205))
(define-constant err-device-inactive (err u206))

;; Data Variables
(define-data-var verifier-admin principal tx-sender)
(define-data-var total-devices uint u0)
(define-data-var total-installations uint u0)
(define-data-var verification-threshold uint u3)

;; Heat pump device registry
(define-map devices
  { device-id: uint }
  {
    mac-address: (string-ascii 17),
    manufacturer: (string-ascii 50),
    model: (string-ascii 50),
    serial-number: (string-ascii 50),
    registered-at: uint,
    active: bool
  }
)

;; Device installation records
(define-map installations
  { device-id: uint }
  {
    site-id: uint,
    installer: principal,
    installation-date: uint,
    gps-latitude: int,
    gps-longitude: int,
    gps-accuracy: uint,
    verification-status: (string-ascii 20),
    verified-at: uint
  }
)

;; MAC address to device-id mapping
(define-map mac-registry
  { mac-address: (string-ascii 17) }
  { device-id: uint, registered: bool }
)

;; Manufacturer attestations
(define-map manufacturer-attestations
  { device-id: uint }
  {
    attestation-hash: (buff 32),
    manufacturer-signature: (buff 65),
    attested-at: uint,
    verified: bool
  }
)

;; Installer certifications
(define-map installer-certifications
  { installer: principal }
  {
    certification-id: (string-ascii 50),
    certified: bool,
    certified-at: uint,
    expires-at: uint
  }
)

;; GPS verification records
(define-map gps-verifications
  { device-id: uint }
  {
    verified-latitude: int,
    verified-longitude: int,
    verification-timestamp: uint,
    verification-method: (string-ascii 50),
    confidence-score: uint
  }
)

;; Device operational status
(define-map device-status
  { device-id: uint }
  {
    operational: bool,
    last-heartbeat: uint,
    total-runtime: uint,
    maintenance-count: uint
  }
)

;; Read-only functions

(define-read-only (get-device-info (device-id uint))
  (map-get? devices { device-id: device-id })
)

(define-read-only (get-installation-info (device-id uint))
  (map-get? installations { device-id: device-id })
)

(define-read-only (get-device-by-mac (mac-address (string-ascii 17)))
  (map-get? mac-registry { mac-address: mac-address })
)

(define-read-only (get-manufacturer-attestation (device-id uint))
  (map-get? manufacturer-attestations { device-id: device-id })
)

(define-read-only (is-installer-certified (installer principal))
  (default-to false
    (get certified (map-get? installer-certifications { installer: installer }))
  )
)

(define-read-only (get-gps-verification (device-id uint))
  (map-get? gps-verifications { device-id: device-id })
)

(define-read-only (get-device-status (device-id uint))
  (map-get? device-status { device-id: device-id })
)

(define-read-only (get-total-devices)
  (var-get total-devices)
)

(define-read-only (get-total-installations)
  (var-get total-installations)
)

(define-read-only (is-device-verified (device-id uint))
  (let
    (
      (installation (map-get? installations { device-id: device-id }))
    )
    (match installation
      install (is-eq (get verification-status install) "verified")
      false
    )
  )
)

;; Public functions

(define-public (register-device
    (mac-address (string-ascii 17))
    (manufacturer (string-ascii 50))
    (model (string-ascii 50))
    (serial-number (string-ascii 50))
  )
  (let
    (
      (device-id (+ (var-get total-devices) u1))
    )
    (asserts! (is-none (map-get? mac-registry { mac-address: mac-address })) err-already-registered)
    
    (map-set devices
      { device-id: device-id }
      {
        mac-address: mac-address,
        manufacturer: manufacturer,
        model: model,
        serial-number: serial-number,
        registered-at: stacks-block-height,
        active: true
      }
    )
    
    (map-set mac-registry
      { mac-address: mac-address }
      { device-id: device-id, registered: true }
    )
    
    (map-set device-status
      { device-id: device-id }
      {
        operational: false,
        last-heartbeat: u0,
        total-runtime: u0,
        maintenance-count: u0
      }
    )
    
    (var-set total-devices device-id)
    (ok device-id)
  )
)

(define-public (record-installation
    (device-id uint)
    (site-id uint)
    (gps-latitude int)
    (gps-longitude int)
    (gps-accuracy uint)
  )
  (let
    (
      (device (unwrap! (map-get? devices { device-id: device-id }) err-not-found))
    )
    (asserts! (is-installer-certified tx-sender) err-unauthorized)
    (asserts! (get active device) err-device-inactive)
    (asserts! (is-none (map-get? installations { device-id: device-id })) err-already-registered)
    
    (map-set installations
      { device-id: device-id }
      {
        site-id: site-id,
        installer: tx-sender,
        installation-date: stacks-block-height,
        gps-latitude: gps-latitude,
        gps-longitude: gps-longitude,
        gps-accuracy: gps-accuracy,
        verification-status: "pending",
        verified-at: u0
      }
    )
    
    (var-set total-installations (+ (var-get total-installations) u1))
    (ok true)
  )
)

(define-public (submit-manufacturer-attestation
    (device-id uint)
    (attestation-hash (buff 32))
    (manufacturer-signature (buff 65))
  )
  (let
    (
      (device (unwrap! (map-get? devices { device-id: device-id }) err-not-found))
    )
    (asserts! (get active device) err-device-inactive)
    
    (map-set manufacturer-attestations
      { device-id: device-id }
      {
        attestation-hash: attestation-hash,
        manufacturer-signature: manufacturer-signature,
        attested-at: stacks-block-height,
        verified: true
      }
    )
    
    (ok true)
  )
)

(define-public (verify-gps-location
    (device-id uint)
    (verification-method (string-ascii 50))
    (confidence-score uint)
  )
  (let
    (
      (installation (unwrap! (map-get? installations { device-id: device-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (var-get verifier-admin)) err-owner-only)
    (asserts! (<= confidence-score u100) err-invalid-data)
    
    (map-set gps-verifications
      { device-id: device-id }
      {
        verified-latitude: (get gps-latitude installation),
        verified-longitude: (get gps-longitude installation),
        verification-timestamp: stacks-block-height,
        verification-method: verification-method,
        confidence-score: confidence-score
      }
    )
    
    (if (>= confidence-score (var-get verification-threshold))
      (map-set installations
        { device-id: device-id }
        (merge installation { verification-status: "verified", verified-at: stacks-block-height })
      )
      (map-set installations
        { device-id: device-id }
        (merge installation { verification-status: "failed" })
      )
    )
    
    (ok true)
  )
)

(define-public (update-device-heartbeat (device-id uint) (runtime uint))
  (let
    (
      (device (unwrap! (map-get? devices { device-id: device-id }) err-not-found))
      (status (unwrap! (map-get? device-status { device-id: device-id }) err-not-found))
    )
    (asserts! (get active device) err-device-inactive)
    
    (map-set device-status
      { device-id: device-id }
      {
        operational: true,
        last-heartbeat: stacks-block-height,
        total-runtime: (+ (get total-runtime status) runtime),
        maintenance-count: (get maintenance-count status)
      }
    )
    
    (ok true)
  )
)

;; Admin functions

(define-public (certify-installer
    (installer principal)
    (certification-id (string-ascii 50))
    (expires-at uint)
  )
  (begin
    (asserts! (is-eq tx-sender (var-get verifier-admin)) err-owner-only)
    
    (map-set installer-certifications
      { installer: installer }
      {
        certification-id: certification-id,
        certified: true,
        certified-at: stacks-block-height,
        expires-at: expires-at
      }
    )
    
    (ok true)
  )
)

(define-public (revoke-installer-certification (installer principal))
  (begin
    (asserts! (is-eq tx-sender (var-get verifier-admin)) err-owner-only)
    
    (match (map-get? installer-certifications { installer: installer })
      cert (map-set installer-certifications
              { installer: installer }
              (merge cert { certified: false })
            )
      false
    )
    
    (ok true)
  )
)

(define-public (deactivate-device (device-id uint))
  (let
    (
      (device (unwrap! (map-get? devices { device-id: device-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (var-get verifier-admin)) err-owner-only)
    
    (map-set devices
      { device-id: device-id }
      (merge device { active: false })
    )
    
    (ok true)
  )
)

(define-public (set-verification-threshold (threshold uint))
  (begin
    (asserts! (is-eq tx-sender (var-get verifier-admin)) err-owner-only)
    (asserts! (<= threshold u100) err-invalid-data)
    (var-set verification-threshold threshold)
    (ok true)
  )
)

(define-public (transfer-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get verifier-admin)) err-owner-only)
    (var-set verifier-admin new-admin)
    (ok true)
  )
)