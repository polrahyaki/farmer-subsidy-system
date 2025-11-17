;; Blockchain-Verified Farmer Input Subsidy System
;; Prevents fraud in fertilizer and seed distribution through on-chain tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-allocation (err u105))
(define-constant err-inactive-farmer (err u106))
(define-constant err-inactive-program (err u107))
(define-constant err-unauthorized-supplier (err u108))
(define-constant err-program-expired (err u109))
(define-constant err-invalid-farm-size (err u110))
(define-constant err-already-claimed (err u111))
(define-constant err-invalid-input-type (err u112))

;; Input types
(define-constant input-type-fertilizer u1)
(define-constant input-type-seed u2)
(define-constant input-type-pesticide u3)

;; Data Variables
(define-data-var system-admin principal contract-owner)
(define-data-var farmer-count uint u0)
(define-data-var program-count uint u0)
(define-data-var distribution-count uint u0)
(define-data-var supplier-count uint u0)

;; Data Maps

;; Farmer registry
(define-map farmers
  principal
  {
    farmer-id: uint,
    name: (string-ascii 100),
    location: (string-ascii 100),
    farm-size-hectares: uint,
    registered-at: uint,
    is-active: bool,
    verification-status: (string-ascii 20),
    national-id: (string-ascii 50)
  }
)

;; Farmer allocations per program
(define-map farmer-allocations
  { farmer: principal, program-id: uint }
  {
    total-allocated: uint,
    total-claimed: uint,
    last-claim-time: uint,
    claim-count: uint
  }
)

;; Subsidy programs
(define-map subsidy-programs
  uint
  {
    program-name: (string-ascii 100),
    input-type: uint,
    total-budget: uint,
    allocated-amount: uint,
    per-hectare-limit: uint,
    start-block: uint,
    end-block: uint,
    is-active: bool,
    created-by: principal
  }
)

;; Distribution records
(define-map distributions
  uint
  {
    distribution-id: uint,
    farmer: principal,
    program-id: uint,
    quantity: uint,
    supplier: principal,
    timestamp: uint,
    is-verified: bool,
    verification-notes: (string-ascii 200)
  }
)

;; Supplier registry
(define-map suppliers
  principal
  {
    supplier-id: uint,
    business-name: (string-ascii 100),
    license-number: (string-ascii 50),
    is-authorized: bool,
    registered-at: uint,
    total-distributions: uint,
    rating: uint
  }
)

;; Admin and verifier access control
(define-map verifiers principal bool)
(define-map blacklisted-farmers principal bool)

;; Private Functions

(define-private (is-admin (caller principal))
  (is-eq caller (var-get system-admin))
)

(define-private (is-verifier (caller principal))
  (default-to false (map-get? verifiers caller))
)

(define-private (is-authorized-supplier (supplier principal))
  (match (map-get? suppliers supplier)
    supplier-data (get is-authorized supplier-data)
    false
  )
)

(define-private (is-farmer-active (farmer principal))
  (match (map-get? farmers farmer)
    farmer-data (get is-active farmer-data)
    false
  )
)

(define-private (is-program-valid (program-id uint))
  (match (map-get? subsidy-programs program-id)
    program-data 
      (and 
        (get is-active program-data)
        (>= stacks-block-height (get start-block program-data))
        (<= stacks-block-height (get end-block program-data))
      )
    false
  )
)

(define-private (calculate-farmer-limit (farm-size uint) (per-hectare uint))
  (* farm-size per-hectare)
)

;; Public Functions

;; Initialize system (only once by contract owner)
(define-public (initialize-system)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set system-admin tx-sender)
    (ok true)
  )
)

;; Register a new farmer
(define-public (register-farmer 
  (farmer principal)
  (name (string-ascii 100))
  (location (string-ascii 100))
  (farm-size uint)
  (national-id (string-ascii 50))
)
  (begin
    (asserts! (or (is-admin tx-sender) (is-verifier tx-sender)) err-unauthorized)
    (asserts! (is-none (map-get? farmers farmer)) err-already-exists)
    (asserts! (> farm-size u0) err-invalid-farm-size)
    
    (let
      (
        (new-farmer-id (+ (var-get farmer-count) u1))
      )
      (map-set farmers farmer {
        farmer-id: new-farmer-id,
        name: name,
        location: location,
        farm-size-hectares: farm-size,
        registered-at: stacks-block-height,
        is-active: true,
        verification-status: "verified",
        national-id: national-id
      })
      (var-set farmer-count new-farmer-id)
      (ok new-farmer-id)
    )
  )
)

;; Create subsidy program
(define-public (create-subsidy-program
  (program-name (string-ascii 100))
  (input-type uint)
  (total-budget uint)
  (per-hectare-limit uint)
  (duration-blocks uint)
)
  (begin
    (asserts! (is-admin tx-sender) err-owner-only)
    (asserts! (or (is-eq input-type input-type-fertilizer) 
                  (is-eq input-type input-type-seed)
                  (is-eq input-type input-type-pesticide)) err-invalid-input-type)
    (asserts! (> total-budget u0) err-invalid-amount)
    
    (let
      (
        (new-program-id (+ (var-get program-count) u1))
        (end-block (+ stacks-block-height duration-blocks))
      )
      (map-set subsidy-programs new-program-id {
        program-name: program-name,
        input-type: input-type,
        total-budget: total-budget,
        allocated-amount: u0,
        per-hectare-limit: per-hectare-limit,
        start-block: stacks-block-height,
        end-block: end-block,
        is-active: true,
        created-by: tx-sender
      })
      (var-set program-count new-program-id)
      (ok new-program-id)
    )
  )
)

;; Register supplier
(define-public (authorize-supplier
  (supplier principal)
  (business-name (string-ascii 100))
  (license-number (string-ascii 50))
)
  (begin
    (asserts! (or (is-admin tx-sender) (is-verifier tx-sender)) err-unauthorized)
    (asserts! (is-none (map-get? suppliers supplier)) err-already-exists)
    
    (let
      (
        (new-supplier-id (+ (var-get supplier-count) u1))
      )
      (map-set suppliers supplier {
        supplier-id: new-supplier-id,
        business-name: business-name,
        license-number: license-number,
        is-authorized: true,
        registered-at: stacks-block-height,
        total-distributions: u0,
        rating: u5
      })
      (var-set supplier-count new-supplier-id)
      (ok new-supplier-id)
    )
  )
)

;; Allocate subsidy to farmer
(define-public (allocate-subsidy
  (farmer principal)
  (program-id uint)
)
  (begin
    (asserts! (or (is-admin tx-sender) (is-verifier tx-sender)) err-unauthorized)
    (asserts! (is-farmer-active farmer) err-inactive-farmer)
    (asserts! (is-program-valid program-id) err-inactive-program)
    
    (let
      (
        (farmer-data (unwrap! (map-get? farmers farmer) err-not-found))
        (program-data (unwrap! (map-get? subsidy-programs program-id) err-not-found))
        (farm-size (get farm-size-hectares farmer-data))
        (per-hectare (get per-hectare-limit program-data))
        (allocation-amount (calculate-farmer-limit farm-size per-hectare))
        (current-allocated (get allocated-amount program-data))
        (total-budget (get total-budget program-data))
      )
      (asserts! (<= (+ current-allocated allocation-amount) total-budget) err-insufficient-allocation)
      
      ;; Update farmer allocation
      (map-set farmer-allocations { farmer: farmer, program-id: program-id } {
        total-allocated: allocation-amount,
        total-claimed: u0,
        last-claim-time: u0,
        claim-count: u0
      })
      
      ;; Update program allocated amount
      (map-set subsidy-programs program-id 
        (merge program-data { allocated-amount: (+ current-allocated allocation-amount) })
      )
      
      (ok allocation-amount)
    )
  )
)

;; Record distribution (by authorized supplier)
(define-public (record-distribution
  (farmer principal)
  (program-id uint)
  (quantity uint)
  (notes (string-ascii 200))
)
  (begin
    (asserts! (is-authorized-supplier tx-sender) err-unauthorized-supplier)
    (asserts! (is-farmer-active farmer) err-inactive-farmer)
    (asserts! (is-program-valid program-id) err-inactive-program)
    (asserts! (> quantity u0) err-invalid-amount)
    
    (let
      (
        (allocation-data (unwrap! (map-get? farmer-allocations { farmer: farmer, program-id: program-id }) err-not-found))
        (total-allocated (get total-allocated allocation-data))
        (total-claimed (get total-claimed allocation-data))
        (remaining (- total-allocated total-claimed))
        (new-distribution-id (+ (var-get distribution-count) u1))
        (supplier-data (unwrap! (map-get? suppliers tx-sender) err-not-found))
      )
      (asserts! (<= quantity remaining) err-insufficient-allocation)
      
      ;; Record distribution
      (map-set distributions new-distribution-id {
        distribution-id: new-distribution-id,
        farmer: farmer,
        program-id: program-id,
        quantity: quantity,
        supplier: tx-sender,
        timestamp: stacks-block-height,
        is-verified: false,
        verification-notes: notes
      })
      
      ;; Update farmer allocation
      (map-set farmer-allocations { farmer: farmer, program-id: program-id }
        (merge allocation-data {
          total-claimed: (+ total-claimed quantity),
          last-claim-time: stacks-block-height,
          claim-count: (+ (get claim-count allocation-data) u1)
        })
      )
      
      ;; Update supplier stats
      (map-set suppliers tx-sender
        (merge supplier-data {
          total-distributions: (+ (get total-distributions supplier-data) u1)
        })
      )
      
      (var-set distribution-count new-distribution-id)
      (ok new-distribution-id)
    )
  )
)

;; Verify distribution (by admin/verifier)
(define-public (verify-distribution
  (distribution-id uint)
  (verification-notes (string-ascii 200))
)
  (begin
    (asserts! (or (is-admin tx-sender) (is-verifier tx-sender)) err-unauthorized)
    
    (let
      (
        (distribution-data (unwrap! (map-get? distributions distribution-id) err-not-found))
      )
      (map-set distributions distribution-id
        (merge distribution-data {
          is-verified: true,
          verification-notes: verification-notes
        })
      )
      (ok true)
    )
  )
)

;; Deactivate farmer (fraud prevention)
(define-public (deactivate-farmer (farmer principal))
  (begin
    (asserts! (is-admin tx-sender) err-owner-only)
    
    (let
      (
        (farmer-data (unwrap! (map-get? farmers farmer) err-not-found))
      )
      (map-set farmers farmer
        (merge farmer-data { is-active: false })
      )
      (map-set blacklisted-farmers farmer true)
      (ok true)
    )
  )
)

;; Deactivate program
(define-public (deactivate-program (program-id uint))
  (begin
    (asserts! (is-admin tx-sender) err-owner-only)
    
    (let
      (
        (program-data (unwrap! (map-get? subsidy-programs program-id) err-not-found))
      )
      (map-set subsidy-programs program-id
        (merge program-data { is-active: false })
      )
      (ok true)
    )
  )
)

;; Revoke supplier authorization
(define-public (revoke-supplier (supplier principal))
  (begin
    (asserts! (is-admin tx-sender) err-owner-only)
    
    (let
      (
        (supplier-data (unwrap! (map-get? suppliers supplier) err-not-found))
      )
      (map-set suppliers supplier
        (merge supplier-data { is-authorized: false })
      )
      (ok true)
    )
  )
)

;; Add verifier
(define-public (add-verifier (verifier principal))
  (begin
    (asserts! (is-admin tx-sender) err-owner-only)
    (map-set verifiers verifier true)
    (ok true)
  )
)

;; Remove verifier
(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-admin tx-sender) err-owner-only)
    (map-delete verifiers verifier)
    (ok true)
  )
)

;; Update supplier rating
(define-public (update-supplier-rating (supplier principal) (new-rating uint))
  (begin
    (asserts! (or (is-admin tx-sender) (is-verifier tx-sender)) err-unauthorized)
    (asserts! (<= new-rating u10) err-invalid-amount)
    
    (let
      (
        (supplier-data (unwrap! (map-get? suppliers supplier) err-not-found))
      )
      (map-set suppliers supplier
        (merge supplier-data { rating: new-rating })
      )
      (ok true)
    )
  )
)

;; Read-only Functions

(define-read-only (get-farmer-details (farmer principal))
  (ok (map-get? farmers farmer))
)

(define-read-only (get-farmer-allocation (farmer principal) (program-id uint))
  (ok (map-get? farmer-allocations { farmer: farmer, program-id: program-id }))
)

(define-read-only (get-allocation-balance (farmer principal) (program-id uint))
  (match (map-get? farmer-allocations { farmer: farmer, program-id: program-id })
    allocation-data
      (ok (- (get total-allocated allocation-data) (get total-claimed allocation-data)))
    err-not-found
  )
)

(define-read-only (get-program-details (program-id uint))
  (ok (map-get? subsidy-programs program-id))
)

(define-read-only (get-distribution-record (distribution-id uint))
  (ok (map-get? distributions distribution-id))
)

(define-read-only (get-supplier-details (supplier principal))
  (ok (map-get? suppliers supplier))
)

(define-read-only (check-supplier-status (supplier principal))
  (ok (is-authorized-supplier supplier))
)

(define-read-only (check-farmer-status (farmer principal))
  (ok (is-farmer-active farmer))
)

(define-read-only (is-blacklisted (farmer principal))
  (ok (default-to false (map-get? blacklisted-farmers farmer)))
)

(define-read-only (get-system-stats)
  (ok {
    total-farmers: (var-get farmer-count),
    total-programs: (var-get program-count),
    total-distributions: (var-get distribution-count),
    total-suppliers: (var-get supplier-count),
    current-admin: (var-get system-admin)
  })
)

(define-read-only (get-program-budget-remaining (program-id uint))
  (match (map-get? subsidy-programs program-id)
    program-data
      (ok (- (get total-budget program-data) (get allocated-amount program-data)))
    err-not-found
  )
)

(define-read-only (calculate-eligible-allocation (farmer principal) (program-id uint))
  (match (map-get? farmers farmer)
    farmer-data
      (match (map-get? subsidy-programs program-id)
        program-data
          (ok (calculate-farmer-limit 
            (get farm-size-hectares farmer-data) 
            (get per-hectare-limit program-data)
          ))
        err-not-found
      )
    err-not-found
  )
)

;; title: subsidy-tracker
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

