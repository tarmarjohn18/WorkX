
## Features

### Core Functionality
- **Job Posting**: Employers can create job listings with detailed requirements and payment terms
- **Fair Bidding**: Workers can submit competitive bids with transparent pricing
- **Escrow System**: Automated payment holding and release based on job completion
- **Reputation System**: Track employer and worker performance over time
- **Dispute Resolution**: Built-in mechanisms for handling payment disputes

### Smart Contract Features
- **Secure Payments**: STX token-based payments with escrow protection
- **Milestone Tracking**: Break large projects into verifiable milestones
- **Automated Releases**: Smart contract automatically releases payment upon job completion
- **Fee Structure**: Transparent platform fees for marketplace sustainability
- **Data Integrity**: All job data and transactions stored immutably on blockchain

## Architecture

### Contract Structure
```
contracts/
└── labor-marketplace.clar    # Main marketplace contract
```

### Key Data Structures
- **Jobs**: Job listings with requirements, budget, and status
- **Bids**: Worker proposals with pricing and timeline
- **Contracts**: Accepted job agreements between parties
- **Payments**: Escrow and payment tracking
- **Profiles**: User reputation and history

## Getting Started

### Prerequisites
- Clarinet CLI tool
- Stacks wallet for testing
- Node.js for test execution

### Installation
```bash
git clone <repository-url>
cd WorkX
clarinet check
```

### Testing
```bash
clarinet test
```

## Usage

### For Employers
1. Create job posting with clear requirements
2. Set fair budget and timeline expectations  
3. Review worker bids and select best candidate
4. Fund escrow account when accepting bid
5. Mark job as complete to release payment

### For Workers
1. Browse available job listings
2. Submit competitive bids with detailed proposals
3. Begin work once bid is accepted
4. Complete work according to specifications
5. Receive automatic payment upon completion

## Contract Functions

### Job Management
- `create-job`: Create new job listing
- `update-job`: Modify job requirements
- `cancel-job`: Cancel posted job

### Bidding System
- `submit-bid`: Submit bid for job
- `withdraw-bid`: Withdraw submitted bid
- `accept-bid`: Accept worker bid (employers only)

### Payment System
- `fund-escrow`: Fund job escrow account
- `release-payment`: Release payment to worker
- `request-refund`: Request refund for incomplete work

### Reputation System
- `rate-employer`: Rate employer after job completion
- `rate-worker`: Rate worker after job completion
- `get-reputation`: View user reputation score

## Security Features

- **Escrow Protection**: Funds held securely until job completion
- **Access Control**: Only authorized parties can modify contracts
- **Input Validation**: All parameters validated before execution
- **Reentrancy Protection**: Guards against contract exploitation
- **Emergency Procedures**: Admin functions for dispute resolution

## Platform Fees

- Job posting: 1% of job value (minimum 1 STX)
- Successful completion: 2.5% split between platform and insurance fund
- Dispute resolution: Additional 1% processing fee

## Roadmap

- [ ] Multi-token support (beyond STX)
- [ ] Advanced dispute resolution mechanisms
- [ ] Integration with external identity verification
- [ ] Mobile application interface
- [ ] Cross-chain compatibility

## Contributing

1. Fork the repository
2. Create feature branch
3. Add tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit pull request with detailed description

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions and support:
- Create an issue in the GitHub repository
- Join our Discord community
- Review documentation at docs/

---

Built with ❤️ using Stacks and Clarity