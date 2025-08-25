;; Personal Trainer Marketplace - Book and rate personal trainers
;; Connect fitness enthusiasts with certified personal trainers

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u500))
(define-constant ERR_TRAINER_NOT_FOUND (err u501))
(define-constant ERR_BOOKING_NOT_FOUND (err u502))
(define-constant ERR_INVALID_RATING (err u503))
(define-constant ERR_SESSION_NOT_COMPLETED (err u504))
(define-constant ERR_ALREADY_RATED (err u505))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u506))
(define-constant ERR_TRAINER_EXISTS (err u507))

(define-constant PLATFORM_FEE_PERCENT u10) ;; 10% platform fee

(define-data-var trainer-counter uint u0)
(define-data-var booking-counter uint u0)
(define-data-var platform-revenue uint u0)

(define-map trainers
  { trainer-id: uint }
  {
    trainer: principal,
    name: (string-ascii 50),
    specialization: (string-ascii 100),
    experience-years: uint,
    hourly-rate: uint,
    total-sessions: uint,
    total-earnings: uint,
    average-rating: uint,
    rating-count: uint,
    active: bool
  }
)

(define-map trainer-profiles
  { trainer: principal }
  { trainer-id: uint }
)

(define-map bookings
  { booking-id: uint }
  {
    trainer-id: uint,
    client: principal,
    session-date: uint,
    duration-hours: uint,
    total-cost: uint,
    platform-fee: uint,
    trainer-payment: uint,
    status: (string-ascii 15),
    completed: bool,
    rated: bool
  }
)

(define-map session-ratings
  { booking-id: uint }
  {
    rating: uint,
    review: (string-ascii 200),
    rated-by: principal,
    rating-date: uint
  }
)

(define-map trainer-availability
  { trainer-id: uint, date: uint }
  { available: bool, booked-hours: uint }
)

(define-public (register-trainer 
                (name (string-ascii 50)) 
                (specialization (string-ascii 100)) 
                (experience-years uint) 
                (hourly-rate uint))
  (let
    (
      (trainer-id (+ (var-get trainer-counter) u1))
      (existing-trainer (map-get? trainer-profiles { trainer: tx-sender }))
    )
    (asserts! (is-none existing-trainer) ERR_TRAINER_EXISTS)
    (asserts! (and (> experience-years u0) (<= experience-years u50)) ERR_UNAUTHORIZED)
    (asserts! (and (> hourly-rate u1000000) (<= hourly-rate u50000000)) ERR_UNAUTHORIZED) ;; 1-50 STX per hour
    
    (var-set trainer-counter trainer-id)
    
    (map-set trainers
      { trainer-id: trainer-id }
      {
        trainer: tx-sender,
        name: name,
        specialization: specialization,
        experience-years: experience-years,
        hourly-rate: hourly-rate,
        total-sessions: u0,
        total-earnings: u0,
        average-rating: u0,
        rating-count: u0,
        active: true
      }
    )
    
    (map-set trainer-profiles
      { trainer: tx-sender }
      { trainer-id: trainer-id }
    )
    
    (ok trainer-id)
  )
)

(define-public (update-trainer-rate (new-hourly-rate uint))
  (let
    (
      (trainer-profile (unwrap! (map-get? trainer-profiles { trainer: tx-sender }) ERR_TRAINER_NOT_FOUND))
      (trainer-id (get trainer-id trainer-profile))
      (trainer (unwrap! (map-get? trainers { trainer-id: trainer-id }) ERR_TRAINER_NOT_FOUND))
    )
    (asserts! (and (> new-hourly-rate u1000000) (<= new-hourly-rate u50000000)) ERR_UNAUTHORIZED)
    
    (map-set trainers
      { trainer-id: trainer-id }
      (merge trainer { hourly-rate: new-hourly-rate })
    )
    (ok true)
  )
)

(define-public (toggle-trainer-availability (trainer-id uint))
  (let
    (
      (trainer (unwrap! (map-get? trainers { trainer-id: trainer-id }) ERR_TRAINER_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get trainer trainer)) ERR_UNAUTHORIZED)
    
    (map-set trainers
      { trainer-id: trainer-id }
      (merge trainer { active: (not (get active trainer)) })
    )
    (ok (not (get active trainer)))
  )
)

(define-public (book-session (trainer-id uint) (session-date uint) (duration-hours uint))
  (let
    (
      (trainer (unwrap! (map-get? trainers { trainer-id: trainer-id }) ERR_TRAINER_NOT_FOUND))
      (booking-id (+ (var-get booking-counter) u1))
      (total-cost (* (get hourly-rate trainer) duration-hours))
      (platform-fee (/ (* total-cost PLATFORM_FEE_PERCENT) u100))
      (trainer-payment (- total-cost platform-fee))
    )
    (asserts! (get active trainer) ERR_UNAUTHORIZED)
    (asserts! (and (> duration-hours u0) (<= duration-hours u8)) ERR_UNAUTHORIZED)
    (asserts! (> session-date stacks-block-height) ERR_UNAUTHORIZED)
    
    (try! (stx-transfer? total-cost tx-sender (as-contract tx-sender)))
    
    (var-set booking-counter booking-id)
    (var-set platform-revenue (+ (var-get platform-revenue) platform-fee))
    
    (map-set bookings
      { booking-id: booking-id }
      {
        trainer-id: trainer-id,
        client: tx-sender,
        session-date: session-date,
        duration-hours: duration-hours,
        total-cost: total-cost,
        platform-fee: platform-fee,
        trainer-payment: trainer-payment,
        status: "confirmed",
        completed: false,
        rated: false
      }
    )
    
    (ok booking-id)
  )
)

(define-public (complete-session (booking-id uint))
  (let
    (
      (booking (unwrap! (map-get? bookings { booking-id: booking-id }) ERR_BOOKING_NOT_FOUND))
      (trainer (unwrap! (map-get? trainers { trainer-id: (get trainer-id booking) }) ERR_TRAINER_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get trainer trainer)) ERR_UNAUTHORIZED)
    (asserts! (>= stacks-block-height (get session-date booking)) ERR_UNAUTHORIZED)
    (asserts! (not (get completed booking)) ERR_SESSION_NOT_COMPLETED)
    
    (map-set bookings
      { booking-id: booking-id }
      (merge booking {
        status: "completed",
        completed: true
      })
    )
    
    (map-set trainers
      { trainer-id: (get trainer-id booking) }
      (merge trainer {
        total-sessions: (+ (get total-sessions trainer) u1),
        total-earnings: (+ (get total-earnings trainer) (get trainer-payment booking))
      })
    )
    
    (try! (as-contract (stx-transfer? (get trainer-payment booking) tx-sender (get trainer trainer))))
    (ok true)
  )
)

(define-public (rate-session (booking-id uint) (rating uint) (review (string-ascii 200)))
  (let
    (
      (booking (unwrap! (map-get? bookings { booking-id: booking-id }) ERR_BOOKING_NOT_FOUND))
      (trainer (unwrap! (map-get? trainers { trainer-id: (get trainer-id booking) }) ERR_TRAINER_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get client booking)) ERR_UNAUTHORIZED)
    (asserts! (get completed booking) ERR_SESSION_NOT_COMPLETED)
    (asserts! (not (get rated booking)) ERR_ALREADY_RATED)
    (asserts! (and (>= rating u1) (<= rating u5)) ERR_INVALID_RATING)
    
    (let
      (
        (current-rating-count (get rating-count trainer))
        (current-total-rating (* (get average-rating trainer) current-rating-count))
        (new-total-rating (+ current-total-rating rating))
        (new-rating-count (+ current-rating-count u1))
        (new-average-rating (/ new-total-rating new-rating-count))
      )
      (map-set session-ratings
        { booking-id: booking-id }
        {
          rating: rating,
          review: review,
          rated-by: tx-sender,
          rating-date: stacks-block-height
        }
      )
      
      (map-set bookings
        { booking-id: booking-id }
        (merge booking { rated: true })
      )
      
      (map-set trainers
        { trainer-id: (get trainer-id booking) }
        (merge trainer {
          average-rating: new-average-rating,
          rating-count: new-rating-count
        })
      )
      
      (ok true)
    )
  )
)

(define-read-only (get-trainer (trainer-id uint))
  (map-get? trainers { trainer-id: trainer-id })
)

(define-read-only (get-booking (booking-id uint))
  (map-get? bookings { booking-id: booking-id })
)

(define-read-only (get-session-rating (booking-id uint))
  (map-get? session-ratings { booking-id: booking-id })
)

(define-read-only (get-trainer-by-principal (trainer-principal principal))
  (match (map-get? trainer-profiles { trainer: trainer-principal })
    profile (map-get? trainers { trainer-id: (get trainer-id profile) })
    none
  )
)

(define-read-only (calculate-session-cost (trainer-id uint) (duration-hours uint))
  (match (map-get? trainers { trainer-id: trainer-id })
    trainer-data 
      (let
        (
          (total-cost (* (get hourly-rate trainer-data) duration-hours))
          (platform-fee (/ (* total-cost PLATFORM_FEE_PERCENT) u100))
        )
        (some { total-cost: total-cost, platform-fee: platform-fee, trainer-payment: (- total-cost platform-fee) })
      )
    none
  )
)

(define-read-only (get-trainer-count)
  (var-get trainer-counter)
)

(define-read-only (get-booking-count)
  (var-get booking-counter)
)

(define-read-only (get-platform-revenue)
  (var-get platform-revenue)
)