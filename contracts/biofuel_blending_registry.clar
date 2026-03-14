;; title: biofuel_blending_registry
;; version: 1.0.0
;; summary: Smart contract for Biofuel Blending Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-BLEND u422)
(define-constant ERR-BLEND-EXISTS u409)

(define-data-var blend-counter uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map blends
  { blend-id: uint }
  {
    blend-name: (string-ascii 100),
    biodiesel-percentage: uint,
    conventional-fuel-percentage: uint,
    created-by: principal,
    created-at: uint,
    approved: bool
  }
)

(define-map blend-batches
  { batch-id: uint }
  {
    blend-id: uint,
    batch-volume: uint,
    producer: principal,
    produced-at: uint,
    quality-score: uint
  }
)

(define-map blend-approvers
  { approver: principal }
  { is-approved: bool }
)

(define-public (register-biofuel-blend (name (string-ascii 100)) (biodiesel uint) (conventional uint))
  (let
    (
      (new-id (var-get blend-counter))
      (total-percentage (+ biodiesel conventional))
    )
    (if (or (> biodiesel u100) (> conventional u100) (not (is-eq total-percentage u100)))
      (err ERR-INVALID-BLEND)
      (begin
        (map-set blends
          { blend-id: new-id }
          {
            blend-name: name,
            biodiesel-percentage: biodiesel,
            conventional-fuel-percentage: conventional,
            created-by: tx-sender,
            created-at: burn-block-height,
            approved: false
          }
        )
        (var-set blend-counter (+ new-id u1))
        (ok new-id)
      )
    )
  )
)

(define-public (approve-blend (blend-id uint))
  (let
    (
      (blend (map-get? blends { blend-id: blend-id }))
      (sender-approved (map-get? blend-approvers { approver: tx-sender }))
    )
    (if (is-none blend)
      (err ERR-NOT-FOUND)
      (if (or (is-none sender-approved) (not (get is-approved (unwrap-panic sender-approved))))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set blends
            { blend-id: blend-id }
            (merge (unwrap-panic blend) { approved: true })
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (record-batch (blend-id uint) (volume uint) (quality uint))
  (let
    (
      (blend (map-get? blends { blend-id: blend-id }))
      (batch-id (var-get blend-counter))
    )
    (if (is-none blend)
      (err ERR-NOT-FOUND)
      (begin
        (map-set blend-batches
          { batch-id: batch-id }
          {
            blend-id: blend-id,
            batch-volume: volume,
            producer: tx-sender,
            produced-at: burn-block-height,
            quality-score: quality
          }
        )
        (var-set blend-counter (+ batch-id u1))
        (ok batch-id)
      )
    )
  )
)

(define-public (add-approver (approver principal))
  (if (not (is-eq tx-sender (var-get contract-owner)))
    (err ERR-UNAUTHORIZED)
    (begin
      (map-set blend-approvers { approver: approver } { is-approved: true })
      (ok true)
    )
  )
)

(define-public (remove-approver (approver principal))
  (if (not (is-eq tx-sender (var-get contract-owner)))
    (err ERR-UNAUTHORIZED)
    (begin
      (map-set blend-approvers { approver: approver } { is-approved: false })
      (ok true)
    )
  )
)

(define-read-only (get-blend (blend-id uint))
  (map-get? blends { blend-id: blend-id })
)

(define-read-only (get-batch (batch-id uint))
  (map-get? blend-batches { batch-id: batch-id })
)

(define-read-only (get-total-blends)
  (ok (var-get blend-counter))
)
