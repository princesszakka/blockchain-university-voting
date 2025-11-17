
A decentralized voting platform for university governance that enables students to participate in leadership elections and policy decisions through transparent, immutable blockchain-based ballots.

## Overview

This system provides a secure and transparent mechanism for conducting university-wide elections and policy referendums. Students can cast votes for student body representatives, club officers, and institutional policies while maintaining voter privacy and ensuring ballot integrity.

## Core Features

### Election Management
- Create multiple concurrent elections with distinct voting periods
- Support for both candidate-based elections and yes/no policy ballots
- Configurable voting windows with defined start and end blocks
- Administrative controls for election lifecycle management

### Voting Mechanism
- One vote per student per election
- Transparent vote tallying on-chain
- Immutable ballot records
- Real-time results visibility
- Prevention of double voting

### Voter Registration
- Student ID verification system
- Automatic eligibility verification
- Registration tracking per election

### Result Certification
- Final tally validation
- Election result publication
- Winner determination for candidate elections
- Policy approval/rejection for referendums

## Technical Architecture

### Data Structures

**Elections**: Track all active and historical elections with metadata including title, description, election type, candidate/option lists, voting period, and participation statistics.

**Voter Registry**: Maintains eligible voter lists with registration status and vote casting records per election.

**Ballots**: Stores individual vote records while maintaining voter privacy through pseudonymous principal addresses.

### Access Control

- **Admin Role**: System administrators can create elections, register voters, and finalize results
- **Voter Role**: Registered students can cast votes during active election periods
- **Public Read**: Anyone can view election details and results

## Usage Flow

1. **Election Setup**: Administrator creates election with candidates/options and voting window
2. **Voter Registration**: Students register for specific elections during registration period
3. **Voting Phase**: Registered voters cast ballots during designated voting window
4. **Tally & Results**: System aggregates votes and publishes results after voting ends
5. **Certification**: Administrator finalizes and certifies election outcomes

## Security Considerations

- Principal-based authentication ensures only eligible students vote
- Block height timing prevents premature or late voting
- Immutable ledger provides audit trail
- Double voting prevention through registration checks

## Contract Functions

### Administrative Functions
- `create-election`: Initialize new election or referendum
- `register-voter`: Add eligible students to voter registry
- `finalize-election`: Close voting and certify results

### Voter Functions
- `cast-vote`: Submit ballot for registered election
- `check-registration`: Verify voter eligibility status

### Query Functions
- `get-election-details`: Retrieve election information
- `get-vote-count`: Check current tally for candidate/option
- `get-election-results`: View final certified results
- `get-voter-status`: Check if student has voted

## Development

Built with Clarity smart contract language for Stacks blockchain.

### Prerequisites
- Clarinet CLI
- Stacks wallet for testing

### Testing
```bash
clarinet check
clarinet test
```

## License

MIT License - Open source for educational institutions
