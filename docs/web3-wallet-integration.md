# Web3 Wallet Integration - Technical Documentation

This document provides technical details about the Web3 wallet integration added to ProofMode for iOS using the Privy SDK.

## Architecture Overview

The Web3 wallet functionality is built around three core components using modern iOS development patterns:

### 1. PrivyManager.swift
The central ObservableObject class that manages all Privy SDK interactions:

- **Authentication Flow**: Handles SMS/Email OTP sending and verification using async/await
- **Wallet Management**: Creates and manages embedded Ethereum wallets
- **State Management**: Uses @Published properties for reactive SwiftUI updates
- **Error Handling**: Comprehensive error catching with user-friendly messaging

### 2. PrivyConfig.swift
Configuration struct containing Privy SDK credentials:

```swift
struct PrivyAppConfig {
    static let appId: String = "your_privy_app_id"
    static let appClientId: String = "your_privy_client_id"
}
```

### 3. SettingsView.swift Integration
SwiftUI interface components integrated into the existing settings flow:

- **Web3WalletTileView**: Settings tile showing wallet connection status
- **Web3WalletDetailView**: Full-screen authentication and management interface
- **Reactive State**: Real-time updates using ObservableObject pattern

## Key Features

### Authentication Methods
- **SMS OTP**: Phone number verification with SMS codes
- **Email OTP**: Email verification with emailed codes
- **Input Validation**: Automatic formatting and validation of phone numbers and emails

### Wallet Management
- **Automatic Creation**: Embedded Ethereum wallets created upon successful authentication
- **Address Display**: Wallet addresses shown with truncated format for UI
- **State Persistence**: Authentication state maintained across app sessions
- **Secure Storage**: Leverages iOS Keychain through Privy SDK

### SwiftUI Integration
- **Native UI**: Seamlessly integrated into existing ProofMode settings
- **Reactive Updates**: Real-time state changes reflected in UI
- **Sheet Presentation**: Modal authentication flow using SwiftUI sheets
- **Error Display**: In-context error messaging

## Implementation Notes

### Dependencies
```swift
.package(url: "https://github.com/privy-io/privy-ios", exact: "2.3.0")
```

### SDK Initialization
```swift
let config = PrivyConfig(
    appId: PrivyAppConfig.appId,
    appClientId: PrivyAppConfig.appClientId,
    loggingConfig: .init(logLevel: .verbose)
)
privy = PrivySdk.initialize(config: config)
```

### Authentication State Monitoring
```swift
Task {
    let authState = await privy.getAuthState()
    DispatchQueue.main.async {
        switch authState {
        case .authenticated(let user):
            self.handleAuthenticated(user)
        case .unauthenticated:
            self.handleUnauthenticated()
        }
    }
}
```

## Security Considerations

1. **Credential Storage**: Privy SDK handles secure storage of cryptographic keys
2. **Session Management**: Authentication sessions managed by Privy infrastructure
3. **Local Storage**: Only wallet addresses and basic state stored locally
4. **Network Security**: All communications encrypted via HTTPS

## Debugging

Enable verbose logging in `PrivyConfig` for debugging authentication issues:
```swift
loggingConfig: .init(logLevel: .verbose)
```

Common debugging steps:
1. Verify appId and appClientId are correctly configured
2. Check network connectivity for OTP delivery
3. Ensure phone numbers are in proper international format
4. Verify OTP codes are entered without extra spaces

## Future Enhancements

Potential areas for expansion:
- Multi-chain wallet support (Solana, Polygon, etc.)
- Custom wallet naming and management
- Integration with ProofMode's existing cryptographic signatures
- Wallet-based media file signing and verification
