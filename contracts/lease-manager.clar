;; Commercial Lease Administration Smart Contract

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u101))
(define-constant ERR-LEASE-NOT-FOUND (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-PAYMENT-ALREADY-MADE (err u104))

;; Data variables
(define-data-var contract-owner principal tx-sender)

;; Data structures
(define-map leases 
    { lease-id: uint }
    {
        tenant: principal,
        landlord: principal,
        property-address: (string-ascii 200),
        monthly-rent: uint,
        security-deposit: uint,
        lease-start: uint,
        lease-end: uint,
        is-active: bool
    }
)

(define-map payments
    { lease-id: uint, payment-month: uint }
    {
        amount: uint,
        payment-date: uint,
        cam-charges: uint,
        is-paid: bool
    }
)

(define-map lease-options
    { lease-id: uint, option-type: (string-ascii 50) }
    {
        expiration-date: uint,
        terms: (string-ascii 500),
        is-exercised: bool
    }
)

(define-data-var next-lease-id uint u1)

;; Public functions

;; Create new lease
(define-public (create-lease (tenant principal) (landlord principal) (property-address (string-ascii 200)) 
                            (monthly-rent uint) (security-deposit uint) (lease-start uint) (lease-end uint))
    (let ((lease-id (var-get next-lease-id)))
        (begin
            (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
            (asserts! (> monthly-rent u0) ERR-INVALID-AMOUNT)
            (map-set leases 
                { lease-id: lease-id }
                {
                    tenant: tenant,
                    landlord: landlord,
                    property-address: property-address,
                    monthly-rent: monthly-rent,
                    security-deposit: security-deposit,
                    lease-start: lease-start,
                    lease-end: lease-end,
                    is-active: true
                }
            )
            (var-set next-lease-id (+ lease-id u1))
            (ok lease-id)
        )
    )
)

;; Record payment
(define-public (record-payment (lease-id uint) (payment-month uint) (amount uint) (cam-charges uint))
    (let ((lease-data (unwrap! (map-get? leases { lease-id: lease-id }) ERR-LEASE-NOT-FOUND)))
        (begin
            (asserts! (or (is-eq tx-sender (get landlord lease-data)) 
                         (is-eq tx-sender (var-get contract-owner))) ERR-NOT-AUTHORIZED)
            (asserts! (> amount u0) ERR-INVALID-AMOUNT)
            (asserts! (is-none (map-get? payments { lease-id: lease-id, payment-month: payment-month })) ERR-PAYMENT-ALREADY-MADE)
            (map-set payments
                { lease-id: lease-id, payment-month: payment-month }
                {
                    amount: amount,
                    payment-date: stacks-block-height,
                    cam-charges: cam-charges,
                    is-paid: true
                }
            )
            (ok true)
        )
    )
)

;; Add lease option
(define-public (add-lease-option (lease-id uint) (option-type (string-ascii 50)) 
                                (expiration-date uint) (terms (string-ascii 500)))
    (let ((lease-data (unwrap! (map-get? leases { lease-id: lease-id }) ERR-LEASE-NOT-FOUND)))
        (begin
            (asserts! (or (is-eq tx-sender (get landlord lease-data)) 
                         (is-eq tx-sender (var-get contract-owner))) ERR-NOT-AUTHORIZED)
            (map-set lease-options
                { lease-id: lease-id, option-type: option-type }
                {
                    expiration-date: expiration-date,
                    terms: terms,
                    is-exercised: false
                }
            )
            (ok true)
        )
    )
)

;; Exercise lease option
(define-public (exercise-option (lease-id uint) (option-type (string-ascii 50)))
    (let ((lease-data (unwrap! (map-get? leases { lease-id: lease-id }) ERR-LEASE-NOT-FOUND))
          (option-data (unwrap! (map-get? lease-options { lease-id: lease-id, option-type: option-type }) ERR-LEASE-NOT-FOUND)))
        (begin
            (asserts! (is-eq tx-sender (get tenant lease-data)) ERR-NOT-AUTHORIZED)
            (asserts! (<= stacks-block-height (get expiration-date option-data)) ERR-NOT-AUTHORIZED)
            (map-set lease-options
                { lease-id: lease-id, option-type: option-type }
                (merge option-data { is-exercised: true })
            )
            (ok true)
        )
    )
)

;; Terminate lease
(define-public (terminate-lease (lease-id uint))
    (let ((lease-data (unwrap! (map-get? leases { lease-id: lease-id }) ERR-LEASE-NOT-FOUND)))
        (begin
            (asserts! (or (is-eq tx-sender (get landlord lease-data)) 
                         (is-eq tx-sender (var-get contract-owner))) ERR-NOT-AUTHORIZED)
            (map-set leases
                { lease-id: lease-id }
                (merge lease-data { is-active: false })
            )
            (ok true)
        )
    )
)

;; Read-only functions

;; Get lease details
(define-read-only (get-lease (lease-id uint))
    (map-get? leases { lease-id: lease-id })
)

;; Get payment details
(define-read-only (get-payment (lease-id uint) (payment-month uint))
    (map-get? payments { lease-id: lease-id, payment-month: payment-month })
)

;; Get lease option details
(define-read-only (get-lease-option (lease-id uint) (option-type (string-ascii 50)))
    (map-get? lease-options { lease-id: lease-id, option-type: option-type })
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)


;; title: lease-manager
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

