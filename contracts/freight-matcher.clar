;; freight-matcher
;; Logistics marketplace matching shippers with carriers for freight transportation

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-INVALID-STATUS (err u102))
(define-constant ERR-INVALID-WEIGHT (err u103))
(define-constant ERR-ALREADY-MATCHED (err u104))
(define-constant ERR-CAPACITY-UNAVAILABLE (err u105))

;; Status codes
(define-constant SHIPMENT-PENDING u1)
(define-constant SHIPMENT-MATCHED u2)
(define-constant SHIPMENT-IN-TRANSIT u3)
(define-constant SHIPMENT-DELIVERED u4)
(define-constant SHIPMENT-CANCELLED u5)

(define-constant CAPACITY-AVAILABLE u1)
(define-constant CAPACITY-RESERVED u2)
(define-constant CAPACITY-IN-USE u3)
(define-constant CAPACITY-COMPLETED u4)

(define-constant MATCH-PENDING u1)
(define-constant MATCH-CONFIRMED u2)
(define-constant MATCH-IN-PROGRESS u3)
(define-constant MATCH-COMPLETED u4)
(define-constant MATCH-CANCELLED u5)

(define-constant PAYMENT-PENDING u1)
(define-constant PAYMENT-COMPLETED u2)
(define-constant PAYMENT-REFUNDED u3)

;; Data vars
(define-data-var shipment-nonce uint u0)
(define-data-var capacity-nonce uint u0)
(define-data-var match-nonce uint u0)
(define-data-var tracking-nonce uint u0)
(define-data-var payment-nonce uint u0)

;; Data maps
(define-map shipments
  { shipment-id: uint }
  {
    shipper: principal,
    origin: (string-ascii 100),
    destination: (string-ascii 100),
    weight: uint,
    cargo-type: (string-ascii 50),
    status: uint,
    created-at: uint
  }
)

(define-map capacity
  { capacity-id: uint }
  {
    carrier: principal,
    vehicle-type: (string-ascii 50),
    max-weight: uint,
    available-from: uint,
    available-until: uint,
    route: (string-ascii 100),
    status: uint,
    created-at: uint
  }
)

(define-map matches
  { match-id: uint }
  {
    shipment-id: uint,
    capacity-id: uint,
    agreed-price: uint,
    pickup-time: (optional uint),
    delivery-time: (optional uint),
    status: uint,
    created-at: uint
  }
)

(define-map tracking-events
  { event-id: uint }
  {
    match-id: uint,
    location: (string-ascii 100),
    event-type: (string-ascii 50),
    timestamp: uint,
    recorded-by: principal
  }
)

(define-map payments
  { payment-id: uint }
  {
    match-id: uint,
    amount: uint,
    payment-date: uint,
    status: uint,
    payer: principal,
    payee: principal
  }
)

(define-map shipper-registry { shipper: principal } { registered: bool, created-at: uint })
(define-map carrier-registry { carrier: principal } { registered: bool, created-at: uint })

;; Private functions
(define-private (is-owner) (is-eq tx-sender CONTRACT-OWNER))
(define-private (is-shipper (p principal)) 
  (default-to false (get registered (map-get? shipper-registry { shipper: p }))))
(define-private (is-carrier (p principal)) 
  (default-to false (get registered (map-get? carrier-registry { carrier: p }))))

;; Register as shipper
(define-public (register-shipper)
  (begin
    (map-set shipper-registry { shipper: tx-sender } { registered: true, created-at: block-height })
    (ok true)
  )
)

;; Register as carrier
(define-public (register-carrier)
  (begin
    (map-set carrier-registry { carrier: tx-sender } { registered: true, created-at: block-height })
    (ok true)
  )
)

;; Create shipment
(define-public (create-shipment
  (origin (string-ascii 100))
  (destination (string-ascii 100))
  (weight uint)
  (cargo-type (string-ascii 50)))
  (let ((sid (+ (var-get shipment-nonce) u1)))
    (asserts! (> weight u0) ERR-INVALID-WEIGHT)
    (map-set shipments { shipment-id: sid }
      {
        shipper: tx-sender,
        origin: origin,
        destination: destination,
        weight: weight,
        cargo-type: cargo-type,
        status: SHIPMENT-PENDING,
        created-at: block-height
      })
    (var-set shipment-nonce sid)
    (ok sid)
  )
)

;; Register capacity
(define-public (register-capacity
  (vehicle-type (string-ascii 50))
  (max-weight uint)
  (available-from uint)
  (available-until uint)
  (route (string-ascii 100)))
  (let ((cid (+ (var-get capacity-nonce) u1)))
    (asserts! (> max-weight u0) ERR-INVALID-WEIGHT)
    (asserts! (> available-until available-from) ERR-INVALID-STATUS)
    (map-set capacity { capacity-id: cid }
      {
        carrier: tx-sender,
        vehicle-type: vehicle-type,
        max-weight: max-weight,
        available-from: available-from,
        available-until: available-until,
        route: route,
        status: CAPACITY-AVAILABLE,
        created-at: block-height
      })
    (var-set capacity-nonce cid)
    (ok cid)
  )
)

;; Create match
(define-public (create-match
  (shipment-id uint)
  (capacity-id uint)
  (agreed-price uint))
  (let 
    (
      (mid (+ (var-get match-nonce) u1))
      (shipment (unwrap! (map-get? shipments { shipment-id: shipment-id }) ERR-NOT-FOUND))
      (cap (unwrap! (map-get? capacity { capacity-id: capacity-id }) ERR-NOT-FOUND))
    )
    (asserts! (is-eq (get status shipment) SHIPMENT-PENDING) ERR-ALREADY-MATCHED)
    (asserts! (is-eq (get status cap) CAPACITY-AVAILABLE) ERR-CAPACITY-UNAVAILABLE)
    (asserts! (>= (get max-weight cap) (get weight shipment)) ERR-INVALID-WEIGHT)
    
    (map-set matches { match-id: mid }
      {
        shipment-id: shipment-id,
        capacity-id: capacity-id,
        agreed-price: agreed-price,
        pickup-time: none,
        delivery-time: none,
        status: MATCH-CONFIRMED,
        created-at: block-height
      })
    
    (map-set shipments { shipment-id: shipment-id }
      (merge shipment { status: SHIPMENT-MATCHED }))
    
    (map-set capacity { capacity-id: capacity-id }
      (merge cap { status: CAPACITY-RESERVED }))
    
    (var-set match-nonce mid)
    (ok mid)
  )
)

;; Update match status
(define-public (update-match-status 
  (match-id uint) 
  (new-status uint)
  (pickup-time (optional uint))
  (delivery-time (optional uint)))
  (let ((match (unwrap! (map-get? matches { match-id: match-id }) ERR-NOT-FOUND)))
    (asserts! (or (is-owner) 
                  (is-eq tx-sender (get shipper (unwrap! (map-get? shipments { shipment-id: (get shipment-id match) }) ERR-NOT-FOUND)))
                  (is-eq tx-sender (get carrier (unwrap! (map-get? capacity { capacity-id: (get capacity-id match) }) ERR-NOT-FOUND))))
              ERR-NOT-AUTHORIZED)
    (asserts! (and (>= new-status u1) (<= new-status u5)) ERR-INVALID-STATUS)
    
    (map-set matches { match-id: match-id }
      (merge match { 
        status: new-status, 
        pickup-time: pickup-time,
        delivery-time: delivery-time
      }))
    (ok true)
  )
)

;; Record tracking event
(define-public (record-tracking
  (match-id uint)
  (location (string-ascii 100))
  (event-type (string-ascii 50)))
  (let 
    (
      (eid (+ (var-get tracking-nonce) u1))
      (match (unwrap! (map-get? matches { match-id: match-id }) ERR-NOT-FOUND))
    )
    (map-set tracking-events { event-id: eid }
      {
        match-id: match-id,
        location: location,
        event-type: event-type,
        timestamp: block-height,
        recorded-by: tx-sender
      })
    (var-set tracking-nonce eid)
    (ok eid)
  )
)

;; Record payment
(define-public (record-payment
  (match-id uint)
  (amount uint)
  (payee principal))
  (let 
    (
      (pid (+ (var-get payment-nonce) u1))
      (match (unwrap! (map-get? matches { match-id: match-id }) ERR-NOT-FOUND))
    )
    (asserts! (> amount u0) ERR-INVALID-WEIGHT)
    (map-set payments { payment-id: pid }
      {
        match-id: match-id,
        amount: amount,
        payment-date: block-height,
        status: PAYMENT-COMPLETED,
        payer: tx-sender,
        payee: payee
      })
    (var-set payment-nonce pid)
    (ok pid)
  )
)

;; Update shipment status
(define-public (update-shipment-status (shipment-id uint) (new-status uint))
  (let ((shipment (unwrap! (map-get? shipments { shipment-id: shipment-id }) ERR-NOT-FOUND)))
    (asserts! (or (is-owner) (is-eq tx-sender (get shipper shipment))) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= new-status u1) (<= new-status u5)) ERR-INVALID-STATUS)
    (map-set shipments { shipment-id: shipment-id } (merge shipment { status: new-status }))
    (ok true)
  )
)

;; Update capacity status
(define-public (update-capacity-status (capacity-id uint) (new-status uint))
  (let ((cap (unwrap! (map-get? capacity { capacity-id: capacity-id }) ERR-NOT-FOUND)))
    (asserts! (or (is-owner) (is-eq tx-sender (get carrier cap))) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= new-status u1) (<= new-status u4)) ERR-INVALID-STATUS)
    (map-set capacity { capacity-id: capacity-id } (merge cap { status: new-status }))
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-shipment (shipment-id uint))
  (map-get? shipments { shipment-id: shipment-id })
)

(define-read-only (get-capacity (capacity-id uint))
  (map-get? capacity { capacity-id: capacity-id })
)

(define-read-only (get-match (match-id uint))
  (map-get? matches { match-id: match-id })
)

(define-read-only (get-tracking-event (event-id uint))
  (map-get? tracking-events { event-id: event-id })
)

(define-read-only (get-payment (payment-id uint))
  (map-get? payments { payment-id: payment-id })
)

(define-read-only (is-registered-shipper (p principal))
  (is-shipper p)
)

(define-read-only (is-registered-carrier (p principal))
  (is-carrier p)
)

(define-read-only (get-shipment-count) (var-get shipment-nonce))
(define-read-only (get-capacity-count) (var-get capacity-nonce))
(define-read-only (get-match-count) (var-get match-nonce))
(define-read-only (get-tracking-count) (var-get tracking-nonce))
(define-read-only (get-payment-count) (var-get payment-nonce))


;; title: freight-matcher
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

