# Calendar-Overcommitment-Deflector

## Overview

The Calendar-Overcommitment-Deflector is a smart contract system built on the Stacks blockchain using Clarity that intelligently manages calendar overcommitments by detecting double-bookings and generating polite meeting declines. This system helps professionals maintain healthy work-life boundaries while preserving social capital through context-aware communication.

## System Description

This decentralized application addresses the modern workplace problem of calendar overcommitment by providing two core services:

1. **Meeting Worth Scoring**: Automatically evaluates meeting invitations based on ROI (Return on Investment) using factors like meeting title, attendee list, and agenda entropy
2. **Polite Decline Generation**: Creates contextually appropriate meeting decline messages that maintain professional relationships and social capital

## Architecture

The system consists of two main smart contracts:

### 1. Meeting-Worth-Scoring Contract
- Analyzes meeting metadata to calculate ROI scores
- Uses weighted algorithms considering:
  - Meeting title keywords and priority indicators
  - Attendee relevance and hierarchy
  - Agenda completeness and structure
  - Time slot conflicts and availability
- Returns numerical scores for decision-making

### 2. Polite-No-Generator Contract  
- Generates diplomatic meeting decline messages
- Considers contextual factors:
  - Relationship with meeting organizer
  - Meeting importance level
  - Alternative suggestion capability
  - Professional tone maintenance
- Stores reusable response templates

## Key Features

- **Automated Double-Booking Detection**: Scans calendar conflicts and overlapping commitments
- **ROI-Based Meeting Evaluation**: Intelligent scoring system for meeting prioritization
- **Context-Aware Response Generation**: Tailored decline messages based on professional relationships
- **Social Capital Preservation**: Maintains professional relationships through diplomatic communication
- **Decentralized Architecture**: Operates on Stacks blockchain for transparency and reliability
- **Privacy-Focused**: Processes meeting metadata without compromising sensitive information

## Smart Contract Functions

### Meeting Worth Scoring
- `calculate-meeting-score`: Evaluates meeting ROI based on provided parameters
- `get-score-factors`: Returns weighting factors used in scoring algorithm
- `update-scoring-criteria`: Allows updates to scoring methodology
- `get-meeting-history`: Retrieves historical scoring data

### Polite Response Generation  
- `generate-decline-message`: Creates contextual decline responses
- `store-response-template`: Saves reusable message templates
- `get-response-options`: Returns available response categories
- `update-tone-settings`: Customizes communication style preferences

## Technical Stack

- **Blockchain**: Stacks Network
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet testing suite
- **Deployment**: Stacks Mainnet/Testnet

## Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- [Stacks Wallet](https://wallet.hiro.so/) for mainnet interaction
- Node.js for testing utilities

### Installation

1. Clone the repository:
```bash
git clone https://github.com/ibrahimahmed12503-oss/Calendar-Overcommitment-Deflector.git
cd Calendar-Overcommitment-Deflector
```

2. Install dependencies:
```bash
npm install
```

3. Run contract validation:
```bash
clarinet check
```

4. Execute tests:
```bash
clarinet test
```

## Usage Examples

### Scoring a Meeting
```clarity
(contract-call? .meeting-worth-scoring calculate-meeting-score
  "Quarterly Planning Session"
  (list "director" "manager" "team-lead")
  "Detailed agenda with Q4 objectives"
  u60) ;; 60 minute duration
```

### Generating a Polite Decline
```clarity
(contract-call? .polite-no-generator generate-decline-message
  "high-priority-conflict"
  "direct-manager"
  true) ;; include alternative suggestion
```

## Contract Deployment

The contracts are deployed on:
- **Testnet**: Coming soon
- **Mainnet**: Coming soon

Contract addresses will be updated upon deployment.

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Testing

Run the full test suite:
```bash
npm test
```

Individual contract tests:
```bash
clarinet test tests/meeting-worth-scoring_test.ts
clarinet test tests/polite-no-generator_test.ts
```

## Security Considerations

- All meeting data is processed locally before blockchain interaction
- No sensitive calendar content is stored on-chain
- User privacy is maintained through data abstraction
- Smart contracts undergo thorough testing before deployment

## Roadmap

- [x] Core smart contract development
- [x] Basic testing implementation
- [ ] Frontend web application
- [ ] Calendar integration (Google, Outlook)
- [ ] Mobile application
- [ ] Advanced ML-based scoring algorithms
- [ ] Multi-language support for response generation

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support

For support, please open an issue on GitHub or contact the development team.

## Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Clarinet development team for excellent tooling
- Open source community for inspiration and feedback