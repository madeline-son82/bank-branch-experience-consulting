(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-JOURNEY (err u101))
(define-constant ERR-JOURNEY-NOT-FOUND (err u102))
(define-constant ERR-INVALID-SCORE (err u103))

(define-data-var next-journey-id uint u0)
(define-data-var next-touchpoint-id uint u0)

(define-map customer-journeys
  { journey-id: uint }
  {
    branch-location: (string-ascii 100),
    customer-segment: (string-ascii 50),
    journey-date: uint,
    satisfaction-score: uint,
    touchpoints-count: uint,
    environment-rating: uint,
    staff-performance: uint,
    technology-integration: uint,
    analyst: principal,
    completed: bool
  }
)

(define-map touchpoints
  { touchpoint-id: uint }
  {
    journey-id: uint,
    sequence: uint,
    touchpoint-type: (string-ascii 50),
    description: (string-ascii 200),
    interaction-time: uint,
    effectiveness-score: uint,
    notes: (string-ascii 150)
  }
)

(define-map environment-assessments
  { journey-id: uint }
  {
    cleanliness-score: uint,
    design-score: uint,
    accessibility-score: uint,
    ambiance-score: uint,
    waiting-area-quality: uint,
    assessment-date: uint
  }
)

(define-map training-recommendations
  { journey-id: uint }
  {
    training-needs: (string-ascii 200),
    priority-level: uint,
    recommended-focus: (string-ascii 100),
    implementation-deadline: uint,
    status: (string-ascii 20)
  }
)

(define-public (create-customer-journey
  (branch-location (string-ascii 100))
  (customer-segment (string-ascii 50)))
  (let ((journey-id (var-get next-journey-id)))
    (asserts! (> (len branch-location) u0) ERR-INVALID-JOURNEY)
    (asserts! (> (len customer-segment) u0) ERR-INVALID-JOURNEY)
    (map-set customer-journeys
      { journey-id: journey-id }
      {
        branch-location: branch-location,
        customer-segment: customer-segment,
        journey-date: burn-block-height,
        satisfaction-score: u0,
        touchpoints-count: u0,
        environment-rating: u0,
        staff-performance: u0,
        technology-integration: u0,
        analyst: tx-sender,
        completed: false
      }
    )
    (var-set next-journey-id (+ journey-id u1))
    (ok journey-id)
  )
)

(define-public (add-touchpoint
  (journey-id uint)
  (touchpoint-type (string-ascii 50))
  (description (string-ascii 200))
  (interaction-time uint)
  (effectiveness-score uint))
  (let ((touchpoint-id (var-get next-touchpoint-id)))
    (asserts! (is-some (map-get? customer-journeys { journey-id: journey-id })) ERR-JOURNEY-NOT-FOUND)
    (asserts! (and (>= effectiveness-score u1) (<= effectiveness-score u10)) ERR-INVALID-SCORE)
    (map-set touchpoints
      { touchpoint-id: touchpoint-id }
      {
        journey-id: journey-id,
        sequence: (var-get next-touchpoint-id),
        touchpoint-type: touchpoint-type,
        description: description,
        interaction-time: interaction-time,
        effectiveness-score: effectiveness-score,
        notes: ""
      }
    )
    (var-set next-touchpoint-id (+ touchpoint-id u1))
    (ok touchpoint-id)
  )
)

(define-public (assess-environment
  (journey-id uint)
  (cleanliness uint)
  (design uint))
  (let ((journey (map-get? customer-journeys { journey-id: journey-id })))
    (asserts! (is-some journey) ERR-JOURNEY-NOT-FOUND)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (and (>= cleanliness u1) (<= cleanliness u100)) ERR-INVALID-SCORE)
    (asserts! (and (>= design u1) (<= design u100)) ERR-INVALID-SCORE)
    (map-set environment-assessments
      { journey-id: journey-id }
      {
        cleanliness-score: cleanliness,
        design-score: design,
        accessibility-score: u0,
        ambiance-score: u0,
        waiting-area-quality: u0,
        assessment-date: burn-block-height
      }
    )
    (ok true)
  )
)

(define-public (complete-journey
  (journey-id uint)
  (satisfaction-score uint)
  (environment-rating uint)
  (staff-performance uint)
  (technology-integration uint))
  (let ((journey (map-get? customer-journeys { journey-id: journey-id })))
    (asserts! (is-some journey) ERR-JOURNEY-NOT-FOUND)
    (asserts! (and (>= satisfaction-score u1) (<= satisfaction-score u100)) ERR-INVALID-SCORE)
    (asserts! (and (>= environment-rating u1) (<= environment-rating u100)) ERR-INVALID-SCORE)
    (asserts! (and (>= staff-performance u1) (<= staff-performance u100)) ERR-INVALID-SCORE)
    (let ((current-journey (unwrap! journey ERR-JOURNEY-NOT-FOUND)))
      (map-set customer-journeys
        { journey-id: journey-id }
        (merge current-journey {
          satisfaction-score: satisfaction-score,
          environment-rating: environment-rating,
          staff-performance: staff-performance,
          technology-integration: technology-integration,
          completed: true
        })
      )
      (ok true)
    )
  )
)

(define-public (recommend-training
  (journey-id uint)
  (training-needs (string-ascii 200))
  (focus (string-ascii 100))
  (deadline uint)
  (priority uint))
  (asserts! (is-some (map-get? customer-journeys { journey-id: journey-id })) ERR-JOURNEY-NOT-FOUND)
  (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
  (asserts! (and (>= priority u1) (<= priority u5)) ERR-INVALID-SCORE)
  (map-set training-recommendations
    { journey-id: journey-id }
    {
      training-needs: training-needs,
      priority-level: priority,
      recommended-focus: focus,
      implementation-deadline: deadline,
      status: "pending"
    }
  )
  (ok true)
)

(define-read-only (get-journey (journey-id uint))
  (map-get? customer-journeys { journey-id: journey-id })
)

(define-read-only (get-touchpoint (touchpoint-id uint))
  (map-get? touchpoints { touchpoint-id: touchpoint-id })
)

(define-read-only (get-environment-assessment (journey-id uint))
  (map-get? environment-assessments { journey-id: journey-id })
)

(define-read-only (get-training-recommendation (journey-id uint))
  (map-get? training-recommendations { journey-id: journey-id })
)
