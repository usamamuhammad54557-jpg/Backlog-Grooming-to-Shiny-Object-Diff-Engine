;; title: novelty-bias-oscillator
;; version: 1.0.0
;; summary: Measures attention swings to brand-new ideas
;; description: Tracks attention patterns and measures novelty bias by monitoring
;; task creation and prioritization patterns, quantifying the tendency to jump
;; to new tasks before completing current ones.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))

;; Novelty bias thresholds
(define-constant low-bias-threshold u20)
(define-constant medium-bias-threshold u50)
(define-constant high-bias-threshold u75)

;; data vars
(define-data-var idea-counter uint u0)
(define-data-var shift-counter uint u0)
(define-data-var total-ideas-created uint u0)
(define-data-var total-ideas-completed uint u0)
(define-data-var total-attention-shifts uint u0)

;; data maps
;; Track new ideas/tasks
(define-map ideas
  { idea-id: uint }
  {
    creator: principal,
    title: (string-ascii 256),
    description: (string-ascii 512),
    created-at: uint,
    completed-at: (optional uint),
    is-completed: bool,
    novelty-score: uint,
    attention-time: uint
  }
)

;; Track attention shifts
(define-map attention-shifts
  { shift-id: uint }
  {
    user: principal,
    from-idea: (optional uint),
    to-idea: uint,
    shift-timestamp: uint,
    time-spent-on-previous: uint
  }
)

;; User novelty bias profile
(define-map user-profiles
  { user: principal }
  {
    total-ideas: uint,
    completed-ideas: uint,
    total-shifts: uint,
    novelty-bias-score: uint,
    last-active-idea: (optional uint),
    last-shift-time: uint
  }
)

;; Track ideas per time window for pattern analysis
(define-map ideas-per-window
  { user: principal, window-start: uint }
  {
    idea-count: uint,
    shift-count: uint
  }
)

;; User focus sessions
(define-map focus-sessions
  { user: principal, session-id: uint }
  {
    idea-id: uint,
    start-time: uint,
    end-time: (optional uint),
    duration: uint,
    was-completed: bool
  }
)

;; Track session counter per user
(define-map user-session-counter
  { user: principal }
  { count: uint }
)

;; public functions

;; Create a new idea/task
(define-public (create-idea (title (string-ascii 256)) (description (string-ascii 512)) (novelty-score uint))
  (let
    (
      (idea-id (+ (var-get idea-counter) u1))
      (current-height stacks-block-height)
    )
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (<= novelty-score u100) err-invalid-input)
    
    (map-set ideas
      { idea-id: idea-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        created-at: current-height,
        completed-at: none,
        is-completed: false,
        novelty-score: novelty-score,
        attention-time: u0
      }
    )
    
    ;; Update counters
    (var-set idea-counter idea-id)
    (var-set total-ideas-created (+ (var-get total-ideas-created) u1))
    
    ;; Update user profile
    (update-user-profile-on-create tx-sender)
    
    ;; Track ideas per time window
    (update-ideas-per-window tx-sender current-height)
    
    (ok idea-id)
  )
)

;; Record an attention shift from one idea to another
(define-public (record-attention-shift (from-idea-id (optional uint)) (to-idea-id uint))
  (let
    (
      (shift-id (+ (var-get shift-counter) u1))
      (current-height stacks-block-height)
      (user-profile (get-or-create-user-profile tx-sender))
      (time-on-previous (calculate-time-on-previous tx-sender current-height))
    )
    ;; Verify to-idea exists
    (asserts! (is-some (map-get? ideas { idea-id: to-idea-id })) err-not-found)
    
    ;; If from-idea is provided, verify it exists
    (match from-idea-id
      from-id
      (asserts! (is-some (map-get? ideas { idea-id: from-id })) err-not-found)
      true
    )
    
    (map-set attention-shifts
      { shift-id: shift-id }
      {
        user: tx-sender,
        from-idea: from-idea-id,
        to-idea: to-idea-id,
        shift-timestamp: current-height,
        time-spent-on-previous: time-on-previous
      }
    )
    
    ;; Update counters
    (var-set shift-counter shift-id)
    (var-set total-attention-shifts (+ (var-get total-attention-shifts) u1))
    
    ;; Update user profile
    (update-user-profile-on-shift tx-sender to-idea-id current-height)
    
    ;; Start new focus session
    (start-focus-session tx-sender to-idea-id current-height)
    
    (ok shift-id)
  )
)

;; Mark an idea as completed
(define-public (complete-idea (idea-id uint))
  (let
    (
      (idea (unwrap! (map-get? ideas { idea-id: idea-id }) err-not-found))
      (current-height stacks-block-height)
    )
    (asserts! (is-eq (get creator idea) tx-sender) err-unauthorized)
    (asserts! (not (get is-completed idea)) err-invalid-input)
    
    (map-set ideas
      { idea-id: idea-id }
      (merge idea {
        completed-at: (some current-height),
        is-completed: true
      })
    )
    
    ;; Update counters
    (var-set total-ideas-completed (+ (var-get total-ideas-completed) u1))
    
    ;; Update user profile
    (update-user-profile-on-complete tx-sender)
    
    ;; End focus session
    (end-focus-session tx-sender current-height true)
    
    (ok true)
  )
)

;; Update attention time for an idea
(define-public (update-idea-attention-time (idea-id uint) (additional-time uint))
  (let
    (
      (idea (unwrap! (map-get? ideas { idea-id: idea-id }) err-not-found))
    )
    (asserts! (is-eq (get creator idea) tx-sender) err-unauthorized)
    
    (map-set ideas
      { idea-id: idea-id }
      (merge idea {
        attention-time: (+ (get attention-time idea) additional-time)
      })
    )
    
    (ok true)
  )
)

;; Calculate and update user's novelty bias score
(define-public (recalculate-novelty-bias (user principal))
  (let
    (
      (profile (unwrap! (map-get? user-profiles { user: user }) err-not-found))
      (total-ideas (get total-ideas profile))
      (completed-ideas (get completed-ideas profile))
      (total-shifts (get total-shifts profile))
    )
    (asserts! (is-eq tx-sender user) err-unauthorized)
    
    (let
      (
        (completion-rate (if (> total-ideas u0)
          (/ (* completed-ideas u100) total-ideas)
          u0
        ))
        (shift-rate (if (> total-ideas u0)
          (/ (* total-shifts u100) total-ideas)
          u0
        ))
        ;; Higher shift rate and lower completion rate = higher novelty bias
        (bias-score (if (> total-ideas u0)
          (/ (+ shift-rate (- u100 completion-rate)) u2)
          u0
        ))
      )
      
      (map-set user-profiles
        { user: user }
        (merge profile { novelty-bias-score: bias-score })
      )
      
      (ok bias-score)
    )
  )
)

;; read only functions

;; Get idea details
(define-read-only (get-idea (idea-id uint))
  (ok (map-get? ideas { idea-id: idea-id }))
)

;; Get attention shift details
(define-read-only (get-attention-shift (shift-id uint))
  (ok (map-get? attention-shifts { shift-id: shift-id }))
)

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (ok (map-get? user-profiles { user: user }))
)

;; Get user's novelty bias classification
(define-read-only (get-bias-classification (user principal))
  (match (map-get? user-profiles { user: user })
    profile
    (let
      (
        (score (get novelty-bias-score profile))
      )
      (ok
        (if (<= score low-bias-threshold)
          "Low"
          (if (<= score medium-bias-threshold)
            "Medium"
            (if (<= score high-bias-threshold)
              "High"
              "Very High"
            )
          )
        )
      )
    )
    (ok "Unknown")
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-ideas: (var-get total-ideas-created),
    total-completed: (var-get total-ideas-completed),
    total-shifts: (var-get total-attention-shifts),
    completion-rate: (if (> (var-get total-ideas-created) u0)
      (/ (* (var-get total-ideas-completed) u100) (var-get total-ideas-created))
      u0
    )
  })
)

;; Get ideas created in a time window
(define-read-only (get-ideas-in-window (user principal) (window-start uint))
  (ok (map-get? ideas-per-window { user: user, window-start: window-start }))
)

;; Get focus session
(define-read-only (get-focus-session (user principal) (session-id uint))
  (ok (map-get? focus-sessions { user: user, session-id: session-id }))
)

;; Calculate completion vs creation ratio
(define-read-only (get-user-completion-ratio (user principal))
  (match (map-get? user-profiles { user: user })
    profile
    (let
      (
        (total (get total-ideas profile))
        (completed (get completed-ideas profile))
      )
      (if (> total u0)
        (ok (/ (* completed u100) total))
        (ok u0)
      )
    )
    (ok u0)
  )
)

;; Get average time between shifts
(define-read-only (get-average-shift-interval (user principal))
  (match (map-get? user-profiles { user: user })
    profile
    (let
      (
        (shifts (get total-shifts profile))
      )
      (if (> shifts u1)
        ;; Simplified calculation
        (ok (/ (get last-shift-time profile) shifts))
        (ok u0)
      )
    )
    (ok u0)
  )
)

;; private functions

;; Get or create user profile
(define-private (get-or-create-user-profile (user principal))
  (match (map-get? user-profiles { user: user })
    profile profile
    {
      total-ideas: u0,
      completed-ideas: u0,
      total-shifts: u0,
      novelty-bias-score: u0,
      last-active-idea: none,
      last-shift-time: u0
    }
  )
)

;; Update user profile on idea creation
(define-private (update-user-profile-on-create (user principal))
  (match (map-get? user-profiles { user: user })
    profile
    (map-set user-profiles
      { user: user }
      (merge profile { total-ideas: (+ (get total-ideas profile) u1) })
    )
    (map-set user-profiles
      { user: user }
      {
        total-ideas: u1,
        completed-ideas: u0,
        total-shifts: u0,
        novelty-bias-score: u0,
        last-active-idea: none,
        last-shift-time: u0
      }
    )
  )
)

;; Update user profile on attention shift
(define-private (update-user-profile-on-shift (user principal) (to-idea-id uint) (timestamp uint))
  (match (map-get? user-profiles { user: user })
    profile
    (map-set user-profiles
      { user: user }
      (merge profile {
        total-shifts: (+ (get total-shifts profile) u1),
        last-active-idea: (some to-idea-id),
        last-shift-time: timestamp
      })
    )
    true
  )
)

;; Update user profile on idea completion
(define-private (update-user-profile-on-complete (user principal))
  (match (map-get? user-profiles { user: user })
    profile
    (map-set user-profiles
      { user: user }
      (merge profile { completed-ideas: (+ (get completed-ideas profile) u1) })
    )
    true
  )
)

;; Calculate time spent on previous idea
(define-private (calculate-time-on-previous (user principal) (current-time uint))
  (match (map-get? user-profiles { user: user })
    profile
    (let
      (
        (last-shift (get last-shift-time profile))
      )
      (if (> last-shift u0)
        (- current-time last-shift)
        u0
      )
    )
    u0
  )
)

;; Update ideas per time window
(define-private (update-ideas-per-window (user principal) (timestamp uint))
  (let
    (
      ;; Use block windows of 144 blocks (approximately 1 day)
      (window-start (- timestamp (mod timestamp u144)))
    )
    (match (map-get? ideas-per-window { user: user, window-start: window-start })
      window-data
      (map-set ideas-per-window
        { user: user, window-start: window-start }
        (merge window-data { idea-count: (+ (get idea-count window-data) u1) })
      )
      (map-set ideas-per-window
        { user: user, window-start: window-start }
        { idea-count: u1, shift-count: u0 }
      )
    )
  )
)

;; Start a focus session
(define-private (start-focus-session (user principal) (idea-id uint) (start-time uint))
  (let
    (
      (session-count (get-or-create-session-count user))
      (session-id (+ session-count u1))
    )
    (map-set focus-sessions
      { user: user, session-id: session-id }
      {
        idea-id: idea-id,
        start-time: start-time,
        end-time: none,
        duration: u0,
        was-completed: false
      }
    )
    (map-set user-session-counter
      { user: user }
      { count: session-id }
    )
    true
  )
)

;; End a focus session
(define-private (end-focus-session (user principal) (end-time uint) (completed bool))
  (let
    (
      (session-count (get-or-create-session-count user))
    )
    (match (map-get? focus-sessions { user: user, session-id: session-count })
      session
      (let
        (
          (duration (- end-time (get start-time session)))
        )
        (map-set focus-sessions
          { user: user, session-id: session-count }
          (merge session {
            end-time: (some end-time),
            duration: duration,
            was-completed: completed
          })
        )
      )
      true
    )
  )
)

;; Get or create session count
(define-private (get-or-create-session-count (user principal))
  (match (map-get? user-session-counter { user: user })
    counter (get count counter)
    u0
  )
)

