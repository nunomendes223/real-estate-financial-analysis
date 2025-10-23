;; Real Estate Investment Analysis Platform
;; Manages investment models with cash flow projections, return calculations, and scenario planning

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ANALYSIS-NOT-FOUND (err u101))
(define-constant ERR-SCENARIO-NOT-FOUND (err u102))
(define-constant ERR-INVALID-STATUS (err u103))

;; Data variables
(define-data-var analysis-counter uint u0)

;; Data maps
(define-map analyses
    uint
    {
        property-id: (string-ascii 100),
        analyst: principal,
        investor: principal,
        purchase-price: uint,
        cap-rate: uint,
        cash-flow-yearly: uint,
        irr: uint,
        status: (string-ascii 20),
        created-date: uint,
        scenario-count: uint
    }
)

(define-map scenarios
    {analysis-id: uint, scenario-id: uint}
    {
        scenario-name: (string-ascii 50),
        adjusted-cap-rate: uint,
        adjusted-cash-flow: uint,
        adjusted-irr: uint,
        sensitivity-factor: (string-ascii 50),
        notes: (string-ascii 200)
    }
)

(define-map analysis-scenario-counter uint uint)

;; Public functions
(define-public (create-analysis (property-id (string-ascii 100)) (analyst principal) (investor principal) (purchase-price uint) (cap-rate uint) (cash-flow-yearly uint) (irr uint))
    (let
        (
            (analysis-id (+ (var-get analysis-counter) u1))
        )
        (map-set analyses analysis-id {
            property-id: property-id,
            analyst: analyst,
            investor: investor,
            purchase-price: purchase-price,
            cap-rate: cap-rate,
            cash-flow-yearly: cash-flow-yearly,
            irr: irr,
            status: "draft",
            created-date: stacks-block-height,
            scenario-count: u0
        })
        (var-set analysis-counter analysis-id)
        (map-set analysis-scenario-counter analysis-id u0)
        (ok analysis-id)
    )
)

(define-public (add-scenario (analysis-id uint) (scenario-name (string-ascii 50)) (adjusted-cap-rate uint) (adjusted-cash-flow uint) (adjusted-irr uint) (sensitivity-factor (string-ascii 50)) (notes (string-ascii 200)))
    (let
        (
            (analysis (unwrap! (map-get? analyses analysis-id) ERR-ANALYSIS-NOT-FOUND))
            (scenario-counter (default-to u0 (map-get? analysis-scenario-counter analysis-id)))
            (new-scenario-id (+ scenario-counter u1))
        )
        (asserts! (is-eq tx-sender (get analyst analysis)) ERR-NOT-AUTHORIZED)
        
        (map-set scenarios {analysis-id: analysis-id, scenario-id: new-scenario-id} {
            scenario-name: scenario-name,
            adjusted-cap-rate: adjusted-cap-rate,
            adjusted-cash-flow: adjusted-cash-flow,
            adjusted-irr: adjusted-irr,
            sensitivity-factor: sensitivity-factor,
            notes: notes
        })
        
        (map-set analysis-scenario-counter analysis-id new-scenario-id)
        (map-set analyses analysis-id (merge analysis {scenario-count: new-scenario-id}))
        (ok new-scenario-id)
    )
)

(define-public (update-analysis (analysis-id uint) (cap-rate uint) (cash-flow-yearly uint) (irr uint))
    (let
        (
            (analysis (unwrap! (map-get? analyses analysis-id) ERR-ANALYSIS-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get analyst analysis)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status analysis) "draft") ERR-INVALID-STATUS)
        
        (map-set analyses analysis-id (merge analysis {
            cap-rate: cap-rate,
            cash-flow-yearly: cash-flow-yearly,
            irr: irr
        }))
        (ok true)
    )
)

(define-public (finalize-analysis (analysis-id uint))
    (let
        (
            (analysis (unwrap! (map-get? analyses analysis-id) ERR-ANALYSIS-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get analyst analysis)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status analysis) "draft") ERR-INVALID-STATUS)
        
        (map-set analyses analysis-id (merge analysis {status: "finalized"}))
        (ok true)
    )
)

(define-public (approve-analysis (analysis-id uint))
    (let
        (
            (analysis (unwrap! (map-get? analyses analysis-id) ERR-ANALYSIS-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get investor analysis)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status analysis) "finalized") ERR-INVALID-STATUS)
        
        (map-set analyses analysis-id (merge analysis {status: "approved"}))
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-analysis (analysis-id uint))
    (map-get? analyses analysis-id)
)

(define-read-only (get-scenario (analysis-id uint) (scenario-id uint))
    (map-get? scenarios {analysis-id: analysis-id, scenario-id: scenario-id})
)

(define-read-only (get-analysis-count)
    (var-get analysis-counter)
)

