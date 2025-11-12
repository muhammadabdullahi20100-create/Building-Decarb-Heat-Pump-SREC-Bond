;; Amortization Lockbox Contract
;; Revenue capture from energy savings and SRECs to service debt
;; Manages bond payments and financial distribution to bondholders

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-not-found (err u301))
(define-constant err-invalid-amount (err u302))
(define-constant err-insufficient-funds (err u303))
(define-constant err-unauthorized (err u304))
(define-constant err-payment-failed (err u305))
(define-constant err-bond-not-active (err u306))

;; Data Variables
(define-data-var lockbox-admin principal tx-sender)
(define-data-var total-bonds uint u0)
(define-data-var total-revenue-collected uint u0)
(define-data-var total-payments-made uint u0)
(define-data-var reserve-balance uint u0)

;; Bond issuance details
(define-map bonds
  { bond-id: uint }
  {
    issuer: principal,
    principal-amount: uint,
    interest-rate: uint,
    term-months: uint,
    issued-at: uint,
    maturity-date: uint,
    active: bool
  }
)

;; Bondholder registry
(define-map bondholders
  { bond-id: uint, holder: principal }
  {
    shares: uint,
    acquired-at: uint,
    total-received: uint
  }
)

;; Revenue sources tracking
(define-map revenue-entries
  { entry-id: uint }
  {
    bond-id: uint,
    source-type: (string-ascii 20),
    amount: uint,
    recorded-at: uint,
    site-id: uint,
    verified: bool
  }
)

;; Payment schedule
(define-map payment-schedule
  { bond-id: uint, payment-number: uint }
  {
    due-date: uint,
    principal-due: uint,
    interest-due: uint,
    total-due: uint,
    paid: bool,
    paid-at: uint
  }
)

;; Payment history
(define-map payment-history
  { bond-id: uint, payment-id: uint }
  {
    recipient: principal,
    amount: uint,
    payment-type: (string-ascii 20),
    processed-at: uint
  }
)

;; SREC tracking
(define-map srec-credits
  { bond-id: uint, srec-id: uint }
  {
    site-id: uint,
    emissions-reduction: uint,
    credit-value: uint,
    generated-at: uint,
    sold: bool,
    sale-amount: uint
  }
)

;; Revenue allocation settings
(define-map allocation-rules
  { bond-id: uint }
  {
    debt-service-percentage: uint,
    reserve-percentage: uint,
    operational-percentage: uint
  }
)

;; Read-only functions

(define-read-only (get-bond-info (bond-id uint))
  (map-get? bonds { bond-id: bond-id })
)

(define-read-only (get-bondholder-info (bond-id uint) (holder principal))
  (map-get? bondholders { bond-id: bond-id, holder: holder })
)

(define-read-only (get-payment-schedule (bond-id uint) (payment-number uint))
  (map-get? payment-schedule { bond-id: bond-id, payment-number: payment-number })
)

(define-read-only (get-revenue-entry (entry-id uint))
  (map-get? revenue-entries { entry-id: entry-id })
)

(define-read-only (get-srec-credit (bond-id uint) (srec-id uint))
  (map-get? srec-credits { bond-id: bond-id, srec-id: srec-id })
)

(define-read-only (get-allocation-rules (bond-id uint))
  (map-get? allocation-rules { bond-id: bond-id })
)

(define-read-only (get-total-bonds)
  (var-get total-bonds)
)

(define-read-only (get-total-revenue)
  (var-get total-revenue-collected)
)

(define-read-only (get-reserve-balance)
  (var-get reserve-balance)
)

(define-read-only (calculate-monthly-payment (principal-amount uint) (interest-rate uint) (term-months uint))
  (let
    (
      (monthly-rate (/ interest-rate u1200))
      (numerator (* principal-amount monthly-rate))
      (denominator (- u100 (/ u100 (+ u100 (* monthly-rate term-months)))))
    )
    (if (> denominator u0)
      (ok (/ numerator denominator))
      (ok u0)
    )
  )
)

;; Public functions

(define-public (issue-bond
    (principal-amount uint)
    (interest-rate uint)
    (term-months uint)
  )
  (let
    (
      (bond-id (+ (var-get total-bonds) u1))
      (maturity-date (+ stacks-block-height (* term-months u720)))
    )
    (asserts! (> principal-amount u0) err-invalid-amount)
    (asserts! (> term-months u0) err-invalid-amount)
    
    (map-set bonds
      { bond-id: bond-id }
      {
        issuer: tx-sender,
        principal-amount: principal-amount,
        interest-rate: interest-rate,
        term-months: term-months,
        issued-at: stacks-block-height,
        maturity-date: maturity-date,
        active: true
      }
    )
    
    (map-set allocation-rules
      { bond-id: bond-id }
      {
        debt-service-percentage: u70,
        reserve-percentage: u20,
        operational-percentage: u10
      }
    )
    
    (var-set total-bonds bond-id)
    (ok bond-id)
  )
)

(define-public (register-bondholder (bond-id uint) (shares uint))
  (let
    (
      (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-not-found))
    )
    (asserts! (get active bond) err-bond-not-active)
    (asserts! (> shares u0) err-invalid-amount)
    
    (map-set bondholders
      { bond-id: bond-id, holder: tx-sender }
      {
        shares: shares,
        acquired-at: stacks-block-height,
        total-received: u0
      }
    )
    
    (ok true)
  )
)

(define-public (record-revenue
    (bond-id uint)
    (source-type (string-ascii 20))
    (amount uint)
    (site-id uint)
  )
  (let
    (
      (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-not-found))
      (entry-id (+ (var-get total-revenue-collected) u1))
    )
    (asserts! (get active bond) err-bond-not-active)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-eq tx-sender (var-get lockbox-admin)) err-unauthorized)
    
    (map-set revenue-entries
      { entry-id: entry-id }
      {
        bond-id: bond-id,
        source-type: source-type,
        amount: amount,
        recorded-at: stacks-block-height,
        site-id: site-id,
        verified: true
      }
    )
    
    (var-set total-revenue-collected (+ (var-get total-revenue-collected) amount))
    (ok entry-id)
  )
)

(define-public (record-srec-credit
    (bond-id uint)
    (srec-id uint)
    (site-id uint)
    (emissions-reduction uint)
    (credit-value uint)
  )
  (let
    (
      (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-not-found))
    )
    (asserts! (get active bond) err-bond-not-active)
    (asserts! (> credit-value u0) err-invalid-amount)
    
    (map-set srec-credits
      { bond-id: bond-id, srec-id: srec-id }
      {
        site-id: site-id,
        emissions-reduction: emissions-reduction,
        credit-value: credit-value,
        generated-at: stacks-block-height,
        sold: false,
        sale-amount: u0
      }
    )
    
    (ok true)
  )
)

(define-public (mark-srec-sold (bond-id uint) (srec-id uint) (sale-amount uint))
  (let
    (
      (srec (unwrap! (map-get? srec-credits { bond-id: bond-id, srec-id: srec-id }) err-not-found))
    )
    (asserts! (not (get sold srec)) err-invalid-amount)
    (asserts! (is-eq tx-sender (var-get lockbox-admin)) err-unauthorized)
    
    (map-set srec-credits
      { bond-id: bond-id, srec-id: srec-id }
      (merge srec { sold: true, sale-amount: sale-amount })
    )
    
    (ok true)
  )
)

(define-public (schedule-payment
    (bond-id uint)
    (payment-number uint)
    (due-date uint)
    (principal-due uint)
    (interest-due uint)
  )
  (let
    (
      (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-not-found))
      (total-due (+ principal-due interest-due))
    )
    (asserts! (get active bond) err-bond-not-active)
    (asserts! (is-eq tx-sender (var-get lockbox-admin)) err-unauthorized)
    
    (map-set payment-schedule
      { bond-id: bond-id, payment-number: payment-number }
      {
        due-date: due-date,
        principal-due: principal-due,
        interest-due: interest-due,
        total-due: total-due,
        paid: false,
        paid-at: u0
      }
    )
    
    (ok true)
  )
)

(define-public (execute-payment (bond-id uint) (payment-number uint))
  (let
    (
      (payment (unwrap! (map-get? payment-schedule { bond-id: bond-id, payment-number: payment-number }) err-not-found))
      (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-not-found))
    )
    (asserts! (not (get paid payment)) err-payment-failed)
    (asserts! (>= (var-get total-revenue-collected) (get total-due payment)) err-insufficient-funds)
    (asserts! (is-eq tx-sender (var-get lockbox-admin)) err-unauthorized)
    
    (map-set payment-schedule
      { bond-id: bond-id, payment-number: payment-number }
      (merge payment { paid: true, paid-at: stacks-block-height })
    )
    
    (var-set total-payments-made (+ (var-get total-payments-made) (get total-due payment)))
    (ok true)
  )
)

(define-public (allocate-to-reserve (bond-id uint) (amount uint))
  (let
    (
      (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-not-found))
    )
    (asserts! (get active bond) err-bond-not-active)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-eq tx-sender (var-get lockbox-admin)) err-unauthorized)
    
    (var-set reserve-balance (+ (var-get reserve-balance) amount))
    (ok true)
  )
)

;; Admin functions

(define-public (update-allocation-rules
    (bond-id uint)
    (debt-service-pct uint)
    (reserve-pct uint)
    (operational-pct uint)
  )
  (begin
    (asserts! (is-eq tx-sender (var-get lockbox-admin)) err-owner-only)
    (asserts! (is-eq (+ debt-service-pct (+ reserve-pct operational-pct)) u100) err-invalid-amount)
    
    (map-set allocation-rules
      { bond-id: bond-id }
      {
        debt-service-percentage: debt-service-pct,
        reserve-percentage: reserve-pct,
        operational-percentage: operational-pct
      }
    )
    
    (ok true)
  )
)

(define-public (deactivate-bond (bond-id uint))
  (let
    (
      (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (var-get lockbox-admin)) err-owner-only)
    
    (map-set bonds
      { bond-id: bond-id }
      (merge bond { active: false })
    )
    
    (ok true)
  )
)

(define-public (transfer-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get lockbox-admin)) err-owner-only)
    (var-set lockbox-admin new-admin)
    (ok true)
  )
)