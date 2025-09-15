# Port of ProofMode to iOS

# ✨ NEW: Web3 Wallet Integration

This version of ProofMode includes Web3 wallet authentication through Privy SDK integration, enabling users to securely authenticate and manage cryptographic wallets alongside their proof data.

## Features

- **SMS/Email OTP Authentication**: Secure phone number and email verification using Privy's authentication system
- **Embedded Wallet Creation**: Automatic Ethereum wallet generation for authenticated users
- **SwiftUI Integration**: Native iOS interface seamlessly integrated into existing settings flow
- **Secure Key Management**: Wallet addresses and authentication state managed through encrypted storage
- **Cross-Platform Ready**: Implementation designed to match Android patterns for consistency

## Setup

To enable Web3 wallet functionality:

1. **Configure Privy Credentials**: 
   - Open `Proofmode/PrivyConfig.swift`
   - Add your Privy `appId` and `appClientId` from your Privy dashboard
   
2. **Dependencies**: 
   - The required Privy SDK dependency is already included via Swift Package Manager
   - No additional setup required

## Usage

Users can access Web3 wallet features through the new "Web3 Wallet" tile in Settings, allowing them to:
- Authenticate using phone number or email with OTP verification
- Generate and manage embedded Ethereum wallets
- View wallet addresses and connection status
- Securely logout and disconnect wallets

## Implementation Details

- **PrivyManager.swift**: Core wallet management and authentication logic using ObservableObject pattern
- **PrivyConfig.swift**: Configuration for Privy SDK credentials  
- **SettingsView.swift**: SwiftUI interface with Web3WalletTileView and Web3WalletDetailView
- Full error handling and reactive state management for seamless user experience

For detailed documentation:
- **[Web3 Wallet Setup Guide](docs/web3-wallet-setup.md)**: Step-by-step configuration and troubleshooting
- **[Technical Documentation](docs/web3-wallet-integration.md)**: Architecture details and implementation notes

This integration enhances ProofMode's cryptographic capabilities while maintaining the app's core principle of invisible, automatic operation.

## Manually Building 

Note: to build, you need to have rust installed and first go into the /Rust folder and run build.sh, to build all required rust code bindings.

## Automated Builds

[![Build Status](https://app.bitrise.io/app/4b2a5da418a79933/status.svg?token=4ud_non1l6Hoo8RZIbmXrg&branch=master)](https://app.bitrise.io/app/4b2a5da418a79933)

Changes to `main` are automatically built on bitrise and the resulting .ipa can be installed on select pre-configured devices. Contributors, please file an issue with your device ID to be added to this list.

Tests will automatically be run for pull requests against `main` from within the project. Because of Bitrise's secret protection scheme, .ipa files will not be produced for PRs.

Separately, [a public testflight beta is available via proofmode.org](https://proofmode.org/install)
