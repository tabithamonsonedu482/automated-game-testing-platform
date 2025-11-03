;; Bug Detection and Reporting System Contract
;; Automated system for identifying, categorizing, and tracking game bugs

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-invalid-severity (err u205))

;; Bug type constants
(define-constant bug-crash u0)
(define-constant bug-graphical u1)
(define-constant bug-progression-blocker u2)
(define-constant bug-physics u3)
(define-constant bug-balance u4)
(define-constant bug-economy u5)
(define-constant bug-exploit u6)

;; Severity levels
(define-constant severity-critical u0)
(define-constant severity-high u1)
(define-constant severity-medium u2)
(define-constant severity-low u3)

;; Bug status
(define-constant status-open u0)
(define-constant status-confirmed u1)
(define-constant status-in-progress u2)
(define-constant status-resolved u3)
(define-constant status-closed u4)

;; Priority levels
(define-constant priority-urgent u0)
(define-constant priority-high u1)
(define-constant priority-normal u2)
(define-constant priority-low u3)

;; Data Variables
(define-data-var bug-count uint u0)
(define-data-var report-count uint u0)
(define-data-var total-bugs-resolved uint u0)

;; Data Maps
(define-map bug-reports
    { bug-id: uint }
    {
        reporter: principal,
        game-name: (string-ascii 100),
        bug-type: uint,
        severity: uint,
        priority: uint,
        status: uint,
        title: (string-ascii 100),
        description: (string-ascii 500),
        reproduction-steps: (string-ascii 500),
        created-at: uint,
        updated-at: uint,
        resolved-at: uint
    }
)

(define-map bug-metadata
    { bug-id: uint }
    {
        affected-area: (string-ascii 100),
        occurrence-count: uint,
        player-impact-score: uint,
        fix-verified: bool,
        game-version: (string-ascii 20),
        fixed-version: (string-ascii 20)
    }
)

(define-map balance-issues
    { issue-id: uint }
    {
        game-name: (string-ascii 100),
        issue-type: (string-ascii 50),
        item-name: (string-ascii 100),
        severity: uint,
        detected-at: uint,
        description: (string-ascii 300),
        recommended-fix: (string-ascii 300)
    }
)

(define-map bug-analytics
    { game-name: (string-ascii 100) }
    {
        total-bugs: uint,
        critical-bugs: uint,
        high-severity-bugs: uint,
        resolved-bugs: uint,
        avg-resolution-time: uint,
        last-updated: uint
    }
)

(define-map version-tracking
    { bug-id: uint, version: (string-ascii 20) }
    {
        fixed: bool,
        verified-at: uint,
        verifier: principal,
        regression-detected: bool
    }
)

(define-map reporter-stats
    { reporter: principal }
    {
        bugs-reported: uint,
        bugs-confirmed: uint,
        critical-finds: uint,
        reputation-score: uint
    }
)

;; Private Functions
(define-private (is-valid-bug-type (bug-type uint))
    (or (is-eq bug-type bug-crash)
        (is-eq bug-type bug-graphical)
        (is-eq bug-type bug-progression-blocker)
        (is-eq bug-type bug-physics)
        (is-eq bug-type bug-balance)
        (is-eq bug-type bug-economy)
        (is-eq bug-type bug-exploit))
)

(define-private (is-valid-severity (severity uint))
    (or (is-eq severity severity-critical)
        (is-eq severity severity-high)
        (is-eq severity severity-medium)
        (is-eq severity severity-low))
)

(define-private (is-valid-status (status uint))
    (or (is-eq status status-open)
        (is-eq status status-confirmed)
        (is-eq status status-in-progress)
        (is-eq status status-resolved)
        (is-eq status status-closed))
)

(define-private (calculate-priority (severity uint) (impact-score uint))
    (if (or (is-eq severity severity-critical) (> impact-score u80))
        priority-urgent
        (if (or (is-eq severity severity-high) (> impact-score u60))
            priority-high
            (if (> impact-score u30)
                priority-normal
                priority-low
            )
        )
    )
)

;; Public Functions

;; Submit bug report
(define-public (submit-bug-report
    (game-name (string-ascii 100))
    (bug-type uint)
    (severity uint)
    (title (string-ascii 100))
    (description (string-ascii 500))
    (reproduction-steps (string-ascii 500))
    (impact-score uint))
    (let
        (
            (new-bug-id (+ (var-get bug-count) u1))
            (priority (calculate-priority severity impact-score))
        )
        (asserts! (is-valid-bug-type bug-type) err-invalid-input)
        (asserts! (is-valid-severity severity) err-invalid-input)
        
        (map-set bug-reports
            { bug-id: new-bug-id }
            {
                reporter: tx-sender,
                game-name: game-name,
                bug-type: bug-type,
                severity: severity,
                priority: priority,
                status: status-open,
                title: title,
                description: description,
                reproduction-steps: reproduction-steps,
                created-at: stacks-block-height,
                updated-at: stacks-block-height,
                resolved-at: u0
            }
        )
        
        (map-set bug-metadata
            { bug-id: new-bug-id }
            {
                affected-area: "",
                occurrence-count: u1,
                player-impact-score: impact-score,
                fix-verified: false,
                game-version: "",
                fixed-version: ""
            }
        )
        
        ;; Update reporter stats
        (match (map-get? reporter-stats { reporter: tx-sender })
            stats (map-set reporter-stats
                { reporter: tx-sender }
                (merge stats { bugs-reported: (+ (get bugs-reported stats) u1) })
            )
            (map-set reporter-stats
                { reporter: tx-sender }
                {
                    bugs-reported: u1,
                    bugs-confirmed: u0,
                    critical-finds: (if (is-eq severity severity-critical) u1 u0),
                    reputation-score: u10
                }
            )
        )
        
        ;; Update game analytics
        (match (map-get? bug-analytics { game-name: game-name })
            analytics (map-set bug-analytics
                { game-name: game-name }
                (merge analytics {
                    total-bugs: (+ (get total-bugs analytics) u1),
                    critical-bugs: (if (is-eq severity severity-critical) 
                        (+ (get critical-bugs analytics) u1) 
                        (get critical-bugs analytics)),
                    high-severity-bugs: (if (is-eq severity severity-high)
                        (+ (get high-severity-bugs analytics) u1)
                        (get high-severity-bugs analytics)),
                    last-updated: stacks-block-height
                })
            )
            (map-set bug-analytics
                { game-name: game-name }
                {
                    total-bugs: u1,
                    critical-bugs: (if (is-eq severity severity-critical) u1 u0),
                    high-severity-bugs: (if (is-eq severity severity-high) u1 u0),
                    resolved-bugs: u0,
                    avg-resolution-time: u0,
                    last-updated: stacks-block-height
                }
            )
        )
        
        (var-set bug-count new-bug-id)
        (var-set report-count (+ (var-get report-count) u1))
        (ok new-bug-id)
    )
)

;; Update bug status
(define-public (update-bug-status (bug-id uint) (new-status uint))
    (let
        (
            (bug (unwrap! (map-get? bug-reports { bug-id: bug-id }) err-not-found))
        )
        (asserts! (is-valid-status new-status) err-invalid-input)
        
        (map-set bug-reports
            { bug-id: bug-id }
            (merge bug {
                status: new-status,
                updated-at: stacks-block-height,
                resolved-at: (if (is-eq new-status status-resolved) stacks-block-height (get resolved-at bug))
            })
        )
        
        (if (is-eq new-status status-resolved)
            (begin
                (var-set total-bugs-resolved (+ (var-get total-bugs-resolved) u1))
                (match (map-get? bug-analytics { game-name: (get game-name bug) })
                    analytics (map-set bug-analytics
                        { game-name: (get game-name bug) }
                        (merge analytics { resolved-bugs: (+ (get resolved-bugs analytics) u1) })
                    )
                    true
                )
            )
            true
        )
        (ok true)
    )
)

;; Record balance issue
(define-public (record-balance-issue
    (game-name (string-ascii 100))
    (issue-type (string-ascii 50))
    (item-name (string-ascii 100))
    (severity uint)
    (description (string-ascii 300))
    (recommended-fix (string-ascii 300)))
    (let
        (
            (new-issue-id (+ (var-get bug-count) u1))
        )
        (asserts! (is-valid-severity severity) err-invalid-input)
        
        (map-set balance-issues
            { issue-id: new-issue-id }
            {
                game-name: game-name,
                issue-type: issue-type,
                item-name: item-name,
                severity: severity,
                detected-at: stacks-block-height,
                description: description,
                recommended-fix: recommended-fix
            }
        )
        (ok new-issue-id)
    )
)

;; Track bug fix across versions
(define-public (track-version-fix
    (bug-id uint)
    (version (string-ascii 20))
    (fixed bool))
    (let
        (
            (bug (unwrap! (map-get? bug-reports { bug-id: bug-id }) err-not-found))
        )
        (map-set version-tracking
            { bug-id: bug-id, version: version }
            {
                fixed: fixed,
                verified-at: stacks-block-height,
                verifier: tx-sender,
                regression-detected: false
            }
        )
        
        (if fixed
            (map-set bug-metadata
                { bug-id: bug-id }
                (merge (unwrap! (map-get? bug-metadata { bug-id: bug-id }) err-not-found)
                    { fix-verified: true, fixed-version: version })
            )
            true
        )
        (ok true)
    )
)

;; Update bug metadata
(define-public (update-bug-metadata
    (bug-id uint)
    (affected-area (string-ascii 100))
    (occurrence-count uint)
    (game-version (string-ascii 20)))
    (let
        (
            (metadata (unwrap! (map-get? bug-metadata { bug-id: bug-id }) err-not-found))
        )
        (map-set bug-metadata
            { bug-id: bug-id }
            (merge metadata {
                affected-area: affected-area,
                occurrence-count: occurrence-count,
                game-version: game-version
            })
        )
        (ok true)
    )
)

;; Read-only functions

(define-read-only (get-bug-report (bug-id uint))
    (map-get? bug-reports { bug-id: bug-id })
)

(define-read-only (get-bug-metadata (bug-id uint))
    (map-get? bug-metadata { bug-id: bug-id })
)

(define-read-only (get-balance-issue (issue-id uint))
    (map-get? balance-issues { issue-id: issue-id })
)

(define-read-only (get-game-analytics (game-name (string-ascii 100)))
    (map-get? bug-analytics { game-name: game-name })
)

(define-read-only (get-version-tracking (bug-id uint) (version (string-ascii 20)))
    (map-get? version-tracking { bug-id: bug-id, version: version })
)

(define-read-only (get-reporter-stats (reporter principal))
    (map-get? reporter-stats { reporter: reporter })
)

(define-read-only (get-bug-count)
    (ok (var-get bug-count))
)

(define-read-only (get-report-count)
    (ok (var-get report-count))
)

(define-read-only (get-total-bugs-resolved)
    (ok (var-get total-bugs-resolved))
)
