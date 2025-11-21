# Online-Cart-Abandonment-Confessional

## Overview

Online-Cart-Abandonment-Confessional is a Stacks Clarinet project that keeps a diary of items you almost bought at 2 a.m.
It is designed to help you reflect on late-night impulse shopping and measure whether small coupon hunts are really worth
your time.

The project currently exposes two independent Clarity smart contracts:

- `late-night-risk-detector`: Records potential purchases and flags them with a buyer's remorse probability.
- `coupon-hunt-timer`: Tracks coupon-hunting sessions and evaluates whether the time spent was justified by the savings.

There are **no cross-contract calls** between these contracts; each one is self-contained and focused on its own concern.

## Contract: `late-night-risk-detector`

This contract maintains a diary of potential late-night purchases. Each diary entry (a "confession") tracks:

- The wallet that almost bought the item (`principal`)
- A short description of the item (`(string-ascii ...)`)
- The listed price in microstacks (`uint`)
- A category label, such as `electronics` or `snacks` (`(string-ascii ...)`)
- The block height when the temptation happened (`uint`)
- A buyer's remorse probability from `0` to `100` (`uint`)

Core behaviors:

- **Confess a temptation**: A user can log a new potential purchase with a remorse probability.
- **Review entries**: Anyone can read diary entries by id.
- **Risk analysis helpers**: Read-only helpers expose whether a given entry is considered "high risk" based on
  the stored remorse probability.

## Contract: `coupon-hunt-timer`

This contract focuses on the *time vs. savings* trade-off when hunting for coupons.

Each coupon-hunting session tracks:

- The wallet that initiated the session (`principal`)
- The block height at which the hunt started (`uint`)
- An optional block height at which the hunt ended (`(optional uint)`)
- A soft limit on how many blocks the user is willing to spend hunting (`uint`)
- How many microstacks were actually saved (`uint`)

Core behaviors:

- **Start a coupon hunt**: Begin a session with a configured time budget and expected savings target.
- **End a coupon hunt**: Mark the session as ended, provide the actual savings, and have the contract
  classify whether the time was "worth it".
- **Simple read-only helpers**: Inspect a session and derive simple metrics like blocks spent and
  whether the savings cleared the configured threshold.

## Development Workflow

This project was bootstrapped using `clarinet new Online-Cart-Abandonment-Confessional`.

Typical commands:

- `clarinet check` – Type-check all contracts in `contracts/`.
- `clarinet console` – (Optional) Interactively experiment with contract calls.

## Branching Strategy

- **main**: Contains the Clarinet-scaffolded project and documentation such as this `README.md`.
- **development**: Contains the actual smart contracts (`.clar` files) and PR-specific metadata.

All contract work happens on the `development` branch, and changes are merged to `main` via pull requests.
