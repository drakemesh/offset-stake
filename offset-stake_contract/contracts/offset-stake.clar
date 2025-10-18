;; title: offset-stake
;; version: 1.0.0
;; summary: A smart contract for staking carbon credits to generate yield while maintaining environmental commitments
;; description: Users can stake carbon credits, earn yield over time, and track their environmental impact

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-staked (err u104))
(define-constant err-not-staked (err u105))
(define-constant err-withdrawal-too-early (err u106))

;; Yield rate: 5% APY (represented as 500 basis points)
(define-constant yield-rate u500)
(define-constant basis-points u10000)

;; Minimum staking period in blocks (~1 week at 10 min/block)
(define-constant min-staking-period u1008)

;; data vars
(define-data-var total-carbon-staked uint u0)
(define-data-var total-yield-distributed uint u0)
(define-data-var contract-active bool true)

;; data maps
;; Track user stakes
(define-map stakes
  principal
  {
    amount: uint,
    start-block: uint,
    last-claim-block: uint,
    total-yield-earned: uint
  }
)

;; Track carbon credit balances (simulated carbon credits)
(define-map carbon-balances principal uint)

;; Track environmental impact metrics
(define-map impact-metrics
  principal
  {
    total-carbon-offset: uint,
    commitment-level: uint
  }
)

;; read only functions

;; Get stake information for a user
(define-read-only (get-stake (user principal))
  (map-get? stakes user)
)

;; Get carbon balance for a user
(define-read-only (get-carbon-balance (user principal))
  (default-to u0 (map-get? carbon-balances user))
)

;; Get impact metrics for a user
(define-read-only (get-impact-metrics (user principal))
  (map-get? impact-metrics user)
)

;; Get total carbon staked in the contract
(define-read-only (get-total-staked)
  (var-get total-carbon-staked)
)

;; Get total yield distributed
(define-read-only (get-total-yield)
  (var-get total-yield-distributed)
)

;; Calculate pending yield for a user
(define-read-only (calculate-pending-yield (user principal))
  (match (map-get? stakes user)
    stake
    (let
      (
        (blocks-staked (- stacks-block-height (get last-claim-block stake)))
        (staked-amount (get amount stake))
        ;; Simplified yield: (amount * blocks * rate) / (basis-points * blocks-per-year)
        ;; Assuming ~52,560 blocks per year (10 min blocks)
        (pending (/ (* (* staked-amount blocks-staked) yield-rate) (* basis-points u52560)))
      )
      (ok pending)
    )
    (ok u0)
  )
)

;; Check if contract is active
(define-read-only (is-contract-active)
  (var-get contract-active)
)

;; public functions

;; Mint carbon credits (for testing/demo purposes)
;; In production, this would be restricted or connected to real carbon credit sources
(define-public (mint-carbon-credits (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (let
      (
        (current-balance (get-carbon-balance tx-sender))
        (new-balance (+ current-balance amount))
      )
      (map-set carbon-balances tx-sender new-balance)
      (ok new-balance)
    )
  )
)

;; Stake carbon credits
(define-public (stake-carbon (amount uint))
  (begin
    (asserts! (var-get contract-active) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-none (map-get? stakes tx-sender)) err-already-staked)

    (let
      (
        (user-balance (get-carbon-balance tx-sender))
      )
      (asserts! (>= user-balance amount) err-insufficient-balance)

      ;; Deduct from carbon balance
      (map-set carbon-balances tx-sender (- user-balance amount))

      ;; Create stake record
      (map-set stakes tx-sender {
        amount: amount,
        start-block: stacks-block-height,
        last-claim-block: stacks-block-height,
        total-yield-earned: u0
      })

      ;; Update total staked
      (var-set total-carbon-staked (+ (var-get total-carbon-staked) amount))

      ;; Initialize or update impact metrics
      (match (map-get? impact-metrics tx-sender)
        existing
        (map-set impact-metrics tx-sender {
          total-carbon-offset: (+ (get total-carbon-offset existing) amount),
          commitment-level: (get commitment-level existing)
        })
        (map-set impact-metrics tx-sender {
          total-carbon-offset: amount,
          commitment-level: u1
        })
      )

      (ok amount)
    )
  )
)

;; Claim yield without unstaking
(define-public (claim-yield)
  (let
    (
      (stake-data (unwrap! (map-get? stakes tx-sender) err-not-staked))
      (pending-yield (unwrap! (calculate-pending-yield tx-sender) err-not-found))
    )
    (asserts! (var-get contract-active) err-owner-only)
    (asserts! (> pending-yield u0) err-invalid-amount)

    ;; Update stake record
    (map-set stakes tx-sender (merge stake-data {
      last-claim-block: stacks-block-height,
      total-yield-earned: (+ (get total-yield-earned stake-data) pending-yield)
    }))

    ;; Add yield to carbon balance
    (let
      (
        (current-balance (get-carbon-balance tx-sender))
      )
      (map-set carbon-balances tx-sender (+ current-balance pending-yield))
    )

    ;; Update total yield distributed
    (var-set total-yield-distributed (+ (var-get total-yield-distributed) pending-yield))

    (ok pending-yield)
  )
)

;; Unstake carbon credits (with yield)
(define-public (unstake-carbon)
  (let
    (
      (stake-data (unwrap! (map-get? stakes tx-sender) err-not-staked))
      (staked-amount (get amount stake-data))
      (start-block (get start-block stake-data))
      (pending-yield (unwrap! (calculate-pending-yield tx-sender) err-not-found))
    )
    (asserts! (var-get contract-active) err-owner-only)

    ;; Check minimum staking period
    (asserts! (>= (- stacks-block-height start-block) min-staking-period) err-withdrawal-too-early)

    ;; Remove stake
    (map-delete stakes tx-sender)

    ;; Return staked amount plus yield
    (let
      (
        (current-balance (get-carbon-balance tx-sender))
        (total-return (+ staked-amount pending-yield))
      )
      (map-set carbon-balances tx-sender (+ current-balance total-return))

      ;; Update totals
      (var-set total-carbon-staked (- (var-get total-carbon-staked) staked-amount))
      (var-set total-yield-distributed (+ (var-get total-yield-distributed) pending-yield))

      (ok total-return)
    )
  )
)

;; Increase stake (add more to existing stake)
(define-public (increase-stake (additional-amount uint))
  (let
    (
      (stake-data (unwrap! (map-get? stakes tx-sender) err-not-staked))
      (user-balance (get-carbon-balance tx-sender))
      (pending-yield (unwrap! (calculate-pending-yield tx-sender) err-not-found))
    )
    (asserts! (var-get contract-active) err-owner-only)
    (asserts! (> additional-amount u0) err-invalid-amount)
    (asserts! (>= user-balance additional-amount) err-insufficient-balance)

    ;; First claim any pending yield
    (if (> pending-yield u0)
      (begin
        (map-set carbon-balances tx-sender (+ (get-carbon-balance tx-sender) pending-yield))
        (var-set total-yield-distributed (+ (var-get total-yield-distributed) pending-yield))
      )
      true
    )

    ;; Deduct additional amount from balance
    (map-set carbon-balances tx-sender (- (get-carbon-balance tx-sender) additional-amount))

    ;; Update stake
    (map-set stakes tx-sender (merge stake-data {
      amount: (+ (get amount stake-data) additional-amount),
      last-claim-block: stacks-block-height,
      total-yield-earned: (+ (get total-yield-earned stake-data) pending-yield)
    }))

    ;; Update totals
    (var-set total-carbon-staked (+ (var-get total-carbon-staked) additional-amount))

    ;; Update impact metrics
    (match (map-get? impact-metrics tx-sender)
      existing
      (map-set impact-metrics tx-sender {
        total-carbon-offset: (+ (get total-carbon-offset existing) additional-amount),
        commitment-level: (get commitment-level existing)
      })
      true
    )

    (ok (+ (get amount stake-data) additional-amount))
  )
)

;; Update commitment level (user's environmental commitment tier)
(define-public (update-commitment-level (level uint))
  (begin
    (asserts! (and (>= level u1) (<= level u5)) err-invalid-amount)

    (match (map-get? impact-metrics tx-sender)
      existing
      (begin
        (map-set impact-metrics tx-sender (merge existing {
          commitment-level: level
        }))
        (ok level)
      )
      (begin
        (map-set impact-metrics tx-sender {
          total-carbon-offset: u0,
          commitment-level: level
        })
        (ok level)
      )
    )
  )
)

;; Admin functions

;; Toggle contract active status (only owner)
(define-public (toggle-contract-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active (not (var-get contract-active)))
    (ok (var-get contract-active))
  )
)
