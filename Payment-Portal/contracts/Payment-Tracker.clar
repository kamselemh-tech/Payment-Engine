;; Payroll Smart Contract
;; A comprehensive payroll management system for organizations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-employee-inactive (err u106))
(define-constant err-payment-not-due (err u107))
(define-constant err-invalid-period (err u108))
(define-constant err-invalid-input (err u109))

;; Data Variables
(define-data-var company-name (string-ascii 100) "Default Company")
(define-data-var total-employees uint u0)
(define-data-var total-paid uint u0)
(define-data-var contract-balance uint u0)

;; Data Maps
(define-map employees
    principal
    {
        salary: uint,
        last-payment-date: uint,
        payment-period: uint,
        is-active: bool,
        role: (string-ascii 50),
        start-date: uint,
        total-earned: uint
    }
)

(define-map payment-history
    { employee: principal, payment-id: uint }
    {
        amount: uint,
        payment-date: uint,
        payment-type: (string-ascii 20)
    }
)

(define-map employee-payment-count
    principal
    uint
)

(define-map admins
    principal
    bool
)

(define-map pending-payments
    principal
    uint
)

;; Authorization Functions
(define-private (is-contract-owner)
    (is-eq tx-sender contract-owner)
)

(define-private (is-admin)
    (or 
        (is-contract-owner)
        (default-to false (map-get? admins tx-sender))
    )
)

;; Validation Functions
(define-private (is-valid-principal (address principal))
    (not (is-eq address (as-contract tx-sender)))
)

(define-private (is-valid-employee (employee principal))
    (and
        (is-valid-principal employee)
        (is-some (map-get? employees employee))
    )
)

;; Admin Management
(define-public (add-admin (admin principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (is-valid-principal admin) err-invalid-input)
        (asserts! (not (is-eq admin contract-owner)) err-invalid-input)
        (ok (map-set admins admin true))
    )
)

(define-public (remove-admin (admin principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (not (is-eq admin contract-owner)) err-invalid-input)
        (ok (map-delete admins admin))
    )
)

;; Company Settings
(define-public (set-company-name (name (string-ascii 100)))
    (begin
        (asserts! (is-admin) err-unauthorized)
        (asserts! (> (len name) u0) err-invalid-input)
        (ok (var-set company-name name))
    )
)

;; Employee Management Functions
(define-public (add-employee 
    (employee principal)
    (salary uint)
    (payment-period uint)
    (role (string-ascii 50))
)
    (let
        (
            (existing-employee (map-get? employees employee))
        )
        (asserts! (is-admin) err-unauthorized)
        (asserts! (is-valid-principal employee) err-invalid-input)
        (asserts! (not (is-eq employee contract-owner)) err-invalid-input)
        (asserts! (is-none existing-employee) err-already-exists)
        (asserts! (> salary u0) err-invalid-amount)
        (asserts! (> payment-period u0) err-invalid-period)
        (asserts! (> (len role) u0) err-invalid-input)
        
        (map-set employees employee
            {
                salary: salary,
                last-payment-date: u0,
                payment-period: payment-period,
                is-active: true,
                role: role,
                start-date: stacks-block-height,
                total-earned: u0
            }
        )
        (var-set total-employees (+ (var-get total-employees) u1))
        (ok true)
    )
)

(define-public (remove-employee (employee principal))
    (let
        (
            (employee-data (unwrap! (map-get? employees employee) err-not-found))
        )
        (asserts! (is-admin) err-unauthorized)
        (asserts! (is-valid-principal employee) err-invalid-input)
        
        (map-set employees employee
            (merge employee-data { is-active: false })
        )
        (ok true)
    )
)

(define-public (reactivate-employee (employee principal))
    (let
        (
            (employee-data (unwrap! (map-get? employees employee) err-not-found))
        )
        (asserts! (is-admin) err-unauthorized)
        (asserts! (is-valid-principal employee) err-invalid-input)
        
        (map-set employees employee
            (merge employee-data { is-active: true })
        )
        (ok true)
    )
)

(define-public (update-salary (employee principal) (new-salary uint))
    (let
        (
            (employee-data (unwrap! (map-get? employees employee) err-not-found))
        )
        (asserts! (is-admin) err-unauthorized)
        (asserts! (is-valid-principal employee) err-invalid-input)
        (asserts! (> new-salary u0) err-invalid-amount)
        
        (map-set employees employee
            (merge employee-data { salary: new-salary })
        )
        (ok true)
    )
)

(define-public (update-payment-period (employee principal) (new-period uint))
    (let
        (
            (employee-data (unwrap! (map-get? employees employee) err-not-found))
        )
        (asserts! (is-admin) err-unauthorized)
        (asserts! (is-valid-principal employee) err-invalid-input)
        (asserts! (> new-period u0) err-invalid-period)
        
        (map-set employees employee
            (merge employee-data { payment-period: new-period })
        )
        (ok true)
    )
)

(define-public (update-role (employee principal) (new-role (string-ascii 50)))
    (let
        (
            (employee-data (unwrap! (map-get? employees employee) err-not-found))
        )
        (asserts! (is-admin) err-unauthorized)
        (asserts! (is-valid-principal employee) err-invalid-input)
        (asserts! (> (len new-role) u0) err-invalid-input)
        
        (map-set employees employee
            (merge employee-data { role: new-role })
        )
        (ok true)
    )
)

;; Payment Functions
(define-public (deposit-funds)
    (let
        (
            (amount (stx-get-balance tx-sender))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set contract-balance (+ (var-get contract-balance) amount))
        (ok amount)
    )
)

(define-private (record-payment (employee principal) (amount uint) (payment-type (string-ascii 20)))
    (let
        (
            (payment-count (default-to u0 (map-get? employee-payment-count employee)))
            (new-payment-id (+ payment-count u1))
        )
        ;; Validate employee exists before recording payment
        (asserts! (is-valid-principal employee) false)
        (asserts! (is-some (map-get? employees employee)) false)
        
        (map-set payment-history
            { employee: employee, payment-id: new-payment-id }
            {
                amount: amount,
                payment-date: stacks-block-height,
                payment-type: payment-type
            }
        )
        (map-set employee-payment-count employee new-payment-id)
        (var-set total-paid (+ (var-get total-paid) amount))
        true
    )
)

(define-public (pay-employee (employee principal))
    (let
        (
            (employee-data (unwrap! (map-get? employees employee) err-not-found))
            (salary (get salary employee-data))
            (last-payment (get last-payment-date employee-data))
            (payment-period (get payment-period employee-data))
            (is-active (get is-active employee-data))
            (total-earned (get total-earned employee-data))
        )
        (asserts! (is-admin) err-unauthorized)
        (asserts! (is-valid-principal employee) err-invalid-input)
        (asserts! is-active err-employee-inactive)
        (asserts! (>= (- stacks-block-height last-payment) payment-period) err-payment-not-due)
        (asserts! (>= (var-get contract-balance) salary) err-insufficient-balance)
        
        ;; Transfer payment
        (try! (as-contract (stx-transfer? salary tx-sender employee)))
        
        ;; Update employee data and balances
        (begin
            (map-set employees employee
                (merge employee-data 
                    { 
                        last-payment-date: stacks-block-height,
                        total-earned: (+ total-earned salary)
                    }
                )
            )
            (record-payment employee salary "salary")
            (var-set contract-balance (- (var-get contract-balance) salary))
            (ok salary)
        )
    )
)

(define-public (pay-bonus (employee principal) (bonus-amount uint))
    (let
        (
            (employee-data (unwrap! (map-get? employees employee) err-not-found))
            (is-active (get is-active employee-data))
            (total-earned (get total-earned employee-data))
        )
        (asserts! (is-admin) err-unauthorized)
        (asserts! (is-valid-principal employee) err-invalid-input)
        (asserts! is-active err-employee-inactive)
        (asserts! (> bonus-amount u0) err-invalid-amount)
        (asserts! (>= (var-get contract-balance) bonus-amount) err-insufficient-balance)
        
        ;; Transfer bonus
        (try! (as-contract (stx-transfer? bonus-amount tx-sender employee)))
        
        ;; Update employee data and balances
        (begin
            (map-set employees employee
                (merge employee-data 
                    { 
                        total-earned: (+ total-earned bonus-amount)
                    }
                )
            )
            (record-payment employee bonus-amount "bonus")
            (var-set contract-balance (- (var-get contract-balance) bonus-amount))
            (ok bonus-amount)
        )
    )
)

(define-public (batch-pay-employees (employees-list (list 50 principal)))
    (begin
        (asserts! (is-admin) err-unauthorized)
        (ok (map pay-employee-internal employees-list))
    )
)

(define-private (pay-employee-internal (employee principal))
    ;; Validate employee principal
    (if (not (is-valid-principal employee))
        false
        (match (map-get? employees employee)
            employee-data
            (let
                (
                    (salary (get salary employee-data))
                    (last-payment (get last-payment-date employee-data))
                    (payment-period (get payment-period employee-data))
                    (is-active (get is-active employee-data))
                    (total-earned (get total-earned employee-data))
                )
                (if (and 
                        is-active
                        (>= (- stacks-block-height last-payment) payment-period)
                        (>= (var-get contract-balance) salary)
                    )
                    (begin
                        (unwrap-panic (as-contract (stx-transfer? salary tx-sender employee)))
                        (map-set employees employee
                            (merge employee-data 
                                { 
                                    last-payment-date: stacks-block-height,
                                    total-earned: (+ total-earned salary)
                                }
                            )
                        )
                        (record-payment employee salary "salary")
                        (var-set contract-balance (- (var-get contract-balance) salary))
                        true
                    )
                    false
                )
            )
            false
        )
    )
)

;; Emergency withdrawal (owner only)
(define-public (emergency-withdraw (amount uint))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount (var-get contract-balance)) err-insufficient-balance)
        (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
        (var-set contract-balance (- (var-get contract-balance) amount))
        (ok amount)
    )
)

;; Read-only functions
(define-read-only (get-employee-info (employee principal))
    (ok (map-get? employees employee))
)

(define-read-only (get-payment-history (employee principal) (payment-id uint))
    (ok (map-get? payment-history { employee: employee, payment-id: payment-id }))
)

(define-read-only (get-employee-payment-count (employee principal))
    (ok (default-to u0 (map-get? employee-payment-count employee)))
)

(define-read-only (is-payment-due (employee principal))
    (match (map-get? employees employee)
        employee-data
        (ok (>= 
            (- stacks-block-height (get last-payment-date employee-data)) 
            (get payment-period employee-data)
        ))
        err-not-found
    )
)

(define-read-only (get-contract-balance)
    (ok (var-get contract-balance))
)

(define-read-only (get-total-employees)
    (ok (var-get total-employees))
)

(define-read-only (get-total-paid)
    (ok (var-get total-paid))
)

(define-read-only (get-company-name)
    (ok (var-get company-name))
)

(define-read-only (check-admin (user principal))
    (ok (or
        (is-eq user contract-owner)
        (default-to false (map-get? admins user))
    ))
)

(define-read-only (get-contract-owner)
    (ok contract-owner)
)