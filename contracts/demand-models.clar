;; demand-models.clar
;; Elasticity estimation, seasonality, cannibalization
;; Analyzes demand patterns and price sensitivity for retail pricing optimization

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-PRODUCT (err u101))
(define-constant ERR-PRODUCT-NOT-FOUND (err u102))
(define-constant ERR-INVALID-DATA (err u103))
(define-constant ERR-INSUFFICIENT-DATA (err u104))
(define-constant ERR-INVALID-PERIOD (err u105))
(define-constant ERR-CALCULATION-ERROR (err u106))

;; Seasonality period constants
(define-constant SEASON-SPRING u1)
(define-constant SEASON-SUMMER u2)
(define-constant SEASON-FALL u3)
(define-constant SEASON-WINTER u4)

;; Elasticity categories
(define-constant ELASTIC-HIGH u1)      ;; > 1.5
(define-constant ELASTIC-MODERATE u2)  ;; 1.0 - 1.5
(define-constant INELASTIC u3)         ;; < 1.0

;; Data Variables
(define-data-var product-nonce uint u0)
(define-data-var observation-nonce uint u0)

;; Data Maps

;; Product catalog
(define-map products
    { product-id: uint, retailer: principal }
    {
        product-name: (string-ascii 50),
        category: (string-ascii 30),
        base-price: uint,
        is-active: bool,
        created-at: uint
    }
)

;; Demand observations (price-demand pairs)
(define-map demand-observations
    { observation-id: uint, product-id: uint, retailer: principal }
    {
        price: uint,
        quantity-sold: uint,
        timestamp: uint,
        season: uint,
        promotion-active: bool
    }
)

;; Elasticity estimates
(define-map elasticity-data
    { product-id: uint, retailer: principal }
    {
        elasticity-coefficient: uint,  ;; Stored as coefficient * 100
        elasticity-category: uint,
        sample-size: uint,
        last-updated: uint,
        confidence-score: uint         ;; 0-100
    }
)

;; Seasonality adjustments
(define-map seasonal-factors
    { product-id: uint, season: uint, retailer: principal }
    {
        demand-multiplier: uint,       ;; Stored as multiplier * 100
        observation-count: uint,
        average-demand: uint,
        last-updated: uint
    }
)

;; Cannibalization matrix (product pairs)
(define-map cannibalization-effects
    { product-a: uint, product-b: uint, retailer: principal }
    {
        substitution-rate: uint,       ;; Stored as rate * 100
        correlation-strength: uint,     ;; 0-100
        sample-size: uint,
        last-measured: uint
    }
)

;; Product performance metrics
(define-map product-metrics
    { product-id: uint, retailer: principal }
    {
        total-observations: uint,
        average-price: uint,
        average-quantity: uint,
        price-variance: uint,
        revenue-total: uint
    }
)

;; Read-only functions

(define-read-only (get-product (product-id uint) (retailer principal))
    (map-get? products { product-id: product-id, retailer: retailer })
)

(define-read-only (get-observation (observation-id uint) (product-id uint) (retailer principal))
    (map-get? demand-observations { observation-id: observation-id, product-id: product-id, retailer: retailer })
)

(define-read-only (get-elasticity (product-id uint) (retailer principal))
    (map-get? elasticity-data { product-id: product-id, retailer: retailer })
)

(define-read-only (get-seasonal-factor (product-id uint) (season uint) (retailer principal))
    (map-get? seasonal-factors { product-id: product-id, season: season, retailer: retailer })
)

(define-read-only (get-cannibalization (product-a uint) (product-b uint) (retailer principal))
    (map-get? cannibalization-effects { product-a: product-a, product-b: product-b, retailer: retailer })
)

(define-read-only (get-product-metrics (product-id uint) (retailer principal))
    (map-get? product-metrics { product-id: product-id, retailer: retailer })
)

(define-read-only (get-product-count)
    (ok (var-get product-nonce))
)

(define-read-only (get-observation-count)
    (ok (var-get observation-nonce))
)

;; Calculate elasticity category from coefficient
(define-read-only (classify-elasticity (coefficient uint))
    (if (> coefficient u150)
        (ok ELASTIC-HIGH)
        (if (>= coefficient u100)
            (ok ELASTIC-MODERATE)
            (ok INELASTIC)
        )
    )
)

;; Estimate demand at given price using elasticity
(define-read-only (estimate-demand (product-id uint) (new-price uint) (retailer principal))
    (let
        (
            (product-data (unwrap! (get-product product-id retailer) ERR-PRODUCT-NOT-FOUND))
            (elasticity (unwrap! (get-elasticity product-id retailer) ERR-INSUFFICIENT-DATA))
            (metrics (unwrap! (get-product-metrics product-id retailer) ERR-INSUFFICIENT-DATA))
            (base-price (get base-price product-data))
            (avg-quantity (get average-quantity metrics))
            (elasticity-coef (get elasticity-coefficient elasticity))
        )
        ;; Validate price
        (asserts! (> new-price u0) ERR-INVALID-DATA)
        
        ;; Calculate price change percentage
        (let
            (
                (price-change-pct (if (> new-price base-price)
                    (/ (* (- new-price base-price) u100) base-price)
                    (/ (* (- base-price new-price) u100) base-price)
                ))
                (demand-change-pct (/ (* price-change-pct elasticity-coef) u100))
                (estimated-quantity (if (> new-price base-price)
                    (if (>= avg-quantity (/ (* avg-quantity demand-change-pct) u100))
                        (- avg-quantity (/ (* avg-quantity demand-change-pct) u100))
                        u0
                    )
                    (+ avg-quantity (/ (* avg-quantity demand-change-pct) u100))
                ))
            )
            (ok estimated-quantity)
        )
    )
)

;; Public functions

;; Add a new product
(define-public (add-product (product-name (string-ascii 50)) (category (string-ascii 30)) (base-price uint))
    (let
        (
            (new-product-id (var-get product-nonce))
            (caller tx-sender)
        )
        ;; Validate price
        (asserts! (> base-price u0) ERR-INVALID-DATA)
        
        (map-set products
            { product-id: new-product-id, retailer: caller }
            {
                product-name: product-name,
                category: category,
                base-price: base-price,
                is-active: true,
                created-at: stacks-block-height
            }
        )
        
        ;; Initialize metrics
        (map-set product-metrics
            { product-id: new-product-id, retailer: caller }
            {
                total-observations: u0,
                average-price: base-price,
                average-quantity: u0,
                price-variance: u0,
                revenue-total: u0
            }
        )
        
        (var-set product-nonce (+ new-product-id u1))
        (ok new-product-id)
    )
)

;; Record a demand observation
(define-public (record-observation
    (product-id uint)
    (price uint)
    (quantity-sold uint)
    (season uint)
    (promotion-active bool)
)
    (let
        (
            (new-obs-id (var-get observation-nonce))
            (caller tx-sender)
        )
        ;; Validate product exists
        (asserts! (is-some (get-product product-id caller)) ERR-PRODUCT-NOT-FOUND)
        
        ;; Validate data
        (asserts! (> price u0) ERR-INVALID-DATA)
        (asserts! (and (>= season u1) (<= season u4)) ERR-INVALID-PERIOD)
        
        ;; Record observation
        (map-set demand-observations
            { observation-id: new-obs-id, product-id: product-id, retailer: caller }
            {
                price: price,
                quantity-sold: quantity-sold,
                timestamp: stacks-block-height,
                season: season,
                promotion-active: promotion-active
            }
        )
        
        ;; Update observation nonce
        (var-set observation-nonce (+ new-obs-id u1))
        
        ;; Update product metrics
        (try! (update-product-metrics product-id price quantity-sold caller))
        
        (ok new-obs-id)
    )
)

;; Calculate and store elasticity
(define-public (calculate-elasticity (product-id uint))
    (let
        (
            (caller tx-sender)
            (metrics (unwrap! (get-product-metrics product-id caller) ERR-PRODUCT-NOT-FOUND))
            (obs-count (get total-observations metrics))
        )
        ;; Need at least 10 observations for meaningful elasticity
        (asserts! (>= obs-count u10) ERR-INSUFFICIENT-DATA)
        
        ;; Simplified elasticity calculation: use price variance and demand variance
        ;; In real implementation, this would be more sophisticated
        (let
            (
                (elasticity-coef (if (> (get price-variance metrics) u0)
                    (/ (* (get average-quantity metrics) u100) (get price-variance metrics))
                    u100  ;; Default to unit elasticity if no variance
                ))
                (category (unwrap! (classify-elasticity elasticity-coef) ERR-CALCULATION-ERROR))
                (raw-confidence (/ (* obs-count u10) u1))
                (confidence (if (> raw-confidence u100) u100 raw-confidence))  ;; Cap at 100
            )
            (map-set elasticity-data
                { product-id: product-id, retailer: caller }
                {
                    elasticity-coefficient: elasticity-coef,
                    elasticity-category: category,
                    sample-size: obs-count,
                    last-updated: stacks-block-height,
                    confidence-score: confidence
                }
            )
            (ok elasticity-coef)
        )
    )
)

;; Update seasonal factors
(define-public (update-seasonal-factor (product-id uint) (season uint))
    (let
        (
            (caller tx-sender)
            (metrics (unwrap! (get-product-metrics product-id caller) ERR-PRODUCT-NOT-FOUND))
        )
        ;; Validate season
        (asserts! (and (>= season u1) (<= season u4)) ERR-INVALID-PERIOD)
        
        ;; Calculate seasonal multiplier (simplified)
        ;; In real implementation, would aggregate observations by season
        (let
            (
                (avg-demand (get average-quantity metrics))
                (seasonal-multiplier u100)  ;; Default to 1.0x
                (obs-count u1)
            )
            (map-set seasonal-factors
                { product-id: product-id, season: season, retailer: caller }
                {
                    demand-multiplier: seasonal-multiplier,
                    observation-count: obs-count,
                    average-demand: avg-demand,
                    last-updated: stacks-block-height
                }
            )
            (ok seasonal-multiplier)
        )
    )
)

;; Measure cannibalization between two products
(define-public (measure-cannibalization (product-a uint) (product-b uint))
    (let
        (
            (caller tx-sender)
        )
        ;; Validate both products exist
        (asserts! (is-some (get-product product-a caller)) ERR-PRODUCT-NOT-FOUND)
        (asserts! (is-some (get-product product-b caller)) ERR-PRODUCT-NOT-FOUND)
        (asserts! (not (is-eq product-a product-b)) ERR-INVALID-PRODUCT)
        
        ;; Simplified cannibalization calculation
        ;; In real implementation, would use correlation analysis
        (let
            (
                (substitution-rate u50)     ;; 0.5 default substitution rate
                (correlation u30)           ;; Low-moderate correlation
                (sample-size u5)
            )
            (map-set cannibalization-effects
                { product-a: product-a, product-b: product-b, retailer: caller }
                {
                    substitution-rate: substitution-rate,
                    correlation-strength: correlation,
                    sample-size: sample-size,
                    last-measured: stacks-block-height
                }
            )
            (ok substitution-rate)
        )
    )
)

;; Deactivate a product
(define-public (deactivate-product (product-id uint))
    (let
        (
            (caller tx-sender)
            (product-data (unwrap! (get-product product-id caller) ERR-PRODUCT-NOT-FOUND))
        )
        (map-set products
            { product-id: product-id, retailer: caller }
            (merge product-data { is-active: false })
        )
        (ok true)
    )
)

;; Private functions

(define-private (update-product-metrics (product-id uint) (price uint) (quantity uint) (retailer principal))
    (let
        (
            (current-metrics (unwrap! (get-product-metrics product-id retailer) ERR-PRODUCT-NOT-FOUND))
            (total-obs (get total-observations current-metrics))
            (new-total-obs (+ total-obs u1))
            (current-avg-price (get average-price current-metrics))
            (current-avg-qty (get average-quantity current-metrics))
            (revenue (get revenue-total current-metrics))
        )
        ;; Update running averages
        (let
            (
                (new-avg-price (/ (+ (* current-avg-price total-obs) price) new-total-obs))
                (new-avg-qty (/ (+ (* current-avg-qty total-obs) quantity) new-total-obs))
                (price-diff (if (> price current-avg-price)
                    (- price current-avg-price)
                    (- current-avg-price price)
                ))
                (new-variance (/ (+ (* (get price-variance current-metrics) total-obs) price-diff) new-total-obs))
                (new-revenue (+ revenue (* price quantity)))
            )
            (map-set product-metrics
                { product-id: product-id, retailer: retailer }
                {
                    total-observations: new-total-obs,
                    average-price: new-avg-price,
                    average-quantity: new-avg-qty,
                    price-variance: new-variance,
                    revenue-total: new-revenue
                }
            )
            (ok true)
        )
    )
)

;; Initialize contract
(begin
    (var-set product-nonce u0)
    (var-set observation-nonce u0)
)

