# Personal Trainer Marketplace

A decentralized marketplace connecting fitness enthusiasts with certified personal trainers for booking sessions and ratings.

## Features

- Trainer registration with profiles, specializations, and hourly rates
- Session booking system with STX payments
- Automatic payment distribution (90% trainer, 10% platform fee)
- Session completion verification and rating system
- Trainer availability management and rate updates
- Comprehensive review and rating aggregation

## For Trainers

**Registration Requirements:**
- Experience: 1-50 years
- Hourly Rate: 1-50 STX per hour
- Specialization and profile information

**Earnings:**
- 90% of session fees go to trainer
- Automatic payment after session completion
- Rating system builds reputation
- Flexible rate updates and availability control

## For Clients

**Booking Process:**
1. Browse available trainers by specialization and rating
2. Book sessions (1-8 hours) with advance scheduling
3. Pay total cost upfront in STX
4. Attend session and confirm completion
5. Rate and review trainer (1-5 stars)

## Smart Contract Functions

**Trainers:**
- `register-trainer`: Create trainer profile with rates and specialization
- `complete-session`: Mark session as completed and receive payment
- `update-trainer-rate`: Modify hourly rate (1-50 STX)
- `toggle-trainer-availability`: Enable/disable bookings

**Clients:**
- `book-session`: Reserve trainer session with STX payment
- `rate-session`: Provide 1-5 star rating and written review

**Queries:**
- `get-trainer`: View trainer profile and statistics
- `calculate-session-cost`: Preview total cost and fees
- `get-booking`: Check booking details and status

## Payment Structure

- Platform Fee: 10% of total booking cost
- Trainer Payment: 90% of total booking cost
- Automatic distribution after session completion
- STX held in escrow until completion