;; WorkX Labor Marketplace Smart Contract
;; Decentralized platform for fair wage job marketplace with escrow protection

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant PLATFORM_FEE u250) ;; 2.5% in basis points (250/10000)
(define-constant MIN_JOB_AMOUNT u1000000) ;; 1 STX minimum
(define-constant MAX_RATING u5)
(define-constant MIN_RATING u1)

;; Error Constants
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_AMOUNT (err u101))
(define-constant ERR_JOB_NOT_FOUND (err u102))
(define-constant ERR_BID_NOT_FOUND (err u103))
(define-constant ERR_INVALID_STATUS (err u104))
(define-constant ERR_INSUFFICIENT_FUNDS (err u105))
(define-constant ERR_ALREADY_EXISTS (err u106))
(define-constant ERR_INVALID_RATING (err u107))
(define-constant ERR_PAYMENT_FAILED (err u108))
(define-constant ERR_INVALID_PARAMS (err u109))

;; Job Status Enum
(define-constant STATUS_OPEN u1)
(define-constant STATUS_IN_PROGRESS u2)
(define-constant STATUS_COMPLETED u3)
(define-constant STATUS_CANCELLED u4)
(define-constant STATUS_DISPUTED u5)

;; Data Variables
(define-data-var next-job-id uint u1)
(define-data-var next-bid-id uint u1)
(define-data-var platform-fee-pool uint u0)

;; Data Maps
(define-map jobs
  { job-id: uint }
  {
    employer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    budget: uint,
    deadline: uint,
    status: uint,
    selected-bid-id: (optional uint),
    escrow-amount: uint,
    created-at: uint
  }
)

(define-map bids
  { bid-id: uint }
  {
    job-id: uint,
    worker: principal,
    amount: uint,
    proposal: (string-ascii 300),
    timeline: uint,
    status: uint,
    created-at: uint
  }
)

(define-map user-profiles
  { user: principal }
  {
    total-jobs: uint,
    completed-jobs: uint,
    total-rating: uint,
    rating-count: uint,
    reputation-score: uint
  }
)

(define-map job-contracts
  { job-id: uint }
  {
    worker: principal,
    employer: principal,
    amount: uint,
    start-date: uint,
    completion-date: (optional uint),
    worker-rating: (optional uint),
    employer-rating: (optional uint)
  }
)

;; Private Functions
(define-private (calculate-platform-fee (amount uint))
  (/ (* amount PLATFORM_FEE) u10000)
)

(define-private (is-valid-rating (rating uint))
  (and (>= rating MIN_RATING) (<= rating MAX_RATING))
)

(define-private (update-user-reputation (user principal) (new-rating uint))
  (let (
    (profile (default-to 
      { total-jobs: u0, completed-jobs: u0, total-rating: u0, rating-count: u0, reputation-score: u0 }
      (map-get? user-profiles { user: user })
    ))
    (new-total-rating (+ (get total-rating profile) new-rating))
    (new-rating-count (+ (get rating-count profile) u1))
    (new-reputation (/ new-total-rating new-rating-count))
  )
    (map-set user-profiles 
      { user: user }
      (merge profile {
        total-rating: new-total-rating,
        rating-count: new-rating-count,
        reputation-score: new-reputation
      })
    )
  )
)

(define-private (increment-user-jobs (user principal) (is-completion bool))
  (let (
    (profile (default-to 
      { total-jobs: u0, completed-jobs: u0, total-rating: u0, rating-count: u0, reputation-score: u0 }
      (map-get? user-profiles { user: user })
    ))
  )
    (map-set user-profiles 
      { user: user }
      (merge profile {
        total-jobs: (+ (get total-jobs profile) u1),
        completed-jobs: (if is-completion (+ (get completed-jobs profile) u1) (get completed-jobs profile))
      })
    )
  )
)

;; Public Functions

;; Create a new job posting
(define-public (create-job (title (string-ascii 100)) (description (string-ascii 500)) (budget uint) (deadline uint))
  (let (
    (job-id (var-get next-job-id))
    (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
  )
    (asserts! (>= budget MIN_JOB_AMOUNT) ERR_INVALID_AMOUNT)
    (asserts! (> deadline current-time) ERR_INVALID_PARAMS)
    (asserts! (> (len title) u0) ERR_INVALID_PARAMS)
    
    (map-set jobs
      { job-id: job-id }
      {
        employer: tx-sender,
        title: title,
        description: description,
        budget: budget,
        deadline: deadline,
        status: STATUS_OPEN,
        selected-bid-id: none,
        escrow-amount: u0,
        created-at: current-time
      }
    )
    
    (var-set next-job-id (+ job-id u1))
    (increment-user-jobs tx-sender false)
    (ok job-id)
  )
)

;; Submit a bid for a job
(define-public (submit-bid (job-id uint) (amount uint) (proposal (string-ascii 300)) (timeline uint))
  (let (
    (bid-id (var-get next-bid-id))
    (job (unwrap! (map-get? jobs { job-id: job-id }) ERR_JOB_NOT_FOUND))
    (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
  )
    (asserts! (is-eq (get status job) STATUS_OPEN) ERR_INVALID_STATUS)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= amount (get budget job)) ERR_INVALID_AMOUNT)
    (asserts! (> timeline u0) ERR_INVALID_PARAMS)
    (asserts! (> (len proposal) u0) ERR_INVALID_PARAMS)
    (asserts! (not (is-eq tx-sender (get employer job))) ERR_UNAUTHORIZED)
    
    (map-set bids
      { bid-id: bid-id }
      {
        job-id: job-id,
        worker: tx-sender,
        amount: amount,
        proposal: proposal,
        timeline: timeline,
        status: STATUS_OPEN,
        created-at: current-time
      }
    )
    
    (var-set next-bid-id (+ bid-id u1))
    (ok bid-id)
  )
)

;; Accept a bid and create contract
(define-public (accept-bid (job-id uint) (bid-id uint))
  (let (
    (job (unwrap! (map-get? jobs { job-id: job-id }) ERR_JOB_NOT_FOUND))
    (bid (unwrap! (map-get? bids { bid-id: bid-id }) ERR_BID_NOT_FOUND))
    (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
  )
    (asserts! (is-eq tx-sender (get employer job)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status job) STATUS_OPEN) ERR_INVALID_STATUS)
    (asserts! (is-eq (get job-id bid) job-id) ERR_INVALID_PARAMS)
    
    ;; Update job status
    (map-set jobs
      { job-id: job-id }
      (merge job {
        status: STATUS_IN_PROGRESS,
        selected-bid-id: (some bid-id)
      })
    )
    
    ;; Update bid status
    (map-set bids
      { bid-id: bid-id }
      (merge bid { status: STATUS_IN_PROGRESS })
    )
    
    ;; Create job contract
    (map-set job-contracts
      { job-id: job-id }
      {
        worker: (get worker bid),
        employer: (get employer job),
        amount: (get amount bid),
        start-date: current-time,
        completion-date: none,
        worker-rating: none,
        employer-rating: none
      }
    )
    
    (ok true)
  )
)

;; Fund escrow for accepted job
(define-public (fund-escrow (job-id uint))
  (let (
    (job (unwrap! (map-get? jobs { job-id: job-id }) ERR_JOB_NOT_FOUND))
    (contract (unwrap! (map-get? job-contracts { job-id: job-id }) ERR_JOB_NOT_FOUND))
    (escrow-amount (get amount contract))
  )
    (asserts! (is-eq tx-sender (get employer job)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status job) STATUS_IN_PROGRESS) ERR_INVALID_STATUS)
    (asserts! (is-eq (get escrow-amount job) u0) ERR_INVALID_STATUS)
    
    ;; Transfer STX to contract for escrow
    (try! (stx-transfer? escrow-amount tx-sender (as-contract tx-sender)))
    
    ;; Update job with escrow amount
    (map-set jobs
      { job-id: job-id }
      (merge job { escrow-amount: escrow-amount })
    )
    
    (ok true)
  )
)

;; Mark job as completed and release payment
(define-public (complete-job (job-id uint))
  (let (
    (job (unwrap! (map-get? jobs { job-id: job-id }) ERR_JOB_NOT_FOUND))
    (contract (unwrap! (map-get? job-contracts { job-id: job-id }) ERR_JOB_NOT_FOUND))
    (payment-amount (get escrow-amount job))
    (platform-fee (calculate-platform-fee payment-amount))
    (worker-payment (- payment-amount platform-fee))
    (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
  )
    (asserts! (is-eq tx-sender (get employer job)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status job) STATUS_IN_PROGRESS) ERR_INVALID_STATUS)
    (asserts! (> (get escrow-amount job) u0) ERR_INVALID_STATUS)
    
    ;; Transfer payment to worker
    (try! (as-contract (stx-transfer? worker-payment tx-sender (get worker contract))))
    
    ;; Transfer platform fee
    (try! (as-contract (stx-transfer? platform-fee tx-sender CONTRACT_OWNER)))
    (var-set platform-fee-pool (+ (var-get platform-fee-pool) platform-fee))
    
    ;; Update job status
    (map-set jobs
      { job-id: job-id }
      (merge job {
        status: STATUS_COMPLETED,
        escrow-amount: u0
      })
    )
    
    ;; Update contract completion
    (map-set job-contracts
      { job-id: job-id }
      (merge contract { completion-date: (some current-time) })
    )
    
    ;; Update user statistics
    (increment-user-jobs (get employer job) true)
    (increment-user-jobs (get worker contract) true)
    
    (ok true)
  )
)

;; Cancel job (only if no bids accepted)
(define-public (cancel-job (job-id uint))
  (let (
    (job (unwrap! (map-get? jobs { job-id: job-id }) ERR_JOB_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get employer job)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status job) STATUS_OPEN) ERR_INVALID_STATUS)
    
    (map-set jobs
      { job-id: job-id }
      (merge job { status: STATUS_CANCELLED })
    )
    
    (ok true)
  )
)

;; Rate worker after job completion
(define-public (rate-worker (job-id uint) (rating uint))
  (let (
    (job (unwrap! (map-get? jobs { job-id: job-id }) ERR_JOB_NOT_FOUND))
    (contract (unwrap! (map-get? job-contracts { job-id: job-id }) ERR_JOB_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get employer job)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status job) STATUS_COMPLETED) ERR_INVALID_STATUS)
    (asserts! (is-valid-rating rating) ERR_INVALID_RATING)
    (asserts! (is-none (get worker-rating contract)) ERR_ALREADY_EXISTS)
    
    ;; Update contract with rating
    (map-set job-contracts
      { job-id: job-id }
      (merge contract { worker-rating: (some rating) })
    )
    
    ;; Update worker reputation
    (update-user-reputation (get worker contract) rating)
    
    (ok true)
  )
)

;; Rate employer after job completion
(define-public (rate-employer (job-id uint) (rating uint))
  (let (
    (job (unwrap! (map-get? jobs { job-id: job-id }) ERR_JOB_NOT_FOUND))
    (contract (unwrap! (map-get? job-contracts { job-id: job-id }) ERR_JOB_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get worker contract)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status job) STATUS_COMPLETED) ERR_INVALID_STATUS)
    (asserts! (is-valid-rating rating) ERR_INVALID_RATING)
    (asserts! (is-none (get employer-rating contract)) ERR_ALREADY_EXISTS)
    
    ;; Update contract with rating
    (map-set job-contracts
      { job-id: job-id }
      (merge contract { employer-rating: (some rating) })
    )
    
    ;; Update employer reputation
    (update-user-reputation (get employer job) rating)
    
    (ok true)
  )
)

;; Read-only Functions

;; Get job details
(define-read-only (get-job (job-id uint))
  (map-get? jobs { job-id: job-id })
)

;; Get bid details
(define-read-only (get-bid (bid-id uint))
  (map-get? bids { bid-id: bid-id })
)

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles { user: user })
)

;; Get job contract details
(define-read-only (get-job-contract (job-id uint))
  (map-get? job-contracts { job-id: job-id })
)

;; Get current job ID counter
(define-read-only (get-next-job-id)
  (var-get next-job-id)
)

;; Get current bid ID counter
(define-read-only (get-next-bid-id)
  (var-get next-bid-id)
)

;; Get platform fee pool
(define-read-only (get-platform-fee-pool)
  (var-get platform-fee-pool)
)

;; Check if user can bid on job
(define-read-only (can-bid-on-job (job-id uint) (user principal))
  (match (map-get? jobs { job-id: job-id })
    job (and 
      (is-eq (get status job) STATUS_OPEN)
      (not (is-eq user (get employer job)))
    )
    false
  )
)

