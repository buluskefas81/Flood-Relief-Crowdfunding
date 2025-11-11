;; Flood Relief Crowdfunding Smart Contract

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u1001))
(define-constant ERR-CAMPAIGN-NOT-FOUND (err u1002))
(define-constant ERR-CAMPAIGN-ENDED (err u1003))
(define-constant ERR-INVALID-AMOUNT (err u1004))
(define-constant ERR-INSUFFICIENT-FUNDS (err u1005))
(define-constant ERR-WITHDRAWAL-FAILED (err u1006))
(define-constant ERR-EMERGENCY-ONLY (err u1007))
(define-constant ERR-CAMPAIGN-ACTIVE (err u1008))
(define-constant ERR-GOAL-REACHED (err u1009))
(define-constant ERR-REFUND-FAILED (err u1010))
(define-constant ERR-CAMPAIGN-PAUSED (err u1011))

(define-data-var campaign-counter uint u0)
(define-data-var emergency-mode bool false)
(define-data-var platform-fee-rate uint u250)

(define-map campaigns
    { campaign-id: uint }
    {
        organizer: principal,
        title: (string-ascii 64),
        description: (string-ascii 256),
        target-amount: uint,
        raised-amount: uint,
        end-block: uint,
        is-active: bool,
        is-paused: bool,
        is-emergency: bool,
        beneficiary: principal,
    }
)

(define-map donations
    {
        campaign-id: uint,
        donor: principal,
    }
    {
        amount: uint,
        block-donated: uint,
    }
)

(define-map donor-totals
    { donor: principal }
    {
        total-donated: uint,
        campaigns-supported: uint,
    }
)

(define-map campaign-donors
    { campaign-id: uint }
    {
        donor-list: (list 100 principal),
        donor-count: uint,
    }
)

(define-read-only (get-campaign (campaign-id uint))
    (map-get? campaigns { campaign-id: campaign-id })
)

(define-read-only (get-donation
        (campaign-id uint)
        (donor principal)
    )
    (map-get? donations {
        campaign-id: campaign-id,
        donor: donor,
    })
)

(define-read-only (get-donor-stats (donor principal))
    (map-get? donor-totals { donor: donor })
)

(define-read-only (get-campaign-count)
    (var-get campaign-counter)
)

(define-read-only (get-platform-fee-rate)
    (var-get platform-fee-rate)
)

(define-read-only (is-emergency-mode)
    (var-get emergency-mode)
)

(define-read-only (calculate-platform-fee (amount uint))
    (/ (* amount (var-get platform-fee-rate)) u10000)
)

(define-read-only (is-campaign-ended (campaign-id uint))
    (match (get-campaign campaign-id)
        campaign-data (>= stacks-block-height (get end-block campaign-data))
        false
    )
)

(define-read-only (get-campaign-progress (campaign-id uint))
    (match (get-campaign campaign-id)
        campaign-data (let (
                (target (get target-amount campaign-data))
                (raised (get raised-amount campaign-data))
            )
            {
                target: target,
                raised: raised,
                percentage: (if (> target u0)
                    (/ (* raised u100) target)
                    u0
                ),
                remaining: (if (> target raised)
                    (- target raised)
                    u0
                ),
            }
        )
        {
            target: u0,
            raised: u0,
            percentage: u0,
            remaining: u0,
        }
    )
)

(define-read-only (is-campaign-paused (campaign-id uint))
    (match (get-campaign campaign-id)
        data (get is-paused data)
        false
    )
)

(define-public (create-campaign
        (title (string-ascii 64))
        (description (string-ascii 256))
        (target-amount uint)
        (duration-blocks uint)
        (is-emergency bool)
        (beneficiary principal)
    )
    (let (
            (new-id (+ (var-get campaign-counter) u1))
            (end-block (+ stacks-block-height duration-blocks))
        )
        (asserts! (> target-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> duration-blocks u0) ERR-INVALID-AMOUNT)
        (map-set campaigns { campaign-id: new-id } {
            organizer: tx-sender,
            title: title,
            description: description,
            target-amount: target-amount,
            raised-amount: u0,
            end-block: end-block,
            is-active: true,
            is-paused: false,
            is-emergency: is-emergency,
            beneficiary: beneficiary,
        })
        (map-set campaign-donors { campaign-id: new-id } {
            donor-list: (list),
            donor-count: u0,
        })
        (var-set campaign-counter new-id)
        (ok new-id)
    )
)

(define-public (donate
        (campaign-id uint)
        (amount uint)
    )
    (let (
            (campaign-data (unwrap! (get-campaign campaign-id) ERR-CAMPAIGN-NOT-FOUND))
            (current-donation (default-to {
                amount: u0,
                block-donated: u0,
            }
                (get-donation campaign-id tx-sender)
            ))
            (donor-stats (default-to {
                total-donated: u0,
                campaigns-supported: u0,
            }
                (get-donor-stats tx-sender)
            ))
            (campaign-donor-data (default-to {
                donor-list: (list),
                donor-count: u0,
            }
                (map-get? campaign-donors { campaign-id: campaign-id })
            ))
        )
        (asserts! (get is-active campaign-data) ERR-CAMPAIGN-ENDED)
        (asserts! (not (get is-paused campaign-data)) ERR-CAMPAIGN-PAUSED)
        (asserts! (not (is-campaign-ended campaign-id)) ERR-CAMPAIGN-ENDED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)

        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        (map-set campaigns { campaign-id: campaign-id }
            (merge campaign-data { raised-amount: (+ (get raised-amount campaign-data) amount) })
        )

        (map-set donations {
            campaign-id: campaign-id,
            donor: tx-sender,
        } {
            amount: (+ (get amount current-donation) amount),
            block-donated: stacks-block-height,
        })

        (if (is-eq (get amount current-donation) u0)
            (begin
                (map-set donor-totals { donor: tx-sender } {
                    total-donated: (+ (get total-donated donor-stats) amount),
                    campaigns-supported: (+ (get campaigns-supported donor-stats) u1),
                })
                (map-set campaign-donors { campaign-id: campaign-id } {
                    donor-list: (unwrap!
                        (as-max-len?
                            (append (get donor-list campaign-donor-data)
                                tx-sender
                            )
                            u100
                        )
                        ERR-INVALID-AMOUNT
                    ),
                    donor-count: (+ (get donor-count campaign-donor-data) u1),
                })
            )
            (map-set donor-totals { donor: tx-sender } {
                total-donated: (+ (get total-donated donor-stats) amount),
                campaigns-supported: (get campaigns-supported donor-stats),
            })
        )
        (ok amount)
    )
)

(define-public (withdraw-funds (campaign-id uint))
    (let (
            (campaign-data (unwrap! (get-campaign campaign-id) ERR-CAMPAIGN-NOT-FOUND))
            (raised-amount (get raised-amount campaign-data))
            (platform-fee (calculate-platform-fee raised-amount))
            (withdrawal-amount (- raised-amount platform-fee))
        )
        (asserts!
            (or
                (is-eq tx-sender (get organizer campaign-data))
                (is-eq tx-sender (get beneficiary campaign-data))
            )
            ERR-NOT-AUTHORIZED
        )
        (asserts! (> raised-amount u0) ERR-INSUFFICIENT-FUNDS)
        (asserts!
            (or
                (is-campaign-ended campaign-id)
                (get is-emergency campaign-data)
                (>= raised-amount (get target-amount campaign-data))
            )
            ERR-CAMPAIGN-ACTIVE
        )

        (try! (as-contract (stx-transfer? withdrawal-amount tx-sender
            (get beneficiary campaign-data)
        )))
        (try! (as-contract (stx-transfer? platform-fee tx-sender CONTRACT-OWNER)))

        (map-set campaigns { campaign-id: campaign-id }
            (merge campaign-data {
                is-active: false,
                raised-amount: u0,
            })
        )
        (ok withdrawal-amount)
    )
)

(define-public (emergency-withdraw (campaign-id uint))
    (let (
            (campaign-data (unwrap! (get-campaign campaign-id) ERR-CAMPAIGN-NOT-FOUND))
            (raised-amount (get raised-amount campaign-data))
        )
        (asserts! (var-get emergency-mode) ERR-EMERGENCY-ONLY)
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> raised-amount u0) ERR-INSUFFICIENT-FUNDS)

        (try! (as-contract (stx-transfer? raised-amount tx-sender (get beneficiary campaign-data))))

        (map-set campaigns { campaign-id: campaign-id }
            (merge campaign-data {
                is-active: false,
                raised-amount: u0,
            })
        )
        (ok raised-amount)
    )
)

(define-public (refund-donation (campaign-id uint))
    (let (
            (campaign-data (unwrap! (get-campaign campaign-id) ERR-CAMPAIGN-NOT-FOUND))
            (donation-data (unwrap! (get-donation campaign-id tx-sender) ERR-CAMPAIGN-NOT-FOUND))
            (refund-amount (get amount donation-data))
        )
        (asserts! (is-campaign-ended campaign-id) ERR-CAMPAIGN-ACTIVE)
        (asserts!
            (< (get raised-amount campaign-data)
                (get target-amount campaign-data)
            )
            ERR-GOAL-REACHED
        )
        (asserts! (> refund-amount u0) ERR-INSUFFICIENT-FUNDS)

        (try! (as-contract (stx-transfer? refund-amount tx-sender tx-sender)))

        (map-delete donations {
            campaign-id: campaign-id,
            donor: tx-sender,
        })

        (map-set campaigns { campaign-id: campaign-id }
            (merge campaign-data { raised-amount: (- (get raised-amount campaign-data) refund-amount) })
        )
        (ok refund-amount)
    )
)

(define-public (set-emergency-mode (enabled bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set emergency-mode enabled)
        (ok enabled)
    )
)

(define-public (update-platform-fee (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (<= new-rate u1000) ERR-INVALID-AMOUNT)
        (var-set platform-fee-rate new-rate)
        (ok new-rate)
    )
)

(define-public (close-campaign (campaign-id uint))
    (let ((campaign-data (unwrap! (get-campaign campaign-id) ERR-CAMPAIGN-NOT-FOUND)))
        (asserts! (is-eq tx-sender (get organizer campaign-data))
            ERR-NOT-AUTHORIZED
        )
        (asserts! (get is-active campaign-data) ERR-CAMPAIGN-ENDED)

        (map-set campaigns { campaign-id: campaign-id }
            (merge campaign-data { is-active: false })
        )
        (ok campaign-id)
    )
)

(define-public (pause-campaign (campaign-id uint))
    (let ((campaign-data (unwrap! (get-campaign campaign-id) ERR-CAMPAIGN-NOT-FOUND)))
        (asserts! (is-eq tx-sender (get organizer campaign-data))
            ERR-NOT-AUTHORIZED
        )
        (asserts! (get is-active campaign-data) ERR-CAMPAIGN-ENDED)
        (asserts! (not (is-campaign-ended campaign-id)) ERR-CAMPAIGN-ENDED)
        (map-set campaigns { campaign-id: campaign-id }
            (merge campaign-data { is-paused: true })
        )
        (ok true)
    )
)

(define-public (resume-campaign (campaign-id uint))
    (let ((campaign-data (unwrap! (get-campaign campaign-id) ERR-CAMPAIGN-NOT-FOUND)))
        (asserts! (is-eq tx-sender (get organizer campaign-data))
            ERR-NOT-AUTHORIZED
        )
        (asserts! (get is-active campaign-data) ERR-CAMPAIGN-ENDED)
        (asserts! (not (is-campaign-ended campaign-id)) ERR-CAMPAIGN-ENDED)
        (map-set campaigns { campaign-id: campaign-id }
            (merge campaign-data { is-paused: false })
        )
        (ok true)
    )
)

(define-trait sip010-transfer-3 (
    (transfer
        (uint principal principal)
        (response bool uint)
    )
))

(define-trait sip010-transfer-4 (
    (transfer
        (uint principal principal (optional (buff 34)))
        (response bool uint)
    )
))

(define-data-var ft-admin principal tx-sender)

(define-map ft-total
    { token: principal }
    { amount: uint }
)
(define-map ft-donated
    {
        token: principal,
        donor: principal,
    }
    { amount: uint }
)

(define-read-only (get-ft-admin)
    (var-get ft-admin)
)

(define-public (set-ft-admin (new principal))
    (begin
        (asserts! (is-eq tx-sender (var-get ft-admin)) (err u403))
        (var-set ft-admin new)
        (ok true)
    )
)

(define-read-only (get-ft-total (token principal))
    (match (map-get? ft-total { token: token })
        data (get amount data)
        u0
    )
)

(define-read-only (get-ft-donated
        (token principal)
        (donor principal)
    )
    (match (map-get? ft-donated {
        token: token,
        donor: donor,
    })
        data (get amount data)
        u0
    )
)

(define-private (ft-update
        (token principal)
        (donor principal)
        (amount uint)
    )
    (let (
            (prev-total (match (map-get? ft-total { token: token })
                data (get amount data)
                u0
            ))
            (prev-donor (match (map-get? ft-donated {
                token: token,
                donor: donor,
            })
                data (get amount data)
                u0
            ))
        )
        (begin
            (map-set ft-total { token: token } { amount: (+ prev-total amount) })
            (map-set ft-donated {
                token: token,
                donor: donor,
            } { amount: (+ prev-donor amount) }
            )
            true
        )
    )
)

(define-public (donate-ft-3
        (token <sip010-transfer-3>)
        (amount uint)
    )
    (let ((sender tx-sender))
        (begin
            (asserts! (> amount u0) (err u400))
            (let ((res (as-contract (contract-call? token transfer amount sender tx-sender))))
                (match res
                    okv (begin
                        (ft-update (contract-of token) sender amount)
                        (ok okv)
                    )
                    errv (err errv)
                )
            )
        )
    )
)

(define-public (donate-ft-4
        (token <sip010-transfer-4>)
        (amount uint)
        (memo (optional (buff 34)))
    )
    (let ((sender tx-sender))
        (begin
            (asserts! (> amount u0) (err u400))
            (let ((res (as-contract (contract-call? token transfer amount sender tx-sender memo))))
                (match res
                    okv (begin
                        (ft-update (contract-of token) sender amount)
                        (ok okv)
                    )
                    errv (err errv)
                )
            )
        )
    )
)

(define-public (withdraw-ft-3
        (token <sip010-transfer-3>)
        (to principal)
        (amount uint)
    )
    (begin
        (asserts! (is-eq tx-sender (var-get ft-admin)) (err u403))
        (asserts! (> amount u0) (err u400))
        (let ((res (as-contract (contract-call? token transfer amount tx-sender to))))
            (match res
                okv (ok okv)
                errv (err errv)
            )
        )
    )
)

(define-public (withdraw-ft-4
        (token <sip010-transfer-4>)
        (to principal)
        (amount uint)
        (memo (optional (buff 34)))
    )
    (begin
        (asserts! (is-eq tx-sender (var-get ft-admin)) (err u403))
        (asserts! (> amount u0) (err u400))
        (let ((res (as-contract (contract-call? token transfer amount tx-sender to memo))))
            (match res
                okv (ok okv)
                errv (err errv)
            )
        )
    )
)
