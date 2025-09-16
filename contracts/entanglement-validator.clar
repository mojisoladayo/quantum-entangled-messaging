;; entanglement-validator Smart Contract
;; Verifies quantum entanglement states between communication endpoints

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
(define-data-var total-validations uint u0)
(define-data-var admin principal tx-sender)

;; Data Maps
(define-map validations 
    uint 
    {
        id: uint,
        validator: principal,
        timestamp: uint,
        status: (string-ascii 20),
        entanglement-data: (string-utf8 256)
    }
)

(define-map validator-permissions 
    principal 
    {
        role: (string-ascii 20),
        active: bool,
        granted-at: uint
    }
)

;; Private Functions
(define-private (is-admin (user principal))
    (is-eq user (var-get admin))
)

(define-private (is-authorized (user principal))
    (or 
        (is-admin user)
        (match (map-get? validator-permissions user)
            permission (get active permission)
            false
        )
    )
)

(define-private (increment-validations)
    (let ((current (var-get total-validations)))
        (var-set total-validations (+ current u1))
        (ok (+ current u1))
    )
)

(define-private (validate-entanglement-data (data (string-utf8 256)))
    (and 
        (> (len data) u0)
        (< (len data) u257)
    )
)

(define-private (generate-validation-id)
    (+ (var-get total-validations) u1)
)

;; Read-Only Functions
(define-read-only (get-contract-info)
    (ok {
        admin: (var-get admin),
        paused: (var-get contract-paused),
        total-validations: (var-get total-validations),
        contract-name: "entanglement-validator"
    })
)

(define-read-only (get-validation (validation-id uint))
    (match (map-get? validations validation-id)
        validation (ok validation)
        ERR_NOT_FOUND
    )
)

;; Public Functions
(define-public (initialize (new-admin principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set admin new-admin)
        (var-set contract-paused false)
        (var-set total-validations u0)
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

(define-public (grant-validator-permission (user principal) (role (string-ascii 20)))
    (begin
        (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (map-set validator-permissions user {
            role: role,
            active: true,
            granted-at: block-height
        })
        (ok true)
    )
)

(define-public (validate-entanglement (entanglement-data (string-utf8 256)))
    (let (
        (validation-id (generate-validation-id))
    )
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
        (asserts! (validate-entanglement-data entanglement-data) ERR_INVALID_INPUT)
        
        (map-set validations validation-id {
            id: validation-id,
            validator: tx-sender,
            timestamp: block-height,
            status: "validated",
            entanglement-data: entanglement-data
        })
        
        (increment-validations)
    )
)

(define-public (verify-quantum-state (validation-id uint) (verification-data (string-utf8 256)))
    (let (
        (validation (unwrap! (map-get? validations validation-id) ERR_NOT_FOUND))
    )
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
        (asserts! (validate-entanglement-data verification-data) ERR_INVALID_INPUT)
        
        (map-set validations validation-id (merge validation {
            status: "verified",
            entanglement-data: verification-data
        }))
        
        (ok {
            validation-id: validation-id,
            status: "verified",
            timestamp: block-height
        })
    )
)
