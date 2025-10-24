(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED u1)
(define-constant ERR_NOT_REGISTERED u2)
(define-constant ERR_INSUFFICIENT_FUNDS u3)
(define-constant ERR_INVALID_TRADE u4)
(define-constant ERR_ALREADY_TRADE_ACTIVE u5)
(define-constant ERR_NOT_FOUND u6)

(define-map producers
  { producer: principal }
  {
    capacity-kwh: uint,
    registered: bool
  }
)

(define-map consumers
  { consumer: principal }
  {
    demand-kwh: uint,
    registered: bool
  }
)

(define-map trades
  { trade-id: uint }
  {
    producer: principal,
    consumer: principal,
    amount-kwh: uint,
    price-per-kwh: uint,
    settled: bool
  }
)

(define-map liquidity-pool
  { pool-id: uint }
  {
    total-funds: uint,
    locked-funds: uint
  }
)

(define-data-var trade-counter uint u0)
(define-data-var pool-counter uint u0)
(define-data-var oracle-address principal 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Deposit liquidity into the pool
(define-public (deposit-liquidity (amount uint))
  (let ((pool-id (var-get pool-counter)))
    (if (is-eq amount u0)
      (err ERR_INSUFFICIENT_FUNDS)
      (begin
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (match (map-get? liquidity-pool { pool-id: pool-id })
          pool
          (map-set liquidity-pool { pool-id: pool-id }
            {
              total-funds: (+ (get total-funds pool) amount),
              locked-funds: (get locked-funds pool)
            })
          (begin
            (map-insert liquidity-pool { pool-id: pool-id }
              { total-funds: amount, locked-funds: u0 })
            (var-set pool-counter (+ pool-id u1))
          )
        )
        (ok true)
      )
    )
  )
)

;; Register as producer
(define-public (register-producer (capacity-kwh uint))
  (let ((producer tx-sender))
    (if (is-eq capacity-kwh u0)
      (err ERR_INVALID_TRADE)
      (begin
        (map-insert producers { producer: producer }
          { capacity-kwh: capacity-kwh, registered: true })
        (ok true)
      )
    )
  )
)

;; Register as consumer
(define-public (register-consumer (demand-kwh uint))
  (let ((consumer tx-sender))
    (if (is-eq demand-kwh u0)
      (err ERR_INVALID_TRADE)
      (begin
        (map-insert consumers { consumer: consumer }
          { demand-kwh: demand-kwh, registered: true })
        (ok true)
      )
    )
  )
)

;; Create a trade (producer initiates)
(define-public (create-trade (consumer principal) (amount-kwh uint) (price-per-kwh uint))
  (let ((producer tx-sender)
        (trade-id (var-get trade-counter))
        (prod (unwrap! (map-get? producers { producer: producer }) (err ERR_NOT_REGISTERED)))
        (cons (unwrap! (map-get? consumers { consumer: consumer }) (err ERR_NOT_REGISTERED))))
    (if (or (is-eq amount-kwh u0) (is-eq price-per-kwh u0) (> amount-kwh (get capacity-kwh prod)))
      (err ERR_INVALID_TRADE)
      (begin
        (map-insert trades { trade-id: trade-id }
          { producer: producer, consumer: consumer, amount-kwh: amount-kwh, price-per-kwh: price-per-kwh, settled: false })
        (var-set trade-counter (+ trade-id u1))
        (ok trade-id)
      )
    )
  )
)

;; Oracle settles trade based on metering data
(define-public (settle-trade (trade-id uint) (actual-kwh uint))
  (let ((trade (unwrap! (map-get? trades { trade-id: trade-id }) (err ERR_NOT_FOUND))))
    (if (is-eq tx-sender (var-get oracle-address))
      (if (and (not (get settled trade)) (<= actual-kwh (get amount-kwh trade)))
        (let ((total-payment (* actual-kwh (get price-per-kwh trade))))
          (begin
            (try! (as-contract (stx-transfer? total-payment tx-sender (get consumer trade))))
            (map-set trades { trade-id: trade-id }
              (merge trade { settled: true }))
            (ok total-payment)
          )
        )
        (err ERR_INVALID_TRADE)
      )
      (err ERR_NOT_AUTHORIZED)
    )
  )
)

;; Set oracle address (owner only)
(define-public (set-oracle-address (new-oracle principal))
  (if (is-eq tx-sender CONTRACT_OWNER)
    (ok (var-set oracle-address new-oracle))
    (err ERR_NOT_AUTHORIZED)
  )
)

;; Withdraw liquidity (owner only)
(define-public (withdraw-liquidity (pool-id uint) (amount uint))
  (let ((pool (unwrap! (map-get? liquidity-pool { pool-id: pool-id }) (err ERR_NOT_FOUND))))
    (if (is-eq tx-sender CONTRACT_OWNER)
      (if (<= amount (- (get total-funds pool) (get locked-funds pool)))
        (begin
          (try! (as-contract (stx-transfer? amount tx-sender CONTRACT_OWNER)))
          (map-set liquidity-pool { pool-id: pool-id }
            { total-funds: (- (get total-funds pool) amount), locked-funds: (get locked-funds pool) })
          (ok true)
        )
        (err ERR_INSUFFICIENT_FUNDS)
      )
      (err ERR_NOT_AUTHORIZED)
    )
  )
)

;; Read-only functions
(define-read-only (get-producer (producer principal))
  (map-get? producers { producer: producer })
)

(define-read-only (get-consumer (consumer principal))
  (map-get? consumers { consumer: consumer })
)

(define-read-only (get-trade (trade-id uint))
  (map-get? trades { trade-id: trade-id })
)

(define-read-only (get-liquidity-pool (pool-id uint))
  (map-get? liquidity-pool { pool-id: pool-id })
)