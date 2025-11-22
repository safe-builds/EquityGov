# EquityGov

A blockchain-based governance contract for shareholder proposals and board nominations featuring token-weighted voting and multi-signature execution for corporate resolutions.

## Overview

EquityGov is a Clarity smart contract built on the Stacks blockchain that enables decentralized corporate governance through on-chain voting and multi-signature approval mechanisms. The contract facilitates shareholder participation in corporate decisions and board member nominations with transparent, immutable vote records.

## Features

- **Token-Weighted Voting**: Voting power proportional to shareholder equity stakes
- **Shareholder Proposals**: Create and vote on corporate resolutions and board nominations
- **Board Nominations**: Nominate and approve board members through democratic voting
- **Multi-Signature Execution**: Require multiple authorized signers to execute approved proposals
- **Quorum Requirements**: Configurable quorum thresholds to ensure representative participation
- **Time-Based Voting Periods**: Defined voting windows with automatic expiration
- **Transparent Vote Tracking**: Immutable records of all votes and their weights
- **Dual Governance**: Combines democratic voting with multi-sig security controls

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Governance Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Proposal Duration | 144 blocks (~1 day) | Time window for voting on proposals |
| Quorum Percentage | 20% | Minimum participation required for validity |
| Approval Threshold | 51% | Percentage of votes needed for approval |
| Minimum Signatures | 3 | Required multi-sig approvals for execution |
| Board Term | 52,560 blocks (~1 year) | Duration of board member terms |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u102 | ERR-PROPOSAL-EXPIRED | Voting period has ended |
| u103 | ERR-PROPOSAL-NOT-ACTIVE | Proposal voting period still active |
| u104 | ERR-ALREADY-VOTED | Shareholder has already voted |
| u105 | ERR-INSUFFICIENT-VOTES | Proposal failed to meet thresholds |
| u106 | ERR-ALREADY-EXECUTED | Proposal has been executed |
| u107 | ERR-NOMINATION-NOT-FOUND | Nomination ID does not exist |
| u108 | ERR-INVALID-SIGNATURE | Signature verification failed |
| u109 | ERR-INSUFFICIENT-SIGNERS | Not enough multi-sig approvals |
| u110 | ERR-ALREADY-SIGNED | Signer has already approved |
| u111 | ERR-INVALID-VOTING-POWER | Invalid voting power value |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd EquityGov
```

2. Navigate to the contract directory:
```bash
cd EquityGov_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Initialize Shareholders

The contract owner must initialize shareholders with their voting power:

```clarity
;; Initialize a shareholder with 1000 voting power
(contract-call? .EquityGov initialize-shareholder 'ST1SHAREHOLDER 1000)

;; Update voting power for existing shareholder
(contract-call? .EquityGov update-voting-power 'ST1SHAREHOLDER 1500)
```

### Add Authorized Signers

Configure multi-signature execution by adding authorized signers:

```clarity
;; Add authorized signer
(contract-call? .EquityGov add-authorized-signer 'ST1SIGNER1)
(contract-call? .EquityGov add-authorized-signer 'ST1SIGNER2)
(contract-call? .EquityGov add-authorized-signer 'ST1SIGNER3)
```

### Create a Proposal

Shareholders can create proposals for corporate resolutions:

```clarity
;; Create a corporate resolution proposal
(contract-call? .EquityGov create-proposal
    "Approve Q4 Budget"
    "Proposal to approve the Q4 operating budget of $2M for expansion initiatives"
    "resolution"
    none)

;; Create a board nomination proposal
(contract-call? .EquityGov create-proposal
    "Nominate Jane Doe to Board"
    "Proposal to nominate Jane Doe as board member for expertise in blockchain technology"
    "board-nomination"
    (some 'ST1NOMINEE))
```

### Vote on Proposals

Shareholders vote on active proposals with their full voting power:

```clarity
;; Vote in favor of proposal 0
(contract-call? .EquityGov vote u0 true)

;; Vote against proposal 1
(contract-call? .EquityGov vote u1 false)
```

### Finalize Proposal

After the voting period ends, finalize the proposal to check results:

```clarity
;; Finalize proposal and check if it passed
(contract-call? .EquityGov finalize-proposal u0)
```

### Multi-Signature Execution

Authorized signers must approve proposals for final execution:

```clarity
;; Each authorized signer signs the proposal
(contract-call? .EquityGov sign-execution u0)  ;; Signer 1
(contract-call? .EquityGov sign-execution u0)  ;; Signer 2
(contract-call? .EquityGov sign-execution u0)  ;; Signer 3 (triggers execution)
```

### Query Contract State

Read-only functions to check contract state:

```clarity
;; Get proposal details
(contract-call? .EquityGov get-proposal u0)

;; Check voting power
(contract-call? .EquityGov get-voting-power 'ST1SHAREHOLDER)

;; Verify if quorum met
(contract-call? .EquityGov check-quorum u0)

;; Verify if approval threshold met
(contract-call? .EquityGov check-approval u0)

;; Check board member status
(contract-call? .EquityGov is-board-member 'ST1NOMINEE)

;; Get signature count
(contract-call? .EquityGov get-signature-count u0)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**initialize-shareholder**
```clarity
(initialize-shareholder (shareholder principal) (voting-power uint))
```
Initialize a shareholder with voting power. Only callable by contract owner.
- Parameters:
  - `shareholder`: Principal address of the shareholder
  - `voting-power`: Number of votes (must be > 0)
- Returns: `(ok true)` on success
- Errors: ERR-NOT-AUTHORIZED, ERR-INVALID-VOTING-POWER

**update-voting-power**
```clarity
(update-voting-power (shareholder principal) (new-power uint))
```
Update existing shareholder's voting power. Only callable by contract owner.
- Parameters:
  - `shareholder`: Principal address of the shareholder
  - `new-power`: New voting power amount
- Returns: `(ok true)` on success
- Errors: ERR-NOT-AUTHORIZED

**add-authorized-signer**
```clarity
(add-authorized-signer (signer principal))
```
Add a principal as authorized multi-sig signer. Only callable by contract owner.
- Parameters:
  - `signer`: Principal address to authorize
- Returns: `(ok true)` on success
- Errors: ERR-NOT-AUTHORIZED

**remove-authorized-signer**
```clarity
(remove-authorized-signer (signer principal))
```
Remove multi-sig authorization from a principal. Only callable by contract owner.
- Parameters:
  - `signer`: Principal address to deauthorize
- Returns: `(ok true)` on success
- Errors: ERR-NOT-AUTHORIZED

**remove-board-member**
```clarity
(remove-board-member (member principal))
```
Remove a board member. Only callable by contract owner.
- Parameters:
  - `member`: Principal address of board member
- Returns: `(ok true)` on success
- Errors: ERR-NOT-AUTHORIZED

#### Proposal Functions

**create-proposal**
```clarity
(create-proposal (title (string-ascii 100))
                 (description (string-ascii 500))
                 (proposal-type (string-ascii 20))
                 (nominee (optional principal)))
```
Create a new governance proposal. Only shareholders can create proposals.
- Parameters:
  - `title`: Proposal title (max 100 characters)
  - `description`: Detailed description (max 500 characters)
  - `proposal-type`: Either "resolution" or "board-nomination"
  - `nominee`: Required for board nominations, none for resolutions
- Returns: `(ok proposal-id)` on success
- Errors: ERR-NOT-AUTHORIZED

**vote**
```clarity
(vote (proposal-id uint) (vote-for bool))
```
Cast a vote on an active proposal using full voting power.
- Parameters:
  - `proposal-id`: ID of the proposal
  - `vote-for`: true for yes, false for no
- Returns: `(ok true)` on success
- Errors: ERR-NOT-AUTHORIZED, ERR-PROPOSAL-NOT-FOUND, ERR-PROPOSAL-EXPIRED, ERR-ALREADY-VOTED

**finalize-proposal**
```clarity
(finalize-proposal (proposal-id uint))
```
Finalize a proposal after voting period ends and check if it passed.
- Parameters:
  - `proposal-id`: ID of the proposal
- Returns: `(ok true)` on success
- Errors: ERR-PROPOSAL-NOT-FOUND, ERR-PROPOSAL-NOT-ACTIVE, ERR-ALREADY-EXECUTED

**sign-execution**
```clarity
(sign-execution (proposal-id uint))
```
Sign a proposal for multi-sig execution. Only authorized signers can call.
- Parameters:
  - `proposal-id`: ID of the approved proposal
- Returns: `(ok true)` on success
- Errors: ERR-NOT-AUTHORIZED, ERR-PROPOSAL-NOT-FOUND, ERR-INSUFFICIENT-VOTES, ERR-ALREADY-SIGNED

### Read-Only Functions

**get-proposal**
```clarity
(get-proposal (proposal-id uint))
```
Retrieve full proposal details.
- Returns: Proposal tuple or none

**get-voting-power**
```clarity
(get-voting-power (shareholder principal))
```
Get voting power for a shareholder.
- Returns: uint (voting power)

**get-total-voting-power**
```clarity
(get-total-voting-power)
```
Get total voting power across all shareholders.
- Returns: `(ok uint)`

**is-authorized-signer**
```clarity
(is-authorized-signer (signer principal))
```
Check if principal is an authorized multi-sig signer.
- Returns: bool

**get-vote**
```clarity
(get-vote (proposal-id uint) (voter principal))
```
Get vote details for a specific voter on a proposal.
- Returns: Vote tuple or none

**get-nomination**
```clarity
(get-nomination (nomination-id uint))
```
Retrieve board nomination details.
- Returns: Nomination tuple or none

**is-board-member**
```clarity
(is-board-member (member principal))
```
Check if principal is currently an active board member.
- Returns: bool

**get-board-member**
```clarity
(get-board-member (member principal))
```
Get board member details including term dates.
- Returns: Board member tuple or none

**get-signature-count**
```clarity
(get-signature-count (proposal-id uint))
```
Get number of multi-sig signatures for a proposal.
- Returns: uint

**has-signed**
```clarity
(has-signed (proposal-id uint) (signer principal))
```
Check if a signer has approved a proposal.
- Returns: bool

**check-quorum**
```clarity
(check-quorum (proposal-id uint))
```
Calculate if proposal has met quorum requirement.
- Returns: `(ok bool)`

**check-approval**
```clarity
(check-approval (proposal-id uint))
```
Calculate if proposal has met approval threshold.
- Returns: `(ok bool)`

**get-proposal-nonce**
```clarity
(get-proposal-nonce)
```
Get current proposal counter (next proposal ID).
- Returns: `(ok uint)`

**get-nomination-nonce**
```clarity
(get-nomination-nonce)
```
Get current nomination counter.
- Returns: `(ok uint)`

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `EquityGov_contract/settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure mainnet settings in `EquityGov_contract/settings/Mainnet.toml`

2. Review deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Steps

After deployment, the contract owner should:

1. Initialize all shareholders with their voting power
2. Add authorized multi-sig signers (minimum 3 recommended)
3. Verify total voting power is correctly calculated
4. Test proposal creation and voting flow on testnet first

## Security Notes

### Access Control

- **Contract Owner**: Has exclusive rights to initialize shareholders, update voting power, manage authorized signers, and remove board members
- **Shareholders**: Can create proposals and vote based on their voting power
- **Authorized Signers**: Can sign approved proposals for multi-sig execution
- **Board Members**: Tracked on-chain with term limits and active status

### Security Best Practices

1. **Multi-Signature Protection**: Proposals require both democratic approval (quorum + threshold) and multi-sig execution (minimum 3 signatures)
2. **Single Vote Per Shareholder**: Each shareholder can only vote once per proposal
3. **Time-Bound Voting**: Proposals have fixed voting periods to prevent manipulation
4. **Immutable Vote Records**: All votes are permanently recorded on-chain
5. **Voting Power Validation**: Ensures voting power is greater than zero when initialized
6. **Double Execution Prevention**: Proposals cannot be executed or finalized twice

### Potential Risks

1. **Centralization Risk**: Contract owner has significant control over voting power distribution
2. **Signer Collusion**: Authorized signers could collude to approve unfavorable proposals
3. **Voting Power Manipulation**: Owner can modify voting power, potentially affecting outcomes
4. **No Vote Delegation**: Shareholders cannot delegate their voting power
5. **Block Time Variance**: Proposal durations are block-based and may vary in real time

### Recommendations

- Distribute contract ownership through a multi-sig wallet
- Require at least 5 authorized signers for production use
- Implement regular audits of voting power distributions
- Monitor proposal execution patterns for anomalies
- Consider implementing vote delegation in future versions
- Add emergency pause functionality for critical situations
- Implement proposal deposit mechanisms to prevent spam

## Governance Workflow

1. **Setup Phase**
   - Contract owner initializes shareholders with voting power
   - Contract owner adds authorized multi-sig signers

2. **Proposal Creation**
   - Shareholder creates proposal (resolution or board nomination)
   - Proposal becomes active immediately with 144-block voting window

3. **Voting Phase**
   - Shareholders cast votes (for or against) during voting period
   - Each shareholder can vote once with their full voting power
   - Vote counts are tracked in real-time

4. **Finalization Phase**
   - After voting period ends, anyone can finalize the proposal
   - System checks quorum (20% participation) and approval (51% of votes)
   - Board nominations automatically create board member records if approved

5. **Execution Phase**
   - Authorized signers review approved proposals
   - Minimum 3 signatures required for execution
   - Proposal executes automatically when threshold is met

## License

This project is provided as-is for governance and voting applications on the Stacks blockchain.

## Contributing

Contributions are welcome. Please ensure all changes include appropriate tests and documentation.

## Support

For issues, questions, or contributions, please open an issue in the project repository.
