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
