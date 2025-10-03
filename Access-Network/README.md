# AccessRide - Decentralized Accessible Transportation Platform

## Overview

AccessRide is a blockchain-based transportation marketplace built on the Stacks blockchain using Clarity smart contracts. The platform connects riders requiring accessible transportation services with verified providers offering specialized mobility solutions. It ensures secure payments, transparent service delivery, and automated settlement through smart contracts.

## Features

- Decentralized rider and driver registration
- Secure wallet system for payments
- Trip request and matching system
- Real-time trip status tracking
- Automated payment processing
- Accessibility-focused matching
- Admin controls for platform management

## Accessibility Support Types

The platform supports four categories of accessibility requirements:

1. **Wheelchair Access** (Type 1) - Vehicles equipped with wheelchair ramps or lifts
2. **Visual Impairment Support** (Type 2) - Services for visually impaired passengers
3. **Hearing Impairment Support** (Type 3) - Services for hearing-impaired passengers
4. **General Accessibility** (Type 4) - Basic accessibility features

## Trip Status Flow

1. **Pending** - Trip request created, awaiting driver acceptance
2. **Accepted** - Driver has accepted the trip
3. **In Progress** - Trip is currently underway
4. **Completed** - Trip finished, payment processed
5. **Cancelled** - Trip cancelled by rider

## Core Functions

### Rider Functions

#### Register as Rider
```clarity
(register-as-rider (name (string-ascii 50)) (needs uint) (contact (string-ascii 15)))
```
Creates a new rider account with accessibility preferences.

#### Add Funds
```clarity
(add-funds (amount uint))
```
Deposits funds into the rider's wallet for trip payments.

#### Request Trip
```clarity
(request-trip (pickup (string-ascii 100)) (dropoff (string-ascii 100)) (needs uint) (scheduled uint) (max-fare uint))
```
Creates a new trip request with specified pickup/dropoff locations and accessibility requirements.

#### Cancel Trip
```clarity
(cancel-trip (id uint))
```
Cancels a pending or accepted trip before completion.

### Driver Functions

#### Register as Driver
```clarity
(register-as-driver (name (string-ascii 50)) (vehicle (string-ascii 30)) (features uint) (plate (string-ascii 20)))
```
Creates a driver account with vehicle and accessibility feature information.

#### Accept Trip
```clarity
(accept-trip (id uint))
```
Accepts a pending trip request.

#### Update Trip Status
```clarity
(update-trip-status (id uint) (new-status uint))
```
Updates the current status of an assigned trip. Automatically processes payment when status is set to completed.

#### Withdraw Earnings
```clarity
(withdraw-earnings (amount uint))
```
Withdraws accumulated earnings from completed trips.

### Read-Only Functions

#### Get Rider Information
```clarity
(get-rider-info (rider-addr principal))
```
Returns profile information for a specific rider.

#### Get Driver Information
```clarity
(get-driver-info (driver-addr principal))
```
Returns profile information for a specific driver.

#### Get Trip Information
```clarity
(get-trip-info (id uint))
```
Returns detailed information about a specific trip.

#### Check Rider Balance
```clarity
(get-rider-balance (rider-addr principal))
```
Returns the current wallet balance for a rider.

#### Check Driver Earnings
```clarity
(get-driver-balance (driver-addr principal))
```
Returns total accumulated earnings for a driver.

#### Get Total Trips
```clarity
(get-total-trips)
```
Returns the total number of trips created on the platform.

#### Check System Status
```clarity
(is-system-active)
```
Returns whether the platform is currently operational.

### Admin Functions

#### Pause System
```clarity
(pause-system)
```
Temporarily disables all platform operations. Only callable by contract owner.

#### Resume System
```clarity
(resume-system)
```
Re-enables platform operations after a pause. Only callable by contract owner.

#### Deactivate Rider
```clarity
(deactivate-rider (rider-addr principal))
```
Deactivates a rider account. Only callable by contract owner.

#### Revoke Driver Verification
```clarity
(revoke-driver (driver-addr principal))
```
Removes verification status from a driver account. Only callable by contract owner.

## Error Codes

- `u401` - Not authorized to perform this action
- `u404` - Resource not found
- `u409` - Resource already exists
- `u400` - Invalid parameters provided
- `u402` - Insufficient funds
- `u403` - Invalid state for this operation
- `u503` - System is currently disabled

## Payment Flow

1. Rider adds funds to their wallet using `add-funds`
2. Rider creates trip request with maximum fare amount
3. Funds are reserved but not transferred
4. Driver accepts and completes the trip
5. When driver marks trip as completed, payment automatically transfers from rider wallet to driver earnings
6. Driver can withdraw earnings at any time using `withdraw-earnings`

## Security Features

- Principal-based authentication for all transactions
- Balance validation before trip creation
- State validation to prevent invalid transitions
- Admin-only access to sensitive operations
- Funds held in contract until trip completion

## Usage Example

### Rider Workflow
```clarity
;; 1. Register as a rider
(contract-call? .accessride register-as-rider "John Doe" u1 "555-0123")

;; 2. Add funds to wallet
(contract-call? .accessride add-funds u1000)

;; 3. Request a trip
(contract-call? .accessride request-trip 
  "123 Main St" 
  "456 Oak Ave" 
  u1 
  u1000 
  u500)

;; 4. Cancel if needed
(contract-call? .accessride cancel-trip u1)
```

### Driver Workflow
```clarity
;; 1. Register as a driver
(contract-call? .accessride register-as-driver 
  "Accessible Rides LLC" 
  "Wheelchair Van" 
  u1 
  "ABC-1234")

;; 2. Accept a trip
(contract-call? .accessride accept-trip u1)

;; 3. Update trip status
(contract-call? .accessride update-trip-status u1 u3) ;; in-progress
(contract-call? .accessride update-trip-status u1 u4) ;; completed

;; 4. Withdraw earnings
(contract-call? .accessride withdraw-earnings u500)
```