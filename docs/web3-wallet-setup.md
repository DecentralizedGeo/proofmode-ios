# Web3 Wallet Setup Guide

This guide explains how to configure and enable the Web3 wallet functionality in ProofMode for iOS.

## Prerequisites

1. **Privy Account**: Sign up at [privy.io](https://privy.io)
2. **iOS Development Environment**: Xcode 14+ with iOS 15+ deployment target
3. **ProofMode Source Code**: This repository with Web3 integration

## Step 1: Privy Dashboard Setup

1. **Create a Privy App**:
   - Log into your Privy dashboard
   - Create a new app for your ProofMode instance
   - Note down your `APP_ID` and `APP_CLIENT_ID`

2. **Configure Authentication Methods**:
   - Enable SMS authentication in your Privy app settings
   - Enable Email authentication if desired
   - Configure your app's authentication settings

## Step 2: Configure ProofMode

1. **Add Privy Credentials**:
   ```swift
   // File: Proofmode/PrivyConfig.swift
   struct PrivyAppConfig {
       static let appId: String = "your_privy_app_id_here"
       static let appClientId: String = "your_privy_client_id_here"
   }
   ```

2. **Verify Dependencies** (already included):
   ```
   Swift Package Manager dependency: https://github.com/privy-io/privy-ios
   Version: 2.3.0 (exact version locked in Package.resolved)
   ```

## Step 3: Build and Test

1. **Open Project**:
   ```bash
   open Proofmode.xcworkspace
   ```

2. **Build the App**:
   - Select your target device or simulator
   - Press ⌘+R to build and run

3. **Test Authentication**:
   - Open ProofMode app
   - Navigate to Settings
   - Tap the "Web3 Wallet" tile
   - Try SMS authentication with your phone number
   - Verify OTP code delivery and verification

## Step 4: Security Considerations

1. **Keep Credentials Secure**:
   - Never commit actual credentials to version control
   - Use the pattern of keeping a `PrivyConfig copy.swift` with real credentials locally
   - Only commit `PrivyConfig.swift` with empty strings

2. **Environment-Specific Configs**:
   - Consider using different Privy apps for development/production
   - Use Xcode build configurations to manage different environments

## Troubleshooting

### Common Issues

1. **"Invalid SMS verification code"**:
   - Verify your Privy credentials are correct
   - Check that SMS is enabled in your Privy app settings
   - Ensure phone number is in international format (+1234567890)

2. **"Failed to initialize Privy SDK"**:
   - Check your appId and appClientId are not empty
   - Verify network connectivity
   - Ensure you're using a valid Privy account

3. **"Failed to send SMS code"**:
   - Verify SMS is enabled in Privy dashboard
   - Check phone number format
   - Ensure you haven't exceeded SMS rate limits

4. **SwiftUI State Issues**:
   - Check that PrivyManager is properly marked as @StateObject or @ObservedObject
   - Verify Published properties are being updated on main thread

### Debug Logging

Enable verbose logging to see detailed information:
```swift
// Already enabled in PrivyManager initialization
loggingConfig: .init(logLevel: .verbose)
```

Check Xcode Console for `PrivyManager` logs during authentication.

### Build Issues

1. **Swift Package Manager Problems**:
   - Clean build folder (⌘+Shift+K)
   - Reset Package Caches: File → Packages → Reset Package Caches
   - Check Package.resolved for correct Privy SDK version

2. **iOS Version Compatibility**:
   - Ensure deployment target is iOS 15.0 or higher
   - Privy SDK requires modern Swift concurrency features

## Support

- **Privy Documentation**: [docs.privy.io](https://docs.privy.io)
- **iOS SDK Reference**: [GitHub - privy-io/privy-ios](https://github.com/privy-io/privy-ios)
