(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_PROPERTY_NOT_FOUND (err u101))
(define-constant ERR_PROPERTY_ALREADY_EXISTS (err u102))
(define-constant ERR_INSUFFICIENT_DEPOSIT (err u103))
(define-constant ERR_PROPERTY_NOT_AVAILABLE (err u104))
(define-constant ERR_RENTAL_NOT_FOUND (err u105))
(define-constant ERR_RENTAL_EXPIRED (err u106))
(define-constant ERR_RENTAL_ACTIVE (err u107))
(define-constant ERR_NOT_TENANT (err u108))
(define-constant ERR_INVALID_DURATION (err u109))
(define-constant ERR_TRANSFER_FAILED (err u110))
(define-constant ERR_RATING_EXISTS (err u111))
(define-constant ERR_INVALID_RATING (err u112))
(define-constant ERR_RENTAL_NOT_COMPLETED (err u113))
(define-constant ERR_CANNOT_RATE_SELF (err u114))
(define-constant ERR_MAINTENANCE_NOT_FOUND (err u115))
(define-constant ERR_INVALID_PRIORITY (err u116))
(define-constant ERR_REQUEST_ALREADY_COMPLETED (err u117))
(define-constant ERR_REQUEST_NOT_PENDING (err u118))
(define-constant ERR_PAYMENT_NOT_FOUND (err u119))
(define-constant ERR_PAYMENT_ALREADY_EXISTS (err u120))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u121))
(define-constant ERR_PAYMENT_NOT_DUE (err u122))
(define-constant ERR_INSPECTION_NOT_FOUND (err u123))
(define-constant ERR_INSPECTION_ALREADY_EXISTS (err u124))
(define-constant ERR_ALREADY_ACKNOWLEDGED (err u125))
(define-constant ERR_INVALID_INSPECTION_TYPE (err u126))
 (define-constant ERR_RENTAL_NOT_EXPIRED (err u127))

(define-constant INSPECTION_TYPE_MOVE_IN u1)
(define-constant INSPECTION_TYPE_MOVE_OUT u2)
(define-constant INSPECTION_TYPE_ROUTINE u3)
(define-constant INSPECTION_TYPE_EMERGENCY u4)

(define-constant CONDITION_EXCELLENT u5)
(define-constant CONDITION_GOOD u4)
(define-constant CONDITION_FAIR u3)
(define-constant CONDITION_POOR u2)
(define-constant CONDITION_DAMAGED u1)

(define-constant PAYMENT_STATUS_PENDING u1)
(define-constant PAYMENT_STATUS_PAID u2)
(define-constant PAYMENT_STATUS_LATE u3)
(define-constant PAYMENT_STATUS_OVERDUE u4)

(define-constant PRIORITY_LOW u1)
(define-constant PRIORITY_MEDIUM u2)
(define-constant PRIORITY_HIGH u3)
(define-constant PRIORITY_EMERGENCY u4)

(define-constant STATUS_PENDING u1)
(define-constant STATUS_IN_PROGRESS u2)
(define-constant STATUS_COMPLETED u3)

(define-map maintenance-requests
  { request-id: uint }
  {
    rental-id: uint,
    tenant: principal,
    landlord: principal,
    description: (string-ascii 512),
    priority: uint,
    status: uint,
    estimated-cost: uint,
    actual-cost: uint,
    created-at: uint,
    updated-at: uint
  }
)

(define-map rent-payments
  { rental-id: uint, period: uint }
  {
    tenant: principal,
    landlord: principal,
    amount-due: uint,
    amount-paid: uint,
    due-block: uint,
    paid-block: uint,
    status: uint,
    is-late: bool
  }
)

(define-map property-inspections
  { inspection-id: uint }
  {
    rental-id: uint,
    property-id: uint,
    inspector: principal,
    tenant: principal,
    inspection-type: uint,
    condition-rating: uint,
    notes: (string-ascii 512),
    evidence-link: (string-ascii 256),
    inspection-date: uint,
    tenant-acknowledged: bool,
    tenant-disputed: bool,
    dispute-notes: (string-ascii 512)
  }
)

(define-map tenant-ratings
  { rater: principal, rated: principal, rental-id: uint }
  {
    rating: uint,
    comment: (string-ascii 256),
    timestamp: uint
  }
)

(define-map landlord-ratings
  { rater: principal, rated: principal, rental-id: uint }
  {
    rating: uint,
    comment: (string-ascii 256),
    timestamp: uint
  }
)

(define-map properties
  { property-id: uint }
  {
    owner: principal,
    rent-price: uint,
    deposit-amount: uint,
    is-available: bool,
    description: (string-ascii 256)
  }
)

(define-map rentals
  { rental-id: uint }
  {
    property-id: uint,
    tenant: principal,
    start-block: uint,
    end-block: uint,
    rent-paid: uint,
    deposit-paid: uint,
    is-active: bool
  }
)

(define-data-var next-property-id uint u1)
(define-data-var next-rental-id uint u1)
(define-data-var next-maintenance-id uint u1)
(define-data-var next-inspection-id uint u1)

(define-public (create-property (rent-price uint) (deposit-amount uint) (description (string-ascii 256)))
  (let
    (
      (property-id (var-get next-property-id))
    )
    (asserts! (> rent-price u0) ERR_NOT_AUTHORIZED)
    (asserts! (> deposit-amount u0) ERR_NOT_AUTHORIZED)
    (map-set properties
      { property-id: property-id }
      {
        owner: tx-sender,
        rent-price: rent-price,
        deposit-amount: deposit-amount,
        is-available: true,
        description: description
      }
    )
    (var-set next-property-id (+ property-id u1))
    (ok property-id)
  )
)

(define-public (rent-property (property-id uint) (duration-blocks uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) ERR_PROPERTY_NOT_FOUND))
      (rental-id (var-get next-rental-id))
      (total-cost (+ (get rent-price property) (get deposit-amount property)))
      (end-block (+ stacks-block-height duration-blocks))
    )
    (asserts! (get is-available property) ERR_PROPERTY_NOT_AVAILABLE)
    (asserts! (> duration-blocks u0) ERR_INVALID_DURATION)
    (asserts! (not (is-eq tx-sender (get owner property))) ERR_NOT_AUTHORIZED)
    
    (try! (stx-transfer? total-cost tx-sender (as-contract tx-sender)))
    
    (map-set properties
      { property-id: property-id }
      (merge property { is-available: false })
    )
    
    (map-set rentals
      { rental-id: rental-id }
      {
        property-id: property-id,
        tenant: tx-sender,
        start-block: stacks-block-height,
        end-block: end-block,
        rent-paid: (get rent-price property),
        deposit-paid: (get deposit-amount property),
        is-active: true
      }
    )
    
    (var-set next-rental-id (+ rental-id u1))
    (ok rental-id)
  )
)

(define-public (end-rental (rental-id uint) (damage-deduction uint))
  (let
    (
      (rental (unwrap! (map-get? rentals { rental-id: rental-id }) ERR_RENTAL_NOT_FOUND))
      (property (unwrap! (map-get? properties { property-id: (get property-id rental) }) ERR_PROPERTY_NOT_FOUND))
      (deposit-return (- (get deposit-paid rental) damage-deduction))
    )
    (asserts! (is-eq tx-sender (get owner property)) ERR_NOT_AUTHORIZED)
    (asserts! (get is-active rental) ERR_RENTAL_ACTIVE)
    (asserts! (<= damage-deduction (get deposit-paid rental)) ERR_INSUFFICIENT_DEPOSIT)
    
    (map-set rentals
      { rental-id: rental-id }
      (merge rental { is-active: false })
    )
    
    (map-set properties
      { property-id: (get property-id rental) }
      (merge property { is-available: true })
    )
    
    (if (> deposit-return u0)
      (try! (as-contract (stx-transfer? deposit-return tx-sender (get tenant rental))))
      true
    )
    
    (if (> damage-deduction u0)
      (try! (as-contract (stx-transfer? damage-deduction tx-sender (get owner property))))
      true
    )
    
    (try! (as-contract (stx-transfer? (get rent-paid rental) tx-sender (get owner property))))
    
    (ok true)
  )
)

(define-public (extend-rental (rental-id uint) (additional-blocks uint))
  (let
    (
      (rental (unwrap! (map-get? rentals { rental-id: rental-id }) ERR_RENTAL_NOT_FOUND))
      (property (unwrap! (map-get? properties { property-id: (get property-id rental) }) ERR_PROPERTY_NOT_FOUND))
      (additional-rent (* (get rent-price property) (/ additional-blocks u144)))
    )
    (asserts! (is-eq tx-sender (get tenant rental)) ERR_NOT_TENANT)
    (asserts! (get is-active rental) ERR_RENTAL_ACTIVE)
    (asserts! (> additional-blocks u0) ERR_INVALID_DURATION)
    
    (try! (stx-transfer? additional-rent tx-sender (as-contract tx-sender)))
    
    (map-set rentals
      { rental-id: rental-id }
      (merge rental 
        { 
          end-block: (+ (get end-block rental) additional-blocks),
          rent-paid: (+ (get rent-paid rental) additional-rent)
        }
      )
    )
    
    (ok true)
  )
)

(define-public (emergency-evict (rental-id uint))
  (let
    (
      (rental (unwrap! (map-get? rentals { rental-id: rental-id }) ERR_RENTAL_NOT_FOUND))
      (property (unwrap! (map-get? properties { property-id: (get property-id rental) }) ERR_PROPERTY_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get owner property)) ERR_NOT_AUTHORIZED)
    (asserts! (get is-active rental) ERR_RENTAL_ACTIVE)
    
    (map-set rentals
      { rental-id: rental-id }
      (merge rental { is-active: false })
    )
    
    (map-set properties
      { property-id: (get property-id rental) }
      (merge property { is-available: true })
    )
    
    (try! (as-contract (stx-transfer? (get rent-paid rental) tx-sender (get owner property))))
    
    (ok true)
  )
)

(define-read-only (get-property (property-id uint))
  (map-get? properties { property-id: property-id })
)

(define-read-only (get-rental (rental-id uint))
  (map-get? rentals { rental-id: rental-id })
)

(define-read-only (is-rental-expired (rental-id uint))
  (match (map-get? rentals { rental-id: rental-id })
    rental (ok (>= stacks-block-height (get end-block rental)))
    ERR_RENTAL_NOT_FOUND
  )
)

(define-read-only (get-rental-time-remaining (rental-id uint))
  (match (map-get? rentals { rental-id: rental-id })
    rental 
      (if (>= stacks-block-height (get end-block rental))
        (ok u0)
        (ok (- (get end-block rental) stacks-block-height))
      )
    ERR_RENTAL_NOT_FOUND
  )
)

(define-read-only (get-contract-balance)
  (stx-get-balance (as-contract tx-sender))
)

(define-read-only (get-next-property-id)
  (var-get next-property-id)
)

(define-read-only (get-next-rental-id)
  (var-get next-rental-id)
)

(define-public (rate-tenant (rental-id uint) (rating uint) (comment (string-ascii 256)))
  (let
    (
      (rental (unwrap! (map-get? rentals { rental-id: rental-id }) ERR_RENTAL_NOT_FOUND))
      (property (unwrap! (map-get? properties { property-id: (get property-id rental) }) ERR_PROPERTY_NOT_FOUND))
      (tenant (get tenant rental))
    )
    (asserts! (is-eq tx-sender (get owner property)) ERR_NOT_AUTHORIZED)
    (asserts! (not (get is-active rental)) ERR_RENTAL_NOT_COMPLETED)
    (asserts! (and (>= rating u1) (<= rating u5)) ERR_INVALID_RATING)
    (asserts! (not (is-eq tx-sender tenant)) ERR_CANNOT_RATE_SELF)
    (asserts! (is-none (map-get? tenant-ratings { rater: tx-sender, rated: tenant, rental-id: rental-id })) ERR_RATING_EXISTS)
    
    (map-set tenant-ratings
      { rater: tx-sender, rated: tenant, rental-id: rental-id }
      {
        rating: rating,
        comment: comment,
        timestamp: stacks-block-height
      }
    )
    
    (ok true)
  )
)

(define-public (rate-landlord (rental-id uint) (rating uint) (comment (string-ascii 256)))
  (let
    (
      (rental (unwrap! (map-get? rentals { rental-id: rental-id }) ERR_RENTAL_NOT_FOUND))
      (property (unwrap! (map-get? properties { property-id: (get property-id rental) }) ERR_PROPERTY_NOT_FOUND))
      (landlord (get owner property))
    )
    (asserts! (is-eq tx-sender (get tenant rental)) ERR_NOT_TENANT)
    (asserts! (not (get is-active rental)) ERR_RENTAL_NOT_COMPLETED)
    (asserts! (and (>= rating u1) (<= rating u5)) ERR_INVALID_RATING)
    (asserts! (not (is-eq tx-sender landlord)) ERR_CANNOT_RATE_SELF)
    (asserts! (is-none (map-get? landlord-ratings { rater: tx-sender, rated: landlord, rental-id: rental-id })) ERR_RATING_EXISTS)
    
    (map-set landlord-ratings
      { rater: tx-sender, rated: landlord, rental-id: rental-id }
      {
        rating: rating,
        comment: comment,
        timestamp: stacks-block-height
      }
    )
    
    (ok true)
  )
)

(define-read-only (get-tenant-rating (rater principal) (rated principal) (rental-id uint))
  (map-get? tenant-ratings { rater: rater, rated: rated, rental-id: rental-id })
)

(define-read-only (get-landlord-rating (rater principal) (rated principal) (rental-id uint))
  (map-get? landlord-ratings { rater: rater, rated: rated, rental-id: rental-id })
)

(define-public (submit-maintenance-request (rental-id uint) (description (string-ascii 512)) (priority uint))
  (let
    (
      (rental (unwrap! (map-get? rentals { rental-id: rental-id }) ERR_RENTAL_NOT_FOUND))
      (property (unwrap! (map-get? properties { property-id: (get property-id rental) }) ERR_PROPERTY_NOT_FOUND))
      (request-id (var-get next-maintenance-id))
    )
    (asserts! (is-eq tx-sender (get tenant rental)) ERR_NOT_TENANT)
    (asserts! (get is-active rental) ERR_RENTAL_ACTIVE)
    (asserts! (and (>= priority PRIORITY_LOW) (<= priority PRIORITY_EMERGENCY)) ERR_INVALID_PRIORITY)
    
    (map-set maintenance-requests
      { request-id: request-id }
      {
        rental-id: rental-id,
        tenant: tx-sender,
        landlord: (get owner property),
        description: description,
        priority: priority,
        status: STATUS_PENDING,
        estimated-cost: u0,
        actual-cost: u0,
        created-at: stacks-block-height,
        updated-at: stacks-block-height
      }
    )
    
    (var-set next-maintenance-id (+ request-id u1))
    (ok request-id)
  )
)

(define-public (respond-maintenance-request (request-id uint) (estimated-cost uint))
  (let
    (
      (request (unwrap! (map-get? maintenance-requests { request-id: request-id }) ERR_MAINTENANCE_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get landlord request)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status request) STATUS_PENDING) ERR_REQUEST_NOT_PENDING)
    
    (map-set maintenance-requests
      { request-id: request-id }
      (merge request 
        {
          status: STATUS_IN_PROGRESS,
          estimated-cost: estimated-cost,
          updated-at: stacks-block-height
        }
      )
    )
    
    (ok true)
  )
)

(define-public (complete-maintenance-request (request-id uint) (actual-cost uint))
  (let
    (
      (request (unwrap! (map-get? maintenance-requests { request-id: request-id }) ERR_MAINTENANCE_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get landlord request)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status request) STATUS_IN_PROGRESS) ERR_REQUEST_NOT_PENDING)
    
    (map-set maintenance-requests
      { request-id: request-id }
      (merge request 
        {
          status: STATUS_COMPLETED,
          actual-cost: actual-cost,
          updated-at: stacks-block-height
        }
      )
    )
    
    (ok true)
  )
)

(define-read-only (get-maintenance-request (request-id uint))
  (map-get? maintenance-requests { request-id: request-id })
)

(define-read-only (get-next-maintenance-id)
  (var-get next-maintenance-id)
)

(define-public (create-rent-payment (rental-id uint) (period uint) (amount-due uint) (due-block uint))
  (let
    (
      (rental (unwrap! (map-get? rentals { rental-id: rental-id }) ERR_RENTAL_NOT_FOUND))
      (property (unwrap! (map-get? properties { property-id: (get property-id rental) }) ERR_PROPERTY_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get owner property)) ERR_NOT_AUTHORIZED)
    (asserts! (get is-active rental) ERR_RENTAL_ACTIVE)
    (asserts! (> amount-due u0) ERR_INSUFFICIENT_PAYMENT)
    (asserts! (is-none (map-get? rent-payments { rental-id: rental-id, period: period })) ERR_PAYMENT_ALREADY_EXISTS)
    
    (map-set rent-payments
      { rental-id: rental-id, period: period }
      {
        tenant: (get tenant rental),
        landlord: (get owner property),
        amount-due: amount-due,
        amount-paid: u0,
        due-block: due-block,
        paid-block: u0,
        status: PAYMENT_STATUS_PENDING,
        is-late: false
      }
    )
    
    (ok true)
  )
)

(define-public (pay-rent (rental-id uint) (period uint))
  (let
    (
      (payment (unwrap! (map-get? rent-payments { rental-id: rental-id, period: period }) ERR_PAYMENT_NOT_FOUND))
      (rental (unwrap! (map-get? rentals { rental-id: rental-id }) ERR_RENTAL_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get tenant payment)) ERR_NOT_TENANT)
    (asserts! (is-eq (get status payment) PAYMENT_STATUS_PENDING) ERR_PAYMENT_ALREADY_EXISTS)
    (asserts! (get is-active rental) ERR_RENTAL_ACTIVE)
    
    (try! (stx-transfer? (get amount-due payment) tx-sender (as-contract tx-sender)))
    
    (map-set rent-payments
      { rental-id: rental-id, period: period }
      (merge payment
        {
          amount-paid: (get amount-due payment),
          paid-block: stacks-block-height,
          status: PAYMENT_STATUS_PAID,
          is-late: (> stacks-block-height (get due-block payment))
        }
      )
    )
    
    (ok true)
  )
)

(define-public (mark-payment-late (rental-id uint) (period uint))
  (let
    (
      (payment (unwrap! (map-get? rent-payments { rental-id: rental-id, period: period }) ERR_PAYMENT_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get landlord payment)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status payment) PAYMENT_STATUS_PENDING) ERR_PAYMENT_ALREADY_EXISTS)
    (asserts! (> stacks-block-height (get due-block payment)) ERR_PAYMENT_NOT_DUE)
    
    (map-set rent-payments
      { rental-id: rental-id, period: period }
      (merge payment { status: PAYMENT_STATUS_LATE })
    )
    
    (ok true)
  )
)

(define-public (withdraw-rent-payment (rental-id uint) (period uint))
  (let
    (
      (payment (unwrap! (map-get? rent-payments { rental-id: rental-id, period: period }) ERR_PAYMENT_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get landlord payment)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status payment) PAYMENT_STATUS_PAID) ERR_PAYMENT_NOT_FOUND)
    
    (try! (as-contract (stx-transfer? (get amount-paid payment) tx-sender (get landlord payment))))
    
    (ok true)
  )
)

(define-read-only (get-rent-payment (rental-id uint) (period uint))
  (map-get? rent-payments { rental-id: rental-id, period: period })
)

(define-read-only (get-payment-status (rental-id uint) (period uint))
  (match (map-get? rent-payments { rental-id: rental-id, period: period })
    payment (ok (get status payment))
    ERR_PAYMENT_NOT_FOUND
  )
)

(define-read-only (is-payment-overdue (rental-id uint) (period uint))
  (match (map-get? rent-payments { rental-id: rental-id, period: period })
    payment 
      (ok (and 
        (is-eq (get status payment) PAYMENT_STATUS_PENDING)
        (> stacks-block-height (+ (get due-block payment) u144))
      ))
    ERR_PAYMENT_NOT_FOUND
  )
)

(define-public (create-inspection (rental-id uint) (inspection-type uint) (condition-rating uint) (notes (string-ascii 512)) (evidence-link (string-ascii 256)))
  (let
    (
      (rental (unwrap! (map-get? rentals { rental-id: rental-id }) ERR_RENTAL_NOT_FOUND))
      (property (unwrap! (map-get? properties { property-id: (get property-id rental) }) ERR_PROPERTY_NOT_FOUND))
      (inspection-id (var-get next-inspection-id))
    )
    (asserts! (is-eq tx-sender (get owner property)) ERR_NOT_AUTHORIZED)
    (asserts! (and (>= inspection-type INSPECTION_TYPE_MOVE_IN) (<= inspection-type INSPECTION_TYPE_EMERGENCY)) ERR_INVALID_INSPECTION_TYPE)
    (asserts! (and (>= condition-rating CONDITION_DAMAGED) (<= condition-rating CONDITION_EXCELLENT)) ERR_INVALID_RATING)
    
    (map-set property-inspections
      { inspection-id: inspection-id }
      {
        rental-id: rental-id,
        property-id: (get property-id rental),
        inspector: tx-sender,
        tenant: (get tenant rental),
        inspection-type: inspection-type,
        condition-rating: condition-rating,
        notes: notes,
        evidence-link: evidence-link,
        inspection-date: stacks-block-height,
        tenant-acknowledged: false,
        tenant-disputed: false,
        dispute-notes: ""
      }
    )
    
    (var-set next-inspection-id (+ inspection-id u1))
    (ok inspection-id)
  )
)

(define-public (acknowledge-inspection (inspection-id uint))
  (let
    (
      (inspection (unwrap! (map-get? property-inspections { inspection-id: inspection-id }) ERR_INSPECTION_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get tenant inspection)) ERR_NOT_TENANT)
    (asserts! (not (get tenant-acknowledged inspection)) ERR_ALREADY_ACKNOWLEDGED)
    (asserts! (not (get tenant-disputed inspection)) ERR_ALREADY_ACKNOWLEDGED)
    
    (map-set property-inspections
      { inspection-id: inspection-id }
      (merge inspection { tenant-acknowledged: true })
    )
    
    (ok true)
  )
)

(define-public (dispute-inspection (inspection-id uint) (dispute-notes (string-ascii 512)))
  (let
    (
      (inspection (unwrap! (map-get? property-inspections { inspection-id: inspection-id }) ERR_INSPECTION_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get tenant inspection)) ERR_NOT_TENANT)
    (asserts! (not (get tenant-acknowledged inspection)) ERR_ALREADY_ACKNOWLEDGED)
    (asserts! (not (get tenant-disputed inspection)) ERR_ALREADY_ACKNOWLEDGED)
    
    (map-set property-inspections
      { inspection-id: inspection-id }
      (merge inspection 
        {
          tenant-disputed: true,
          dispute-notes: dispute-notes
        }
      )
    )
    
    (ok true)
  )
)

(define-read-only (get-inspection (inspection-id uint))
  (map-get? property-inspections { inspection-id: inspection-id })
)

(define-read-only (get-next-inspection-id)
  (var-get next-inspection-id)
)

(define-read-only (is-inspection-disputed (inspection-id uint))
  (match (map-get? property-inspections { inspection-id: inspection-id })
    inspection (ok (get tenant-disputed inspection))
    ERR_INSPECTION_NOT_FOUND
  )
)

(define-read-only (is-inspection-acknowledged (inspection-id uint))
  (match (map-get? property-inspections { inspection-id: inspection-id })
    inspection (ok (get tenant-acknowledged inspection))
    ERR_INSPECTION_NOT_FOUND
  )
)

(define-public (close-expired-rental-by-tenant (rental-id uint))
  (let
    (
      (rental (unwrap! (map-get? rentals { rental-id: rental-id }) ERR_RENTAL_NOT_FOUND))
      (property (unwrap! (map-get? properties { property-id: (get property-id rental) }) ERR_PROPERTY_NOT_FOUND))
      (deposit-return (get deposit-paid rental))
    )
    (asserts! (is-eq tx-sender (get tenant rental)) ERR_NOT_TENANT)
    (asserts! (get is-active rental) ERR_RENTAL_ACTIVE)
    (asserts! (>= stacks-block-height (get end-block rental)) ERR_RENTAL_NOT_EXPIRED)
    (map-set rentals { rental-id: rental-id } (merge rental { is-active: false }))
    (map-set properties { property-id: (get property-id rental) } (merge property { is-available: true }))
    (if (> deposit-return u0)
      (try! (as-contract (stx-transfer? deposit-return tx-sender (get tenant rental))))
      true
    )
    (try! (as-contract (stx-transfer? (get rent-paid rental) tx-sender (get owner property))))
    (ok true)
  )
)
