;; Intelligent Game Playing Agent Contract
;; Autonomous AI agent that learns and plays games to find bugs and balance issues

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-status (err u105))

;; Agent status types
(define-constant status-idle u0)
(define-constant status-learning u1)
(define-constant status-testing u2)
(define-constant status-analyzing u3)
(define-constant status-completed u4)

;; Play style types
(define-constant style-speedrun u0)
(define-constant style-completionist u1)
(define-constant style-casual u2)
(define-constant style-exploiter u3)

;; Skill levels
(define-constant skill-novice u0)
(define-constant skill-intermediate u1)
(define-constant skill-advanced u2)
(define-constant skill-expert u3)

;; Data Variables
(define-data-var agent-count uint u0)
(define-data-var session-count uint u0)
(define-data-var total-hours-simulated uint u0)

;; Data Maps
(define-map agents
    { agent-id: uint }
    {
        owner: principal,
        name: (string-ascii 50),
        skill-level: uint,
        play-style: uint,
        status: uint,
        games-tested: uint,
        bugs-found: uint,
        created-at: uint,
        last-active: uint
    }
)

(define-map game-sessions
    { session-id: uint }
    {
        agent-id: uint,
        game-name: (string-ascii 100),
        start-time: uint,
        end-time: uint,
        play-style: uint,
        skill-level: uint,
        areas-explored: uint,
        quests-completed: uint,
        exploits-attempted: uint,
        crashes-detected: uint,
        status: uint
    }
)

(define-map learning-data
    { agent-id: uint, game-name: (string-ascii 100) }
    {
        training-hours: uint,
        win-rate: uint,
        completion-rate: uint,
        efficiency-score: uint,
        adaptation-level: uint
    }
)

(define-map test-scenarios
    { scenario-id: uint }
    {
        agent-id: uint,
        scenario-type: (string-ascii 50),
        difficulty: uint,
        success: bool,
        execution-time: uint,
        bugs-discovered: uint
    }
)

(define-map agent-metrics
    { agent-id: uint }
    {
        total-sessions: uint,
        total-playtime: uint,
        coverage-percentage: uint,
        unique-bugs-found: uint,
        avg-session-duration: uint
    }
)

;; Private Functions
(define-private (is-valid-status (status uint))
    (or (is-eq status status-idle)
        (is-eq status status-learning)
        (is-eq status status-testing)
        (is-eq status status-analyzing)
        (is-eq status status-completed))
)

(define-private (is-valid-play-style (style uint))
    (or (is-eq style style-speedrun)
        (is-eq style style-completionist)
        (is-eq style style-casual)
        (is-eq style style-exploiter))
)

(define-private (is-valid-skill-level (skill uint))
    (or (is-eq skill skill-novice)
        (is-eq skill skill-intermediate)
        (is-eq skill skill-advanced)
        (is-eq skill skill-expert))
)

;; Public Functions

;; Create new AI agent
(define-public (create-agent (name (string-ascii 50)) (skill-level uint) (play-style uint))
    (let
        (
            (new-agent-id (+ (var-get agent-count) u1))
        )
        (asserts! (is-valid-skill-level skill-level) err-invalid-input)
        (asserts! (is-valid-play-style play-style) err-invalid-input)
        (asserts! (is-none (map-get? agents { agent-id: new-agent-id })) err-already-exists)
        
        (map-set agents
            { agent-id: new-agent-id }
            {
                owner: tx-sender,
                name: name,
                skill-level: skill-level,
                play-style: play-style,
                status: status-idle,
                games-tested: u0,
                bugs-found: u0,
                created-at: stacks-block-height,
                last-active: stacks-block-height
            }
        )
        
        (map-set agent-metrics
            { agent-id: new-agent-id }
            {
                total-sessions: u0,
                total-playtime: u0,
                coverage-percentage: u0,
                unique-bugs-found: u0,
                avg-session-duration: u0
            }
        )
        
        (var-set agent-count new-agent-id)
        (ok new-agent-id)
    )
)

;; Start game testing session
(define-public (start-testing-session (agent-id uint) (game-name (string-ascii 100)) (play-style uint) (skill-level uint))
    (let
        (
            (agent (unwrap! (map-get? agents { agent-id: agent-id }) err-not-found))
            (new-session-id (+ (var-get session-count) u1))
        )
        (asserts! (is-eq (get owner agent) tx-sender) err-unauthorized)
        (asserts! (is-valid-play-style play-style) err-invalid-input)
        (asserts! (is-valid-skill-level skill-level) err-invalid-input)
        
        (map-set agents
            { agent-id: agent-id }
            (merge agent { status: status-testing, last-active: stacks-block-height })
        )
        
        (map-set game-sessions
            { session-id: new-session-id }
            {
                agent-id: agent-id,
                game-name: game-name,
                start-time: stacks-block-height,
                end-time: u0,
                play-style: play-style,
                skill-level: skill-level,
                areas-explored: u0,
                quests-completed: u0,
                exploits-attempted: u0,
                crashes-detected: u0,
                status: status-testing
            }
        )
        
        (var-set session-count new-session-id)
        (ok new-session-id)
    )
)

;; Update session progress
(define-public (update-session-progress 
    (session-id uint)
    (areas-explored uint)
    (quests-completed uint)
    (exploits-attempted uint)
    (crashes-detected uint))
    (let
        (
            (session (unwrap! (map-get? game-sessions { session-id: session-id }) err-not-found))
            (agent (unwrap! (map-get? agents { agent-id: (get agent-id session) }) err-not-found))
        )
        (asserts! (is-eq (get owner agent) tx-sender) err-unauthorized)
        
        (map-set game-sessions
            { session-id: session-id }
            (merge session {
                areas-explored: areas-explored,
                quests-completed: quests-completed,
                exploits-attempted: exploits-attempted,
                crashes-detected: crashes-detected
            })
        )
        (ok true)
    )
)

;; End testing session
(define-public (end-testing-session (session-id uint))
    (let
        (
            (session (unwrap! (map-get? game-sessions { session-id: session-id }) err-not-found))
            (agent (unwrap! (map-get? agents { agent-id: (get agent-id session) }) err-not-found))
            (agent-id (get agent-id session))
            (metrics (unwrap! (map-get? agent-metrics { agent-id: agent-id }) err-not-found))
            (session-duration (- stacks-block-height (get start-time session)))
        )
        (asserts! (is-eq (get owner agent) tx-sender) err-unauthorized)
        
        (map-set game-sessions
            { session-id: session-id }
            (merge session { end-time: stacks-block-height, status: status-completed })
        )
        
        (map-set agents
            { agent-id: agent-id }
            (merge agent {
                status: status-idle,
                games-tested: (+ (get games-tested agent) u1),
                bugs-found: (+ (get bugs-found agent) (get crashes-detected session)),
                last-active: stacks-block-height
            })
        )
        
        (map-set agent-metrics
            { agent-id: agent-id }
            (merge metrics {
                total-sessions: (+ (get total-sessions metrics) u1),
                total-playtime: (+ (get total-playtime metrics) session-duration),
                unique-bugs-found: (+ (get unique-bugs-found metrics) (get crashes-detected session))
            })
        )
        
        (var-set total-hours-simulated (+ (var-get total-hours-simulated) session-duration))
        (ok true)
    )
)

;; Record learning data
(define-public (record-learning-data
    (agent-id uint)
    (game-name (string-ascii 100))
    (training-hours uint)
    (win-rate uint)
    (completion-rate uint)
    (efficiency-score uint))
    (let
        (
            (agent (unwrap! (map-get? agents { agent-id: agent-id }) err-not-found))
        )
        (asserts! (is-eq (get owner agent) tx-sender) err-unauthorized)
        
        (map-set learning-data
            { agent-id: agent-id, game-name: game-name }
            {
                training-hours: training-hours,
                win-rate: win-rate,
                completion-rate: completion-rate,
                efficiency-score: efficiency-score,
                adaptation-level: (/ (+ win-rate completion-rate) u2)
            }
        )
        (ok true)
    )
)

;; Update agent skill level
(define-public (upgrade-agent-skill (agent-id uint) (new-skill-level uint))
    (let
        (
            (agent (unwrap! (map-get? agents { agent-id: agent-id }) err-not-found))
        )
        (asserts! (is-eq (get owner agent) tx-sender) err-unauthorized)
        (asserts! (is-valid-skill-level new-skill-level) err-invalid-input)
        
        (map-set agents
            { agent-id: agent-id }
            (merge agent { skill-level: new-skill-level })
        )
        (ok true)
    )
)

;; Read-only functions

(define-read-only (get-agent (agent-id uint))
    (map-get? agents { agent-id: agent-id })
)

(define-read-only (get-session (session-id uint))
    (map-get? game-sessions { session-id: session-id })
)

(define-read-only (get-learning-data (agent-id uint) (game-name (string-ascii 100)))
    (map-get? learning-data { agent-id: agent-id, game-name: game-name })
)

(define-read-only (get-agent-metrics (agent-id uint))
    (map-get? agent-metrics { agent-id: agent-id })
)

(define-read-only (get-agent-count)
    (ok (var-get agent-count))
)

(define-read-only (get-session-count)
    (ok (var-get session-count))
)

(define-read-only (get-total-hours-simulated)
    (ok (var-get total-hours-simulated))
)
