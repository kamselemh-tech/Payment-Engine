# Payroll Smart Contract

A comprehensive payroll management system built on the Stacks blockchain using Clarity smart contract language.

## Overview

This smart contract provides a complete payroll solution for organizations, enabling automated salary payments, bonus distributions, employee management, and payment tracking. The contract supports multiple administrators and maintains detailed payment history for all employees.

## Features

- Employee registration and management
- Automated salary payments based on configurable payment periods
- Bonus payment distribution
- Batch payment processing for multiple employees
- Payment history tracking
- Multi-admin support with role-based access control
- Contract balance management
- Employee activation/deactivation
- Emergency withdrawal functionality for contract owner

## Contract Structure

### Constants

The contract defines the following error codes:

- `err-owner-only (u100)` - Action requires contract owner privileges
- `err-not-found (u101)` - Employee or resource not found
- `err-already-exists (u102)` - Employee already registered
- `err-unauthorized (u103)` - Insufficient permissions
- `err-insufficient-balance (u104)` - Contract has insufficient funds
- `err-invalid-amount (u105)` - Invalid payment amount
- `err-employee-inactive (u106)` - Employee is not active
- `err-payment-not-due (u107)` - Payment period has not elapsed
- `err-invalid-period (u108)` - Invalid payment period specified
- `err-invalid-input (u109)` - Invalid input parameter

### Data Variables

- `company-name` - Organization name
- `total-employees` - Total number of registered employees
- `total-paid` - Cumulative amount paid out
- `contract-balance` - Current contract balance

### Data Maps

- `employees` - Employee information including salary, payment schedule, role, and status
- `payment-history` - Historical record of all payments
- `employee-payment-count` - Number of payments per employee
- `admins` - Administrative access control list
- `pending-payments` - Queue for pending payments

## Functions

### Admin Management

#### add-admin
```clarity
(add-admin (admin principal))
```
Adds a new administrator to the contract. Only callable by contract owner.

#### remove-admin
```clarity
(remove-admin (admin principal))
```
Removes an administrator. Only callable by contract owner.

### Company Settings

#### set-company-name
```clarity
(set-company-name (name (string-ascii 100)))
```
Updates the company name. Callable by admins.

### Employee Management

#### add-employee
```clarity
(add-employee (employee principal) (salary uint) (payment-period uint) (role (string-ascii 50)))
```
Registers a new employee with specified salary, payment period (in blocks), and role.

**Parameters:**
- `employee` - Principal address of the employee
- `salary` - Payment amount in microSTX
- `payment-period` - Number of blocks between payments
- `role` - Job title or position

#### remove-employee
```clarity
(remove-employee (employee principal))
```
Deactivates an employee (does not delete historical data).

#### reactivate-employee
```clarity
(reactivate-employee (employee principal))
```
Reactivates a previously deactivated employee.

#### update-salary
```clarity
(update-salary (employee principal) (new-salary uint))
```
Updates an employee's salary amount.

#### update-payment-period
```clarity
(update-payment-period (employee principal) (new-period uint))
```
Modifies the payment period for an employee.

#### update-role
```clarity
(update-role (employee principal) (new-role (string-ascii 50)))
```
Updates an employee's role or job title.

### Payment Functions

#### deposit-funds
```clarity
(deposit-funds)
```
Deposits STX tokens into the contract. Transfers all available balance from sender.

#### pay-employee
```clarity
(pay-employee (employee principal))
```
Processes salary payment for a single employee. Validates payment is due based on payment period.

#### pay-bonus
```clarity
(pay-bonus (employee principal) (bonus-amount uint))
```
Issues a bonus payment to an employee.

#### batch-pay-employees
```clarity
(batch-pay-employees (employees-list (list 50 principal)))
```
Processes salary payments for multiple employees in a single transaction. Maximum 50 employees per batch.

#### emergency-withdraw
```clarity
(emergency-withdraw (amount uint))
```
Allows contract owner to withdraw funds in emergency situations.

### Read-Only Functions

#### get-employee-info
```clarity
(get-employee-info (employee principal))
```
Returns complete employee information.

#### get-payment-history
```clarity
(get-payment-history (employee principal) (payment-id uint))
```
Retrieves specific payment record for an employee.

#### get-employee-payment-count
```clarity
(get-employee-payment-count (employee principal))
```
Returns total number of payments made to an employee.

#### is-payment-due
```clarity
(is-payment-due (employee principal))
```
Checks if an employee's payment period has elapsed.

#### get-contract-balance
```clarity
(get-contract-balance)
```
Returns current contract balance.

#### get-total-employees
```clarity
(get-total-employees)
```
Returns total number of registered employees.

#### get-total-paid
```clarity
(get-total-paid)
```
Returns cumulative amount paid through the contract.

#### get-company-name
```clarity
(get-company-name)
```
Returns the configured company name.

#### check-admin
```clarity
(check-admin (user principal))
```
Verifies if a user has administrative privileges.

#### get-contract-owner
```clarity
(get-contract-owner)
```
Returns the contract owner's principal address.

## Best Practices

- Regularly monitor contract balance to ensure sufficient funds for upcoming payments
- Use batch payments when processing multiple employees to save on transaction fees
- Maintain off-chain records synchronized with on-chain payment history
- Review admin list periodically and remove unnecessary access
- Test payment periods in blocks (average 10 minutes per block on Stacks)
- Consider implementing additional off-chain notifications for payment events