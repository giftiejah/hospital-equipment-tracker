;; asset-registry.clar
;; Registers medical equipment and assigns unique IDs
;; Tracks equipment ownership, location, and metadata

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ASSET-EXISTS (err u101))
(define-constant ERR-ASSET-NOT-FOUND (err u102))
(define-constant ERR-INVALID-INPUT (err u103))
(define-constant ERR-TRANSFER-FAILED (err u104))

;; Data variables
(define-data-var asset-counter uint u0)
(define-data-var contract-owner principal tx-sender)

;; Asset structure
(define-map assets
  { asset-id: uint }
  {
    equipment-type: (string-ascii 50),
    model: (string-ascii 100),
    serial-number: (string-ascii 100),
    manufacturer: (string-ascii 100),
    purchase-date: uint,
    purchase-price: uint,
    current-location: (string-ascii 200),
    owner: principal,
    status: (string-ascii 20),
    last-updated: uint
  }
)

;; Mapping for quick lookup by serial number
(define-map serial-to-asset-id
  { serial-number: (string-ascii 100) }
  { asset-id: uint }
)

;; Location history tracking
(define-map location-history
  { asset-id: uint, sequence: uint }
  {
    location: (string-ascii 200),
    moved-by: principal,
    timestamp: uint
  }
)

;; Ownership history
(define-map ownership-history
  { asset-id: uint, sequence: uint }
  {
    previous-owner: principal,
    new-owner: principal,
    transfer-date: uint,
    authorized-by: principal
  }
)

;; Track location history count per asset
(define-map location-count
  { asset-id: uint }
  { count: uint }
)

;; Track ownership history count per asset
(define-map ownership-count
  { asset-id: uint }
  { count: uint }
)

;; Authorized personnel list
(define-map authorized-users
  { user: principal }
  { authorized: bool }
)

;; Read-only functions

(define-read-only (get-asset (asset-id uint))
  (map-get? assets { asset-id: asset-id })
)

(define-read-only (get-asset-by-serial (serial-number (string-ascii 100)))
  (match (map-get? serial-to-asset-id { serial-number: serial-number })
    entry (map-get? assets { asset-id: (get asset-id entry) })
    none
  )
)

(define-read-only (get-location-history (asset-id uint) (sequence uint))
  (map-get? location-history { asset-id: asset-id, sequence: sequence })
)

(define-read-only (get-ownership-history (asset-id uint) (sequence uint))
  (map-get? ownership-history { asset-id: asset-id, sequence: sequence })
)

(define-read-only (get-asset-count)
  (var-get asset-counter)
)

(define-read-only (is-authorized (user principal))
  (default-to false (get authorized (map-get? authorized-users { user: user })))
)

(define-read-only (get-contract-owner)
  (var-get contract-owner)
)

;; Private functions

(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

(define-private (increment-location-count (asset-id uint))
  (let
    (
      (current-count (default-to u0 (get count (map-get? location-count { asset-id: asset-id }))))
    )
    (map-set location-count { asset-id: asset-id } { count: (+ current-count u1) })
    (+ current-count u1)
  )
)

(define-private (increment-ownership-count (asset-id uint))
  (let
    (
      (current-count (default-to u0 (get count (map-get? ownership-count { asset-id: asset-id }))))
    )
    (map-set ownership-count { asset-id: asset-id } { count: (+ current-count u1) })
    (+ current-count u1)
  )
)

;; Public functions

(define-public (register-asset
    (equipment-type (string-ascii 50))
    (model (string-ascii 100))
    (serial-number (string-ascii 100))
    (manufacturer (string-ascii 100))
    (purchase-date uint)
    (purchase-price uint)
    (initial-location (string-ascii 200))
  )
  (let
    (
      (new-asset-id (+ (var-get asset-counter) u1))
      (caller tx-sender)
    )
    ;; Check authorization
    (asserts! (or (is-contract-owner) (is-authorized caller)) ERR-NOT-AUTHORIZED)
    
    ;; Check serial number doesn't exist
    (asserts! (is-none (map-get? serial-to-asset-id { serial-number: serial-number })) ERR-ASSET-EXISTS)
    
    ;; Validate inputs
    (asserts! (> (len equipment-type) u0) ERR-INVALID-INPUT)
    (asserts! (> (len serial-number) u0) ERR-INVALID-INPUT)
    
    ;; Create asset record
    (map-set assets
      { asset-id: new-asset-id }
      {
        equipment-type: equipment-type,
        model: model,
        serial-number: serial-number,
        manufacturer: manufacturer,
        purchase-date: purchase-date,
        purchase-price: purchase-price,
        current-location: initial-location,
        owner: caller,
        status: "active",
        last-updated: stacks-block-height
      }
    )
    
    ;; Map serial number to asset ID
    (map-set serial-to-asset-id { serial-number: serial-number } { asset-id: new-asset-id })
    
    ;; Initialize location history
    (map-set location-history
      { asset-id: new-asset-id, sequence: u0 }
      { location: initial-location, moved-by: caller, timestamp: stacks-block-height }
    )
    (map-set location-count { asset-id: new-asset-id } { count: u1 })
    
    ;; Update counter
    (var-set asset-counter new-asset-id)
    
    (ok new-asset-id)
  )
)

(define-public (update-location (asset-id uint) (new-location (string-ascii 200)))
  (let
    (
      (asset-data (unwrap! (map-get? assets { asset-id: asset-id }) ERR-ASSET-NOT-FOUND))
      (caller tx-sender)
      (new-sequence (increment-location-count asset-id))
    )
    ;; Check authorization
    (asserts! (or (is-contract-owner) (is-authorized caller)) ERR-NOT-AUTHORIZED)
    
    ;; Update asset location
    (map-set assets
      { asset-id: asset-id }
      (merge asset-data { current-location: new-location, last-updated: stacks-block-height })
    )
    
    ;; Record location history
    (map-set location-history
      { asset-id: asset-id, sequence: new-sequence }
      { location: new-location, moved-by: caller, timestamp: stacks-block-height }
    )
    
    (ok true)
  )
)

(define-public (transfer-ownership (asset-id uint) (new-owner principal))
  (let
    (
      (asset-data (unwrap! (map-get? assets { asset-id: asset-id }) ERR-ASSET-NOT-FOUND))
      (current-owner (get owner asset-data))
      (caller tx-sender)
      (new-sequence (increment-ownership-count asset-id))
    )
    ;; Check authorization - must be owner or contract owner
    (asserts! (or (is-eq caller current-owner) (is-contract-owner)) ERR-NOT-AUTHORIZED)
    
    ;; Update asset owner
    (map-set assets
      { asset-id: asset-id }
      (merge asset-data { owner: new-owner, last-updated: stacks-block-height })
    )
    
    ;; Record ownership history
    (map-set ownership-history
      { asset-id: asset-id, sequence: new-sequence }
      {
        previous-owner: current-owner,
        new-owner: new-owner,
        transfer-date: stacks-block-height,
        authorized-by: caller
      }
    )
    
    (ok true)
  )
)

(define-public (update-status (asset-id uint) (new-status (string-ascii 20)))
  (let
    (
      (asset-data (unwrap! (map-get? assets { asset-id: asset-id }) ERR-ASSET-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Check authorization
    (asserts! (or (is-contract-owner) (is-authorized caller)) ERR-NOT-AUTHORIZED)
    
    ;; Update status
    (map-set assets
      { asset-id: asset-id }
      (merge asset-data { status: new-status, last-updated: stacks-block-height })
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

;; title: asset-registry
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


