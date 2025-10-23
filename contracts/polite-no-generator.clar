;; title: polite-no-generator
;; version: 1.0.0
;; summary: Smart contract for generating context-aware polite meeting decline messages
;; description: Creates diplomatic meeting decline responses that maintain professional relationships
;;              and social capital while providing alternative suggestions when appropriate

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_PARAMETERS (err u101))
(define-constant ERR_NOT_FOUND (err u102))
(define-constant ERR_TEMPLATE_LIMIT_REACHED (err u103))

;; Response categories
(define-constant CATEGORY_CONFLICT "conflict")
(define-constant CATEGORY_PRIORITY "priority")
(define-constant CATEGORY_WORKLOAD "workload")
(define-constant CATEGORY_UNAVAILABLE "unavailable")
(define-constant CATEGORY_NOT_RELEVANT "not-relevant")
(define-constant CATEGORY_DELEGATION "delegation")

;; Relationship types for context awareness
(define-constant RELATIONSHIP_CEO "ceo")
(define-constant RELATIONSHIP_DIRECTOR "director")
(define-constant RELATIONSHIP_MANAGER "manager")
(define-constant RELATIONSHIP_PEER "peer")
(define-constant RELATIONSHIP_JUNIOR "junior")
(define-constant RELATIONSHIP_EXTERNAL "external")
(define-constant RELATIONSHIP_CLIENT "client")

;; Tone settings
(define-constant TONE_FORMAL "formal")
(define-constant TONE_PROFESSIONAL "professional")
(define-constant TONE_FRIENDLY "friendly")
(define-constant TONE_DIPLOMATIC "diplomatic")

;; Maximum templates per category
(define-constant MAX_TEMPLATES_PER_CATEGORY u20)

;; data vars
(define-data-var total-responses-generated uint u0)
(define-data-var contract-active bool true)
(define-data-var default-tone (string-ascii 32) TONE_PROFESSIONAL)
(define-data-var response-algorithm-version uint u1)

;; data maps
(define-map response-templates
  { template-id: (string-ascii 64) }
  {
    category: (string-ascii 32),
    relationship-type: (string-ascii 32),
    tone: (string-ascii 32),
    template-text: (string-ascii 500),
    include-alternative: bool,
    usage-count: uint,
    created-by: principal,
    created-at: uint
  }
)

(define-map user-response-history
  { user: principal }
  {
    total-generated: uint,
    last-activity: uint,
    preferred-tone: (string-ascii 32),
    most-used-category: (string-ascii 32)
  }
)

(define-map response-statistics
  { category: (string-ascii 32), relationship: (string-ascii 32) }
  {
    usage-count: uint,
    effectiveness-rating: uint,
    last-used: uint
  }
)

(define-map tone-settings
  { user: principal }
  {
    preferred-tone: (string-ascii 32),
    formality-level: uint,
    include-alternatives: bool,
    include-apology: bool,
    custom-signature: (string-ascii 100)
  }
)

(define-map category-templates-count
  { category: (string-ascii 32) }
  { count: uint }
)

;; Initialize default response templates
;; Conflict category templates
(map-set response-templates { template-id: "conflict-manager-formal" }
  {
    category: CATEGORY_CONFLICT,
    relationship-type: RELATIONSHIP_MANAGER,
    tone: TONE_FORMAL,
    template-text: "I have a scheduling conflict at that time and won't be able to attend. Could we explore alternative times that work for everyone?",
    include-alternative: true,
    usage-count: u0,
    created-by: CONTRACT_OWNER,
    created-at: u0
  })

(map-set response-templates { template-id: "priority-peer-professional" }
  {
    category: CATEGORY_PRIORITY,
    relationship-type: RELATIONSHIP_PEER,
    tone: TONE_PROFESSIONAL,
    template-text: "I'm currently focused on a high-priority project with a tight deadline. I'd be happy to catch up afterward or delegate someone from my team.",
    include-alternative: true,
    usage-count: u0,
    created-by: CONTRACT_OWNER,
    created-at: u0
  })

(map-set response-templates { template-id: "workload-director-diplomatic" }
  {
    category: CATEGORY_WORKLOAD,
    relationship-type: RELATIONSHIP_DIRECTOR,
    tone: TONE_DIPLOMATIC,
    template-text: "Given my current workload commitments, I want to ensure I can give this the attention it deserves. Would it be possible to reschedule for next week?",
    include-alternative: true,
    usage-count: u0,
    created-by: CONTRACT_OWNER,
    created-at: u0
  })

;; Initialize category counts
(map-set category-templates-count { category: CATEGORY_CONFLICT } { count: u1 })
(map-set category-templates-count { category: CATEGORY_PRIORITY } { count: u1 })
(map-set category-templates-count { category: CATEGORY_WORKLOAD } { count: u1 })
(map-set category-templates-count { category: CATEGORY_UNAVAILABLE } { count: u0 })
(map-set category-templates-count { category: CATEGORY_NOT_RELEVANT } { count: u0 })
(map-set category-templates-count { category: CATEGORY_DELEGATION } { count: u0 })

;; public functions

;; Main function to generate a polite decline message
(define-public (generate-decline-message 
  (category (string-ascii 32))
  (relationship-type (string-ascii 32))
  (include-alternative bool)
  (custom-context (string-ascii 200)))
  (let (
    (user-tone (get-user-preferred-tone tx-sender))
    (template-id (generate-template-id category relationship-type user-tone))
    (base-template (get-response-template template-id category relationship-type user-tone))
    (customized-response (customize-response base-template custom-context include-alternative))
  )
    (begin
      ;; Update usage statistics
      (update-template-usage template-id)
      (update-response-statistics category relationship-type)
      (update-user-history tx-sender category)
      
      ;; Increment total responses
      (var-set total-responses-generated (+ (var-get total-responses-generated) u1))
      
      (ok customized-response)
    )
  )
)

;; Store a new response template
(define-public (store-response-template 
  (template-id (string-ascii 64))
  (category (string-ascii 32))
  (relationship-type (string-ascii 32))
  (tone (string-ascii 32))
  (template-text (string-ascii 500))
  (include-alternative bool))
  (let (
    (current-count (get-category-count category))
  )
    (begin
      (asserts! (< current-count MAX_TEMPLATES_PER_CATEGORY) ERR_TEMPLATE_LIMIT_REACHED)
      (asserts! (> (len template-text) u20) ERR_INVALID_PARAMETERS)
      (asserts! (is-none (map-get? response-templates { template-id: template-id })) ERR_INVALID_PARAMETERS)
      
      (map-set response-templates 
        { template-id: template-id }
        {
          category: category,
          relationship-type: relationship-type,
          tone: tone,
          template-text: template-text,
          include-alternative: include-alternative,
          usage-count: u0,
          created-by: tx-sender,
          created-at: u0
        })
      
      ;; Update category count
      (map-set category-templates-count 
        { category: category }
        { count: (+ current-count u1) })
      
      (ok true)
    )
  )
)

;; Update user tone preferences
(define-public (update-tone-settings 
  (preferred-tone (string-ascii 32))
  (formality-level uint)
  (include-alternatives bool)
  (include-apology bool)
  (custom-signature (string-ascii 100)))
  (begin
    (asserts! (<= formality-level u10) ERR_INVALID_PARAMETERS)
    
    (map-set tone-settings 
      { user: tx-sender }
      {
        preferred-tone: preferred-tone,
        formality-level: formality-level,
        include-alternatives: include-alternatives,
        include-apology: include-apology,
        custom-signature: custom-signature
      })
    
    (ok true)
  )
)

;; Rate response effectiveness (for learning)
(define-public (rate-response-effectiveness 
  (category (string-ascii 32))
  (relationship (string-ascii 32))
  (effectiveness-rating uint))
  (let (
    (current-stats (default-to 
      { usage-count: u0, effectiveness-rating: u50, last-used: u0 }
      (map-get? response-statistics { category: category, relationship: relationship })
    ))
    (current-rating (get effectiveness-rating current-stats))
    (usage-count (get usage-count current-stats))
    (new-rating (/ (+ (* current-rating usage-count) effectiveness-rating) (+ usage-count u1)))
  )
    (begin
      (asserts! (and (>= effectiveness-rating u1) (<= effectiveness-rating u100)) ERR_INVALID_PARAMETERS)
      
      (map-set response-statistics 
        { category: category, relationship: relationship }
        {
          usage-count: (+ usage-count u1),
          effectiveness-rating: new-rating,
          last-used: u0
        })
      
      (ok true)
    )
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

;; Get response template by ID
(define-read-only (get-response-template-by-id (template-id (string-ascii 64)))
  (map-get? response-templates { template-id: template-id })
)

;; Get user response history
(define-read-only (get-user-history (user principal))
  (map-get? user-response-history { user: user })
)

;; Get response statistics for category and relationship
(define-read-only (get-response-stats (category (string-ascii 32)) (relationship (string-ascii 32)))
  (map-get? response-statistics { category: category, relationship: relationship })
)

;; Get available response categories
(define-read-only (get-response-categories)
  (list CATEGORY_CONFLICT CATEGORY_PRIORITY CATEGORY_WORKLOAD 
        CATEGORY_UNAVAILABLE CATEGORY_NOT_RELEVANT CATEGORY_DELEGATION)
)

;; Get user tone settings
(define-read-only (get-user-tone-settings (user principal))
  (default-to
    {
      preferred-tone: (var-get default-tone),
      formality-level: u5,
      include-alternatives: true,
      include-apology: true,
      custom-signature: ""
    }
    (map-get? tone-settings { user: user })
  )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-responses-generated: (var-get total-responses-generated),
    contract-active: (var-get contract-active),
    algorithm-version: (var-get response-algorithm-version),
    default-tone: (var-get default-tone),
    contract-owner: CONTRACT_OWNER
  }
)

;; Get category template count
(define-read-only (get-category-count (category (string-ascii 32)))
  (default-to u0 
    (get count (map-get? category-templates-count { category: category }))
  )
)

;; Get relationship types
(define-read-only (get-relationship-types)
  (list RELATIONSHIP_CEO RELATIONSHIP_DIRECTOR RELATIONSHIP_MANAGER 
        RELATIONSHIP_PEER RELATIONSHIP_JUNIOR RELATIONSHIP_EXTERNAL RELATIONSHIP_CLIENT)
)

;; Get available tones
(define-read-only (get-available-tones)
  (list TONE_FORMAL TONE_PROFESSIONAL TONE_FRIENDLY TONE_DIPLOMATIC)
)

;; private functions

;; Generate template ID based on parameters
(define-private (generate-template-id 
  (category (string-ascii 32))
  (relationship-type (string-ascii 32))
  (tone (string-ascii 32)))
  ;; Simple concatenation for template ID - in production would use more sophisticated method
  (unwrap-panic (as-max-len? (concat (concat category "-") (concat relationship-type (concat "-" tone))) u64))
)

;; Get response template with fallback logic
(define-private (get-response-template 
  (template-id (string-ascii 64))
  (category (string-ascii 32))
  (relationship-type (string-ascii 32))
  (tone (string-ascii 32)))
  (let (
    (primary-template (map-get? response-templates { template-id: template-id }))
  )
    ;; Return primary template or generate fallback
    (match primary-template
      template-data (get template-text template-data)
      (generate-fallback-response category relationship-type tone)
    )
  )
)

;; Generate fallback response when no template exists
(define-private (generate-fallback-response 
  (category (string-ascii 32))
  (relationship-type (string-ascii 32))
  (tone (string-ascii 32)))
  (if (is-eq category CATEGORY_CONFLICT)
    "I have a scheduling conflict and won't be able to attend this meeting."
    (if (is-eq category CATEGORY_PRIORITY)
      "I'm currently focused on other priorities and won't be able to participate."
      "I won't be able to attend this meeting due to other commitments."
    )
  )
)

;; Customize response with context and alternatives
(define-private (customize-response 
  (base-template (string-ascii 500))
  (custom-context (string-ascii 200))
  (include-alternative bool))
  (let (
    (context-addition (if (> (len custom-context) u0) 
                       (unwrap-panic (as-max-len? (concat " " custom-context) u500))
                       ""))
    (alternative-text (if include-alternative
                        " Please let me know if there are alternative times that might work."
                        ""))
  )
    ;; Combine base template with context and alternatives
    (unwrap-panic (as-max-len? 
      (concat (concat base-template context-addition) alternative-text) u500))
  )
)

;; Get user's preferred tone
(define-private (get-user-preferred-tone (user principal))
  (let (
    (user-settings (map-get? tone-settings { user: user }))
  )
    (match user-settings
      settings (get preferred-tone settings)
      (var-get default-tone)
    )
  )
)

;; Update template usage count
(define-private (update-template-usage (template-id (string-ascii 64)))
  (let (
    (current-template (map-get? response-templates { template-id: template-id }))
  )
    (match current-template
      template-data
        (map-set response-templates 
          { template-id: template-id }
          (merge template-data { usage-count: (+ (get usage-count template-data) u1) }))
      false ;; Template not found, do nothing
    )
  )
)

;; Update response statistics
(define-private (update-response-statistics 
  (category (string-ascii 32))
  (relationship (string-ascii 32)))
  (let (
    (current-stats (default-to 
      { usage-count: u0, effectiveness-rating: u50, last-used: u0 }
      (map-get? response-statistics { category: category, relationship: relationship })
    ))
  )
    (map-set response-statistics 
      { category: category, relationship: relationship }
      (merge current-stats 
        {
          usage-count: (+ (get usage-count current-stats) u1),
          last-used: u0
        }
      )
    )
  )
)

;; Update user response history
(define-private (update-user-history 
  (user principal)
  (category (string-ascii 32)))
  (let (
    (current-history (default-to 
      { total-generated: u0, last-activity: u0, preferred-tone: (var-get default-tone), most-used-category: "" }
      (map-get? user-response-history { user: user })
    ))
  )
    (map-set user-response-history
      { user: user }
      {
        total-generated: (+ (get total-generated current-history) u1),
        last-activity: u0,
        preferred-tone: (get preferred-tone current-history),
        most-used-category: category
      }
    )
  )
)

