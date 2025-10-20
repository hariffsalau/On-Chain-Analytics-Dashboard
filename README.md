# On-Chain Analytics Dashboard Smart Contract

A comprehensive Clarity smart contract for tracking and analyzing blockchain metrics on the Stacks network. This contract provides real-time analytics, user metrics tracking, ranking systems, and administrative controls for on-chain data management.

## Features

### 📊 Core Analytics
- **Transaction Tracking**: Records all transactions with type classification, amounts, and timestamps
- **User Metrics**: Tracks individual user statistics including transaction count, total volume, and average transaction size
- **Daily Aggregation**: Aggregates metrics by day (~144 blocks) for trend analysis
- **Global Statistics**: Maintains network-wide totals for transactions, volume, and unique users

### 🏆 Gamification System
- **User Rankings**: Dynamic ranking system based on activity and volume
- **Score Calculation**: Automated scoring: `(tx-count × 10) + (volume ÷ 1,000,000)`
- **Badge Awards**: Users can earn up to 10 achievement badges
- **Leaderboard Support**: Track and compare user performance

### 🔐 Access Control
- **Owner Privileges**: Contract owner has full administrative control
- **Authorized Analysts**: Multi-tier access system for data analysts
- **Dashboard Toggle**: Emergency pause functionality
- **Fee Management**: Configurable analytics access fees

## Contract Structure

### Data Maps
```clarity
user-metrics         → Track per-user analytics
daily-metrics        → Daily aggregated statistics
transaction-logs     → Complete transaction history
user-rankings        → User scores and badges
authorized-analysts  → Access control list
```

### Key Functions

#### Public Functions

**User Registration**
```clarity
(register-user)
```
Registers a new user in the analytics system. Must be called before recording transactions.

**Record Transaction**
```clarity
(record-transaction (amount uint) (tx-type (string-ascii 20)))
```
Records a transaction and updates all relevant metrics.
- `amount`: Transaction amount in microSTX
- `tx-type`: Classification (e.g., "transfer", "swap", "mint")

**Update User Ranking**
```clarity
(update-user-ranking (user principal) (new-rank uint))
```
Updates a user's rank. Requires owner or analyst privileges.

**Add Badge**
```clarity
(add-badge (user principal) (badge (string-ascii 20)))
```
Awards a badge to a user (max 10 badges). Requires owner or analyst privileges.

**Authorize/Revoke Analyst**
```clarity
(authorize-analyst (analyst principal))
(revoke-analyst (analyst principal))
```
Manages analyst access rights. Owner-only function.

**Bulk Update Metrics**
```clarity
(bulk-update-metrics (day uint) (tx-count uint) (volume uint) (users uint))
```
Updates daily metrics in bulk. Useful for data corrections or migrations.

#### Read-Only Functions

**Get User Metrics**
```clarity
(get-user-metrics (user principal))
```
Returns complete metrics for a specific user.

**Get Daily Metrics**
```clarity
(get-daily-metrics (day uint))
```
Returns aggregated metrics for a specific day.

**Get Transaction Log**
```clarity
(get-transaction-log (tx-id uint))
```
Retrieves details of a specific transaction.

**Get Global Stats**
```clarity
(get-global-stats)
```
Returns network-wide statistics.

**Calculate User Score**
```clarity
(calculate-user-score (user principal))
```
Computes the current score for any user.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Unauthorized: Owner privileges required |
| u101 | `err-invalid-params` | Invalid parameters provided |
| u102 | `err-not-found` | Requested data not found |
| u103 | `err-already-exists` | Resource already exists |
| u104 | `err-unauthorized` | Unauthorized access attempt |
| u105 | `err-invalid-principal` | Invalid principal address |

## Usage Examples

### Basic User Flow
```clarity
;; 1. Register as a user
(contract-call? .analytics-dashboard register-user)

;; 2. Record a transaction
(contract-call? .analytics-dashboard record-transaction u5000000 "transfer")

;; 3. Check your metrics
(contract-call? .analytics-dashboard get-user-metrics tx-sender)
```

### Analyst Operations
```clarity
;; Update user ranking
(contract-call? .analytics-dashboard update-user-ranking 'SP1234... u42)

;; Award a badge
(contract-call? .analytics-dashboard add-badge 'SP1234... "top-trader")

;; Bulk update daily metrics
(contract-call? .analytics-dashboard bulk-update-metrics u1000 u500 u75000000 u250)
```

### Administrative Tasks
```clarity
;; Authorize a new analyst
(contract-call? .analytics-dashboard authorize-analyst 'SP5678...)

;; Toggle dashboard status
(contract-call? .analytics-dashboard toggle-dashboard)

;; Update fee
(contract-call? .analytics-dashboard set-analytics-fee u2000000)
```

## Security Features

- ✅ **Input Validation**: All user inputs are validated before processing
- ✅ **Access Control**: Role-based permissions for sensitive operations
- ✅ **Integer Overflow Protection**: Safe arithmetic operations
- ✅ **Principal Validation**: Prevents invalid principal addresses
- ✅ **Emergency Controls**: Dashboard can be paused by owner

## Deployment

1. Deploy the contract to Stacks blockchain
2. Contract owner is automatically set to deployer
3. Owner is automatically added as an authorized analyst
4. Dashboard starts in active state

## Configuration

Default settings:
- **Analytics Fee**: 1 STX (1,000,000 microSTX)
- **Dashboard Status**: Active
- **Blocks per Day**: 144 (approximate)
- **Max Badges**: 10 per user

## Best Practices

1. **Always register** users before recording transactions
2. **Validate inputs** on the client side before contract calls
3. **Use bulk updates** for efficiency when updating multiple metrics
4. **Monitor daily metrics** for anomalies or unusual patterns
5. **Regular backups** of critical ranking and badge data

## Gas Optimization

- Uses efficient data structures (maps over lists)
- Minimal on-chain storage for transaction logs
- Batch operations available for bulk updates
- Read-only functions for data queries (no gas cost)
