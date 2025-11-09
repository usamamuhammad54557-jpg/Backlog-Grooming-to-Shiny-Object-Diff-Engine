;; title: kanban-abandonment-sensor
;; version: 1.0.0
;; summary: Detects when cards fossilize in 'In Progress' status
;; description: Monitors task progress and identifies abandoned work items by tracking 
;; task lifecycle and duration in various states.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-threshold (err u105))

;; Task status constants
(define-constant status-backlog u0)
(define-constant status-in-progress u1)
(define-constant status-completed u2)
(define-constant status-abandoned u3)

;; Default abandonment threshold in blocks (approximately 1 week at 10 min/block)
(define-constant default-abandonment-threshold u1008)

;; data vars
(define-data-var task-counter uint u0)
(define-data-var global-abandonment-threshold uint default-abandonment-threshold)
(define-data-var total-tasks-created uint u0)
(define-data-var total-tasks-abandoned uint u0)
(define-data-var total-tasks-completed uint u0)

;; data maps
;; Task information
(define-map tasks
  { task-id: uint }
  {
    owner: principal,
    title: (string-ascii 256),
    status: uint,
    created-at: uint,
    started-at: (optional uint),
    completed-at: (optional uint),
    last-updated: uint,
    priority: uint
  }
)

;; Task status history for pattern analysis
(define-map task-history
  { task-id: uint, sequence: uint }
  {
    status: uint,
    timestamp: uint,
    duration-in-previous-status: uint
  }
)

;; User statistics
(define-map user-stats
  { user: principal }
  {
    total-tasks: uint,
    abandoned-tasks: uint,
    completed-tasks: uint,
    in-progress-tasks: uint
  }
)

;; Track history sequence per task
(define-map task-history-counter
  { task-id: uint }
  { sequence: uint }
)

;; public functions

;; Create a new task
(define-public (create-task (title (string-ascii 256)) (priority uint))
  (let
    (
      (task-id (+ (var-get task-counter) u1))
      (current-height stacks-block-height)
    )
    (asserts! (<= priority u10) err-invalid-status)
    (asserts! (> (len title) u0) err-invalid-status)
    
    (map-set tasks
      { task-id: task-id }
      {
        owner: tx-sender,
        title: title,
        status: status-backlog,
        created-at: current-height,
        started-at: none,
        completed-at: none,
        last-updated: current-height,
        priority: priority
      }
    )
    
    ;; Initialize history
    (map-set task-history
      { task-id: task-id, sequence: u0 }
      {
        status: status-backlog,
        timestamp: current-height,
        duration-in-previous-status: u0
      }
    )
    
    (map-set task-history-counter
      { task-id: task-id }
      { sequence: u1 }
    )
    
    ;; Update counters
    (var-set task-counter task-id)
    (var-set total-tasks-created (+ (var-get total-tasks-created) u1))
    
    ;; Update user stats
    (update-user-stats-on-create tx-sender)
    
    (ok task-id)
  )
)

;; Start working on a task (move to in-progress)
(define-public (start-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-not-found))
      (current-height stacks-block-height)
      (duration (- current-height (get last-updated task)))
    )
    (asserts! (is-eq (get owner task) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status task) status-backlog) err-invalid-status)
    
    ;; Update task
    (map-set tasks
      { task-id: task-id }
      (merge task {
        status: status-in-progress,
        started-at: (some current-height),
        last-updated: current-height
      })
    )
    
    ;; Add to history
    (add-task-history task-id status-in-progress current-height duration)
    
    ;; Update user stats
    (update-user-stats-on-start (get owner task))
    
    (ok true)
  )
)

;; Complete a task
(define-public (complete-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-not-found))
      (current-height stacks-block-height)
      (duration (- current-height (get last-updated task)))
    )
    (asserts! (is-eq (get owner task) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status task) status-in-progress) err-invalid-status)
    
    ;; Update task
    (map-set tasks
      { task-id: task-id }
      (merge task {
        status: status-completed,
        completed-at: (some current-height),
        last-updated: current-height
      })
    )
    
    ;; Add to history
    (add-task-history task-id status-completed current-height duration)
    
    ;; Update counters
    (var-set total-tasks-completed (+ (var-get total-tasks-completed) u1))
    
    ;; Update user stats
    (update-user-stats-on-complete (get owner task))
    
    (ok true)
  )
)

;; Mark task as abandoned
(define-public (abandon-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-not-found))
      (current-height stacks-block-height)
      (duration (- current-height (get last-updated task)))
    )
    (asserts! (is-eq (get owner task) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status task) status-in-progress) err-invalid-status)
    
    ;; Update task
    (map-set tasks
      { task-id: task-id }
      (merge task {
        status: status-abandoned,
        last-updated: current-height
      })
    )
    
    ;; Add to history
    (add-task-history task-id status-abandoned current-height duration)
    
    ;; Update counters
    (var-set total-tasks-abandoned (+ (var-get total-tasks-abandoned) u1))
    
    ;; Update user stats
    (update-user-stats-on-abandon (get owner task))
    
    (ok true)
  )
)

;; Update abandonment threshold (owner only)
(define-public (set-abandonment-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-threshold u0) err-invalid-threshold)
    (var-set global-abandonment-threshold new-threshold)
    (ok true)
  )
)

;; read only functions

;; Get task details
(define-read-only (get-task (task-id uint))
  (ok (map-get? tasks { task-id: task-id }))
)

;; Get task history entry
(define-read-only (get-task-history (task-id uint) (sequence uint))
  (ok (map-get? task-history { task-id: task-id, sequence: sequence }))
)

;; Check if task is abandoned based on time threshold
(define-read-only (is-task-abandoned (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-not-found))
      (current-height stacks-block-height)
      (time-in-progress (- current-height (get last-updated task)))
      (threshold (var-get global-abandonment-threshold))
    )
    (ok (and 
      (is-eq (get status task) status-in-progress)
      (>= time-in-progress threshold)
    ))
  )
)

;; Get time task has been in current status
(define-read-only (get-time-in-current-status (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-not-found))
      (current-height stacks-block-height)
    )
    (ok (- current-height (get last-updated task)))
  )
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats { user: user }))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-created: (var-get total-tasks-created),
    total-abandoned: (var-get total-tasks-abandoned),
    total-completed: (var-get total-tasks-completed),
    abandonment-threshold: (var-get global-abandonment-threshold)
  })
)

;; Get current task counter
(define-read-only (get-task-counter)
  (ok (var-get task-counter))
)

;; Calculate abandonment rate for a user
(define-read-only (get-user-abandonment-rate (user principal))
  (match (map-get? user-stats { user: user })
    stats
    (let
      (
        (total (get total-tasks stats))
        (abandoned (get abandoned-tasks stats))
      )
      (if (> total u0)
        (ok (/ (* abandoned u100) total))
        (ok u0)
      )
    )
    (ok u0)
  )
)

;; private functions

;; Add entry to task history
(define-private (add-task-history (task-id uint) (new-status uint) (timestamp uint) (duration uint))
  (let
    (
      (counter-data (unwrap-panic (map-get? task-history-counter { task-id: task-id })))
      (current-sequence (get sequence counter-data))
    )
    (map-set task-history
      { task-id: task-id, sequence: current-sequence }
      {
        status: new-status,
        timestamp: timestamp,
        duration-in-previous-status: duration
      }
    )
    (map-set task-history-counter
      { task-id: task-id }
      { sequence: (+ current-sequence u1) }
    )
    true
  )
)

;; Update user stats on task creation
(define-private (update-user-stats-on-create (user principal))
  (match (map-get? user-stats { user: user })
    stats
    (map-set user-stats
      { user: user }
      (merge stats { total-tasks: (+ (get total-tasks stats) u1) })
    )
    (map-set user-stats
      { user: user }
      {
        total-tasks: u1,
        abandoned-tasks: u0,
        completed-tasks: u0,
        in-progress-tasks: u0
      }
    )
  )
)

;; Update user stats when starting a task
(define-private (update-user-stats-on-start (user principal))
  (match (map-get? user-stats { user: user })
    stats
    (map-set user-stats
      { user: user }
      (merge stats { in-progress-tasks: (+ (get in-progress-tasks stats) u1) })
    )
    true
  )
)

;; Update user stats when completing a task
(define-private (update-user-stats-on-complete (user principal))
  (match (map-get? user-stats { user: user })
    stats
    (map-set user-stats
      { user: user }
      {
        total-tasks: (get total-tasks stats),
        abandoned-tasks: (get abandoned-tasks stats),
        completed-tasks: (+ (get completed-tasks stats) u1),
        in-progress-tasks: (- (get in-progress-tasks stats) u1)
      }
    )
    true
  )
)

;; Update user stats when abandoning a task
(define-private (update-user-stats-on-abandon (user principal))
  (match (map-get? user-stats { user: user })
    stats
    (map-set user-stats
      { user: user }
      {
        total-tasks: (get total-tasks stats),
        abandoned-tasks: (+ (get abandoned-tasks stats) u1),
        completed-tasks: (get completed-tasks stats),
        in-progress-tasks: (- (get in-progress-tasks stats) u1)
      }
    )
    true
  )
)

