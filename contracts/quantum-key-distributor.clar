;; quantum-key-distributor Smart Contract
;; Manages quantum key generation and distribution using entangled photon pairs

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_INPUT (err u101))
(define-constant ERR_NOT_FOUND (err u102))
(define-constant ERR_ALREADY_EXISTS (err u103))
(define-constant ERR_INSUFFICIENT_BALANCE (err u104))
(define-constant ERR_CONTRACT_PAUSED (err u105))

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var total-operations uint u0)
(define-data-var admin principal tx-sender)

;; Data Maps
(define-map operations 
    uint 
    {
        id: uint,
        creator: principal,
        timestamp: uint,
        status: (string-ascii 20),
        data: (string-utf8 256)
    }
)

(define-map user-permissions 
    principal 
    {
        role: (string-ascii 20),
        active: bool,
        granted-at: uint
    }
)

(define-map operation-metadata
    uint
    {
        metadata: (string-utf8 512),
        hash: (buff 32),
        verified: bool
    }
)

;; Private Functions
(define-private (is-admin (user principal))
    (is-eq user (var-get admin))
)

(define-private (is-authorized (user principal))
    (or 
        (is-admin user)
        (match (map-get? user-permissions user)
            permission (get active permission)
            false
        )
    )
)

(define-private (increment-operations)
    (let ((current (var-get total-operations)))
        (var-set total-operations (+ current u1))
        (ok (+ current u1))
    )
)

(define-private (validate-input (data (string-utf8 256)))
    (and 
        (> (len data) u0)
        (< (len data) u257)
    )
)

(define-private (generate-operation-id)
    (+ (var-get total-operations) u1)
)

;; Read-Only Functions
(define-read-only (get-contract-info)
    (ok {
        admin: (var-get admin),
        paused: (var-get contract-paused),
        total-operations: (var-get total-operations),
        contract-name: "quantum-key-distributor"
    })
)

(define-read-only (get-operation (operation-id uint))
    (match (map-get? operations operation-id)
        operation (ok operation)
        ERR_NOT_FOUND
    )
)

(define-read-only (get-user-permissions (user principal))
    (match (map-get? user-permissions user)
        permissions (ok permissions)
        (ok {role: "none", active: false, granted-at: u0})
    )
)

;; Public Functions
(define-public (initialize (new-admin principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set admin new-admin)
        (var-set contract-paused false)
        (var-set total-operations u0)
        (ok true)
    )
)

(define-public (pause-contract)
    (begin
        (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
        (var-set contract-paused true)
        (ok true)
    )
)

(define-public (unpause-contract)
    (begin
        (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
        (var-set contract-paused false)
        (ok true)
    )
)

(define-public (grant-permission (user principal) (role (string-ascii 20)))
    (begin
        (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (map-set user-permissions user {
            role: role,
            active: true,
            granted-at: block-height
        })
        (ok true)
    )
)

(define-public (create-operation (data (string-utf8 256)))
    (let (
        (operation-id (generate-operation-id))
    )
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
        (asserts! (validate-input data) ERR_INVALID_INPUT)
        
        (map-set operations operation-id {
            id: operation-id,
            creator: tx-sender,
            timestamp: block-height,
            status: "created",
            data: data
        })
        
        (increment-operations)
    )
)

(define-public (execute-operation (operation-id uint) (execution-data (string-utf8 256)))
    (let (
        (operation (unwrap! (map-get? operations operation-id) ERR_NOT_FOUND))
    )
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
        (asserts! (validate-input execution-data) ERR_INVALID_INPUT)
        
        (map-set operations operation-id (merge operation {
            status: "executed",
            data: execution-data
        }))
        
        (ok {
            operation-id: operation-id,
            status: "executed",
            timestamp: block-height
        })
    )
)
