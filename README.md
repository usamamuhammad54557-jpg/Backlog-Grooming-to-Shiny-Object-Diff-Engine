# Backlog-Grooming-to-Shiny-Object-Diff-Engine

A blockchain-based system that compares planned tasks with things you impulsively start instead, built on the Stacks blockchain using Clarity smart contracts.

## Overview

This project implements a decentralized task management and attention tracking system that helps users identify patterns in their work habits. By comparing backlog items with actual activities, the system provides insights into productivity patterns and attention allocation.

## Description

Compares planned tasks with things you impulsively start instead.

## Core Features

### 1. Kanban Abandonment Sensor
Detects when cards fossilize in 'In Progress' status, helping identify bottlenecks and stalled work items.

**Key Capabilities:**
- Track task lifecycle and duration in various states
- Monitor tasks that remain in progress beyond expected timeframes
- Generate alerts for abandoned or stalled work items
- Maintain historical data for pattern analysis

### 2. Novelty Bias Oscillator
Measures attention swings to brand-new ideas, quantifying the tendency to jump to new tasks before completing current ones.

**Key Capabilities:**
- Track creation and prioritization of new tasks
- Measure frequency of attention shifts
- Calculate novelty bias scores based on task switching patterns
- Provide metrics on task completion vs. task creation rates

## Smart Contracts

### `kanban-abandonment-sensor.clar`
Monitors task progress and identifies abandoned work items.

**Core Functions:**
- Task registration and status tracking
- Progress duration monitoring
- Abandonment detection algorithms
- Historical state management

### `novelty-bias-oscillator.clar`
Tracks attention patterns and measures novelty bias.

**Core Functions:**
- Task creation timestamping
- Attention shift tracking
- Novelty score calculations
- Pattern analysis and reporting

## Technical Architecture

### Blockchain Platform
- **Chain**: Stacks Blockchain
- **Language**: Clarity
- **Consensus**: Proof of Transfer (PoX)

### Data Structures
- Task records with state and timing information
- User attention profiles
- Historical activity logs
- Metric aggregations

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a CLI
- Node.js and npm (for testing)
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/usamamuhammad54557-jpg/Backlog-Grooming-to-Shiny-Object-Diff-Engine.git
cd Backlog-Grooming-to-Shiny-Object-Diff-Engine
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

### Testing

Run the test suite:
```bash
clarinet test
```

Run specific contract tests:
```bash
npm test
```

## Usage

### Deploying Contracts

1. Configure your deployment settings in `settings/Devnet.toml`, `settings/Testnet.toml`, or `settings/Mainnet.toml`

2. Deploy to devnet:
```bash
clarinet integrate
```

3. Deploy to testnet/mainnet using Clarinet or Hiro Platform

### Interacting with Contracts

Use Clarinet console for local interaction:
```bash
clarinet console
```

Example interactions:
```clarity
;; Register a new task
(contract-call? .kanban-abandonment-sensor register-task "Implement feature X")

;; Track attention shift
(contract-call? .novelty-bias-oscillator record-attention-shift)
```

## Project Structure

```
Backlog-Grooming-to-Shiny-Object-Diff-Engine/
├── contracts/
│   ├── kanban-abandonment-sensor.clar
│   └── novelty-bias-oscillator.clar
├── tests/
│   ├── kanban-abandonment-sensor.test.ts
│   └── novelty-bias-oscillator.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
├── tsconfig.json
├── vitest.config.js
└── README.md
```

## Development Workflow

1. Create new contracts:
```bash
clarinet contract new <contract-name>
```

2. Develop and test locally using Clarinet

3. Run syntax checks:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

5. Deploy to devnet for integration testing

6. Deploy to testnet for public testing

7. Deploy to mainnet for production

## Configuration

### Clarinet.toml
Main configuration file defining contracts and their dependencies.

### Network Settings
- `settings/Devnet.toml` - Local development configuration
- `settings/Testnet.toml` - Testnet deployment configuration
- `settings/Mainnet.toml` - Mainnet deployment configuration

## Security Considerations

- All contract functions validate caller permissions
- State changes are atomic and verified
- Input validation on all public functions
- No cross-contract dependencies to minimize attack surface

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and syntax checks
5. Submit a pull request

## License

MIT License

## Contact

- GitHub: [@usamamuhammad54557-jpg](https://github.com/usamamuhammad54557-jpg)
- Project Repository: [Backlog-Grooming-to-Shiny-Object-Diff-Engine](https://github.com/usamamuhammad54557-jpg/Backlog-Grooming-to-Shiny-Object-Diff-Engine)

## Acknowledgments

Built with [Clarinet](https://github.com/hirosystems/clarinet) and the Stacks blockchain ecosystem.

---

*This system helps you understand your productivity patterns by tracking what you plan to do versus what you actually end up doing.*
