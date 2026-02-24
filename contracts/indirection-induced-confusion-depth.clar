;; title: indirection-induced-confusion-depth
;; version: 1.0.0
;; summary: Measures code path complexity through abstraction layers
;; description: Tracks and analyzes the number of files/layers developers must traverse
;;              to understand a single operation, calculating confusion metrics based on
;;              indirection depth and navigation overhead.

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PATH-NOT-FOUND (err u101))
(define-constant ERR-PATH-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-DEPTH (err u103))
(define-constant ERR-INVALID-LAYER-COUNT (err u104))
(define-constant ERR-LAYER-LIST-TOO-LONG (err u105))
(define-constant ERR-INVALID-OPERATION (err u106))

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MAX-LAYERS u50)
(define-constant CONFUSION-THRESHOLD u7)
(define-constant ACCEPTABLE-DEPTH u6)
(define-constant EXCELLENT-DEPTH u3)
(define-constant MAX-STRING-LENGTH u256)

;; Data variables
(define-data-var total-paths-registered uint u0)
(define-data-var total-confusion-events uint u0)
(define-data-var highest-depth-recorded uint u0)
(define-data-var system-enabled bool true)

;; Data structures
;; Stores code path information with layer traversal details
(define-map code-paths
  { path-id: (string-ascii 256) }
  {
    owner: principal,
    layer-count: uint,
    first-layer: (string-ascii 256),
    last-layer: (string-ascii 256),
    registered-at: uint,
    access-count: uint,
    confusion-score: uint
  }
)

;; Stores individual layers for each code path
(define-map path-layers
  { path-id: (string-ascii 256), layer-index: uint }
  { layer-name: (string-ascii 256) }
)

;; Tracks historical depth analysis
(define-map depth-history
  { path-id: (string-ascii 256), timestamp: uint }
  {
    depth: uint,
    analyzer: principal,
    classification: (string-ascii 64)
  }
)

;; Stores aggregate statistics per user
(define-map user-stats
  { user: principal }
  {
    paths-created: uint,
    total-layers-added: uint,
    average-depth: uint,
    high-confusion-paths: uint
  }
)

;; Public functions

;; Register a new code path with its layers
(define-public (register-code-path (path-id (string-ascii 256)) (layers (list 50 (string-ascii 256))))
  (let
    (
      (layer-count (len layers))
      (caller tx-sender)
      (current-block stacks-block-height)
    )
    (asserts! (var-get system-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? code-paths { path-id: path-id })) ERR-PATH-ALREADY-EXISTS)
    (asserts! (> layer-count u0) ERR-INVALID-LAYER-COUNT)
    (asserts! (<= layer-count MAX-LAYERS) ERR-LAYER-LIST-TOO-LONG)
    
    ;; Store main path information
    (map-set code-paths
      { path-id: path-id }
      {
        owner: caller,
        layer-count: layer-count,
        first-layer: (unwrap! (element-at? layers u0) ERR-INVALID-OPERATION),
        last-layer: (unwrap! (element-at? layers (- layer-count u1)) ERR-INVALID-OPERATION),
        registered-at: current-block,
        access-count: u0,
        confusion-score: (calculate-confusion-score layer-count)
      }
    )
    
    ;; Store individual layers
    (fold store-single-layer layers { path-id: path-id, index: u0, success: true })
    
    ;; Update statistics
    (var-set total-paths-registered (+ (var-get total-paths-registered) u1))
    (if (> layer-count (var-get highest-depth-recorded))
      (var-set highest-depth-recorded layer-count)
      true
    )
    
    ;; Update user stats
    (update-user-stats-on-register caller layer-count)
    
    ;; Track confusion events
    (if (>= layer-count CONFUSION-THRESHOLD)
      (var-set total-confusion-events (+ (var-get total-confusion-events) u1))
      true
    )
    
    (ok true)
  )
)

;; Calculate and record depth analysis for a path
(define-public (analyze-depth (path-id (string-ascii 256)))
  (let
    (
      (path-info (unwrap! (map-get? code-paths { path-id: path-id }) ERR-PATH-NOT-FOUND))
      (depth (get layer-count path-info))
      (classification (classify-depth depth))
      (current-time stacks-block-height)
    )
    (asserts! (var-get system-enabled) ERR-NOT-AUTHORIZED)
    
    ;; Update access count
    (map-set code-paths
      { path-id: path-id }
      (merge path-info { access-count: (+ (get access-count path-info) u1) })
    )
    
    ;; Store analysis in history
    (map-set depth-history
      { path-id: path-id, timestamp: current-time }
      {
        depth: depth,
        analyzer: tx-sender,
        classification: classification
      }
    )
    
    (ok { depth: depth, score: (get confusion-score path-info), classification: classification })
  )
)

;; Update an existing path by adding layers
(define-public (extend-path (path-id (string-ascii 256)) (new-layers (list 50 (string-ascii 256))))
  (let
    (
      (path-info (unwrap! (map-get? code-paths { path-id: path-id }) ERR-PATH-NOT-FOUND))
      (current-layer-count (get layer-count path-info))
      (new-layer-count (len new-layers))
      (total-layers (+ current-layer-count new-layer-count))
    )
    (asserts! (is-eq (get owner path-info) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (var-get system-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (<= total-layers MAX-LAYERS) ERR-LAYER-LIST-TOO-LONG)
    
    ;; Store new layers
    (fold store-single-layer new-layers { path-id: path-id, index: current-layer-count, success: true })
    
    ;; Update path info
    (map-set code-paths
      { path-id: path-id }
      (merge path-info {
        layer-count: total-layers,
        last-layer: (unwrap! (element-at? new-layers (- new-layer-count u1)) ERR-INVALID-OPERATION),
        confusion-score: (calculate-confusion-score total-layers)
      })
    )
    
    ;; Update highest depth if needed
    (if (> total-layers (var-get highest-depth-recorded))
      (var-set highest-depth-recorded total-layers)
      true
    )
    
    (ok total-layers)
  )
)

;; Admin function to toggle system
(define-public (toggle-system)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set system-enabled (not (var-get system-enabled)))
    (ok (var-get system-enabled))
  )
)

;; Read-only functions

;; Get complete path information
(define-read-only (get-path-info (path-id (string-ascii 256)))
  (ok (map-get? code-paths { path-id: path-id }))
)

;; Get specific layer from a path
(define-read-only (get-layer (path-id (string-ascii 256)) (layer-index uint))
  (ok (map-get? path-layers { path-id: path-id, layer-index: layer-index }))
)

;; Get depth classification for a path
(define-read-only (get-depth-classification (path-id (string-ascii 256)))
  (match (map-get? code-paths { path-id: path-id })
    path-info (ok (classify-depth (get layer-count path-info)))
    ERR-PATH-NOT-FOUND
  )
)

;; Get historical analysis
(define-read-only (get-depth-history (path-id (string-ascii 256)) (timestamp uint))
  (ok (map-get? depth-history { path-id: path-id, timestamp: timestamp }))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats { user: user }))
)

;; Get system-wide statistics
(define-read-only (get-system-stats)
  (ok {
    total-paths: (var-get total-paths-registered),
    confusion-events: (var-get total-confusion-events),
    highest-depth: (var-get highest-depth-recorded),
    system-enabled: (var-get system-enabled)
  })
)

;; Check if path needs refactoring
(define-read-only (needs-refactoring (path-id (string-ascii 256)))
  (match (map-get? code-paths { path-id: path-id })
    path-info (ok (>= (get layer-count path-info) CONFUSION-THRESHOLD))
    ERR-PATH-NOT-FOUND
  )
)

;; Private functions

;; Helper function to store a single layer
(define-private (store-single-layer (layer-name (string-ascii 256)) (state { path-id: (string-ascii 256), index: uint, success: bool }))
  (begin
    (map-set path-layers
      { path-id: (get path-id state), layer-index: (get index state) }
      { layer-name: layer-name }
    )
    { path-id: (get path-id state), index: (+ (get index state) u1), success: true }
  )
)

;; Calculate confusion score based on layer count
(define-private (calculate-confusion-score (layer-count uint))
  (if (<= layer-count EXCELLENT-DEPTH)
    u0
    (if (<= layer-count ACCEPTABLE-DEPTH)
      (* (- layer-count EXCELLENT-DEPTH) u10)
      (* (- layer-count ACCEPTABLE-DEPTH) u25)
    )
  )
)

;; Classify depth into categories
(define-private (classify-depth (depth uint))
  (if (<= depth EXCELLENT-DEPTH)
    "excellent"
    (if (<= depth ACCEPTABLE-DEPTH)
      "acceptable"
      "high-confusion"
    )
  )
)

;; Update user statistics on path registration
(define-private (update-user-stats-on-register (user principal) (layer-count uint))
  (match (map-get? user-stats { user: user })
    existing-stats
      (let
        (
          (new-path-count (+ (get paths-created existing-stats) u1))
          (new-total-layers (+ (get total-layers-added existing-stats) layer-count))
          (new-average (/ new-total-layers new-path-count))
          (new-confusion-count (if (>= layer-count CONFUSION-THRESHOLD)
            (+ (get high-confusion-paths existing-stats) u1)
            (get high-confusion-paths existing-stats)
          ))
        )
        (map-set user-stats
          { user: user }
          {
            paths-created: new-path-count,
            total-layers-added: new-total-layers,
            average-depth: new-average,
            high-confusion-paths: new-confusion-count
          }
        )
      )
    ;; Create new stats entry
    (map-set user-stats
      { user: user }
      {
        paths-created: u1,
        total-layers-added: layer-count,
        average-depth: layer-count,
        high-confusion-paths: (if (>= layer-count CONFUSION-THRESHOLD) u1 u0)
      }
    )
  )
)

