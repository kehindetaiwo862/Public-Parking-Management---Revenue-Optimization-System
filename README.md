# Public Parking Management & Revenue Optimization System

A comprehensive blockchain-based parking management system built with Clarity smart contracts for the Stacks blockchain. This system provides efficient parking space management, dynamic pricing, violation enforcement, and revenue optimization.

## System Overview

The parking management system consists of five interconnected smart contracts:

### 1. Parking Spaces Contract (`parking-spaces.clar`)
- Manages parking space inventory and availability
- Handles space registration and status updates
- Tracks location-based space categorization
- Provides real-time availability queries

### 2. Reservations Contract (`reservations.clar`)
- Handles parking space reservations and bookings
- Manages reservation lifecycle (create, confirm, cancel)
- Tracks user reservation history
- Implements reservation expiration logic

### 3. Dynamic Pricing Contract (`dynamic-pricing.clar`)
- Calculates real-time pricing based on demand
- Implements location-based pricing multipliers
- Manages peak/off-peak pricing schedules
- Provides pricing history and analytics

### 4. Violations Contract (`violations.clar`)
- Records parking violations and infractions
- Manages violation status and resolution
- Calculates fines and penalties
- Tracks enforcement officer actions

### 5. Revenue Management Contract (`revenue-management.clar`)
- Collects and distributes parking revenue
- Manages payment processing and refunds
- Tracks revenue analytics and reporting
- Handles fee distribution to stakeholders

## Key Features

- **Real-time Availability**: Live tracking of parking space status
- **Smart Reservations**: Time-based reservation system with automatic expiration
- **Dynamic Pricing**: Demand-based pricing with location multipliers
- **Violation Tracking**: Comprehensive violation management and enforcement
- **Revenue Optimization**: Automated revenue collection and distribution
- **Analytics**: Built-in reporting and analytics capabilities

## Technical Architecture

- **Blockchain**: Stacks blockchain using Clarity smart contracts
- **Data Storage**: On-chain storage for all critical data
- **Access Control**: Role-based permissions for different user types
- **Error Handling**: Comprehensive error codes and validation
- **Testing**: Complete test suite using Vitest

## Getting Started

1. Install dependencies: `npm install`
2. Run tests: `npm test`
3. Deploy contracts using Clarinet: `clarinet deploy`

## Contract Interactions

The contracts are designed to work independently while maintaining data consistency. Each contract exposes public functions for external interactions and read-only functions for data queries.

## Security Features

- Input validation on all public functions
- Access control for administrative functions
- Overflow protection for numerical operations
- Comprehensive error handling and reporting
