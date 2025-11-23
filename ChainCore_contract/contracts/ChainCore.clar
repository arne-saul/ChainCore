;; title: ChainCore
;; version: 1.0.0
;; summary: Unified protocol for multi-industry product tracking and supply chain data tokenization
;; description: A high-level protocol that aggregates and tokenizes supply chain data into synthetic indices,
;;              enabling transparent product tracking across multiple industries.

;; traits
;;

;; token definitions
(define-fungible-token chain-core-token)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PRODUCT-NOT-FOUND (err u101))
(define-constant ERR-PRODUCT-EXISTS (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-INVALID-INDUSTRY (err u104))
(define-constant ERR-INDEX-NOT-FOUND (err u105))
(define-constant ERR-INSUFFICIENT-DATA (err u106))
(define-constant ERR-INVALID-WEIGHT (err u107))
(define-constant ERR-PARTICIPANT-EXISTS (err u108))
(define-constant ERR-PARTICIPANT-NOT-FOUND (err u109))

;; Product status constants
(define-constant STATUS-CREATED u1)
(define-constant STATUS-IN-TRANSIT u2)
(define-constant STATUS-DELIVERED u3)
(define-constant STATUS-VERIFIED u4)

;; Industry codes
(define-constant INDUSTRY-AGRICULTURE u1)
(define-constant INDUSTRY-MANUFACTURING u2)
(define-constant INDUSTRY-PHARMACEUTICALS u3)
(define-constant INDUSTRY-LOGISTICS u4)
(define-constant INDUSTRY-RETAIL u5)

;; data vars
(define-data-var product-counter uint u0)
(define-data-var index-counter uint u0)
(define-data-var total-tracked-value uint u0)
(define-data-var protocol-fee-rate uint u25) ;; 0.25% fee (basis points / 100)

;; data maps

;; Product tracking data
(define-map products
  { product-id: uint }
  {
    owner: principal,
    industry: uint,
    name: (string-ascii 64),
    origin: (string-ascii 128),
    current-location: (string-ascii 128),
    status: uint,
    value: uint,
    created-at: uint,
    last-updated: uint,
    checkpoints: uint
  }
)

;; Product checkpoints for tracking history
(define-map product-checkpoints
  { product-id: uint, checkpoint-id: uint }
  {
    location: (string-ascii 128),
    handler: principal,
    timestamp: uint,
    notes: (string-ascii 256),
    verified: bool
  }
)

;; Synthetic indices that aggregate supply chain data
(define-map synthetic-indices
  { index-id: uint }
  {
    name: (string-ascii 64),
    industry: uint,
    total-products: uint,
    total-value: uint,
    avg-transit-time: uint,
    reliability-score: uint,
    last-calculated: uint,
    creator: principal
  }
)

;; Index components - products that make up an index
(define-map index-components
  { index-id: uint, product-id: uint }
  {
    weight: uint,
    added-at: uint
  }
)

;; Authorized supply chain participants
(define-map authorized-participants
  { participant: principal }
  {
    industry: uint,
    role: (string-ascii 32),
    reputation-score: uint,
    total-handled: uint,
    verified: bool
  }
)

;; Token holdings for index participation
(define-map index-token-holdings
  { holder: principal, index-id: uint }
  {
    amount: uint,
    staked-at: uint
  }
)

;; public functions

;; Register a new supply chain participant
(define-public (register-participant (industry uint) (role (string-ascii 32)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (and (>= industry u1) (<= industry u5)) ERR-INVALID-INDUSTRY)
    (asserts! (is-none (map-get? authorized-participants { participant: caller })) ERR-PARTICIPANT-EXISTS)
    (ok (map-set authorized-participants
      { participant: caller }
      {
        industry: industry,
        role: role,
        reputation-score: u100,
        total-handled: u0,
        verified: false
      }
    ))
  )
)

;; Verify a participant (admin only)
(define-public (verify-participant (participant principal))
  (let
    (
      (participant-data (unwrap! (map-get? authorized-participants { participant: participant }) ERR-PARTICIPANT-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-participants
      { participant: participant }
      (merge participant-data { verified: true })
    ))
  )
)

;; Register a new product in the supply chain
(define-public (register-product
    (name (string-ascii 64))
    (industry uint)
    (origin (string-ascii 128))
    (value uint))
  (let
    (
      (new-id (+ (var-get product-counter) u1))
      (caller tx-sender)
    )
    (asserts! (and (>= industry u1) (<= industry u5)) ERR-INVALID-INDUSTRY)
    (asserts! (is-some (map-get? authorized-participants { participant: caller })) ERR-NOT-AUTHORIZED)

    (map-set products
      { product-id: new-id }
      {
        owner: caller,
        industry: industry,
        name: name,
        origin: origin,
        current-location: origin,
        status: STATUS-CREATED,
        value: value,
        created-at: stacks-block-height,
        last-updated: stacks-block-height,
        checkpoints: u0
      }
    )

    ;; Add initial checkpoint
    (map-set product-checkpoints
      { product-id: new-id, checkpoint-id: u0 }
      {
        location: origin,
        handler: caller,
        timestamp: stacks-block-height,
        notes: "Product registered",
        verified: true
      }
    )

    (var-set product-counter new-id)
    (var-set total-tracked-value (+ (var-get total-tracked-value) value))

    ;; Mint tokens for product registration
    (try! (ft-mint? chain-core-token value caller))

    (ok new-id)
  )
)

;; Update product location and add checkpoint
(define-public (update-product-location
    (product-id uint)
    (new-location (string-ascii 128))
    (notes (string-ascii 256)))
  (let
    (
      (product (unwrap! (map-get? products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
      (caller tx-sender)
      (new-checkpoint-id (+ (get checkpoints product) u1))
    )
    (asserts! (is-some (map-get? authorized-participants { participant: caller })) ERR-NOT-AUTHORIZED)

    ;; Update product
    (map-set products
      { product-id: product-id }
      (merge product {
        current-location: new-location,
        status: STATUS-IN-TRANSIT,
        last-updated: stacks-block-height,
        checkpoints: new-checkpoint-id
      })
    )

    ;; Add checkpoint
    (map-set product-checkpoints
      { product-id: product-id, checkpoint-id: new-checkpoint-id }
      {
        location: new-location,
        handler: caller,
        timestamp: stacks-block-height,
        notes: notes,
        verified: false
      }
    )

    ;; Update participant stats
    (match (map-get? authorized-participants { participant: caller })
      participant-data
        (map-set authorized-participants
          { participant: caller }
          (merge participant-data { total-handled: (+ (get total-handled participant-data) u1) })
        )
      false
    )

    (ok true)
  )
)

;; Update product status
(define-public (update-product-status (product-id uint) (new-status uint))
  (let
    (
      (product (unwrap! (map-get? products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
      (caller tx-sender)
    )
    (asserts! (or (is-eq caller (get owner product)) (is-eq caller CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= new-status u1) (<= new-status u4)) ERR-INVALID-STATUS)

    (ok (map-set products
      { product-id: product-id }
      (merge product {
        status: new-status,
        last-updated: stacks-block-height
      })
    ))
  )
)

;; Verify a checkpoint
(define-public (verify-checkpoint (product-id uint) (checkpoint-id uint))
  (let
    (
      (checkpoint (unwrap! (map-get? product-checkpoints { product-id: product-id, checkpoint-id: checkpoint-id }) ERR-PRODUCT-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (ok (map-set product-checkpoints
      { product-id: product-id, checkpoint-id: checkpoint-id }
      (merge checkpoint { verified: true })
    ))
  )
)

;; Create a new synthetic index
(define-public (create-synthetic-index (name (string-ascii 64)) (industry uint))
  (let
    (
      (new-id (+ (var-get index-counter) u1))
      (caller tx-sender)
    )
    (asserts! (and (>= industry u1) (<= industry u5)) ERR-INVALID-INDUSTRY)
    (asserts! (is-some (map-get? authorized-participants { participant: caller })) ERR-NOT-AUTHORIZED)

    (map-set synthetic-indices
      { index-id: new-id }
      {
        name: name,
        industry: industry,
        total-products: u0,
        total-value: u0,
        avg-transit-time: u0,
        reliability-score: u100,
        last-calculated: stacks-block-height,
        creator: caller
      }
    )

    (var-set index-counter new-id)
    (ok new-id)
  )
)

;; Add product to synthetic index
(define-public (add-product-to-index (index-id uint) (product-id uint) (weight uint))
  (let
    (
      (index (unwrap! (map-get? synthetic-indices { index-id: index-id }) ERR-INDEX-NOT-FOUND))
      (product (unwrap! (map-get? products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get creator index)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get industry index) (get industry product)) ERR-INVALID-INDUSTRY)
    (asserts! (and (>= weight u1) (<= weight u100)) ERR-INVALID-WEIGHT)

    ;; Add component
    (map-set index-components
      { index-id: index-id, product-id: product-id }
      {
        weight: weight,
        added-at: stacks-block-height
      }
    )

    ;; Update index totals
    (ok (map-set synthetic-indices
      { index-id: index-id }
      (merge index {
        total-products: (+ (get total-products index) u1),
        total-value: (+ (get total-value index) (get value product)),
        last-calculated: stacks-block-height
      })
    ))
  )
)

;; Stake tokens on an index
(define-public (stake-on-index (index-id uint) (amount uint))
  (let
    (
      (index (unwrap! (map-get? synthetic-indices { index-id: index-id }) ERR-INDEX-NOT-FOUND))
      (caller tx-sender)
      (current-holding (default-to { amount: u0, staked-at: u0 }
                        (map-get? index-token-holdings { holder: caller, index-id: index-id })))
    )
    (asserts! (> amount u0) ERR-INSUFFICIENT-DATA)

    ;; Transfer tokens (burn from user, tracked in holdings)
    (try! (ft-burn? chain-core-token amount caller))

    (ok (map-set index-token-holdings
      { holder: caller, index-id: index-id }
      {
        amount: (+ (get amount current-holding) amount),
        staked-at: stacks-block-height
      }
    ))
  )
)

;; Unstake tokens from an index
(define-public (unstake-from-index (index-id uint) (amount uint))
  (let
    (
      (index (unwrap! (map-get? synthetic-indices { index-id: index-id }) ERR-INDEX-NOT-FOUND))
      (caller tx-sender)
      (current-holding (unwrap! (map-get? index-token-holdings { holder: caller, index-id: index-id }) ERR-INSUFFICIENT-DATA))
    )
    (asserts! (>= (get amount current-holding) amount) ERR-INSUFFICIENT-DATA)

    ;; Mint tokens back to user
    (try! (ft-mint? chain-core-token amount caller))

    (ok (map-set index-token-holdings
      { holder: caller, index-id: index-id }
      {
        amount: (- (get amount current-holding) amount),
        staked-at: (get staked-at current-holding)
      }
    ))
  )
)

;; Transfer tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
    (try! (ft-transfer? chain-core-token amount sender recipient))
    (match memo to-print (print to-print) 0x)
    (ok true)
  )
)

;; Update protocol fee rate (admin only)
(define-public (set-protocol-fee-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-rate u1000) ERR-INVALID-WEIGHT) ;; Max 10%
    (ok (var-set protocol-fee-rate new-rate))
  )
)

;; read only functions

;; Get product details
(define-read-only (get-product (product-id uint))
  (map-get? products { product-id: product-id })
)

;; Get product checkpoint
(define-read-only (get-checkpoint (product-id uint) (checkpoint-id uint))
  (map-get? product-checkpoints { product-id: product-id, checkpoint-id: checkpoint-id })
)

;; Get synthetic index details
(define-read-only (get-index (index-id uint))
  (map-get? synthetic-indices { index-id: index-id })
)

;; Get index component
(define-read-only (get-index-component (index-id uint) (product-id uint))
  (map-get? index-components { index-id: index-id, product-id: product-id })
)

;; Get participant info
(define-read-only (get-participant (participant principal))
  (map-get? authorized-participants { participant: participant })
)

;; Get token holdings for an index
(define-read-only (get-index-holdings (holder principal) (index-id uint))
  (map-get? index-token-holdings { holder: holder, index-id: index-id })
)

;; Get total products tracked
(define-read-only (get-total-products)
  (var-get product-counter)
)

;; Get total indices created
(define-read-only (get-total-indices)
  (var-get index-counter)
)

;; Get total tracked value
(define-read-only (get-total-tracked-value)
  (var-get total-tracked-value)
)

;; Get protocol fee rate
(define-read-only (get-protocol-fee-rate)
  (var-get protocol-fee-rate)
)

;; Get token balance
(define-read-only (get-balance (account principal))
  (ok (ft-get-balance chain-core-token account))
)

;; Get token name
(define-read-only (get-name)
  (ok "ChainCore Token")
)

;; Get token symbol
(define-read-only (get-symbol)
  (ok "CCT")
)

;; Get token decimals
(define-read-only (get-decimals)
  (ok u6)
)

;; Get total supply
(define-read-only (get-total-supply)
  (ok (ft-get-supply chain-core-token))
)

;; private functions

