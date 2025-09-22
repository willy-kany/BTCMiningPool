
;; title: BTCMiningPool
;; version: 1.0.0
;; summary: Cross-chain AMM liquidity pool for Bitcoin mining rewards and Stacks tokens
;; description: A decentralized liquidity pool that allows miners to swap BTC rewards for STX tokens
;;              and provides liquidity providers with yield farming opportunities.

;; traits
;;

;; token definitions
(define-fungible-token pool-token)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-AUTHORIZED (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-POOL-EXISTS (err u104))
(define-constant ERR-POOL-NOT-FOUND (err u105))
(define-constant ERR-SLIPPAGE-TOO-HIGH (err u106))
(define-constant ERR-DEADLINE-EXCEEDED (err u107))
(define-constant ERR-INSUFFICIENT-LIQUIDITY (err u108))

;; Fee rate: 0.3% (30 basis points)
(define-constant FEE-RATE u30)
(define-constant FEE-DENOMINATOR u10000)

;; Minimum liquidity to prevent division by zero
(define-constant MINIMUM-LIQUIDITY u1000)

;; data vars
(define-data-var pool-active bool true)
(define-data-var total-liquidity uint u0)
(define-data-var btc-reserve uint u0)
(define-data-var stx-reserve uint u0)
(define-data-var fee-recipient principal CONTRACT-OWNER)

;; data maps
(define-map liquidity-providers principal uint)
(define-map mining-rewards principal uint)
(define-map user-last-claim principal uint)

;; public functions

;; Initialize the liquidity pool with initial reserves
(define-public (initialize-pool (initial-btc uint) (initial-stx uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (asserts! (> initial-btc u0) ERR-INVALID-AMOUNT)
    (asserts! (> initial-stx u0) ERR-INVALID-AMOUNT)
    (asserts! (is-eq (var-get total-liquidity) u0) ERR-POOL-EXISTS)

    ;; Set initial reserves
    (var-set btc-reserve initial-btc)
    (var-set stx-reserve initial-stx)

    ;; Mint initial liquidity tokens
    (let ((initial-liquidity (- (* initial-btc initial-stx) MINIMUM-LIQUIDITY)))
      (try! (ft-mint? pool-token initial-liquidity CONTRACT-OWNER))
      (var-set total-liquidity initial-liquidity)
      (map-set liquidity-providers CONTRACT-OWNER initial-liquidity)
      (ok initial-liquidity))))

;; Add liquidity to the pool
(define-public (add-liquidity (btc-amount uint) (stx-amount uint) (min-liquidity uint))
  (let (
    (current-btc (var-get btc-reserve))
    (current-stx (var-get stx-reserve))
    (total-supply (var-get total-liquidity))
    (liquidity-minted
      (if (is-eq total-supply u0)
        (- (* btc-amount stx-amount) MINIMUM-LIQUIDITY)
        (min
          (/ (* btc-amount total-supply) current-btc)
          (/ (* stx-amount total-supply) current-stx))))
  )
    (asserts! (var-get pool-active) ERR-NOT-AUTHORIZED)
    (asserts! (> btc-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (> stx-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= liquidity-minted min-liquidity) ERR-SLIPPAGE-TOO-HIGH)

    ;; Update reserves
    (var-set btc-reserve (+ current-btc btc-amount))
    (var-set stx-reserve (+ current-stx stx-amount))
    (var-set total-liquidity (+ total-supply liquidity-minted))

    ;; Mint liquidity tokens to provider
    (try! (ft-mint? pool-token liquidity-minted tx-sender))
    (map-set liquidity-providers tx-sender
      (+ (default-to u0 (map-get? liquidity-providers tx-sender)) liquidity-minted))

    (ok liquidity-minted)))

;; Remove liquidity from the pool
(define-public (remove-liquidity (liquidity-amount uint) (min-btc uint) (min-stx uint))
  (let (
    (current-btc (var-get btc-reserve))
    (current-stx (var-get stx-reserve))
    (total-supply (var-get total-liquidity))
    (btc-amount (/ (* liquidity-amount current-btc) total-supply))
    (stx-amount (/ (* liquidity-amount current-stx) total-supply))
    (user-liquidity (default-to u0 (map-get? liquidity-providers tx-sender)))
  )
    (asserts! (> liquidity-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= user-liquidity liquidity-amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (>= btc-amount min-btc) ERR-SLIPPAGE-TOO-HIGH)
    (asserts! (>= stx-amount min-stx) ERR-SLIPPAGE-TOO-HIGH)

    ;; Update reserves
    (var-set btc-reserve (- current-btc btc-amount))
    (var-set stx-reserve (- current-stx stx-amount))
    (var-set total-liquidity (- total-supply liquidity-amount))

    ;; Burn liquidity tokens
    (try! (ft-burn? pool-token liquidity-amount tx-sender))
    (map-set liquidity-providers tx-sender (- user-liquidity liquidity-amount))

    (ok {btc-amount: btc-amount, stx-amount: stx-amount})))

;; Swap BTC for STX (for miners selling their rewards)
(define-public (swap-btc-for-stx (btc-amount uint) (min-stx-out uint))
  (let (
    (current-btc (var-get btc-reserve))
    (current-stx (var-get stx-reserve))
    (btc-after-fee (- btc-amount (/ (* btc-amount FEE-RATE) FEE-DENOMINATOR)))
    (stx-out (get-amount-out btc-after-fee current-btc current-stx))
  )
    (asserts! (var-get pool-active) ERR-NOT-AUTHORIZED)
    (asserts! (> btc-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= stx-out min-stx-out) ERR-SLIPPAGE-TOO-HIGH)
    (asserts! (> stx-out u0) ERR-INSUFFICIENT-LIQUIDITY)

    ;; Update reserves
    (var-set btc-reserve (+ current-btc btc-amount))
    (var-set stx-reserve (- current-stx stx-out))

    ;; Record mining reward for user
    (map-set mining-rewards tx-sender
      (+ (default-to u0 (map-get? mining-rewards tx-sender)) btc-amount))

    (ok stx-out)))

;; Swap STX for BTC
(define-public (swap-stx-for-btc (stx-amount uint) (min-btc-out uint))
  (let (
    (current-btc (var-get btc-reserve))
    (current-stx (var-get stx-reserve))
    (stx-after-fee (- stx-amount (/ (* stx-amount FEE-RATE) FEE-DENOMINATOR)))
    (btc-out (get-amount-out stx-after-fee current-stx current-btc))
  )
    (asserts! (var-get pool-active) ERR-NOT-AUTHORIZED)
    (asserts! (> stx-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= btc-out min-btc-out) ERR-SLIPPAGE-TOO-HIGH)
    (asserts! (> btc-out u0) ERR-INSUFFICIENT-LIQUIDITY)

    ;; Update reserves
    (var-set stx-reserve (+ current-stx stx-amount))
    (var-set btc-reserve (- current-btc btc-out))

    (ok btc-out)))

;; Claim yield farming rewards for liquidity providers
(define-public (claim-yield-rewards)
  (let (
    (user-liquidity (default-to u0 (map-get? liquidity-providers tx-sender)))
    (total-supply (var-get total-liquidity))
    (last-claim (default-to u0 (map-get? user-last-claim tx-sender)))
    (current-block block-height)
    (blocks-since-claim (- current-block last-claim))
    ;; 1% APY distributed as rewards (simplified calculation)
    (reward-amount (/ (* user-liquidity blocks-since-claim) u5256000)) ;; ~1 year in blocks
  )
    (asserts! (> user-liquidity u0) ERR-INSUFFICIENT-BALANCE)
    (asserts! (> blocks-since-claim u0) ERR-INVALID-AMOUNT)

    (map-set user-last-claim tx-sender current-block)
    (try! (ft-mint? pool-token reward-amount tx-sender))

    (ok reward-amount)))

;; Admin function to toggle pool status
(define-public (set-pool-active (active bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (var-set pool-active active)
    (ok active)))

;; Admin function to set fee recipient
(define-public (set-fee-recipient (recipient principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (var-set fee-recipient recipient)
    (ok recipient)))

;; read only functions

;; Get current pool reserves
(define-read-only (get-reserves)
  {
    btc-reserve: (var-get btc-reserve),
    stx-reserve: (var-get stx-reserve),
    total-liquidity: (var-get total-liquidity)
  })

;; Get user's liquidity position
(define-read-only (get-user-liquidity (user principal))
  (default-to u0 (map-get? liquidity-providers user)))

;; Get user's mining rewards
(define-read-only (get-mining-rewards (user principal))
  (default-to u0 (map-get? mining-rewards user)))

;; Calculate output amount for a given input (constant product formula)
(define-read-only (get-amount-out (amount-in uint) (reserve-in uint) (reserve-out uint))
  (let (
    (amount-in-with-fee (- amount-in (/ (* amount-in FEE-RATE) FEE-DENOMINATOR)))
    (numerator (* amount-in-with-fee reserve-out))
    (denominator (+ reserve-in amount-in-with-fee))
  )
    (/ numerator denominator)))

;; Get quote for swapping BTC to STX
(define-read-only (quote-btc-to-stx (btc-amount uint))
  (get-amount-out btc-amount (var-get btc-reserve) (var-get stx-reserve)))

;; Get quote for swapping STX to BTC
(define-read-only (quote-stx-to-btc (stx-amount uint))
  (get-amount-out stx-amount (var-get stx-reserve) (var-get btc-reserve)))

;; Check if pool is active
(define-read-only (is-pool-active)
  (var-get pool-active))

;; Get pool token balance for user
(define-read-only (get-pool-token-balance (user principal))
  (ft-get-balance pool-token user))

;; private functions

;; Calculate minimum of two numbers
(define-private (min (a uint) (b uint))
  (if (<= a b) a b))

;; Calculate maximum of two numbers
(define-private (max (a uint) (b uint))
  (if (>= a b) a b))
