;; title: enterprise-pattern-cargo-culting-score
;; version: 1.0.0
;; summary: Evaluates design pattern usage appropriateness
;; description: Analyzes whether design patterns are applied meaningfully or just
;;              cargo-culted from blog posts. Calculates utility-to-complexity ratios
;;              and identifies unnecessary pattern applications.

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-PATTERN-NOT-FOUND (err u201))
(define-constant ERR-PATTERN-ALREADY-EXISTS (err u202))
(define-constant ERR-INVALID-SCORE (err u203))
(define-constant ERR-ZERO-COMPLEXITY (err u204))
(define-constant ERR-INVALID-JUSTIFICATION (err u205))
(define-constant ERR-PATTERN-LOCKED (err u206))

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MAX-COMPLEXITY-SCORE u100)
(define-constant MAX-VALUE-SCORE u100)
(define-constant HIGH-CARGO-CULT-THRESHOLD u70)
(define-constant MEDIUM-CARGO-CULT-THRESHOLD u40)
(define-constant EXCELLENT-RATIO-THRESHOLD u30)
(define-constant PRECISION-MULTIPLIER u100)

;; Data variables
(define-data-var total-patterns-registered uint u0)
(define-data-var total-cargo-culted-patterns uint u0)
(define-data-var system-enabled bool true)
(define-data-var pattern-review-required bool false)
(define-data-var total-reviews-performed uint u0)

;; Data structures
;; Main pattern registry with scoring information
(define-map design-patterns
  { pattern-id: (string-ascii 256) }
  {
    owner: principal,
    pattern-name: (string-ascii 256),
    complexity-score: uint,
    actual-value-score: uint,
    cargo-cult-score: uint,
    justification: (string-ascii 512),
    registered-at: uint,
    last-updated: uint,
    review-count: uint,
    is-locked: bool
  }
)

;; Pattern categories for classification
(define-map pattern-categories
  { pattern-id: (string-ascii 256) }
  {
    category: (string-ascii 128),
    subcategory: (string-ascii 128),
    common-misuse: bool
  }
)

;; Review history tracking
(define-map pattern-reviews
  { pattern-id: (string-ascii 256), review-id: uint }
  {
    reviewer: principal,
    previous-score: uint,
    new-score: uint,
    timestamp: uint,
    comment: (string-ascii 256)
  }
)

;; User pattern usage statistics
(define-map user-pattern-stats
  { user: principal }
  {
    patterns-created: uint,
    total-complexity-added: uint,
    total-value-delivered: uint,
    cargo-culted-count: uint,
    average-cargo-score: uint
  }
)

;; Pattern comparison and alternatives
(define-map pattern-alternatives
  { pattern-id: (string-ascii 256) }
  {
    simpler-alternative: (string-ascii 256),
    complexity-reduction: uint,
    suggested-by: principal
  }
)

;; Public functions

;; Register a new design pattern with complexity and value scores
(define-public (register-pattern 
  (pattern-id (string-ascii 256))
  (pattern-name (string-ascii 256))
  (complexity-score uint)
  (actual-value-score uint)
  (justification (string-ascii 512)))
  (let
    (
      (caller tx-sender)
      (current-time stacks-block-height)
      (cargo-score (calculate-cargo-cult-score complexity-score actual-value-score))
    )
    (asserts! (var-get system-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? design-patterns { pattern-id: pattern-id })) ERR-PATTERN-ALREADY-EXISTS)
    (asserts! (<= complexity-score MAX-COMPLEXITY-SCORE) ERR-INVALID-SCORE)
    (asserts! (<= actual-value-score MAX-VALUE-SCORE) ERR-INVALID-SCORE)
    (asserts! (> complexity-score u0) ERR-ZERO-COMPLEXITY)
    (asserts! (> (len justification) u10) ERR-INVALID-JUSTIFICATION)
    
    ;; Store pattern information
    (map-set design-patterns
      { pattern-id: pattern-id }
      {
        owner: caller,
        pattern-name: pattern-name,
        complexity-score: complexity-score,
        actual-value-score: actual-value-score,
        cargo-cult-score: cargo-score,
        justification: justification,
        registered-at: current-time,
        last-updated: current-time,
        review-count: u0,
        is-locked: false
      }
    )
    
    ;; Update statistics
    (var-set total-patterns-registered (+ (var-get total-patterns-registered) u1))
    (if (>= cargo-score HIGH-CARGO-CULT-THRESHOLD)
      (var-set total-cargo-culted-patterns (+ (var-get total-cargo-culted-patterns) u1))
      true
    )
    
    ;; Update user stats
    (update-user-pattern-stats caller complexity-score actual-value-score cargo-score)
    
    (ok cargo-score)
  )
)

;; Update pattern scores with review
(define-public (review-pattern
  (pattern-id (string-ascii 256))
  (new-complexity-score uint)
  (new-value-score uint)
  (review-comment (string-ascii 256)))
  (let
    (
      (pattern-info (unwrap! (map-get? design-patterns { pattern-id: pattern-id }) ERR-PATTERN-NOT-FOUND))
      (old-cargo-score (get cargo-cult-score pattern-info))
      (new-cargo-score (calculate-cargo-cult-score new-complexity-score new-value-score))
      (review-id (get review-count pattern-info))
      (current-time stacks-block-height)
    )
    (asserts! (var-get system-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-locked pattern-info)) ERR-PATTERN-LOCKED)
    (asserts! (<= new-complexity-score MAX-COMPLEXITY-SCORE) ERR-INVALID-SCORE)
    (asserts! (<= new-value-score MAX-VALUE-SCORE) ERR-INVALID-SCORE)
    
    ;; Update pattern
    (map-set design-patterns
      { pattern-id: pattern-id }
      (merge pattern-info {
        complexity-score: new-complexity-score,
        actual-value-score: new-value-score,
        cargo-cult-score: new-cargo-score,
        last-updated: current-time,
        review-count: (+ review-id u1)
      })
    )
    
    ;; Store review history
    (map-set pattern-reviews
      { pattern-id: pattern-id, review-id: review-id }
      {
        reviewer: tx-sender,
        previous-score: old-cargo-score,
        new-score: new-cargo-score,
        timestamp: current-time,
        comment: review-comment
      }
    )
    
    ;; Update system stats
    (var-set total-reviews-performed (+ (var-get total-reviews-performed) u1))
    
    (ok new-cargo-score)
  )
)

;; Suggest a simpler alternative to a pattern
(define-public (suggest-alternative
  (pattern-id (string-ascii 256))
  (alternative-description (string-ascii 256))
  (complexity-reduction uint))
  (let
    (
      (pattern-info (unwrap! (map-get? design-patterns { pattern-id: pattern-id }) ERR-PATTERN-NOT-FOUND))
    )
    (asserts! (var-get system-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (<= complexity-reduction (get complexity-score pattern-info)) ERR-INVALID-SCORE)
    
    (map-set pattern-alternatives
      { pattern-id: pattern-id }
      {
        simpler-alternative: alternative-description,
        complexity-reduction: complexity-reduction,
        suggested-by: tx-sender
      }
    )
    
    (ok true)
  )
)

;; Categorize a pattern
(define-public (categorize-pattern
  (pattern-id (string-ascii 256))
  (category (string-ascii 128))
  (subcategory (string-ascii 128))
  (commonly-misused bool))
  (let
    (
      (pattern-info (unwrap! (map-get? design-patterns { pattern-id: pattern-id }) ERR-PATTERN-NOT-FOUND))
    )
    (asserts! (var-get system-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get owner pattern-info) tx-sender) ERR-NOT-AUTHORIZED)
    
    (map-set pattern-categories
      { pattern-id: pattern-id }
      {
        category: category,
        subcategory: subcategory,
        common-misuse: commonly-misused
      }
    )
    
    (ok true)
  )
)

;; Lock a pattern to prevent further updates
(define-public (lock-pattern (pattern-id (string-ascii 256)))
  (let
    (
      (pattern-info (unwrap! (map-get? design-patterns { pattern-id: pattern-id }) ERR-PATTERN-NOT-FOUND))
    )
    (asserts! (is-eq (get owner pattern-info) tx-sender) ERR-NOT-AUTHORIZED)
    
    (map-set design-patterns
      { pattern-id: pattern-id }
      (merge pattern-info { is-locked: true })
    )
    
    (ok true)
  )
)

;; Admin functions
(define-public (toggle-system)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set system-enabled (not (var-get system-enabled)))
    (ok (var-get system-enabled))
  )
)

(define-public (toggle-review-requirement)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set pattern-review-required (not (var-get pattern-review-required)))
    (ok (var-get pattern-review-required))
  )
)

;; Read-only functions

;; Get pattern information
(define-read-only (get-pattern-info (pattern-id (string-ascii 256)))
  (ok (map-get? design-patterns { pattern-id: pattern-id }))
)

;; Get cargo-cult score for a pattern
(define-read-only (get-cargo-cult-score (pattern-id (string-ascii 256)))
  (match (map-get? design-patterns { pattern-id: pattern-id })
    pattern-info (ok (get cargo-cult-score pattern-info))
    ERR-PATTERN-NOT-FOUND
  )
)

;; Get pattern classification
(define-read-only (get-pattern-classification (pattern-id (string-ascii 256)))
  (match (map-get? design-patterns { pattern-id: pattern-id })
    pattern-info (ok (classify-cargo-culting (get cargo-cult-score pattern-info)))
    ERR-PATTERN-NOT-FOUND
  )
)

;; Get pattern category
(define-read-only (get-pattern-category (pattern-id (string-ascii 256)))
  (ok (map-get? pattern-categories { pattern-id: pattern-id }))
)

;; Get review history
(define-read-only (get-pattern-review (pattern-id (string-ascii 256)) (review-id uint))
  (ok (map-get? pattern-reviews { pattern-id: pattern-id, review-id: review-id }))
)

;; Get suggested alternatives
(define-read-only (get-pattern-alternative (pattern-id (string-ascii 256)))
  (ok (map-get? pattern-alternatives { pattern-id: pattern-id }))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-pattern-stats { user: user }))
)

;; Get system statistics
(define-read-only (get-system-stats)
  (ok {
    total-patterns: (var-get total-patterns-registered),
    cargo-culted-patterns: (var-get total-cargo-culted-patterns),
    total-reviews: (var-get total-reviews-performed),
    system-enabled: (var-get system-enabled),
    review-required: (var-get pattern-review-required)
  })
)

;; Calculate value-to-complexity ratio
(define-read-only (get-value-ratio (pattern-id (string-ascii 256)))
  (match (map-get? design-patterns { pattern-id: pattern-id })
    pattern-info 
      (let
        (
          (complexity (get complexity-score pattern-info))
          (value (get actual-value-score pattern-info))
        )
        (ok (/ (* value PRECISION-MULTIPLIER) complexity))
      )
    ERR-PATTERN-NOT-FOUND
  )
)

;; Check if pattern is over-engineered
(define-read-only (is-over-engineered (pattern-id (string-ascii 256)))
  (match (map-get? design-patterns { pattern-id: pattern-id })
    pattern-info 
      (ok (>= (get cargo-cult-score pattern-info) HIGH-CARGO-CULT-THRESHOLD))
    ERR-PATTERN-NOT-FOUND
  )
)

;; Private functions

;; Calculate cargo-culting score (0-100)
;; Higher score = more cargo-culting = bad
(define-private (calculate-cargo-cult-score (complexity uint) (value uint))
  (let
    (
      (complexity-weighted (* complexity u3))
      (value-weighted (* value u2))
      (max-possible (+ (* MAX-COMPLEXITY-SCORE u3) (* MAX-VALUE-SCORE u2)))
    )
    (if (is-eq value u0)
      u100  ;; Maximum cargo-cult score if no value
      (if (>= value complexity)
        u0    ;; No cargo-culting if value >= complexity
        ;; Calculate based on complexity-to-value ratio
        (/ (* (- complexity-weighted value-weighted) u100) max-possible)
      )
    )
  )
)

;; Classify cargo-culting level
(define-private (classify-cargo-culting (score uint))
  (if (< score EXCELLENT-RATIO-THRESHOLD)
    "well-justified"
    (if (< score MEDIUM-CARGO-CULT-THRESHOLD)
      "acceptable"
      (if (< score HIGH-CARGO-CULT-THRESHOLD)
        "questionable"
        "cargo-culted"
      )
    )
  )
)

;; Update user pattern statistics
(define-private (update-user-pattern-stats (user principal) (complexity uint) (value uint) (cargo-score uint))
  (match (map-get? user-pattern-stats { user: user })
    existing-stats
      (let
        (
          (new-pattern-count (+ (get patterns-created existing-stats) u1))
          (new-total-complexity (+ (get total-complexity-added existing-stats) complexity))
          (new-total-value (+ (get total-value-delivered existing-stats) value))
          (new-cargo-count (if (>= cargo-score HIGH-CARGO-CULT-THRESHOLD)
            (+ (get cargo-culted-count existing-stats) u1)
            (get cargo-culted-count existing-stats)
          ))
          (total-cargo-scores (+ (* (get average-cargo-score existing-stats) (get patterns-created existing-stats)) cargo-score))
          (new-average (/ total-cargo-scores new-pattern-count))
        )
        (map-set user-pattern-stats
          { user: user }
          {
            patterns-created: new-pattern-count,
            total-complexity-added: new-total-complexity,
            total-value-delivered: new-total-value,
            cargo-culted-count: new-cargo-count,
            average-cargo-score: new-average
          }
        )
      )
    ;; Create new stats entry
    (map-set user-pattern-stats
      { user: user }
      {
        patterns-created: u1,
        total-complexity-added: complexity,
        total-value-delivered: value,
        cargo-culted-count: (if (>= cargo-score HIGH-CARGO-CULT-THRESHOLD) u1 u0),
        average-cargo-score: cargo-score
      }
    )
  )
)

