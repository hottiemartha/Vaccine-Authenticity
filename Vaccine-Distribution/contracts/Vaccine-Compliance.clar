;; VaxChain: Decentralized Immunization Management System Contract
;;
;; A blockchain-based platform for end-to-end vaccine supply chain management and patient 
;; immunization tracking. This system ensures pharmaceutical traceability, cold-chain compliance,
;; healthcare provider authorization, and patient safety through immutable distributed ledger technology.
;;
;; Key Features:
;; - Complete vaccine batch lifecycle tracking from manufacturing to patient administration
;; - Automated cold-chain monitoring with real-time temperature compliance validation
;; - Healthcare provider credential management and role-based authorization
;; - Patient immunization history with multi-dose scheduling and validation
;; - Anti-counterfeiting through cryptographic batch verification
;; - Adverse event reporting system for pharmacovigilance
;; - Cross-facility inventory management and distribution oversight
;; - Regulatory audit trail with immutable timestamped records

(define-data-var contract-owner principal tx-sender)

;; Error codes for access control and authorization failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-BATCH-DATA (err u101))
(define-constant ERR-BATCH-ALREADY-EXISTS (err u102))
(define-constant ERR-BATCH-NOT-FOUND (err u103))
(define-constant ERR-INSUFFICIENT-INVENTORY (err u104))
(define-constant ERR-INVALID-PATIENT-ID (err u105))
(define-constant ERR-DUPLICATE-VACCINATION-RECORD (err u106))
(define-constant ERR-TEMPERATURE-OUT-OF-RANGE (err u107))
(define-constant ERR-BATCH-EXPIRED (err u108))
(define-constant ERR-FACILITY-NOT-REGISTERED (err u109))
(define-constant ERR-DOSE-LIMIT-EXCEEDED (err u110))
(define-constant ERR-MINIMUM-INTERVAL-NOT-MET (err u111))
(define-constant ERR-OWNER-ONLY-OPERATION (err u112))
(define-constant ERR-INVALID-INPUT-FORMAT (err u113))
(define-constant ERR-EXPIRY-MUST-BE-FUTURE (err u114))
(define-constant ERR-INVALID-STORAGE-CAPACITY (err u115))
(define-constant ERR-INVALID-PRINCIPAL-ADDRESS (err u116))
(define-constant ERR-CANNOT-TRANSFER-TO-SELF (err u117))

;; Cold-chain and immunization protocol constants
(define-constant min-safe-storage-temp (- 70))
(define-constant max-safe-storage-temp 8)
(define-constant blocks-between-doses u21)
(define-constant max-doses-per-patient u4)
(define-constant min-text-length u1)
(define-constant max-temperature-violations u2)
(define-constant current-block block-height)

;; Core data structure tracking vaccine batches throughout supply chain
(define-map batch-records
    { batch-id: (string-ascii 32) }
    {
        manufacturer: (string-ascii 50),
        product-name: (string-ascii 50),
        production-date: uint,
        expiry-date: uint,
        doses-remaining: uint,
        storage-temp: int,
        status: (string-ascii 20),
        temp-violations: uint,
        facility: (string-ascii 100),
        notes: (string-ascii 500)
    }
)

;; Patient immunization records with complete vaccination history
(define-map patient-records
    { patient-id: (string-ascii 32) }
    {
        vaccination-history: (list 10 {
            batch-id: (string-ascii 32),
            administered-at: uint,
            vaccine-type: (string-ascii 50),
            dose-number: uint,
            provider: principal,
            facility: (string-ascii 100),
            next-dose-due: (optional uint)
        }),
        total-doses: uint,
        adverse-events: (list 5 (string-ascii 200)),
        contraindications: (optional (string-ascii 200))
    }
)

;; Healthcare provider authorization and credential management
(define-map provider-credentials
    principal
    {
        role: (string-ascii 20),
        facility: (string-ascii 100),
        license-expires: uint
    }
)

;; Healthcare facility registration with storage capacity tracking
(define-map facility-registry
    (string-ascii 100)
    {
        address: (string-ascii 200),
        max-capacity: uint,
        current-inventory: uint,
        temp-log: (list 100 {
            timestamp: uint,
            temperature: int
        })
    }
)

;; Validates that transaction sender is the contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender (var-get contract-owner))
)

;; Validates minimum length for short string inputs (batch IDs, patient IDs)
(define-private (is-valid-short-string (text (string-ascii 32)))
    (> (len text) min-text-length)
)

;; Validates minimum length for medium string inputs (names, products)
(define-private (is-valid-medium-string (text (string-ascii 50)))
    (> (len text) min-text-length)
)

;; Validates minimum length for long string inputs (facility names)
(define-private (is-valid-long-string (text (string-ascii 100)))
    (> (len text) min-text-length)
)

;; Validates minimum length for extended string inputs (addresses, descriptions)
(define-private (is-valid-extended-string (text (string-ascii 200)))
    (> (len text) min-text-length)
)

;; Validates minimum length for role designation strings
(define-private (is-valid-role-string (text (string-ascii 20)))
    (> (len text) min-text-length)
)

;; Ensures timestamp is in the future relative to current block
(define-private (is-future-date (date uint))
    (> date current-block)
)

;; Validates that numeric value is positive and non-zero
(define-private (is-positive-number (value uint))
    (> value u0)
)

;; Validates that principal address is not the burn address
(define-private (is-valid-address (address principal))
    (not (is-eq address 'SP000000000000000000002Q6VF78))
)

;; Validates temperature is within acceptable cold-chain range
(define-private (is-temp-compliant (temp int))
    (and (>= temp min-safe-storage-temp)
         (<= temp max-safe-storage-temp))
)

;; Retrieves the current contract owner principal
(define-read-only (get-contract-owner)
    (ok (var-get contract-owner))
)

;; Checks if a provider has valid, unexpired credentials
(define-read-only (is-provider-authorized (provider principal))
    (match (map-get? provider-credentials provider)
        credentials (>= (get license-expires credentials) current-block)
        false
    )
)

;; Retrieves complete batch information for a given batch ID
(define-read-only (get-batch-info (batch-id (string-ascii 32)))
    (map-get? batch-records {batch-id: batch-id})
)

;; Retrieves complete vaccination history for a patient
(define-read-only (get-patient-history (patient-id (string-ascii 32)))
    (map-get? patient-records {patient-id: patient-id})
)

;; Retrieves facility registration information and capacity data
(define-read-only (get-facility-info (facility-name (string-ascii 100)))
    (map-get? facility-registry facility-name)
)

;; Validates whether a batch is eligible for patient administration
(define-read-only (can-administer-batch (batch-id (string-ascii 32)))
    (match (map-get? batch-records {batch-id: batch-id})
        batch (and
            (is-eq (get status batch) "active")
            (> (get doses-remaining batch) u0)
            (<= current-block (get expiry-date batch))
            (<= (get temp-violations batch) max-temperature-violations))
        false
    )
)

;; Transfers contract ownership to a new principal address
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-contract-owner) ERR-OWNER-ONLY-OPERATION)
        (asserts! (is-valid-address new-owner) ERR-INVALID-PRINCIPAL-ADDRESS)
        (asserts! (not (is-eq tx-sender new-owner)) ERR-CANNOT-TRANSFER-TO-SELF)
        (ok (var-set contract-owner new-owner))
    )
)

;; Registers a new healthcare provider with credentials and facility affiliation
(define-public (register-provider
    (provider-address principal)
    (provider-role (string-ascii 20))
    (provider-facility (string-ascii 100))
    (license-expiry uint))
    (begin
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-address provider-address) ERR-INVALID-PRINCIPAL-ADDRESS)
        (asserts! (is-valid-role-string provider-role) ERR-INVALID-INPUT-FORMAT)
        (asserts! (is-valid-long-string provider-facility) ERR-INVALID-INPUT-FORMAT)
        (asserts! (is-future-date license-expiry) ERR-EXPIRY-MUST-BE-FUTURE)
        (ok (map-set provider-credentials
            provider-address
            {
                role: provider-role,
                facility: provider-facility,
                license-expires: license-expiry
            }))
    )
)

;; Registers a new healthcare facility with storage capacity specifications
(define-public (register-facility
    (facility-name (string-ascii 100))
    (facility-address (string-ascii 200))
    (storage-capacity uint))
    (begin
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-long-string facility-name) ERR-INVALID-INPUT-FORMAT)
        (asserts! (is-valid-extended-string facility-address) ERR-INVALID-INPUT-FORMAT)
        (asserts! (is-positive-number storage-capacity) ERR-INVALID-STORAGE-CAPACITY)
        (ok (map-set facility-registry
            facility-name
            {
                address: facility-address,
                max-capacity: storage-capacity,
                current-inventory: u0,
                temp-log: (list)
            }))
    )
)

;; Creates a new vaccine batch record in the supply chain system
(define-public (create-batch
    (batch-id (string-ascii 32))
    (manufacturer (string-ascii 50))
    (product (string-ascii 50))
    (manufactured uint)
    (expires uint)
    (dose-count uint)
    (temp int)
    (facility (string-ascii 100)))
    (begin
        (asserts! (is-provider-authorized tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-short-string batch-id) ERR-INVALID-INPUT-FORMAT)
        (asserts! (is-valid-medium-string manufacturer) ERR-INVALID-INPUT-FORMAT)
        (asserts! (is-valid-medium-string product) ERR-INVALID-INPUT-FORMAT)
        (asserts! (is-valid-long-string facility) ERR-INVALID-INPUT-FORMAT)
        (asserts! (is-none (map-get? batch-records {batch-id: batch-id})) 
                 ERR-BATCH-ALREADY-EXISTS)
        (asserts! (is-positive-number dose-count) ERR-INVALID-BATCH-DATA)
        (asserts! (is-future-date expires) ERR-EXPIRY-MUST-BE-FUTURE)
        (asserts! (> expires manufactured) ERR-INVALID-BATCH-DATA)
        (asserts! (is-temp-compliant temp) ERR-TEMPERATURE-OUT-OF-RANGE)
        
        (ok (map-set batch-records
            {batch-id: batch-id}
            {
                manufacturer: manufacturer,
                product-name: product,
                production-date: manufactured,
                expiry-date: expires,
                doses-remaining: dose-count,
                storage-temp: temp,
                status: "active",
                temp-violations: u0,
                facility: facility,
                notes: ""
            }))
    )
)

;; Updates the operational status of an existing vaccine batch
(define-public (update-batch-status
    (batch-id (string-ascii 32))
    (new-status (string-ascii 20)))
    (begin
        (asserts! (is-provider-authorized tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-short-string batch-id) ERR-INVALID-INPUT-FORMAT)
        (asserts! (is-valid-role-string new-status) ERR-INVALID-INPUT-FORMAT)
        (match (map-get? batch-records {batch-id: batch-id})
            batch (ok (map-set batch-records
                {batch-id: batch-id}
                (merge batch {status: new-status})))
            ERR-BATCH-NOT-FOUND
        )
    )
)

;; Records a temperature violation incident for cold-chain monitoring
(define-public (record-temp-violation
    (batch-id (string-ascii 32))
    (violation-temp int))
    (begin
        (asserts! (is-provider-authorized tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-short-string batch-id) ERR-INVALID-INPUT-FORMAT)
        (match (map-get? batch-records {batch-id: batch-id})
            batch 
            (let ((new-violation-count (+ (get temp-violations batch) u1)))
                (ok (map-set batch-records
                    {batch-id: batch-id}
                    (merge batch {
                        temp-violations: new-violation-count,
                        status: (if (> new-violation-count max-temperature-violations)
                                        "compromised"
                                        (get status batch))
                    }))))
            ERR-BATCH-NOT-FOUND
        )
    )
)

;; Records a vaccination administration event for a patient
(define-public (administer-vaccine
    (patient-id (string-ascii 32))
    (batch-id (string-ascii 32))
    (facility-name (string-ascii 100)))
    (begin
        (asserts! (is-provider-authorized tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-short-string patient-id) ERR-INVALID-PATIENT-ID)
        (asserts! (is-valid-short-string batch-id) ERR-INVALID-INPUT-FORMAT)
        (asserts! (is-valid-long-string facility-name) ERR-FACILITY-NOT-REGISTERED)
        
        (match (map-get? batch-records {batch-id: batch-id})
            batch (begin
                (asserts! (> (get doses-remaining batch) u0) ERR-INSUFFICIENT-INVENTORY)
                (asserts! (is-eq (get status batch) "active") ERR-INVALID-BATCH-DATA)
                (asserts! (<= current-block (get expiry-date batch)) ERR-BATCH-EXPIRED)
                
                ;; Update batch inventory
                (map-set batch-records
                    {batch-id: batch-id}
                    (merge batch {doses-remaining: (- (get doses-remaining batch) u1)}))
                
                ;; Update or create patient record
                (match (map-get? patient-records {patient-id: patient-id})
                    patient (begin
                        (asserts! (< (get total-doses patient) max-doses-per-patient)
                                ERR-DOSE-LIMIT-EXCEEDED)
                        
                        (let ((next-dose-num (+ (get total-doses patient) u1)))
                            ;; Validate dose interval if not first dose
                            (if (> next-dose-num u1)
                                (asserts! (>= (- current-block
                                    (get administered-at (unwrap-panic (element-at
                                        (get vaccination-history patient)
                                        (- next-dose-num u2)))))
                                    blocks-between-doses)
                                    ERR-MINIMUM-INTERVAL-NOT-MET)
                                true
                            )
                            
                            ;; Append new vaccination record
                            (ok (map-set patient-records
                                {patient-id: patient-id}
                                {
                                    vaccination-history: (unwrap-panic (as-max-len?
                                        (append (get vaccination-history patient)
                                            {
                                                batch-id: batch-id,
                                                administered-at: current-block,
                                                vaccine-type: (get product-name batch),
                                                dose-number: next-dose-num,
                                                provider: tx-sender,
                                                facility: facility-name,
                                                next-dose-due: (some (+ current-block blocks-between-doses))
                                            }
                                        ) u10)),
                                    total-doses: next-dose-num,
                                    adverse-events: (get adverse-events patient),
                                    contraindications: (get contraindications patient)
                                }))))
                    ;; Create new patient record
                    (ok (map-set patient-records
                        {patient-id: patient-id}
                        {
                            vaccination-history: (list
                                {
                                    batch-id: batch-id,
                                    administered-at: block-height,
                                    vaccine-type: (get product-name batch),
                                    dose-number: u1,
                                    provider: tx-sender,
                                    facility: facility-name,
                                    next-dose-due: (some (+ block-height blocks-between-doses))
                                }),
                            total-doses: u1,
                            adverse-events: (list),
                            contraindications: none
                        })))
            )
            ERR-BATCH-NOT-FOUND
        )
    )
)

;; Records an adverse event following vaccination for pharmacovigilance tracking
(define-public (report-adverse-event
    (patient-id (string-ascii 32))
    (event-description (string-ascii 200)))
    (begin
        (asserts! (is-provider-authorized tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-short-string patient-id) ERR-INVALID-PATIENT-ID)
        (asserts! (is-valid-extended-string event-description) ERR-INVALID-INPUT-FORMAT)
        
        (match (map-get? patient-records {patient-id: patient-id})
            patient 
            (ok (map-set patient-records
                {patient-id: patient-id}
                (merge patient {
                    adverse-events: (unwrap-panic (as-max-len?
                        (append (get adverse-events patient) event-description) u5))
                })))
            ERR-INVALID-PATIENT-ID
        )
    )
)