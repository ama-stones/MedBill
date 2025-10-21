;; title: MedBill
;; version: 1.0.0
;; summary: Healthcare invoicing protocol with insurance claim integration and patient payment plans
;; description: A HIPAA-compliant smart contract for managing medical bills, insurance claims, and payment plans

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-payment-plan-not-active (err u106))
(define-constant err-insufficient-payment (err u107))
(define-constant err-claim-already-processed (err u108))
(define-constant err-bill-already-paid (err u109))

;; Bill status constants
(define-constant status-pending u1)
(define-constant status-submitted-to-insurance u2)
(define-constant status-partially-paid u3)
(define-constant status-paid u4)
(define-constant status-overdue u5)

;; Insurance claim status constants
(define-constant claim-pending u1)
(define-constant claim-approved u2)
(define-constant claim-denied u3)
(define-constant claim-partially-approved u4)

;; data vars
(define-data-var next-bill-id uint u1)
(define-data-var next-claim-id uint u1)
(define-data-var next-payment-plan-id uint u1)

;; data maps

;; Medical Bill structure
(define-map medical-bills
    { bill-id: uint }
    {
        patient: principal,
        provider: principal,
        amount: uint,
        amount-paid: uint,
        diagnosis-hash: (buff 32),  ;; HIPAA-compliant encrypted diagnosis
        service-date: uint,
        created-at: uint,
        status: uint,
        insurance-claim-id: (optional uint)
    }
)

;; Insurance Claims
(define-map insurance-claims
    { claim-id: uint }
    {
        bill-id: uint,
        insurance-company: principal,
        patient: principal,
        claim-amount: uint,
        approved-amount: uint,
        status: uint,
        submitted-at: uint,
        processed-at: (optional uint),
        notes-hash: (buff 32)  ;; Encrypted claim notes
    }
)

;; Payment Plans
(define-map payment-plans
    { plan-id: uint }
    {
        bill-id: uint,
        patient: principal,
        total-amount: uint,
        amount-paid: uint,
        installment-amount: uint,
        frequency-days: uint,  ;; Payment frequency in days
        start-date: uint,
        end-date: uint,
        is-active: bool,
        created-at: uint
    }
)

;; Authorized providers (healthcare providers who can create bills)
(define-map authorized-providers
    { provider: principal }
    { authorized: bool, name-hash: (buff 32), added-at: uint }
)

;; Authorized insurance companies
(define-map authorized-insurers
    { insurer: principal }
    { authorized: bool, name-hash: (buff 32), added-at: uint }
)

;; Patient access permissions (for HIPAA compliance)
(define-map patient-access-grants
    { patient: principal, accessor: principal }
    { granted: bool, granted-at: uint, expires-at: uint }
)

;; Payment history
(define-map payment-records
    { bill-id: uint, payment-index: uint }
    {
        payer: principal,
        amount: uint,
        payment-date: uint,
        payment-type: (string-ascii 20)  ;; "patient", "insurance", "plan"
    }
)

;; Track payment count per bill
(define-map bill-payment-count
    { bill-id: uint }
    { count: uint }
)

;; public functions

;; Provider Management
(define-public (authorize-provider (provider principal) (name-hash (buff 32)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-providers
            { provider: provider }
            { authorized: true, name-hash: name-hash, added-at: stacks-block-height }
        ))
    )
)

(define-public (revoke-provider (provider principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-providers
            { provider: provider }
            { authorized: false, name-hash: 0x00, added-at: stacks-block-height }
        ))
    )
)

;; Insurance Company Management
(define-public (authorize-insurer (insurer principal) (name-hash (buff 32)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-insurers
            { insurer: insurer }
            { authorized: true, name-hash: name-hash, added-at: stacks-block-height }
        ))
    )
)

(define-public (revoke-insurer (insurer principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-insurers
            { insurer: insurer }
            { authorized: false, name-hash: 0x00, added-at: stacks-block-height }
        ))
    )
)

;; Create Medical Bill
(define-public (create-bill
    (patient principal)
    (amount uint)
    (diagnosis-hash (buff 32))
    (service-date uint))
    (let
        (
            (bill-id (var-get next-bill-id))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (is-authorized-provider tx-sender) err-unauthorized)

        (map-set medical-bills
            { bill-id: bill-id }
            {
                patient: patient,
                provider: tx-sender,
                amount: amount,
                amount-paid: u0,
                diagnosis-hash: diagnosis-hash,
                service-date: service-date,
                created-at: stacks-block-height,
                status: status-pending,
                insurance-claim-id: none
            }
        )

        (var-set next-bill-id (+ bill-id u1))
        (ok bill-id)
    )
)

;; Submit Insurance Claim
(define-public (submit-insurance-claim
    (bill-id uint)
    (insurance-company principal)
    (claim-amount uint)
    (notes-hash (buff 32)))
    (let
        (
            (bill (unwrap! (map-get? medical-bills { bill-id: bill-id }) err-not-found))
            (claim-id (var-get next-claim-id))
        )
        (asserts! (is-eq (get patient bill) tx-sender) err-unauthorized)
        (asserts! (is-authorized-insurer insurance-company) err-unauthorized)
        (asserts! (> claim-amount u0) err-invalid-amount)
        (asserts! (<= claim-amount (get amount bill)) err-invalid-amount)

        ;; Create insurance claim
        (map-set insurance-claims
            { claim-id: claim-id }
            {
                bill-id: bill-id,
                insurance-company: insurance-company,
                patient: tx-sender,
                claim-amount: claim-amount,
                approved-amount: u0,
                status: claim-pending,
                submitted-at: stacks-block-height,
                processed-at: none,
                notes-hash: notes-hash
            }
        )

        ;; Update bill status and link to claim
        (map-set medical-bills
            { bill-id: bill-id }
            (merge bill {
                status: status-submitted-to-insurance,
                insurance-claim-id: (some claim-id)
            })
        )

        (var-set next-claim-id (+ claim-id u1))
        (ok claim-id)
    )
)

;; Process Insurance Claim (by insurance company)
(define-public (process-claim
    (claim-id uint)
    (approved-amount uint)
    (claim-status uint))
    (let
        (
            (claim (unwrap! (map-get? insurance-claims { claim-id: claim-id }) err-not-found))
            (bill-id (get bill-id claim))
            (bill (unwrap! (map-get? medical-bills { bill-id: bill-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get insurance-company claim)) err-unauthorized)
        (asserts! (is-eq (get status claim) claim-pending) err-claim-already-processed)
        (asserts! (<= approved-amount (get claim-amount claim)) err-invalid-amount)

        ;; Update claim
        (map-set insurance-claims
            { claim-id: claim-id }
            (merge claim {
                approved-amount: approved-amount,
                status: claim-status,
                processed-at: (some stacks-block-height)
            })
        )

        ;; If approved, update bill payment
        (if (> approved-amount u0)
            (begin
                (try! (record-payment bill-id tx-sender approved-amount "insurance"))
                (ok true)
            )
            (ok true)
        )
    )
)

;; Make Direct Payment (by patient)
(define-public (make-payment (bill-id uint) (amount uint))
    (let
        (
            (bill (unwrap! (map-get? medical-bills { bill-id: bill-id }) err-not-found))
            (remaining (- (get amount bill) (get amount-paid bill)))
        )
        (asserts! (is-eq tx-sender (get patient bill)) err-unauthorized)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount remaining) err-invalid-amount)

        (try! (record-payment bill-id tx-sender amount "patient"))
        (ok true)
    )
)

;; Create Payment Plan
(define-public (create-payment-plan
    (bill-id uint)
    (installment-amount uint)
    (frequency-days uint)
    (duration-days uint))
    (let
        (
            (bill (unwrap! (map-get? medical-bills { bill-id: bill-id }) err-not-found))
            (plan-id (var-get next-payment-plan-id))
            (remaining (- (get amount bill) (get amount-paid bill)))
        )
        (asserts! (is-eq tx-sender (get patient bill)) err-unauthorized)
        (asserts! (> installment-amount u0) err-invalid-amount)
        (asserts! (> remaining u0) err-invalid-amount)

        (map-set payment-plans
            { plan-id: plan-id }
            {
                bill-id: bill-id,
                patient: tx-sender,
                total-amount: remaining,
                amount-paid: u0,
                installment-amount: installment-amount,
                frequency-days: frequency-days,
                start-date: stacks-block-height,
                end-date: (+ stacks-block-height duration-days),
                is-active: true,
                created-at: stacks-block-height
            }
        )

        (var-set next-payment-plan-id (+ plan-id u1))
        (ok plan-id)
    )
)

;; Make Payment Plan Installment
(define-public (pay-installment (plan-id uint))
    (let
        (
            (plan (unwrap! (map-get? payment-plans { plan-id: plan-id }) err-not-found))
            (bill-id (get bill-id plan))
        )
        (asserts! (is-eq tx-sender (get patient plan)) err-unauthorized)
        (asserts! (get is-active plan) err-payment-plan-not-active)

        ;; Update payment plan
        (map-set payment-plans
            { plan-id: plan-id }
            (merge plan {
                amount-paid: (+ (get amount-paid plan) (get installment-amount plan))
            })
        )

        ;; Record payment on bill
        (try! (record-payment bill-id tx-sender (get installment-amount plan) "plan"))

        ;; Check if plan is completed
        (if (>= (+ (get amount-paid plan) (get installment-amount plan)) (get total-amount plan))
            (map-set payment-plans
                { plan-id: plan-id }
                (merge plan { is-active: false })
            )
            true
        )

        (ok true)
    )
)

;; Grant Access (HIPAA Compliance - patient grants access to third party)
(define-public (grant-access (accessor principal) (expires-at uint))
    (ok (map-set patient-access-grants
        { patient: tx-sender, accessor: accessor }
        { granted: true, granted-at: stacks-block-height, expires-at: expires-at }
    ))
)

;; Revoke Access
(define-public (revoke-access (accessor principal))
    (ok (map-set patient-access-grants
        { patient: tx-sender, accessor: accessor }
        { granted: false, granted-at: stacks-block-height, expires-at: u0 }
    ))
)

;; read only functions

(define-read-only (get-bill (bill-id uint))
    (ok (map-get? medical-bills { bill-id: bill-id }))
)

(define-read-only (get-claim (claim-id uint))
    (ok (map-get? insurance-claims { claim-id: claim-id }))
)

(define-read-only (get-payment-plan (plan-id uint))
    (ok (map-get? payment-plans { plan-id: plan-id }))
)

(define-read-only (is-authorized-provider (provider principal))
    (default-to false
        (get authorized (map-get? authorized-providers { provider: provider }))
    )
)

(define-read-only (is-authorized-insurer (insurer principal))
    (default-to false
        (get authorized (map-get? authorized-insurers { insurer: insurer }))
    )
)

(define-read-only (has-access (patient principal) (accessor principal))
    (let
        (
            (access-grant (map-get? patient-access-grants { patient: patient, accessor: accessor }))
        )
        (match access-grant
            grant (and
                    (get granted grant)
                    (< stacks-block-height (get expires-at grant))
                  )
            false
        )
    )
)

(define-read-only (get-bill-balance (bill-id uint))
    (match (map-get? medical-bills { bill-id: bill-id })
        bill (ok (- (get amount bill) (get amount-paid bill)))
        err-not-found
    )
)

(define-read-only (get-payment-record (bill-id uint) (payment-index uint))
    (ok (map-get? payment-records { bill-id: bill-id, payment-index: payment-index }))
)

(define-read-only (get-payment-count (bill-id uint))
    (ok (default-to u0
        (get count (map-get? bill-payment-count { bill-id: bill-id }))
    ))
)

;; private functions

(define-private (record-payment (bill-id uint) (payer principal) (amount uint) (payment-type (string-ascii 20)))
    (let
        (
            (bill (unwrap! (map-get? medical-bills { bill-id: bill-id }) err-not-found))
            (new-amount-paid (+ (get amount-paid bill) amount))
            (payment-index (default-to u0 (get count (map-get? bill-payment-count { bill-id: bill-id }))))
        )
        (asserts! (<= new-amount-paid (get amount bill)) err-invalid-amount)

        ;; Record payment
        (map-set payment-records
            { bill-id: bill-id, payment-index: payment-index }
            {
                payer: payer,
                amount: amount,
                payment-date: stacks-block-height,
                payment-type: payment-type
            }
        )

        ;; Update payment count
        (map-set bill-payment-count
            { bill-id: bill-id }
            { count: (+ payment-index u1) }
        )

        ;; Update bill
        (map-set medical-bills
            { bill-id: bill-id }
            (merge bill {
                amount-paid: new-amount-paid,
                status: (if (is-eq new-amount-paid (get amount bill))
                            status-paid
                            status-partially-paid
                        )
            })
        )

        (ok true)
    )
)
