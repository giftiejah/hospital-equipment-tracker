;; usage-log.clar
;; Tracks usage, maintenance schedules, and allocation history
;; Records detailed usage events and service history for hospital equipment

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INVALID-INPUT (err u201))
(define-constant ERR-LOG-NOT-FOUND (err u202))
(define-constant ERR-MAINTENANCE-NOT-FOUND (err u203))
(define-constant ERR-INVALID-TIMESTAMP (err u204))

;; Data variables
(define-data-var usage-log-counter uint u0)
(define-data-var maintenance-log-counter uint u0)
(define-data-var allocation-counter uint u0)
(define-data-var contract-owner principal tx-sender)

;; Usage log structure
(define-map usage-logs
  { log-id: uint }
  {
    asset-id: uint,
    user: principal,
    department: (string-ascii 100),
    usage-start: uint,
    usage-end: uint,
    purpose: (string-ascii 200),
    notes: (string-ascii 500),
    recorded-by: principal,
    recorded-at: uint
  }
)

;; Maintenance log structure
(define-map maintenance-logs
  { maintenance-id: uint }
  {
    asset-id: uint,
    maintenance-type: (string-ascii 50),
    scheduled-date: uint,
    completed-date: uint,
    technician: (string-ascii 100),
    cost: uint,
    description: (string-ascii 500),
    status: (string-ascii 20),
    recorded-by: principal,
    next-maintenance: uint
  }
)

;; Allocation history structure
(define-map allocation-history
  { allocation-id: uint }
  {
    asset-id: uint,
    department: (string-ascii 100),
    assigned-to: principal,
    allocation-start: uint,
    allocation-end: uint,
    purpose: (string-ascii 200),
    status: (string-ascii 20),
    authorized-by: principal
  }
)

;; Asset usage summary
(define-map usage-summary
  { asset-id: uint }
  {
    total-usage-hours: uint,
    usage-count: uint,
    last-used: uint,
    maintenance-count: uint,
    last-maintenance: uint
  }
)

;; Map asset to usage logs
(define-map asset-usage-logs
  { asset-id: uint, sequence: uint }
  { log-id: uint }
)

;; Map asset to maintenance logs
(define-map asset-maintenance-logs
  { asset-id: uint, sequence: uint }
  { maintenance-id: uint }
)

;; Track log counts per asset
(define-map asset-log-count
  { asset-id: uint }
  { usage-count: uint, maintenance-count: uint }
)

;; Authorized personnel
(define-map authorized-users
  { user: principal }
  { authorized: bool }
)

;; Read-only functions

(define-read-only (get-usage-log (log-id uint))
  (map-get? usage-logs { log-id: log-id })
)

(define-read-only (get-maintenance-log (maintenance-id uint))
  (map-get? maintenance-logs { maintenance-id: maintenance-id })
)

(define-read-only (get-allocation (allocation-id uint))
  (map-get? allocation-history { allocation-id: allocation-id })
)

(define-read-only (get-usage-summary (asset-id uint))
  (map-get? usage-summary { asset-id: asset-id })
)

(define-read-only (get-asset-usage-log (asset-id uint) (sequence uint))
  (match (map-get? asset-usage-logs { asset-id: asset-id, sequence: sequence })
    entry (map-get? usage-logs { log-id: (get log-id entry) })
    none
  )
)

(define-read-only (get-asset-maintenance-log (asset-id uint) (sequence uint))
  (match (map-get? asset-maintenance-logs { asset-id: asset-id, sequence: sequence })
    entry (map-get? maintenance-logs { maintenance-id: (get maintenance-id entry) })
    none
  )
)

(define-read-only (get-usage-log-count)
  (var-get usage-log-counter)
)

(define-read-only (get-maintenance-log-count)
  (var-get maintenance-log-counter)
)

(define-read-only (is-authorized (user principal))
  (default-to false (get authorized (map-get? authorized-users { user: user })))
)

;; Private functions

(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

(define-private (get-asset-counts (asset-id uint))
  (default-to 
    { usage-count: u0, maintenance-count: u0 }
    (map-get? asset-log-count { asset-id: asset-id })
  )
)

(define-private (increment-usage-count (asset-id uint))
  (let
    (
      (counts (get-asset-counts asset-id))
      (current-usage (get usage-count counts))
      (current-maintenance (get maintenance-count counts))
    )
    (map-set asset-log-count 
      { asset-id: asset-id } 
      { usage-count: (+ current-usage u1), maintenance-count: current-maintenance }
    )
    current-usage
  )
)

(define-private (increment-maintenance-count (asset-id uint))
  (let
    (
      (counts (get-asset-counts asset-id))
      (current-usage (get usage-count counts))
      (current-maintenance (get maintenance-count counts))
    )
    (map-set asset-log-count 
      { asset-id: asset-id } 
      { usage-count: current-usage, maintenance-count: (+ current-maintenance u1) }
    )
    current-maintenance
  )
)

;; Public functions

(define-public (log-usage
    (asset-id uint)
    (department (string-ascii 100))
    (usage-start uint)
    (usage-end uint)
    (purpose (string-ascii 200))
    (notes (string-ascii 500))
  )
  (let
    (
      (new-log-id (+ (var-get usage-log-counter) u1))
      (caller tx-sender)
      (usage-duration (if (>= usage-end usage-start) (- usage-end usage-start) u0))
      (asset-sequence (increment-usage-count asset-id))
    )
    ;; Check authorization
    (asserts! (or (is-contract-owner) (is-authorized caller)) ERR-NOT-AUTHORIZED)
    
    ;; Validate inputs
    (asserts! (> (len department) u0) ERR-INVALID-INPUT)
    (asserts! (>= usage-end usage-start) ERR-INVALID-TIMESTAMP)
    
    ;; Create usage log
    (map-set usage-logs
      { log-id: new-log-id }
      {
        asset-id: asset-id,
        user: caller,
        department: department,
        usage-start: usage-start,
        usage-end: usage-end,
        purpose: purpose,
        notes: notes,
        recorded-by: caller,
        recorded-at: stacks-block-height
      }
    )
    
    ;; Map to asset
    (map-set asset-usage-logs
      { asset-id: asset-id, sequence: asset-sequence }
      { log-id: new-log-id }
    )
    
    ;; Update usage summary
    (match (map-get? usage-summary { asset-id: asset-id })
      existing-summary
        (map-set usage-summary
          { asset-id: asset-id }
          {
            total-usage-hours: (+ (get total-usage-hours existing-summary) usage-duration),
            usage-count: (+ (get usage-count existing-summary) u1),
            last-used: stacks-block-height,
            maintenance-count: (get maintenance-count existing-summary),
            last-maintenance: (get last-maintenance existing-summary)
          }
        )
      (map-set usage-summary
        { asset-id: asset-id }
        {
          total-usage-hours: usage-duration,
          usage-count: u1,
          last-used: stacks-block-height,
          maintenance-count: u0,
          last-maintenance: u0
        }
      )
    )
    
    ;; Update counter
    (var-set usage-log-counter new-log-id)
    
    (ok new-log-id)
  )
)

(define-public (schedule-maintenance
    (asset-id uint)
    (maintenance-type (string-ascii 50))
    (scheduled-date uint)
    (technician (string-ascii 100))
    (description (string-ascii 500))
    (next-maintenance uint)
  )
  (let
    (
      (new-maintenance-id (+ (var-get maintenance-log-counter) u1))
      (caller tx-sender)
      (asset-sequence (increment-maintenance-count asset-id))
    )
    ;; Check authorization
    (asserts! (or (is-contract-owner) (is-authorized caller)) ERR-NOT-AUTHORIZED)
    
    ;; Validate inputs
    (asserts! (> (len maintenance-type) u0) ERR-INVALID-INPUT)
    
    ;; Create maintenance log
    (map-set maintenance-logs
      { maintenance-id: new-maintenance-id }
      {
        asset-id: asset-id,
        maintenance-type: maintenance-type,
        scheduled-date: scheduled-date,
        completed-date: u0,
        technician: technician,
        cost: u0,
        description: description,
        status: "scheduled",
        recorded-by: caller,
        next-maintenance: next-maintenance
      }
    )
    
    ;; Map to asset
    (map-set asset-maintenance-logs
      { asset-id: asset-id, sequence: asset-sequence }
      { maintenance-id: new-maintenance-id }
    )
    
    ;; Update counter
    (var-set maintenance-log-counter new-maintenance-id)
    
    (ok new-maintenance-id)
  )
)

(define-public (complete-maintenance
    (maintenance-id uint)
    (completed-date uint)
    (cost uint)
  )
  (let
    (
      (maintenance-data (unwrap! (map-get? maintenance-logs { maintenance-id: maintenance-id }) ERR-MAINTENANCE-NOT-FOUND))
      (caller tx-sender)
      (asset-id (get asset-id maintenance-data))
    )
    ;; Check authorization
    (asserts! (or (is-contract-owner) (is-authorized caller)) ERR-NOT-AUTHORIZED)
    
    ;; Update maintenance log
    (map-set maintenance-logs
      { maintenance-id: maintenance-id }
      (merge maintenance-data 
        { 
          completed-date: completed-date,
          cost: cost,
          status: "completed"
        }
      )
    )
    
    ;; Update usage summary
    (match (map-get? usage-summary { asset-id: asset-id })
      existing-summary
        (map-set usage-summary
          { asset-id: asset-id }
          (merge existing-summary
            {
              maintenance-count: (+ (get maintenance-count existing-summary) u1),
              last-maintenance: stacks-block-height
            }
          )
        )
      (map-set usage-summary
        { asset-id: asset-id }
        {
          total-usage-hours: u0,
          usage-count: u0,
          last-used: u0,
          maintenance-count: u1,
          last-maintenance: stacks-block-height
        }
      )
    )
    
    (ok true)
  )
)

(define-public (create-allocation
    (asset-id uint)
    (department (string-ascii 100))
    (assigned-to principal)
    (allocation-start uint)
    (allocation-end uint)
    (purpose (string-ascii 200))
  )
  (let
    (
      (new-allocation-id (+ (var-get allocation-counter) u1))
      (caller tx-sender)
    )
    ;; Check authorization
    (asserts! (or (is-contract-owner) (is-authorized caller)) ERR-NOT-AUTHORIZED)
    
    ;; Validate inputs
    (asserts! (> (len department) u0) ERR-INVALID-INPUT)
    (asserts! (>= allocation-end allocation-start) ERR-INVALID-TIMESTAMP)
    
    ;; Create allocation
    (map-set allocation-history
      { allocation-id: new-allocation-id }
      {
        asset-id: asset-id,
        department: department,
        assigned-to: assigned-to,
        allocation-start: allocation-start,
        allocation-end: allocation-end,
        purpose: purpose,
        status: "active",
        authorized-by: caller
      }
    )
    
    ;; Update counter
    (var-set allocation-counter new-allocation-id)
    
    (ok new-allocation-id)
  )
)

(define-public (close-allocation (allocation-id uint))
  (let
    (
      (allocation-data (unwrap! (map-get? allocation-history { allocation-id: allocation-id }) ERR-LOG-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Check authorization
    (asserts! (or (is-contract-owner) (is-authorized caller)) ERR-NOT-AUTHORIZED)
    
    ;; Update allocation status
    (map-set allocation-history
      { allocation-id: allocation-id }
      (merge allocation-data { status: "closed" })
    )
    
    (ok true)
  )
)

(define-public (authorize-user (user principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (map-set authorized-users { user: user } { authorized: true })
    (ok true)
  )
)

(define-public (revoke-authorization (user principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (map-set authorized-users { user: user } { authorized: false })
    (ok true)
  )
)

;; Initialize contract owner as authorized
(map-set authorized-users { user: tx-sender } { authorized: true })

;; title: usage-log
;; version:
;; summary:
;; description:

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


