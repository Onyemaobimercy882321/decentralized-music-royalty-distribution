# Decentralized Music Royalty Distribution

An automated blockchain-based music royalty platform that tracks plays across all platforms and distributes payments instantly to artists, songwriters, producers, and collaborators.

## Overview

Traditional music royalty systems suffer from:
- **Delayed Payments**: Artists wait months or quarters to receive royalties
- **Poor Transparency**: Complex reporting makes it difficult to verify earnings
- **High Fees**: Traditional deals give artists only 15% of revenue
- **Manual Processes**: Royalty splits require manual calculation and distribution

This decentralized system solves these problems by:
- Processing micropayments in real-time
- Providing transparent, verifiable on-chain records
- Giving musicians 85% of revenue
- Automating complex royalty splits for collaborations
- Eliminating intermediaries and reducing fees

## Economic Impact

- **$5B+ annually** in royalty processing volume potential
- **85% revenue share** for artists vs 15% traditional
- **Real-time payments** eliminating months-long delays
- **Sustainable living** for independent artists
- **Transparent analytics** on listener demographics and geography

## Smart Contracts

### 1. Play Tracking and Attribution (`play-tracking-and-attribution.clar`)

Handles individual song play tracking and instant royalty distribution:

**Core Features:**
- Register songs with rights holder information
- Record plays from streaming services, radio, venues, and public spaces
- Track unique listener identifiers to prevent fraud
- Calculate and distribute royalties automatically per play
- Provide detailed analytics on plays, revenue, and listener data
- Support audio fingerprinting attribution
- Handle geographic tracking for regional licensing

**Key Functions:**
- `register-song`: Register a new song with rights holder and royalty percentage
- `record-play`: Log a play event and trigger instant payment
- `get-song-analytics`: Retrieve play counts, revenue, and listener data
- `get-artist-earnings`: View total earnings for a specific artist
- `withdraw-royalties`: Artists can withdraw accumulated royalties

### 2. Collaborative Creation Royalties (`collaborative-creation-royalties.clar`)

Manages complex multi-party royalty arrangements:

**Core Features:**
- Split royalties among multiple writers, producers, and featured artists
- Handle sample clearance with automatic passthrough to original creators
- Enable remix and cover artists to share revenue with original songwriters
- Create royalty pools for albums and compilations
- Manage synchronization licensing for film, TV, and advertising
- Support nested royalty structures (e.g., sample of a remix)
- Automate percentage-based distribution to all contributors

**Key Functions:**
- `create-collaboration`: Define a song with multiple contributors and split percentages
- `register-sample`: Link sampled content with automatic royalty passthrough
- `create-album-pool`: Group songs into albums with track-level distribution
- `record-sync-license`: Process licensing deals with negotiated rates
- `distribute-royalties`: Automatically split and distribute earnings to all parties
- `update-split-percentages`: Modify agreements when contributors negotiate changes

## Technical Architecture

**Blockchain:** Built on Stacks blockchain using Clarity smart contracts
**Payment Processing:** Real-time micropayments using STX tokens
**Data Storage:** On-chain storage of song metadata, play events, and royalty splits
**Security:** Immutable ownership records and transparent payment trails

## Use Cases

### Independent Artist
Sarah releases her single independently. The system:
1. Tracks 50,000 plays across Spotify, Apple Music, and YouTube
2. Calculates $850 in royalties (85% share)
3. Distributes payment instantly to her wallet
4. Shows analytics: 60% listeners age 18-34, top cities: NYC, LA, London

### Multi-Artist Collaboration
A hip-hop track with 4 contributors:
- Main artist (50%)
- Featured artist (25%)
- Producer (20%)
- Beat maker who sampled classic song (5% → 2% to original songwriter)

Each play automatically splits payment to all 5 parties including the original songwriter.

### Album Release
An album with 12 tracks creates a royalty pool. Sync licensing for a TV show pays $10,000:
- Distributed proportionally based on which track was used
- All contributors to that specific track receive their negotiated percentages
- Payment processed instantly upon license agreement

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm for testing

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd decentralized-music-royalty-distribution

# Install dependencies
npm install

# Run tests
npm test

# Check contract syntax
clarinet check
```

### Deployment

```bash
# Deploy to testnet
clarinet deployments apply --testnet

# Deploy to mainnet
clarinet deployments apply --mainnet
```

## Testing

The project includes comprehensive tests covering:
- Song registration and play tracking
- Multi-party royalty splits
- Sample clearance and nested royalties
- Album pools and synchronization licensing
- Edge cases and error handling

Run tests with:
```bash
npm test
```

## Smart Contract Security

- **Access Control**: Only authorized addresses can register plays
- **Validation**: Strict input validation on all functions
- **Overflow Protection**: Safe arithmetic operations
- **Immutable Records**: Play history cannot be altered
- **Transparent Auditing**: All transactions verifiable on-chain

## Roadmap

**Phase 1** (Current)
- Core play tracking functionality
- Basic collaborative royalty splits
- Manual play recording via authorized services

**Phase 2**
- Integration with major streaming platforms via APIs
- Audio fingerprinting for automatic attribution
- Mobile app for artists to view analytics

**Phase 3**
- Cross-chain compatibility for broader adoption
- AI-powered fraud detection
- Decentralized governance for platform rules

**Phase 4**
- Global expansion with multi-currency support
- NFT integration for limited edition releases
- Fan-powered micro-investments in artists

## Contributing

Contributions are welcome! Please read our contributing guidelines before submitting PRs.

## License

MIT License - see LICENSE file for details

## Contact

For questions, support, or partnership inquiries, please open an issue or contact the development team.

---

**Empowering artists through transparent, instant, and fair royalty distribution on the blockchain.**
