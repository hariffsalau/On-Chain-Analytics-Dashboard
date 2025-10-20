;; On-Chain Analytics Dashboard Contract
;; Tracks and analyzes blockchain metrics with comprehensive data management

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-params (err u101))
(define-constant err-not-found (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-principal (err u105))

;; Data Variables
(define-data-var total-transactions uint u0)
(define-data-var total-volume uint u0)
(define-data-var unique-users uint u0)
(define-data-var dashboard-active bool true)
(define-data-var analytics-fee uint u1000000)

;; Data Maps
(define-map user-metrics 
    principal 
    {
        tx-count: uint,
        total-volume: uint,
        first-tx-block: uint,
        last-tx-block: uint,
        avg-tx-size: uint,
        registered: bool
    }
)

(define-map daily-metrics 
    uint
    {
        tx-count: uint,
        volume: uint,
        unique-users: uint,
        avg-gas: uint
    }
)

(define-map transaction-logs 
    uint
    {
        sender: principal,
        amount: uint,
        block-height: uint,
        timestamp: uint,
        tx-type: (string-ascii 20)
    }
)

(define-map user-rankings 
    principal 
    {
        rank: uint,
        score: uint,
        badges: (list 10 (string-ascii 20))
    }
)

(define-map authorized-analysts principal bool)

;; Private validation functions
(define-private (is-valid-principal (user principal))
    (not (is-eq user contract-owner))
)

(define-private (is-valid-string (str (string-ascii 20)))
    (> (len str) u0)
)

;; Read-Only Functions
(define-read-only (get-user-metrics (user principal))
    (ok (default-to 
        {tx-count: u0, total-volume: u0, first-tx-block: u0, 
         last-tx-block: u0, avg-tx-size: u0, registered: false}
        (map-get? user-metrics user)))
)

(define-read-only (get-daily-metrics (day uint))
    (ok (default-to 
        {tx-count: u0, volume: u0, unique-users: u0, avg-gas: u0}
        (map-get? daily-metrics day)))
)

(define-read-only (get-transaction-log (tx-id uint))
    (ok (map-get? transaction-logs tx-id))
)

(define-read-only (get-user-ranking (user principal))
    (ok (map-get? user-rankings user))
)

(define-read-only (get-global-stats)
    (ok {
        total-tx: (var-get total-transactions),
        total-vol: (var-get total-volume),
        unique-users: (var-get unique-users),
        is-active: (var-get dashboard-active),
        fee: (var-get analytics-fee)
    })
)

(define-read-only (is-analyst (user principal))
    (ok (default-to false (map-get? authorized-analysts user)))
)

(define-read-only (calculate-user-score (user principal))
    (let (
        (metrics (unwrap! (map-get? user-metrics user) (ok u0)))
        (tx-count (get tx-count metrics))
        (volume (get total-volume metrics))
    )
    (ok (+ (* tx-count u10) (/ volume u1000000))))
)

;; Public Functions
(define-public (register-user)
    (let (
        (existing (map-get? user-metrics tx-sender))
    )
    (asserts! (var-get dashboard-active) err-unauthorized)
    (asserts! (is-none existing) err-already-exists)
    (map-set user-metrics tx-sender {
        tx-count: u0,
        total-volume: u0,
        first-tx-block: block-height,
        last-tx-block: block-height,
        avg-tx-size: u0,
        registered: true
    })
    (var-set unique-users (+ (var-get unique-users) u1))
    (ok true))
)

(define-public (record-transaction (amount uint) (tx-type (string-ascii 20)))
    (let (
        (tx-id (var-get total-transactions))
        (current-day (/ block-height u144))
        (user-data (default-to 
            {tx-count: u0, total-volume: u0, first-tx-block: block-height,
             last-tx-block: block-height, avg-tx-size: u0, registered: false}
            (map-get? user-metrics tx-sender)))
        (day-data (default-to 
            {tx-count: u0, volume: u0, unique-users: u0, avg-gas: u0}
            (map-get? daily-metrics current-day)))
        (validated-type tx-type)
    )
    (asserts! (var-get dashboard-active) err-unauthorized)
    (asserts! (> amount u0) err-invalid-params)
    (asserts! (is-valid-string validated-type) err-invalid-params)
    
    (map-set transaction-logs tx-id {
        sender: tx-sender,
        amount: amount,
        block-height: block-height,
        timestamp: block-height,
        tx-type: validated-type
    })
    
    (let (
        (new-tx-count (+ (get tx-count user-data) u1))
        (new-volume (+ (get total-volume user-data) amount))
    )
    (map-set user-metrics tx-sender {
        tx-count: new-tx-count,
        total-volume: new-volume,
        first-tx-block: (get first-tx-block user-data),
        last-tx-block: block-height,
        avg-tx-size: (/ new-volume new-tx-count),
        registered: true
    }))
    
    (map-set daily-metrics current-day {
        tx-count: (+ (get tx-count day-data) u1),
        volume: (+ (get volume day-data) amount),
        unique-users: (get unique-users day-data),
        avg-gas: (/ (+ (get volume day-data) amount) (+ (get tx-count day-data) u1))
    })
    
    (var-set total-transactions (+ tx-id u1))
    (var-set total-volume (+ (var-get total-volume) amount))
    
    (ok tx-id))
)

(define-public (update-user-ranking (user principal) (new-rank uint))
    (let (
        (validated-user user)
        (score (unwrap! (calculate-user-score validated-user) err-not-found))
        (current-ranking (map-get? user-rankings validated-user))
    )
    (asserts! (or (is-eq tx-sender contract-owner) 
                  (default-to false (map-get? authorized-analysts tx-sender))) 
              err-owner-only)
    (asserts! (> new-rank u0) err-invalid-params)
    (asserts! (not (is-eq validated-user contract-owner)) err-invalid-principal)
    
    (map-set user-rankings validated-user {
        rank: new-rank,
        score: score,
        badges: (match current-ranking
            ranking (get badges ranking)
            (list))
    })
    (ok true))
)

(define-public (add-badge (user principal) (badge (string-ascii 20)))
    (let (
        (validated-user user)
        (validated-badge badge)
        (current (map-get? user-rankings validated-user))
    )
    (asserts! (or (is-eq tx-sender contract-owner) 
                  (default-to false (map-get? authorized-analysts tx-sender))) 
              err-owner-only)
    (asserts! (is-valid-string validated-badge) err-invalid-params)
    (asserts! (not (is-eq validated-user contract-owner)) err-invalid-principal)
    
    (match current
        ranking (map-set user-rankings validated-user {
            rank: (get rank ranking),
            score: (get score ranking),
            badges: (unwrap! (as-max-len? (append (get badges ranking) validated-badge) u10) 
                    err-invalid-params)
        })
        (map-set user-rankings validated-user {
            rank: u0,
            score: u0,
            badges: (list validated-badge)
        }))
    (ok true))
)

(define-public (authorize-analyst (analyst principal))
    (let (
        (validated-analyst analyst)
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-eq validated-analyst contract-owner)) err-invalid-principal)
    (map-set authorized-analysts validated-analyst true)
    (ok true))
)

(define-public (revoke-analyst (analyst principal))
    (let (
        (validated-analyst analyst)
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-eq validated-analyst contract-owner)) err-invalid-principal)
    (map-delete authorized-analysts validated-analyst)
    (ok true))
)

(define-public (toggle-dashboard)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set dashboard-active (not (var-get dashboard-active)))
        (ok (var-get dashboard-active)))
)

(define-public (set-analytics-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-fee u0) err-invalid-params)
        (var-set analytics-fee new-fee)
        (ok true))
)

(define-public (bulk-update-metrics (day uint) (tx-count uint) (volume uint) (users uint))
    (let (
        (validated-day day)
        (validated-users users)
    )
    (asserts! (or (is-eq tx-sender contract-owner) 
                 (default-to false (map-get? authorized-analysts tx-sender))) 
              err-owner-only)
    (asserts! (and (> tx-count u0) (> volume u0)) err-invalid-params)
    (asserts! (>= validated-users u0) err-invalid-params)
    
    (map-set daily-metrics validated-day {
        tx-count: tx-count,
        volume: volume,
        unique-users: validated-users,
        avg-gas: (/ volume tx-count)
    })
    (ok true))
)

(begin
    (map-set authorized-analysts contract-owner true)
)