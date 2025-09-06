;; Environmental Monitoring Station Contract
;; Handles registration, management, and data collection from environmental monitoring stations
;; Supports multi-site data collection with validation and access control

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-STATION-EXISTS (err u402))
(define-constant ERR-STATION-NOT-FOUND (err u403))
(define-constant ERR-INVALID-DATA (err u404))
(define-constant ERR-STATION-INACTIVE (err u405))
(define-constant ERR-INVALID-LOCATION (err u406))
(define-constant ERR-DUPLICATE-READING (err u407))
(define-constant ERR-INVALID-TIMESTAMP (err u408))

;; Station type constants
(define-constant STATION-TYPE-AIR-QUALITY u1)
(define-constant STATION-TYPE-WATER-QUALITY u2)
(define-constant STATION-TYPE-SOIL-MONITORING u3)
(define-constant STATION-TYPE-NOISE-MONITORING u4)
(define-constant STATION-TYPE-MULTI-PARAMETER u5)

;; Data type constants
(define-constant DATA-TYPE-PM25 u1)
(define-constant DATA-TYPE-PM10 u2)
(define-constant DATA-TYPE-CO2 u3)
(define-constant DATA-TYPE-NO2 u4)
(define-constant DATA-TYPE-SO2 u5)
(define-constant DATA-TYPE-OZONE u6)
(define-constant DATA-TYPE-PH u7)
(define-constant DATA-TYPE-DISSOLVED-OXYGEN u8)
(define-constant DATA-TYPE-TURBIDITY u9)
(define-constant DATA-TYPE-NOISE-LEVEL u10)
(define-constant DATA-TYPE-TEMPERATURE u11)
(define-constant DATA-TYPE-HUMIDITY u12)

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Station counter for generating unique IDs
(define-data-var station-counter uint u0)

;; Reading counter for generating unique reading IDs
(define-data-var reading-counter uint u0)

;; Station registry - maps station ID to station data
(define-map stations
  { station-id: (string-ascii 50) }
  {
    name: (string-ascii 100),
    location: { latitude: int, longitude: int },
    station-type: uint,
    owner: principal,
    operators: (list 10 principal),
    is-active: bool,
    created-at: uint,
    last-updated: uint,
    total-readings: uint
  }
)

;; Environmental readings - maps reading ID to reading data
(define-map environmental-readings
  { reading-id: uint }
  {
    station-id: (string-ascii 50),
    data-type: uint,
    value: uint,
    unit: (string-ascii 20),
    timestamp: uint,
    validator: principal,
    is-validated: bool,
    quality-score: uint
  }
)

;; Station readings index - maps station ID to list of reading IDs
(define-map station-readings-index
  { station-id: (string-ascii 50) }
  { reading-ids: (list 1000 uint) }
)

;; Daily aggregates - maps station ID and date to daily statistics
(define-map daily-aggregates
  { station-id: (string-ascii 50), date: uint, data-type: uint }
  {
    min-value: uint,
    max-value: uint,
    avg-value: uint,
    readings-count: uint,
    last-updated: uint
  }
)

;; Station operators - maps station ID and operator to permissions
(define-map station-operators
  { station-id: (string-ascii 50), operator: principal }
  {
    can-add-data: bool,
    can-validate: bool,
    added-at: uint,
    added-by: principal
  }
)

;; Register a new monitoring station
(define-public (register-station (station-id (string-ascii 50)) (name (string-ascii 100)) 
                                 (latitude int) (longitude int) (station-type uint))
  (let
    (
      (current-counter (var-get station-counter))
      (new-counter (+ current-counter u1))
    )
    (asserts! (is-valid-location latitude longitude) ERR-INVALID-LOCATION)
    (asserts! (is-valid-station-type station-type) ERR-INVALID-DATA)
    (asserts! (is-none (map-get? stations { station-id: station-id })) ERR-STATION-EXISTS)
    
    ;; Create new station
    (map-set stations
      { station-id: station-id }
      {
        name: name,
        location: { latitude: latitude, longitude: longitude },
        station-type: station-type,
        owner: tx-sender,
        operators: (list tx-sender),
        is-active: true,
        created-at: stacks-block-height,
        last-updated: stacks-block-height,
        total-readings: u0
      }
    )
    
    ;; Initialize readings index
    (map-set station-readings-index
      { station-id: station-id }
      { reading-ids: (list) }
    )
    
    ;; Add owner as operator with full permissions
    (map-set station-operators
      { station-id: station-id, operator: tx-sender }
      {
        can-add-data: true,
        can-validate: true,
        added-at: stacks-block-height,
        added-by: tx-sender
      }
    )
    
    (var-set station-counter new-counter)
    (ok station-id)
  )
)

;; Add an operator to a station
(define-public (add-station-operator (station-id (string-ascii 50)) (operator principal) 
                                     (can-add-data bool) (can-validate bool))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) ERR-STATION-NOT-FOUND))
    )
    (asserts! (is-station-owner station-id tx-sender) ERR-NOT-AUTHORIZED)
    
    (map-set station-operators
      { station-id: station-id, operator: operator }
      {
        can-add-data: can-add-data,
        can-validate: can-validate,
        added-at: stacks-block-height,
        added-by: tx-sender
      }
    )
    
    (ok true)
  )
)

;; Record environmental data
(define-public (record-environmental-data (station-id (string-ascii 50)) (data-type uint) 
                                          (value uint) (unit (string-ascii 20)) (timestamp uint))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) ERR-STATION-NOT-FOUND))
      (current-reading-counter (var-get reading-counter))
      (new-reading-id (+ current-reading-counter u1))
      (operator-perms (map-get? station-operators { station-id: station-id, operator: tx-sender }))
      (current-readings (default-to { reading-ids: (list) } 
                                   (map-get? station-readings-index { station-id: station-id })))
    )
    
    ;; Validate permissions and station status
    (asserts! (get is-active station) ERR-STATION-INACTIVE)
    (asserts! (or (is-station-owner station-id tx-sender)
                  (and (is-some operator-perms)
                       (get can-add-data (unwrap-panic operator-perms)))) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-data-type data-type) ERR-INVALID-DATA)
    (asserts! (> timestamp u0) ERR-INVALID-TIMESTAMP)
    (asserts! (<= timestamp stacks-block-height) ERR-INVALID-TIMESTAMP)
    
    ;; Create environmental reading
    (map-set environmental-readings
      { reading-id: new-reading-id }
      {
        station-id: station-id,
        data-type: data-type,
        value: value,
        unit: unit,
        timestamp: timestamp,
        validator: tx-sender,
        is-validated: (is-station-owner station-id tx-sender),
        quality-score: (calculate-quality-score value data-type)
      }
    )
    
    ;; Update readings index
    (map-set station-readings-index
      { station-id: station-id }
      { reading-ids: (unwrap! (as-max-len? (append (get reading-ids current-readings) new-reading-id) u1000) ERR-INVALID-DATA) }
    )
    
    ;; Update station statistics
    (map-set stations
      { station-id: station-id }
      (merge station { 
        last-updated: stacks-block-height,
        total-readings: (+ (get total-readings station) u1)
      })
    )
    
    ;; Update daily aggregates
    (update-daily-aggregates station-id data-type value timestamp)
    
    (var-set reading-counter new-reading-id)
    (ok new-reading-id)
  )
)

;; Validate a reading (for operators with validation permissions)
(define-public (validate-reading (reading-id uint))
  (let
    (
      (reading (unwrap! (map-get? environmental-readings { reading-id: reading-id }) ERR-INVALID-DATA))
      (station-id (get station-id reading))
      (operator-perms (map-get? station-operators { station-id: station-id, operator: tx-sender }))
    )
    (asserts! (or (is-station-owner station-id tx-sender)
                  (and (is-some operator-perms)
                       (get can-validate (unwrap-panic operator-perms)))) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-validated reading)) ERR-INVALID-DATA)
    
    (map-set environmental-readings
      { reading-id: reading-id }
      (merge reading { is-validated: true, validator: tx-sender })
    )
    
    (ok true)
  )
)

;; Deactivate a station
(define-public (deactivate-station (station-id (string-ascii 50)))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) ERR-STATION-NOT-FOUND))
    )
    (asserts! (is-station-owner station-id tx-sender) ERR-NOT-AUTHORIZED)
    
    (map-set stations
      { station-id: station-id }
      (merge station { is-active: false, last-updated: stacks-block-height })
    )
    
    (ok true)
  )
)

;; Reactivate a station
(define-public (reactivate-station (station-id (string-ascii 50)))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) ERR-STATION-NOT-FOUND))
    )
    (asserts! (is-station-owner station-id tx-sender) ERR-NOT-AUTHORIZED)
    
    (map-set stations
      { station-id: station-id }
      (merge station { is-active: true, last-updated: stacks-block-height })
    )
    
    (ok true)
  )
)

;; Read-only functions

;; Get station information
(define-read-only (get-station-info (station-id (string-ascii 50)))
  (map-get? stations { station-id: station-id })
)

;; Get reading information
(define-read-only (get-reading-info (reading-id uint))
  (map-get? environmental-readings { reading-id: reading-id })
)

;; Get station readings
(define-read-only (get-station-readings (station-id (string-ascii 50)))
  (map-get? station-readings-index { station-id: station-id })
)

;; Get daily aggregates
(define-read-only (get-daily-aggregate (station-id (string-ascii 50)) (date uint) (data-type uint))
  (map-get? daily-aggregates { station-id: station-id, date: date, data-type: data-type })
)

;; Get operator permissions
(define-read-only (get-operator-permissions (station-id (string-ascii 50)) (operator principal))
  (map-get? station-operators { station-id: station-id, operator: operator })
)

;; Check if principal is station owner
(define-read-only (is-station-owner (station-id (string-ascii 50)) (user principal))
  (match (map-get? stations { station-id: station-id })
    station (is-eq (get owner station) user)
    false
  )
)

;; Get total number of stations
(define-read-only (get-total-stations)
  (var-get station-counter)
)

;; Get total number of readings
(define-read-only (get-total-readings)
  (var-get reading-counter)
)

;; Private functions

;; Validate location coordinates
(define-private (is-valid-location (latitude int) (longitude int))
  (and (<= latitude 90000000) (>= latitude -90000000)
       (<= longitude 180000000) (>= longitude -180000000))
)

;; Validate station type
(define-private (is-valid-station-type (station-type uint))
  (and (>= station-type u1) (<= station-type u5))
)

;; Validate data type
(define-private (is-valid-data-type (data-type uint))
  (and (>= data-type u1) (<= data-type u12))
)

;; Calculate quality score based on value and type
(define-private (calculate-quality-score (value uint) (data-type uint))
  (if (or (is-eq data-type DATA-TYPE-PM25) (is-eq data-type DATA-TYPE-PM10))
      (if (<= value u50) u100 ;; Good air quality
          (if (<= value u100) u75 ;; Moderate
              (if (<= value u150) u50 ;; Unhealthy for sensitive
                  u25))) ;; Unhealthy
      ;; Default quality score for other data types
      u75
  )
)

;; Update daily aggregates
(define-private (update-daily-aggregates (station-id (string-ascii 50)) (data-type uint) 
                                       (value uint) (timestamp uint))
  (let
    (
      (date (/ timestamp u144)) ;; Approximate daily grouping
      (current-aggregate (map-get? daily-aggregates 
                                  { station-id: station-id, date: date, data-type: data-type }))
    )
    (match current-aggregate
      existing-agg
        (map-set daily-aggregates
          { station-id: station-id, date: date, data-type: data-type }
          {
            min-value: (if (< value (get min-value existing-agg)) value (get min-value existing-agg)),
            max-value: (if (> value (get max-value existing-agg)) value (get max-value existing-agg)),
            avg-value: (/ (+ (* (get avg-value existing-agg) (get readings-count existing-agg)) value)
                         (+ (get readings-count existing-agg) u1)),
            readings-count: (+ (get readings-count existing-agg) u1),
            last-updated: timestamp
          }
        )
      ;; Create new aggregate
      (map-set daily-aggregates
        { station-id: station-id, date: date, data-type: data-type }
        {
          min-value: value,
          max-value: value,
          avg-value: value,
          readings-count: u1,
          last-updated: timestamp
        }
      )
    )
    true
  )
)

