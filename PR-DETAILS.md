# Late-night cart confession contracts

## Overview

This pull request introduces two Clarity smart contracts for the
`Online-Cart-Abandonment-Confessional` project. The goal is to model
late-night shopping behavior without any cross-contract calls or trait
usage.

## Changes

- Added `late-night-risk-detector` contract
  - Stores diary-style "confessions" of almost-purchases
  - Tracks item description, price, loose timestamp field, category,
    and a remorse probability in the range `0`–`100`
  - Exposes helpers for checking whether an entry is high-risk and for
    classifying entries into low / medium / high remorse bands
- Added `coupon-hunt-timer` contract
  - Records coupon-hunting sessions with a configurable block-budget
    and savings target
  - Provides a read-only summary of whether the session respected the
    time budget and whether the savings goal was met
  - Calculates a simple qualitative mood for the session such as
    "rushed", "balanced", or "overkill"

## Testing

- `clarinet check`
  - Ensures both contracts type-check successfully
  - Current warnings relate to unchecked input data and are acceptable
    for this iteration

## Notes

- No traits or cross-contract calls are used.
- All contract source files use the `.clar` extension and basic
  standard library functions only.
