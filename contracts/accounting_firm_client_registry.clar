;; title: accounting_firm_client_registry
;; version: 1.0.0
;; summary: Smart contract for Accounting Firm Client Registry

(define-constant contract-owner tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-DUPLICATE-CLIENT u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var total-clients uint u0)
(define-data-var client-counter uint u0)

(define-map clients
  { client-id: uint }
  {
    name: (string-ascii 100),
    email: (string-ascii 100),
    tax-id: (string-ascii 20),
    status: (string-ascii 20),
    created-at: uint,
    updated-at: uint
  }
)

(define-map client-lookup
  { email: (string-ascii 100) }
  { client-id: uint }
)

(define-map service-assignments
  { client-id: uint }
  {
    services: (string-ascii 200),
    start-date: uint,
    hourly-rate: uint
  }
)

(define-private (is-owner)
  (is-eq tx-sender contract-owner)
)

(define-public (register-client (name (string-ascii 100)) (email (string-ascii 100)) (tax-id (string-ascii 20)))
  (let ((client-id (+ (var-get client-counter) u1)))
    (if (is-some (map-get? client-lookup { email: email }))
      (err ERR-DUPLICATE-CLIENT)
      (begin
        (map-set clients
          { client-id: client-id }
          {
            name: name,
            email: email,
            tax-id: tax-id,
            status: "active",
            created-at: burn-block-height,
            updated-at: burn-block-height
          }
        )
        (map-set client-lookup
          { email: email }
          { client-id: client-id }
        )
        (var-set client-counter client-id)
        (var-set total-clients (+ (var-get total-clients) u1))
        (ok client-id)
      )
    )
  )
)

(define-public (update-client-status (client-id uint) (new-status (string-ascii 20)))
  (if (not (is-owner))
    (err ERR-UNAUTHORIZED)
    (match (map-get? clients { client-id: client-id })
      client
      (begin
        (map-set clients
          { client-id: client-id }
          (merge client { status: new-status, updated-at: burn-block-height })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (assign-service (client-id uint) (services (string-ascii 200)) (hourly-rate uint))
  (if (not (is-owner))
    (err ERR-UNAUTHORIZED)
    (match (map-get? clients { client-id: client-id })
      client
      (begin
        (map-set service-assignments
          { client-id: client-id }
          {
            services: services,
            start-date: burn-block-height,
            hourly-rate: hourly-rate
          }
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (deactivate-client (client-id uint))
  (if (not (is-owner))
    (err ERR-UNAUTHORIZED)
    (match (map-get? clients { client-id: client-id })
      client
      (begin
        (map-set clients
          { client-id: client-id }
          (merge client { status: "inactive", updated-at: burn-block-height })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-client (client-id uint))
  (map-get? clients { client-id: client-id })
)

(define-read-only (get-client-by-email (email (string-ascii 100)))
  (match (map-get? client-lookup { email: email })
    lookup
    (map-get? clients { client-id: (get client-id lookup) })
    none
  )
)

(define-read-only (get-client-service (client-id uint))
  (map-get? service-assignments { client-id: client-id })
)

(define-read-only (get-total-clients)
  (ok (var-get total-clients))
)
