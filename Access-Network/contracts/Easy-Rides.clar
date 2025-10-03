;; AccessRide - Decentralized Accessible Transportation Platform
;;
;; A blockchain-based transportation marketplace that bridges the gap between
;; riders requiring accessible transportation services and verified providers
;; offering specialized mobility solutions. The platform ensures secure payments,
;; transparent service delivery, and automated settlement through smart contracts.

(define-constant contract-owner tx-sender)

;; Error codes for transaction failures
(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-INVALID-PARAMS (err u400))
(define-constant ERR-INSUFFICIENT-FUNDS (err u402))
(define-constant ERR-INVALID-STATE (err u403))
(define-constant ERR-SYSTEM-DISABLED (err u503))

;; Trip status constants
(define-constant status-pending u1)
(define-constant status-accepted u2)
(define-constant status-in-progress u3)
(define-constant status-completed u4)
(define-constant status-cancelled u5)

;; Accessibility requirement types
(define-constant access-wheelchair u1)
(define-constant access-visual u2)
(define-constant access-hearing u3)
(define-constant access-general u4)

;; Platform state variables
(define-data-var trip-counter uint u0)
(define-data-var system-enabled bool true)

;; Rider profile storage
(define-map riders
  { rider-address: principal }
  {
    display-name: (string-ascii 50),
    accessibility-needs: uint,
    contact-number: (string-ascii 15),
    registered-at: uint,
    is-active: bool
  }
)

;; Driver profile storage
(define-map drivers
  { driver-address: principal }
  {
    business-name: (string-ascii 50),
    vehicle-type: (string-ascii 30),
    accessibility-support: uint,
    license-plate: (string-ascii 20),
    rating: uint,
    is-verified: bool,
    joined-at: uint
  }
)

;; Trip request and tracking
(define-map trips
  { trip-id: uint }
  {
    rider: principal,
    driver: (optional principal),
    pickup-address: (string-ascii 100),
    dropoff-address: (string-ascii 100),
    accessibility-type: uint,
    scheduled-time: uint,
    status: uint,
    fare: uint,
    created-at: uint,
    completed-at: (optional uint)
  }
)

;; Rider wallet balances
(define-map rider-wallets
  { wallet-owner: principal }
  { balance: uint }
)

;; Driver earnings tracking
(define-map driver-earnings
  { earner: principal }
  { total: uint }
)

;; Read-only function to get rider information
(define-read-only (get-rider-info (rider-addr principal))
  (map-get? riders { rider-address: rider-addr })
)

;; Read-only function to get driver information
(define-read-only (get-driver-info (driver-addr principal))
  (map-get? drivers { driver-address: driver-addr })
)

;; Read-only function to get trip details
(define-read-only (get-trip-info (id uint))
  (map-get? trips { trip-id: id })
)

;; Read-only function to check rider wallet balance
(define-read-only (get-rider-balance (rider-addr principal))
  (default-to u0 (get balance 
    (map-get? rider-wallets { wallet-owner: rider-addr })))
)

;; Read-only function to check driver earnings
(define-read-only (get-driver-balance (driver-addr principal))
  (default-to u0 (get total 
    (map-get? driver-earnings { earner: driver-addr })))
)

;; Read-only function to get total trip count
(define-read-only (get-total-trips)
  (var-get trip-counter)
)

;; Read-only function to check if system is operational
(define-read-only (is-system-active)
  (var-get system-enabled)
)

;; Read-only function to verify rider registration
(define-read-only (is-rider-registered (addr principal))
  (is-some (map-get? riders { rider-address: addr }))
)

;; Read-only function to verify driver registration
(define-read-only (is-driver-registered (addr principal))
  (is-some (map-get? drivers { driver-address: addr }))
)

;; Internal helper to validate accessibility type
(define-private (is-valid-accessibility-type (access-type uint))
  (or
    (is-eq access-type access-wheelchair)
    (or
      (is-eq access-type access-visual)
      (or
        (is-eq access-type access-hearing)
        (is-eq access-type access-general)
      )
    )
  )
)

;; Internal helper to validate trip status
(define-private (is-valid-status (status-code uint))
  (or
    (is-eq status-code status-pending)
    (or
      (is-eq status-code status-accepted)
      (or
        (is-eq status-code status-in-progress)
        (or
          (is-eq status-code status-completed)
          (is-eq status-code status-cancelled)
        )
      )
    )
  )
)

;; Internal helper to generate next trip ID
(define-private (get-next-trip-id)
  (let ((current-count (var-get trip-counter)))
    (var-set trip-counter (+ current-count u1))
    current-count
  )
)

;; Public function for rider registration
(define-public (register-as-rider 
  (name (string-ascii 50)) 
  (needs uint) 
  (contact (string-ascii 15)))
  (let ((caller tx-sender))
    (asserts! (var-get system-enabled) ERR-SYSTEM-DISABLED)
    (asserts! (not (is-rider-registered caller)) ERR-ALREADY-EXISTS)
    (asserts! (is-valid-accessibility-type needs) ERR-INVALID-STATE)
    (asserts! (> (len name) u0) ERR-INVALID-PARAMS)
    (asserts! (> (len contact) u0) ERR-INVALID-PARAMS)
    
    (map-set riders
      { rider-address: caller }
      {
        display-name: name,
        accessibility-needs: needs,
        contact-number: contact,
        registered-at: block-height,
        is-active: true
      }
    )
    
    (map-set rider-wallets
      { wallet-owner: caller }
      { balance: u0 }
    )
    
    (ok true)
  )
)

;; Public function to add funds to rider wallet
(define-public (add-funds (amount uint))
  (let 
    (
      (caller tx-sender)
      (current-balance (get-rider-balance caller))
    )
    (asserts! (var-get system-enabled) ERR-SYSTEM-DISABLED)
    (asserts! (is-rider-registered caller) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-PARAMS)
    
    (map-set rider-wallets
      { wallet-owner: caller }
      { balance: (+ current-balance amount) }
    )
    
    (ok true)
  )
)

;; Public function for driver registration
(define-public (register-as-driver 
  (name (string-ascii 50)) 
  (vehicle (string-ascii 30)) 
  (features uint) 
  (plate (string-ascii 20)))
  (let ((caller tx-sender))
    (asserts! (var-get system-enabled) ERR-SYSTEM-DISABLED)
    (asserts! (not (is-driver-registered caller)) ERR-ALREADY-EXISTS)
    (asserts! (is-valid-accessibility-type features) ERR-INVALID-STATE)
    (asserts! (> (len name) u0) ERR-INVALID-PARAMS)
    (asserts! (> (len vehicle) u0) ERR-INVALID-PARAMS)
    (asserts! (> (len plate) u0) ERR-INVALID-PARAMS)
    
    (map-set drivers
      { driver-address: caller }
      {
        business-name: name,
        vehicle-type: vehicle,
        accessibility-support: features,
        license-plate: plate,
        rating: u5,
        is-verified: true,
        joined-at: block-height
      }
    )
    
    (map-set driver-earnings
      { earner: caller }
      { total: u0 }
    )
    
    (ok true)
  )
)

;; Public function for driver to withdraw earnings
(define-public (withdraw-earnings (amount uint))
  (let 
    (
      (caller tx-sender)
      (current-earnings (get-driver-balance caller))
    )
    (asserts! (var-get system-enabled) ERR-SYSTEM-DISABLED)
    (asserts! (is-driver-registered caller) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-PARAMS)
    (asserts! (>= current-earnings amount) ERR-INSUFFICIENT-FUNDS)
    
    (map-set driver-earnings
      { earner: caller }
      { total: (- current-earnings amount) }
    )
    
    (ok true)
  )
)

;; Public function to create a new trip request
(define-public (request-trip 
  (pickup (string-ascii 100)) 
  (dropoff (string-ascii 100)) 
  (needs uint) 
  (scheduled uint) 
  (max-fare uint))
  (let 
    (
      (caller tx-sender)
      (new-id (+ (var-get trip-counter) u1))
      (rider-balance (get-rider-balance caller))
    )
    (asserts! (var-get system-enabled) ERR-SYSTEM-DISABLED)
    (asserts! (is-rider-registered caller) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-accessibility-type needs) ERR-INVALID-STATE)
    (asserts! (> (len pickup) u0) ERR-INVALID-PARAMS)
    (asserts! (> (len dropoff) u0) ERR-INVALID-PARAMS)
    (asserts! (> max-fare u0) ERR-INVALID-PARAMS)
    (asserts! (>= rider-balance max-fare) ERR-INSUFFICIENT-FUNDS)
    (asserts! (>= scheduled block-height) ERR-INVALID-PARAMS)
    
    (map-set trips
      { trip-id: new-id }
      {
        rider: caller,
        driver: none,
        pickup-address: pickup,
        dropoff-address: dropoff,
        accessibility-type: needs,
        scheduled-time: scheduled,
        status: status-pending,
        fare: max-fare,
        created-at: block-height,
        completed-at: none
      }
    )
    
    (var-set trip-counter new-id)
    (ok new-id)
  )
)

;; Public function for driver to accept a trip
(define-public (accept-trip (id uint))
  (let 
    (
      (caller tx-sender)
      (trip-data (unwrap! (get-trip-info id) ERR-NOT-FOUND))
    )
    (asserts! (var-get system-enabled) ERR-SYSTEM-DISABLED)
    (asserts! (is-driver-registered caller) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status trip-data) status-pending) ERR-INVALID-STATE)
    (asserts! (is-none (get driver trip-data)) ERR-ALREADY-EXISTS)
    
    (map-set trips
      { trip-id: id }
      (merge trip-data { 
        driver: (some caller),
        status: status-accepted 
      })
    )
    
    (ok true)
  )
)

;; Public function for driver to update trip status
(define-public (update-trip-status (id uint) (new-status uint))
  (let 
    (
      (caller tx-sender)
      (trip-data (unwrap! (get-trip-info id) ERR-NOT-FOUND))
      (assigned-driver (unwrap! (get driver trip-data) ERR-NOT-AUTHORIZED))
    )
    (asserts! (var-get system-enabled) ERR-SYSTEM-DISABLED)
    (asserts! (is-eq caller assigned-driver) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-status new-status) ERR-INVALID-STATE)
    (asserts! (not (is-eq (get status trip-data) status-completed)) ERR-INVALID-STATE)
    (asserts! (not (is-eq (get status trip-data) status-cancelled)) ERR-INVALID-STATE)
    
    (if (is-eq new-status status-completed)
      (begin
        (map-set trips
          { trip-id: id }
          (merge trip-data { 
            status: new-status,
            completed-at: (some block-height)
          })
        )
        (try! (process-payment id))
        (ok true)
      )
      (begin
        (map-set trips
          { trip-id: id }
          (merge trip-data { status: new-status })
        )
        (ok true)
      )
    )
  )
)

;; Public function for rider to cancel trip
(define-public (cancel-trip (id uint))
  (let 
    (
      (caller tx-sender)
      (trip-data (unwrap! (get-trip-info id) ERR-NOT-FOUND))
    )
    (asserts! (var-get system-enabled) ERR-SYSTEM-DISABLED)
    (asserts! (is-eq caller (get rider trip-data)) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq (get status trip-data) status-completed)) ERR-INVALID-STATE)
    (asserts! (not (is-eq (get status trip-data) status-cancelled)) ERR-INVALID-STATE)
    
    (map-set trips
      { trip-id: id }
      (merge trip-data { status: status-cancelled })
    )
    
    (ok true)
  )
)

;; Internal function to process payment after trip completion
(define-private (process-payment (id uint))
  (let 
    (
      (trip-data (unwrap! (get-trip-info id) ERR-NOT-FOUND))
      (rider-addr (get rider trip-data))
      (driver-addr (unwrap! (get driver trip-data) ERR-NOT-FOUND))
      (trip-fare (get fare trip-data))
      (rider-balance (get-rider-balance rider-addr))
      (driver-balance (get-driver-balance driver-addr))
    )
    (asserts! (>= rider-balance trip-fare) ERR-INSUFFICIENT-FUNDS)
    
    (map-set rider-wallets
      { wallet-owner: rider-addr }
      { balance: (- rider-balance trip-fare) }
    )
    
    (map-set driver-earnings
      { earner: driver-addr }
      { total: (+ driver-balance trip-fare) }
    )
    
    (ok true)
  )
)

;; Admin function to pause system
(define-public (pause-system)
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-NOT-AUTHORIZED)
    (var-set system-enabled false)
    (ok true)
  )
)

;; Admin function to resume system
(define-public (resume-system)
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-NOT-AUTHORIZED)
    (var-set system-enabled true)
    (ok true)
  )
)

;; Admin function to deactivate rider account
(define-public (deactivate-rider (rider-addr principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-standard rider-addr) ERR-INVALID-PARAMS)
    (let ((profile (unwrap! (get-rider-info rider-addr) ERR-NOT-FOUND)))
      (map-set riders
        { rider-address: rider-addr }
        {
          display-name: (get display-name profile),
          accessibility-needs: (get accessibility-needs profile),
          contact-number: (get contact-number profile),
          registered-at: (get registered-at profile),
          is-active: false
        }
      )
      (ok true)
    )
  )
)

;; Admin function to revoke driver verification
(define-public (revoke-driver (driver-addr principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-standard driver-addr) ERR-INVALID-PARAMS)
    (let ((profile (unwrap! (get-driver-info driver-addr) ERR-NOT-FOUND)))
      (map-set drivers
        { driver-address: driver-addr }
        {
          business-name: (get business-name profile),
          vehicle-type: (get vehicle-type profile),
          accessibility-support: (get accessibility-support profile),
          license-plate: (get license-plate profile),
          rating: (get rating profile),
          is-verified: false,
          joined-at: (get joined-at profile)
        }
      )
      (ok true)
    )
  )
)