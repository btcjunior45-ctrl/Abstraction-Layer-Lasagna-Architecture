# Abstraction-Layer-Lasagna-Architecture

A Clarity smart contract system demonstrating layered architectural patterns with metrics for code complexity and abstraction depth.

## Overview

This project implements a multi-layered smart contract architecture that tracks and measures the complexity introduced by various levels of abstraction in decentralized applications. It provides two core contracts that work independently to analyze and score different aspects of architectural complexity.

## Contracts

### 1. indirection-induced-confusion-depth
Measures the depth of indirection in code paths by tracking how many files, functions, or layers a developer must navigate to understand a single operation. This contract maintains a registry of code paths and calculates confusion metrics based on the number of hops required.

**Key Features:**
- Track file traversal depth for operations
- Calculate minimum required file count for understanding
- Score complexity based on navigation overhead
- Maintain historical depth records

### 2. enterprise-pattern-cargo-culting-score
Evaluates the application of design patterns by analyzing whether patterns are used appropriately or simply copied from examples without understanding their necessity. This contract scores pattern usage based on actual value provided versus complexity introduced.

**Key Features:**
- Register design pattern implementations
- Calculate utility-to-complexity ratios
- Identify unnecessary pattern applications
- Generate cargo-culting scores

## Architecture Philosophy

This system embodies the concept of "Abstraction-Layer Lasagna" - multiple layers of abstraction that, while individually sensible, collectively create significant cognitive overhead. The contracts themselves serve as tools to measure and understand this phenomenon.

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks blockchain wallet for deployment

### Installation

```bash
git clone <repository-url>
cd Abstraction-Layer-Lasagna-Architecture
clarinet check
```

### Running Tests

```bash
clarinet test
```

### Deployment

```bash
clarinet deploy
```

## Contract Interaction

### Indirection Depth Contract

**Add a code path:**
```clarity
(contract-call? .indirection-induced-confusion-depth register-code-path 
  "query-execution" 
  (list "controller" "service" "manager" "repository" "dao" "orm" "database"))
```

**Calculate depth:**
```clarity
(contract-call? .indirection-induced-confusion-depth calculate-depth "query-execution")
```

### Pattern Cargo-Culting Contract

**Register pattern usage:**
```clarity
(contract-call? .enterprise-pattern-cargo-culting-score register-pattern
  "singleton-factory-adapter"
  u3  ;; complexity score
  u1) ;; actual value provided
```

**Get cargo-culting score:**
```clarity
(contract-call? .enterprise-pattern-cargo-culting-score get-cargo-cult-score "singleton-factory-adapter")
```

## Use Cases

1. **Code Review Automation**: Integrate these contracts into CI/CD pipelines to automatically flag overly complex abstraction patterns
2. **Architecture Auditing**: Generate reports on architectural complexity for existing codebases
3. **Team Education**: Use metrics to educate developers on the cost of unnecessary abstraction
4. **Refactoring Prioritization**: Identify highest-impact areas for simplification efforts

## Metrics Explained

### Indirection Depth Score
- **0-3**: Simple and direct (Excellent)
- **4-6**: Moderate complexity (Acceptable)
- **7+**: High confusion potential (Needs refactoring)

### Cargo-Culting Score
- **0.0-0.3**: Patterns well-justified (Excellent)
- **0.4-0.7**: Some unnecessary complexity (Review)
- **0.8-1.0**: Significant over-engineering (Refactor)

## Development

### Project Structure
```
Abstraction-Layer-Lasagna-Architecture/
├── contracts/
│   ├── indirection-induced-confusion-depth.clar
│   └── enterprise-pattern-cargo-culting-score.clar
├── tests/
│   ├── indirection-induced-confusion-depth_test.ts
│   └── enterprise-pattern-cargo-culting-score_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
└── README.md
```

### Adding New Metrics

To extend the system with additional architectural metrics:

1. Create a new contract in `contracts/`
2. Define data structures for your metric
3. Implement calculation functions
4. Add corresponding tests
5. Update documentation

## Contributing

Contributions are welcome! Please ensure:
- All contracts pass `clarinet check`
- Tests are included for new features
- Documentation is updated
- Code follows Clarity best practices

## License

MIT License - see LICENSE file for details

## Acknowledgments

Inspired by real-world experiences with overly abstracted codebases and the desire to quantify architectural complexity in a meaningful way.

## Contact

For questions or suggestions, please open an issue on GitHub.

---

**Note**: This project is designed for educational and analytical purposes. The concepts of "lasagna architecture" and "cargo-culting" are presented to help teams think critically about their architectural decisions.
