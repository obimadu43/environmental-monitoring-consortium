;; Environmental Pollution Tracker Contract
;; Manages pollution incident tracking, reporting, and remediation planning
;; Supports multi-stakeholder coordination and progress monitoring

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u601))
(define-constant ERR-INCIDENT-EXISTS (err u602))
(define-constant ERR-INCIDENT-NOT-FOUND (err u603))
(define-constant ERR-INVALID-DATA (err u604))
(define-constant ERR-INVALID-LOCATION (err u605))
(define-constant ERR-INVALID-STATUS (err u606))
(define-constant ERR-PLAN-NOT-FOUND (err u607))
(define-constant ERR-INSUFFICIENT-PERMISSIONS (err u608))
(define-constant ERR-INVALID-SEVERITY (err u609))
(define-constant ERR-INVALID-TIMESTAMP (err u610))

;; Pollution type constants
(define-constant POLLUTION-TYPE-AIR u1)
(define-constant POLLUTION-TYPE-WATER u2)
(define-constant POLLUTION-TYPE-SOIL u3)
(define-constant POLLUTION-TYPE-NOISE u4)
(define-constant POLLUTION-TYPE-CHEMICAL-SPILL u5)
(define-constant POLLUTION-TYPE-INDUSTRIAL-WASTE u6)
(define-constant POLLUTION-TYPE-RADIOACTIVE u7)
(define-constant POLLUTION-TYPE-THERMAL u8)

;; Severity level constants
(define-constant SEVERITY-LOW u1)
(define-constant SEVERITY-MODERATE u2)
(define-constant SEVERITY-HIGH u3)
(define-constant SEVERITY-CRITICAL u4)
(define-constant SEVERITY-EMERGENCY u5)

;; Incident status constants
(define-constant STATUS-REPORTED u1)
(define-constant STATUS-INVESTIGATING u2)
(define-constant STATUS-CONFIRMED u3)
(define-constant STATUS-REMEDIATION-PLANNED u4)
(define-constant STATUS-REMEDIATION-IN-PROGRESS u5)
(define-constant STATUS-REMEDIATION-COMPLETED u6)
(define-constant STATUS-CLOSED u7)
(define-constant STATUS-FALSE-REPORT u8)

;; Remediation plan status constants
(define-constant PLAN-STATUS-DRAFT u1)
(define-constant PLAN-STATUS-APPROVED u2)
(define-constant PLAN-STATUS-IN-PROGRESS u3)
(define-constant PLAN-STATUS-COMPLETED u4)
(define-constant PLAN-STATUS-FAILED u5)

;; Contract owner and governance
(define-data-var contract-owner principal tx-sender)
(define-data-var min-validators uint u3)

;; Counters for generating unique IDs
(define-data-var incident-counter uint u0)
(define-data-var plan-counter uint u0)
(define-data-var update-counter uint u0)

;; Pollution incidents registry
(define-map pollution-incidents
  { incident-id: (string-ascii 50) }
  {
    title: (string-ascii 200),
    description: (string-ascii 1000),
    location: { latitude: int, longitude: int },
    pollution-type: uint,
    severity: uint,
    status: uint,
    reported-by: principal,
    reported-at: uint,
    confirmed-by: (list 10 principal),
    estimated-impact-area: uint,
    estimated-affected-population: uint,
    source-identified: bool,
    source-description: (string-ascii 500),
    last-updated: uint
  }
)

;; Remediation plans registry
(define-map remediation-plans
  { plan-id: (string-ascii 50) }
  {
    incident-id: (string-ascii 50),
    title: (string-ascii 200),
    description: (string-ascii 1000),
    plan-status: uint,
    created-by: principal,
    created-at: uint,
    approved-by: (list 5 principal),
    estimated-cost: uint,
    estimated-duration: uint,
    start-date: uint,
    target-completion: uint,
    actual-completion: (optional uint),
    success-rate: uint,
    responsible-parties: (list 10 principal),
    last-updated: uint
  }
)

;; Progress updates for remediation plans
(define-map progress-updates
  { update-id: uint }
  {
    plan-id: (string-ascii 50),
    update-by: principal,
    update-at: uint,
    progress-percentage: uint,
    description: (string-ascii 500),
    evidence-hash: (optional (string-ascii 64)),
    next-milestone: (string-ascii 200),
    issues-encountered: (string-ascii 500)
  }
)

;; Incident validators - tracks who can validate/confirm incidents
(define-map incident-validators
  { validator: principal }
  {
    is-active: bool,
    added-by: principal,
    added-at: uint,
    validation-count: uint,
    reputation-score: uint
  }
)

;; Incident confirmations - tracks which validators confirmed which incidents
(define-map incident-confirmations
  { incident-id: (string-ascii 50), validator: principal }
  {
    confirmed-at: uint,
    confidence-level: uint,
    notes: (string-ascii 300)
  }
)

;; Plan approvals - tracks approvals for remediation plans
(define-map plan-approvals
  { plan-id: (string-ascii 50), approver: principal }
  {
    approved-at: uint,
    conditions: (string-ascii 500),
    budget-approved: uint
  }
)

;; Impact assessments
(define-map impact-assessments
  { incident-id: (string-ascii 50) }
  {
    environmental-damage: uint,
    economic-impact: uint,
    health-impact: uint,
    social-impact: uint,
    assessed-by: principal,
    assessed-at: uint,
    assessment-method: (string-ascii 100),
    confidence-level: uint
  }
)

;; Report a new pollution incident
(define-public (report-incident (incident-id (string-ascii 50)) (title (string-ascii 200))
                               (description (string-ascii 1000)) (latitude int) (longitude int)
                               (pollution-type uint) (severity uint))
  (let
    (
      (current-counter (var-get incident-counter))
      (new-counter (+ current-counter u1))
    )
    (asserts! (is-valid-location latitude longitude) ERR-INVALID-LOCATION)
    (asserts! (is-valid-pollution-type pollution-type) ERR-INVALID-DATA)
    (asserts! (is-valid-severity severity) ERR-INVALID-SEVERITY)
    (asserts! (is-none (map-get? pollution-incidents { incident-id: incident-id })) ERR-INCIDENT-EXISTS)
    
    ;; Create new incident
    (map-set pollution-incidents
      { incident-id: incident-id }
      {
        title: title,
        description: description,
        location: { latitude: latitude, longitude: longitude },
        pollution-type: pollution-type,
        severity: severity,
        status: STATUS-REPORTED,
        reported-by: tx-sender,
        reported-at: stacks-block-height,
        confirmed-by: (list),
        estimated-impact-area: u0,
        estimated-affected-population: u0,
        source-identified: false,
        source-description: "",
        last-updated: stacks-block-height
      }
    )
    
    (var-set incident-counter new-counter)
    (ok incident-id)
  )
)

;; Update incident details
(define-public (update-incident (incident-id (string-ascii 50)) (field (string-ascii 50)) 
                               (new-value (string-ascii 500)))
  (let
    (
      (incident (unwrap! (map-get? pollution-incidents { incident-id: incident-id }) ERR-INCIDENT-NOT-FOUND))
    )
    ;; Only reporter or validators can update
    (asserts! (or (is-eq tx-sender (get reported-by incident))
                  (is-incident-validator tx-sender)
                  (is-eq tx-sender (var-get contract-owner))) ERR-NOT-AUTHORIZED)
    
    ;; Update source description if field matches
    (if (is-eq field "source-description")
        (map-set pollution-incidents
          { incident-id: incident-id }
          (merge incident { 
            source-description: new-value,
            source-identified: true,
            last-updated: stacks-block-height
          })
        )
        ;; Could add more fields here
        false
    )
    
    (ok true)
  )
)

;; Confirm/validate an incident
(define-public (confirm-incident (incident-id (string-ascii 50)) (confidence-level uint) 
                                (notes (string-ascii 300)))
  (let
    (
      (incident (unwrap! (map-get? pollution-incidents { incident-id: incident-id }) ERR-INCIDENT-NOT-FOUND))
      (validator-info (unwrap! (map-get? incident-validators { validator: tx-sender }) ERR-NOT-AUTHORIZED))
    )
    (asserts! (get is-active validator-info) ERR-NOT-AUTHORIZED)
    (asserts! (<= confidence-level u100) ERR-INVALID-DATA)
    (asserts! (is-none (map-get? incident-confirmations 
                                { incident-id: incident-id, validator: tx-sender })) ERR-INVALID-DATA)
    
    ;; Record confirmation
    (map-set incident-confirmations
      { incident-id: incident-id, validator: tx-sender }
      {
        confirmed-at: stacks-block-height,
        confidence-level: confidence-level,
        notes: notes
      }
    )
    
    ;; Update validator stats
    (map-set incident-validators
      { validator: tx-sender }
      (merge validator-info { 
        validation-count: (+ (get validation-count validator-info) u1),
        reputation-score: (+ (get reputation-score validator-info) confidence-level)
      })
    )
    
    ;; Update incident confirmed list
    (let
      (
        (current-confirmed (get confirmed-by incident))
      )
      (map-set pollution-incidents
        { incident-id: incident-id }
        (merge incident { 
          confirmed-by: (unwrap! (as-max-len? (append current-confirmed tx-sender) u10) ERR-INVALID-DATA),
          status: (if (>= (len current-confirmed) (- (var-get min-validators) u1))
                      STATUS-CONFIRMED
                      (get status incident)),
          last-updated: stacks-block-height
        })
      )
    )
    
    (ok true)
  )
)

;; Create a remediation plan
(define-public (create-remediation-plan (plan-id (string-ascii 50)) (incident-id (string-ascii 50))
                                       (title (string-ascii 200)) (description (string-ascii 1000))
                                       (estimated-cost uint) (estimated-duration uint))
  (let
    (
      (incident (unwrap! (map-get? pollution-incidents { incident-id: incident-id }) ERR-INCIDENT-NOT-FOUND))
      (current-counter (var-get plan-counter))
      (new-counter (+ current-counter u1))
    )
    ;; Ensure incident is confirmed before planning
    (asserts! (>= (get status incident) STATUS-CONFIRMED) ERR-INVALID-STATUS)
    (asserts! (is-none (map-get? remediation-plans { plan-id: plan-id })) ERR-INCIDENT-EXISTS)
    
    ;; Create remediation plan
    (map-set remediation-plans
      { plan-id: plan-id }
      {
        incident-id: incident-id,
        title: title,
        description: description,
        plan-status: PLAN-STATUS-DRAFT,
        created-by: tx-sender,
        created-at: stacks-block-height,
        approved-by: (list),
        estimated-cost: estimated-cost,
        estimated-duration: estimated-duration,
        start-date: u0,
        target-completion: u0,
        actual-completion: none,
        success-rate: u0,
        responsible-parties: (list tx-sender),
        last-updated: stacks-block-height
      }
    )
    
    ;; Update incident status
    (map-set pollution-incidents
      { incident-id: incident-id }
      (merge incident { 
        status: STATUS-REMEDIATION-PLANNED,
        last-updated: stacks-block-height
      })
    )
    
    (var-set plan-counter new-counter)
    (ok plan-id)
  )
)

;; Approve a remediation plan
(define-public (approve-remediation-plan (plan-id (string-ascii 50)) (conditions (string-ascii 500))
                                        (budget-approved uint))
  (let
    (
      (plan (unwrap! (map-get? remediation-plans { plan-id: plan-id }) ERR-PLAN-NOT-FOUND))
    )
    ;; Only validators or contract owner can approve
    (asserts! (or (is-incident-validator tx-sender)
                  (is-eq tx-sender (var-get contract-owner))) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get plan-status plan) PLAN-STATUS-DRAFT) ERR-INVALID-STATUS)
    
    ;; Record approval
    (map-set plan-approvals
      { plan-id: plan-id, approver: tx-sender }
      {
        approved-at: stacks-block-height,
        conditions: conditions,
        budget-approved: budget-approved
      }
    )
    
    ;; Update plan with approval
    (let
      (
        (current-approved (get approved-by plan))
      )
      (map-set remediation-plans
        { plan-id: plan-id }
        (merge plan { 
          approved-by: (unwrap! (as-max-len? (append current-approved tx-sender) u5) ERR-INVALID-DATA),
          plan-status: PLAN-STATUS-APPROVED,
          last-updated: stacks-block-height
        })
      )
    )
    
    (ok true)
  )
)

;; Start remediation plan execution
(define-public (start-remediation-plan (plan-id (string-ascii 50)) (target-completion uint))
  (let
    (
      (plan (unwrap! (map-get? remediation-plans { plan-id: plan-id }) ERR-PLAN-NOT-FOUND))
      (incident-id (get incident-id plan))
      (incident (unwrap! (map-get? pollution-incidents { incident-id: incident-id }) ERR-INCIDENT-NOT-FOUND))
    )
    (asserts! (or (is-eq tx-sender (get created-by plan))
                  (is-incident-validator tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get plan-status plan) PLAN-STATUS-APPROVED) ERR-INVALID-STATUS)
    
    ;; Update plan to in-progress
    (map-set remediation-plans
      { plan-id: plan-id }
      (merge plan { 
        plan-status: PLAN-STATUS-IN-PROGRESS,
        start-date: stacks-block-height,
        target-completion: target-completion,
        last-updated: stacks-block-height
      })
    )
    
    ;; Update incident status
    (map-set pollution-incidents
      { incident-id: incident-id }
      (merge incident { 
        status: STATUS-REMEDIATION-IN-PROGRESS,
        last-updated: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Add progress update to remediation plan
(define-public (add-progress-update (plan-id (string-ascii 50)) (progress-percentage uint)
                                   (description (string-ascii 500)) (next-milestone (string-ascii 200))
                                   (issues-encountered (string-ascii 500)))
  (let
    (
      (plan (unwrap! (map-get? remediation-plans { plan-id: plan-id }) ERR-PLAN-NOT-FOUND))
      (current-update-counter (var-get update-counter))
      (new-update-id (+ current-update-counter u1))
    )
    (asserts! (or (is-eq tx-sender (get created-by plan))
                  (is-in-list tx-sender (get responsible-parties plan))) ERR-NOT-AUTHORIZED)
    (asserts! (<= progress-percentage u100) ERR-INVALID-DATA)
    
    ;; Create progress update
    (map-set progress-updates
      { update-id: new-update-id }
      {
        plan-id: plan-id,
        update-by: tx-sender,
        update-at: stacks-block-height,
        progress-percentage: progress-percentage,
        description: description,
        evidence-hash: none,
        next-milestone: next-milestone,
        issues-encountered: issues-encountered
      }
    )
    
    ;; Update plan if completed
    (if (is-eq progress-percentage u100)
        (begin
          (map-set remediation-plans
            { plan-id: plan-id }
            (merge plan { 
              plan-status: PLAN-STATUS-COMPLETED,
              actual-completion: (some stacks-block-height),
              success-rate: u100,
              last-updated: stacks-block-height
            })
          )
          ;; Update incident status
          (let
            (
              (incident-id (get incident-id plan))
              (incident (unwrap-panic (map-get? pollution-incidents { incident-id: incident-id })))
            )
            (map-set pollution-incidents
              { incident-id: incident-id }
              (merge incident { 
                status: STATUS-REMEDIATION-COMPLETED,
                last-updated: stacks-block-height
              })
            )
          )
        )
        (map-set remediation-plans
          { plan-id: plan-id }
          (merge plan { last-updated: stacks-block-height })
        )
    )
    
    (var-set update-counter new-update-id)
    (ok new-update-id)
  )
)

;; Add validator
(define-public (add-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? incident-validators { validator: validator })) ERR-INVALID-DATA)
    
    (map-set incident-validators
      { validator: validator }
      {
        is-active: true,
        added-by: tx-sender,
        added-at: stacks-block-height,
        validation-count: u0,
        reputation-score: u0
      }
    )
    
    (ok true)
  )
)

;; Create impact assessment
(define-public (create-impact-assessment (incident-id (string-ascii 50)) (environmental-damage uint)
                                        (economic-impact uint) (health-impact uint) (social-impact uint)
                                        (assessment-method (string-ascii 100)) (confidence-level uint))
  (let
    (
      (incident (unwrap! (map-get? pollution-incidents { incident-id: incident-id }) ERR-INCIDENT-NOT-FOUND))
    )
    (asserts! (is-incident-validator tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (<= confidence-level u100) ERR-INVALID-DATA)
    
    (map-set impact-assessments
      { incident-id: incident-id }
      {
        environmental-damage: environmental-damage,
        economic-impact: economic-impact,
        health-impact: health-impact,
        social-impact: social-impact,
        assessed-by: tx-sender,
        assessed-at: stacks-block-height,
        assessment-method: assessment-method,
        confidence-level: confidence-level
      }
    )
    
    (ok true)
  )
)

;; Read-only functions

;; Get incident information
(define-read-only (get-incident-info (incident-id (string-ascii 50)))
  (map-get? pollution-incidents { incident-id: incident-id })
)

;; Get remediation plan information
(define-read-only (get-plan-info (plan-id (string-ascii 50)))
  (map-get? remediation-plans { plan-id: plan-id })
)

;; Get progress update
(define-read-only (get-progress-update (update-id uint))
  (map-get? progress-updates { update-id: update-id })
)

;; Get validator information
(define-read-only (get-validator-info (validator principal))
  (map-get? incident-validators { validator: validator })
)

;; Get impact assessment
(define-read-only (get-impact-assessment (incident-id (string-ascii 50)))
  (map-get? impact-assessments { incident-id: incident-id })
)

;; Get incident confirmation
(define-read-only (get-incident-confirmation (incident-id (string-ascii 50)) (validator principal))
  (map-get? incident-confirmations { incident-id: incident-id, validator: validator })
)

;; Get plan approval
(define-read-only (get-plan-approval (plan-id (string-ascii 50)) (approver principal))
  (map-get? plan-approvals { plan-id: plan-id, approver: approver })
)

;; Get total incidents count
(define-read-only (get-total-incidents)
  (var-get incident-counter)
)

;; Get total plans count
(define-read-only (get-total-plans)
  (var-get plan-counter)
)

;; Check if user is validator
(define-read-only (is-incident-validator (user principal))
  (match (map-get? incident-validators { validator: user })
    validator-info (get is-active validator-info)
    false
  )
)

;; Private functions

;; Validate location coordinates
(define-private (is-valid-location (latitude int) (longitude int))
  (and (<= latitude 90000000) (>= latitude -90000000)
       (<= longitude 180000000) (>= longitude -180000000))
)

;; Validate pollution type
(define-private (is-valid-pollution-type (pollution-type uint))
  (and (>= pollution-type u1) (<= pollution-type u8))
)

;; Validate severity level
(define-private (is-valid-severity (severity uint))
  (and (>= severity u1) (<= severity u5))
)

;; Check if principal is in list
(define-private (is-in-list (item principal) (list-items (list 10 principal)))
  (is-some (index-of list-items item))
)

