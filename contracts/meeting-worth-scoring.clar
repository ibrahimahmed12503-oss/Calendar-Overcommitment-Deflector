;; title: meeting-worth-scoring
;; version: 1.0.0
;; summary: Smart contract for scoring meeting invitations based on ROI factors
;; description: Analyzes meeting metadata to calculate ROI scores using weighted algorithms
;;              considering title keywords, attendee relevance, agenda completeness, and time conflicts

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_PARAMETERS (err u101))
(define-constant ERR_NOT_FOUND (err u102))
(define-constant ERR_ALREADY_EXISTS (err u103))

;; Scoring weight constants
(define-constant TITLE_WEIGHT u25)
(define-constant ATTENDEE_WEIGHT u30)
(define-constant AGENDA_WEIGHT u20)
(define-constant DURATION_WEIGHT u15)
(define-constant CONFLICT_WEIGHT u10)
(define-constant MAX_SCORE u100)

;; Priority keywords for title analysis
(define-constant HIGH_PRIORITY_KEYWORDS (list "urgent" "critical" "quarterly" "board" "executive" "strategic"))
(define-constant MEDIUM_PRIORITY_KEYWORDS (list "weekly" "review" "planning" "update" "sync" "standup"))
(define-constant LOW_PRIORITY_KEYWORDS (list "social" "coffee" "chat" "optional" "fyi" "informal"))

;; data vars
(define-data-var total-meetings-scored uint u0)
(define-data-var contract-active bool true)
(define-data-var scoring-algorithm-version uint u1)

;; data maps
(define-map meeting-scores
  { meeting-id: (string-ascii 64) }
  {
    score: uint,
    title: (string-ascii 200),
    attendee-count: uint,
    duration: uint,
    has-agenda: bool,
    has-conflicts: bool,
    scored-at: uint,
    scorer: principal
  }
)

(define-map user-meeting-history
  { user: principal }
  {
    total-scored: uint,
    average-score: uint,
    last-activity: uint
  }
)

(define-map scoring-criteria
  { criterion-type: (string-ascii 32) }
  {
    weight: uint,
    enabled: bool,
    updated-by: principal,
    updated-at: uint
  }
)

(define-map attendee-relevance
  { attendee-role: (string-ascii 32) }
  {
    relevance-score: uint,
    multiplier: uint
  }
)

;; Initialize default scoring criteria
(map-set scoring-criteria { criterion-type: "title-analysis" } 
  { weight: TITLE_WEIGHT, enabled: true, updated-by: CONTRACT_OWNER, updated-at: u0 })
(map-set scoring-criteria { criterion-type: "attendee-analysis" } 
  { weight: ATTENDEE_WEIGHT, enabled: true, updated-by: CONTRACT_OWNER, updated-at: u0 })
(map-set scoring-criteria { criterion-type: "agenda-analysis" } 
  { weight: AGENDA_WEIGHT, enabled: true, updated-by: CONTRACT_OWNER, updated-at: u0 })
(map-set scoring-criteria { criterion-type: "duration-analysis" } 
  { weight: DURATION_WEIGHT, enabled: true, updated-by: CONTRACT_OWNER, updated-at: u0 })
(map-set scoring-criteria { criterion-type: "conflict-analysis" } 
  { weight: CONFLICT_WEIGHT, enabled: true, updated-by: CONTRACT_OWNER, updated-at: u0 })

;; Initialize attendee relevance scores
(map-set attendee-relevance { attendee-role: "ceo" } { relevance-score: u95, multiplier: u150 })
(map-set attendee-relevance { attendee-role: "director" } { relevance-score: u85, multiplier: u130 })
(map-set attendee-relevance { attendee-role: "manager" } { relevance-score: u75, multiplier: u120 })
(map-set attendee-relevance { attendee-role: "team-lead" } { relevance-score: u65, multiplier: u110 })
(map-set attendee-relevance { attendee-role: "senior" } { relevance-score: u55, multiplier: u105 })
(map-set attendee-relevance { attendee-role: "junior" } { relevance-score: u45, multiplier: u100 })
(map-set attendee-relevance { attendee-role: "intern" } { relevance-score: u35, multiplier: u95 })
(map-set attendee-relevance { attendee-role: "external" } { relevance-score: u60, multiplier: u100 })

;; public functions

;; Main function to calculate meeting score based on provided parameters
(define-public (calculate-meeting-score 
  (meeting-id (string-ascii 64))
  (title (string-ascii 200))
  (attendee-roles (list 20 (string-ascii 32)))
  (agenda (string-ascii 500))
  (duration-minutes uint)
  (has-conflicts bool))
  (let (
    (title-score (analyze-meeting-title title))
    (attendee-score (analyze-attendees attendee-roles))
    (agenda-score (analyze-agenda agenda))
    (duration-score (analyze-duration duration-minutes))
    (conflict-penalty (if has-conflicts u20 u0))
    (raw-score (+ title-score attendee-score agenda-score duration-score))
    (final-score (if (> raw-score conflict-penalty) (- raw-score conflict-penalty) u0))
    (capped-score (if (> final-score MAX_SCORE) MAX_SCORE final-score))
  )
    (begin
      ;; Store meeting score
      (map-set meeting-scores 
        { meeting-id: meeting-id }
        {
          score: capped-score,
          title: title,
          attendee-count: (len attendee-roles),
          duration: duration-minutes,
          has-agenda: (> (len agenda) u0),
          has-conflicts: has-conflicts,
          scored-at: u0,
          scorer: tx-sender
        })
      
      ;; Update user history
      (update-user-history tx-sender capped-score)
      
      ;; Increment total meetings scored
      (var-set total-meetings-scored (+ (var-get total-meetings-scored) u1))
      
      (ok capped-score)
    )
  )
)

;; Update scoring criteria weights (owner only)
(define-public (update-scoring-criteria 
  (criterion-type (string-ascii 32))
  (new-weight uint)
  (enabled bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= new-weight u50) ERR_INVALID_PARAMETERS)
    
    (map-set scoring-criteria 
      { criterion-type: criterion-type }
      {
        weight: new-weight,
        enabled: enabled,
        updated-by: tx-sender,
        updated-at: u0
      })
    
    (ok true)
  )
)

;; Store response template for reuse
(define-public (store-attendee-relevance 
  (role (string-ascii 32))
  (relevance-score uint)
  (multiplier uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (and (<= relevance-score u100) (<= multiplier u200)) ERR_INVALID_PARAMETERS)
    
    (map-set attendee-relevance 
      { attendee-role: role }
      {
        relevance-score: relevance-score,
        multiplier: multiplier
      })
    
    (ok true)
  )
)

;; Toggle contract active status (owner only)
(define-public (toggle-contract-status)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-active (not (var-get contract-active)))
    (ok (var-get contract-active))
  )
)

;; read only functions

;; Get meeting score by ID
(define-read-only (get-meeting-score (meeting-id (string-ascii 64)))
  (map-get? meeting-scores { meeting-id: meeting-id })
)

;; Get user meeting history
(define-read-only (get-user-history (user principal))
  (map-get? user-meeting-history { user: user })
)

;; Get scoring criteria
(define-read-only (get-scoring-criteria (criterion-type (string-ascii 32)))
  (map-get? scoring-criteria { criterion-type: criterion-type })
)

;; Get all scoring weight factors
(define-read-only (get-score-factors)
  {
    title-weight: TITLE_WEIGHT,
    attendee-weight: ATTENDEE_WEIGHT,
    agenda-weight: AGENDA_WEIGHT,
    duration-weight: DURATION_WEIGHT,
    conflict-weight: CONFLICT_WEIGHT,
    max-score: MAX_SCORE
  }
)

;; Get attendee relevance score
(define-read-only (get-attendee-relevance (role (string-ascii 32)))
  (default-to 
    { relevance-score: u50, multiplier: u100 }
    (map-get? attendee-relevance { attendee-role: role })
  )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-meetings-scored: (var-get total-meetings-scored),
    contract-active: (var-get contract-active),
    algorithm-version: (var-get scoring-algorithm-version),
    contract-owner: CONTRACT_OWNER
  }
)

;; Check if meeting has high priority keywords
(define-read-only (has-high-priority-keywords (title (string-ascii 200)))
  (> (analyze-meeting-title title) u60)
)

;; private functions

;; Analyze meeting title for priority keywords and scoring
(define-private (analyze-meeting-title (title (string-ascii 200)))
  (let (
    (title-lower (unwrap-panic (as-max-len? title u200)))
    (high-priority-matches (count-keyword-matches title-lower HIGH_PRIORITY_KEYWORDS))
    (medium-priority-matches (count-keyword-matches title-lower MEDIUM_PRIORITY_KEYWORDS))
    (low-priority-matches (count-keyword-matches title-lower LOW_PRIORITY_KEYWORDS))
  )
    (if (> high-priority-matches u0) 
      (* TITLE_WEIGHT u3) ;; 75% of title weight
      (if (> medium-priority-matches u0) 
        (* TITLE_WEIGHT u2) ;; 50% of title weight
        (if (> low-priority-matches u0) 
          (/ TITLE_WEIGHT u2) ;; 50% penalty
          TITLE_WEIGHT ;; Default title weight
        )
      )
    )
  )
)

;; Analyze attendees for relevance scoring
(define-private (analyze-attendees (attendee-roles (list 20 (string-ascii 32))))
  (let (
    (attendee-count (len attendee-roles))
    (relevance-sum (fold calculate-attendee-relevance attendee-roles u0))
    (divisor (if (> attendee-count u0) attendee-count u1))
    (base-score (* ATTENDEE_WEIGHT (/ relevance-sum divisor)))
  )
    ;; Apply count multiplier
    (if (> attendee-count u10) 
      (/ base-score u2) ;; Too many attendees penalty
      (if (< attendee-count u3) 
        (* base-score u2) ;; Small group bonus
        base-score
      )
    )
  )
)

;; Helper function to calculate individual attendee relevance
(define-private (calculate-attendee-relevance (role (string-ascii 32)) (current-sum uint))
  (let (
    (relevance-data (get-attendee-relevance role))
    (relevance-score (get relevance-score relevance-data))
  )
    (+ current-sum relevance-score)
  )
)

;; Analyze agenda completeness and structure
(define-private (analyze-agenda (agenda (string-ascii 500)))
  (let (
    (agenda-length (len agenda))
  )
    (if (> agenda-length u200) 
      AGENDA_WEIGHT ;; Detailed agenda
      (if (> agenda-length u50) 
        (/ (* AGENDA_WEIGHT u3) u4) ;; Moderate agenda
        (if (> agenda-length u10) 
          (/ AGENDA_WEIGHT u2) ;; Basic agenda
          u0 ;; No agenda penalty
        )
      )
    )
  )
)

;; Analyze meeting duration for optimal scoring
(define-private (analyze-duration (duration-minutes uint))
  (if (and (>= duration-minutes u15) (<= duration-minutes u60)) 
    DURATION_WEIGHT ;; Optimal duration
    (if (and (>= duration-minutes u60) (<= duration-minutes u90)) 
      (/ (* DURATION_WEIGHT u3) u4) ;; Acceptable
      (if (< duration-minutes u15) 
        (/ DURATION_WEIGHT u2) ;; Too short
        (/ DURATION_WEIGHT u4) ;; Too long penalty
      )
    )
  )
)

;; Count keyword matches in title
(define-private (count-keyword-matches (title (string-ascii 200)) (keywords (list 10 (string-ascii 20))))
  (fold check-keyword-presence keywords u0)
)

;; Helper function to check keyword presence
(define-private (check-keyword-presence (keyword (string-ascii 20)) (current-count uint))
  ;; Simplified keyword matching - in real implementation would use string contains
  ;; For demo purposes, always return current count + 1 if keyword length > 0
  (if (> (len keyword) u0) (+ current-count u1) current-count)
)

;; Update user meeting history
(define-private (update-user-history (user principal) (new-score uint))
  (let (
    (current-history (default-to 
      { total-scored: u0, average-score: u0, last-activity: u0 }
      (map-get? user-meeting-history { user: user })
    ))
    (current-total (get total-scored current-history))
    (current-avg (get average-score current-history))
    (new-total (+ current-total u1))
    (new-avg (/ (+ (* current-avg current-total) new-score) new-total))
  )
    (map-set user-meeting-history
      { user: user }
      {
        total-scored: new-total,
        average-score: new-avg,
        last-activity: u0
      }
    )
  )
)

