;; title: defense_contractor_registry
;; version: 1.0.0
;; summary: Smart contract for Defense Contractor Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-STATUS u400)
(define-constant CONTRACT-OWNER tx-sender)

(define-map contractors
  { contractor-id: uint }
  {
    name: (string-ascii 100),
    clearance-level: uint,
    status: (string-ascii 20),
    registered-at: uint,
    compliance-score: uint
  }
)

(define-map contractor-approvals
  { contractor-id: uint }
  {
    approved-by: principal,
    approval-date: uint
  }
)

(define-data-var next-contractor-id uint u1000)
(define-data-var total-registered uint u0)

(define-public (register-contractor (name (string-ascii 100)) (clearance-level uint))
  (let
    (
      (new-id (var-get next-contractor-id))
    )
    (if (and (> (len name) u0) (<= clearance-level u5))
      (begin
        (map-set contractors
          { contractor-id: new-id }
          {
            name: name,
            clearance-level: clearance-level,
            status: "pending",
            registered-at: burn-block-height,
            compliance-score: u75
          }
        )
        (var-set next-contractor-id (+ new-id u1))
        (var-set total-registered (+ (var-get total-registered) u1))
        (ok new-id)
      )
      (err ERR-INVALID-STATUS)
    )
  )
)

(define-public (approve-contractor (contractor-id uint))
  (if (is-eq tx-sender CONTRACT-OWNER)
    (let
      (
        (contractor (map-get? contractors { contractor-id: contractor-id }))
      )
      (if (is-some contractor)
        (begin
          (map-set contractor-approvals
            { contractor-id: contractor-id }
            {
              approved-by: tx-sender,
              approval-date: burn-block-height
            }
          )
          (map-set contractors
            { contractor-id: contractor-id }
            (merge (unwrap! contractor (err ERR-NOT-FOUND)) { status: "approved" })
          )
          (ok true)
        )
        (err ERR-NOT-FOUND)
      )
    )
    (err ERR-UNAUTHORIZED)
  )
)

(define-public (update-compliance-score (contractor-id uint) (new-score uint))
  (if (is-eq tx-sender CONTRACT-OWNER)
    (let
      (
        (contractor (map-get? contractors { contractor-id: contractor-id }))
      )
      (if (is-some contractor)
        (if (<= new-score u100)
          (begin
            (map-set contractors
              { contractor-id: contractor-id }
              (merge (unwrap! contractor (err ERR-NOT-FOUND)) { compliance-score: new-score })
            )
            (ok true)
          )
          (err ERR-INVALID-STATUS)
        )
        (err ERR-NOT-FOUND)
      )
    )
    (err ERR-UNAUTHORIZED)
  )
)

(define-public (revoke-contractor (contractor-id uint))
  (if (is-eq tx-sender CONTRACT-OWNER)
    (let
      (
        (contractor (map-get? contractors { contractor-id: contractor-id }))
      )
      (if (is-some contractor)
        (begin
          (map-set contractors
            { contractor-id: contractor-id }
            (merge (unwrap! contractor (err ERR-NOT-FOUND)) { status: "revoked" })
          )
          (ok true)
        )
        (err ERR-NOT-FOUND)
      )
    )
    (err ERR-UNAUTHORIZED)
  )
)

(define-read-only (get-contractor (contractor-id uint))
  (map-get? contractors { contractor-id: contractor-id })
)

(define-read-only (get-approval-status (contractor-id uint))
  (map-get? contractor-approvals { contractor-id: contractor-id })
)

(define-read-only (get-registry-stats)
  {
    total-contractors: (var-get total-registered),
    next-id: (var-get next-contractor-id)
  }
)
