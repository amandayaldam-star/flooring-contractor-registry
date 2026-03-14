;; title: flooring_contractor_registry
;; version: 1.0.0
;; summary: Smart contract for Flooring Contractor Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-LICENSE u400)

(define-data-var contract-owner principal tx-sender)
(define-data-var next-contractor-id uint u1)

(define-map contractors
  { id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    specialization: (string-ascii 100),
    experience-years: uint,
    hourly-rate: uint,
    rating: uint,
    created-at: uint,
    active: bool
  }
)

(define-map contractor-by-license
  { license: (string-ascii 50) }
  { id: uint }
)

(define-map reviews
  { contractor-id: uint, reviewer: principal }
  { rating: uint, comment: (string-ascii 200), timestamp: uint }
)

(define-read-only (get-contractor (id uint))
  (map-get? contractors { id: id })
)

(define-read-only (get-contractor-by-license (license (string-ascii 50)))
  (map-get? contractor-by-license { license: license })
)

(define-read-only (get-review (contractor-id uint) (reviewer principal))
  (map-get? reviews { contractor-id: contractor-id, reviewer: reviewer })
)

(define-public (register-contractor
  (name (string-ascii 100))
  (license-number (string-ascii 50))
  (specialization (string-ascii 100))
  (experience-years uint)
  (hourly-rate uint)
)
  (let (
    (contractor-id (var-get next-contractor-id))
    (existing-license (map-get? contractor-by-license { license: license-number }))
  )
    (if (is-some existing-license)
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set contractors
          { id: contractor-id }
          {
            owner: tx-sender,
            name: name,
            license-number: license-number,
            specialization: specialization,
            experience-years: experience-years,
            hourly-rate: hourly-rate,
            rating: u0,
            created-at: burn-block-height,
            active: true
          }
        )
        (map-set contractor-by-license
          { license: license-number }
          { id: contractor-id }
        )
        (var-set next-contractor-id (+ contractor-id u1))
        (ok contractor-id)
      )
    )
  )
)

(define-public (update-hourly-rate (id uint) (new-rate uint))
  (let (
    (contractor (map-get? contractors { id: id }))
  )
    (match contractor
      contractor-data (
        if (is-eq (get owner contractor-data) tx-sender)
          (begin
            (map-set contractors
              { id: id }
              (merge contractor-data { hourly-rate: new-rate })
            )
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (deactivate-contractor (id uint))
  (let (
    (contractor (map-get? contractors { id: id }))
  )
    (match contractor
      contractor-data (
        if (is-eq (get owner contractor-data) tx-sender)
          (begin
            (map-set contractors
              { id: id }
              (merge contractor-data { active: false })
            )
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (submit-review
  (contractor-id uint)
  (rating uint)
  (comment (string-ascii 200))
)
  (let (
    (contractor (map-get? contractors { id: contractor-id }))
  )
    (if (is-none contractor)
      (err ERR-NOT-FOUND)
      (begin
        (map-set reviews
          { contractor-id: contractor-id, reviewer: tx-sender }
          { rating: rating, comment: comment, timestamp: burn-block-height }
        )
        (ok true)
      )
    )
  )
)
