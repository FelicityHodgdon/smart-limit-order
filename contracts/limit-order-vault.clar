;; limit-order-vault
;; Secure vault for holding and releasing assets related to limit orders

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-order-not-found (err u104))
(define-constant err-order-already-filled (err u105))
(define-constant err-order-cancelled (err u106))
(define-constant err-invalid-price (err u107))
(define-constant err-invalid-order (err u108))
(define-constant err-paused (err u109))

;; Data Variables
(define-data-var order-nonce uint u0)
(define-data-var contract-paused bool false)
(define-data-var fee-rate uint u25) ;; 0.25% = 25 basis points

;; Order Status Enum
(define-constant status-open u1)
(define-constant status-filled u2)
(define-constant status-cancelled u3)
(define-constant status-partial u4)

;; Data Maps
(define-map orders
  uint
  {
    maker: principal,
    token-in: principal,
    token-out: principal,
    amount-in: uint,
    amount-out: uint,
    price: uint,
    filled-amount: uint,
    status: uint,
    created-at: uint
  }
)

(define-map user-orders
  principal
  (list 100 uint)
)

(define-map vault-balances
  { user: principal, token: principal }
  uint
)

;; Read-only functions
(define-read-only (get-order (order-id uint))
  (map-get? orders order-id)
)

(define-read-only (get-user-orders (user principal))
  (default-to (list) (map-get? user-orders user))
)

(define-read-only (get-vault-balance (user principal) (token principal))
  (default-to u0 (map-get? vault-balances { user: user, token: token }))
)

(define-read-only (get-order-nonce)
  (ok (var-get order-nonce))
)

(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-fee-rate)
  (ok (var-get fee-rate))
)

(define-read-only (calculate-fee (amount uint))
  (ok (/ (* amount (var-get fee-rate)) u10000))
)

;; Private functions
(define-private (add-user-order (user principal) (order-id uint))
  (let
    (
      (current-orders (default-to (list) (map-get? user-orders user)))
    )
    (map-set user-orders user (unwrap-panic (as-max-len? (append current-orders order-id) u100)))
  )
)

(define-private (update-vault-balance (user principal) (token principal) (amount uint) (is-credit bool))
  (let
    (
      (current-balance (get-vault-balance user token))
    )
    (if is-credit
      (map-set vault-balances { user: user, token: token } (+ current-balance amount))
      (map-set vault-balances { user: user, token: token } (- current-balance amount))
    )
  )
)

;; Public functions
(define-public (create-order (token-in principal) (token-out principal) (amount-in uint) (amount-out uint) (price uint))
  (let
    (
      (order-id (var-get order-nonce))
      (current-block stacks-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (> amount-in u0) err-invalid-amount)
    (asserts! (> amount-out u0) err-invalid-amount)
    (asserts! (> price u0) err-invalid-price)
    
    ;; Create order
    (map-set orders order-id {
      maker: tx-sender,
      token-in: token-in,
      token-out: token-out,
      amount-in: amount-in,
      amount-out: amount-out,
      price: price,
      filled-amount: u0,
      status: status-open,
      created-at: current-block
    })
    
    ;; Update vault balance (lock tokens)
    (update-vault-balance tx-sender token-in amount-in false)
    
    ;; Add to user orders
    (add-user-order tx-sender order-id)
    
    ;; Increment nonce
    (var-set order-nonce (+ order-id u1))
    
    (ok order-id)
  )
)

(define-public (fill-order (order-id uint) (amount uint))
  (let
    (
      (order (unwrap! (map-get? orders order-id) err-order-not-found))
      (maker (get maker order))
      (amount-in (get amount-in order))
      (amount-out (get amount-out order))
      (filled-amount (get filled-amount order))
      (remaining-amount (- amount-in filled-amount))
      (fill-amount (if (> amount remaining-amount) remaining-amount amount))
      (out-amount (/ (* fill-amount amount-out) amount-in))
      (fee (unwrap! (calculate-fee out-amount) err-invalid-amount))
      (net-amount (- out-amount fee))
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (is-eq (get status order) status-open) err-order-already-filled)
    (asserts! (> fill-amount u0) err-invalid-amount)
    (asserts! (<= fill-amount remaining-amount) err-invalid-amount)
    
    ;; Update order
    (map-set orders order-id
      (merge order {
        filled-amount: (+ filled-amount fill-amount),
        status: (if (is-eq (+ filled-amount fill-amount) amount-in) status-filled status-partial)
      })
    )
    
    ;; Update vault balances
    (update-vault-balance maker (get token-out order) net-amount true)
    (update-vault-balance tx-sender (get token-in order) fill-amount true)
    
    (ok { filled: fill-amount, received: net-amount })
  )
)

(define-public (cancel-order (order-id uint))
  (let
    (
      (order (unwrap! (map-get? orders order-id) err-order-not-found))
      (maker (get maker order))
      (filled-amount (get filled-amount order))
      (amount-in (get amount-in order))
      (remaining-amount (- amount-in filled-amount))
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (is-eq tx-sender maker) err-not-authorized)
    (asserts! (is-eq (get status order) status-open) err-order-cancelled)
    
    ;; Update order status
    (map-set orders order-id (merge order { status: status-cancelled }))
    
    ;; Return remaining tokens to maker
    (update-vault-balance maker (get token-in order) remaining-amount true)
    
    (ok remaining-amount)
  )
)

(define-public (deposit (token principal) (amount uint))
  (begin
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (> amount u0) err-invalid-amount)
    
    (update-vault-balance tx-sender token amount true)
    
    (ok amount)
  )
)

(define-public (withdraw (token principal) (amount uint))
  (let
    (
      (current-balance (get-vault-balance tx-sender token))
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= current-balance amount) err-insufficient-balance)
    
    (update-vault-balance tx-sender token amount false)
    
    (ok amount)
  )
)

;; Admin functions
(define-public (set-paused (paused bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused paused)
    (ok paused)
  )
)

(define-public (set-fee-rate (new-fee-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-rate u1000) err-invalid-amount) ;; Max 10%
    (var-set fee-rate new-fee-rate)
    (ok new-fee-rate)
  )
)

