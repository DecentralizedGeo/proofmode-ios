import Foundation
import SwiftUI
import PrivySDK

class PrivyManager: ObservableObject {
    static let shared = PrivyManager()
    
    private var privy: (any Privy)?
    @Published var isConnected: Bool = false
    @Published var walletAddress: String?
    @Published var errorMessage: String?
    
    private init() {
        initializePrivy()
        checkAuthenticationStatus()
    }
    
    private func initializePrivy() {
        let config = PrivyConfig(
            appId: PrivyAppConfig.appId,
            appClientId: PrivyAppConfig.appClientId,
            loggingConfig: .init(
                logLevel: .verbose
            )
        )
        
        self.privy = PrivySdk.initialize(config: config)
    }
    
    private func checkAuthenticationStatus() {
        guard let privy = privy else { return }
        
        Task {
            let authState = await privy.getAuthState()
            
            DispatchQueue.main.async {
                switch authState {
                case .authenticated(let user):
                    self.isConnected = true
                    // Get the embedded wallet address from Ethereum wallets
                    if let ethereumWallet = user.embeddedEthereumWallets.first {
                        self.walletAddress = ethereumWallet.address
                    }
                    // Or from Solana wallets if no Ethereum wallet exists
                    else if let solanaWallet = user.embeddedSolanaWallets.first {
                        self.walletAddress = solanaWallet.address
                    }
                case .unauthenticated:
                    self.isConnected = false
                    self.walletAddress = nil
                case .authenticatedUnverified:
                    // Prior session exists but can't be verified (no network)
                    self.isConnected = true
                    self.errorMessage = "Network connectivity issues - verifying authentication..."
                case .notReady:
                    // SDK still initializing
                    break
                }
            }
        }
    }
    
    func connectWallet() {
        guard let privy = privy else {
            self.errorMessage = "Privy SDK not initialized"
            return
        }
        
        // Clear any previous errors
        self.errorMessage = nil
        
        // Check current authentication state first
        Task {
            let authState = await privy.getAuthState()
            
            switch authState {
            case .authenticated(let user):
                // User is already authenticated, ensure they have a wallet
                await ensureUserHasWallet(user: user)
            case .unauthenticated:
                // User needs to authenticate first
                DispatchQueue.main.async {
                    self.errorMessage = "Please authenticate first using your phone number or email"
                }
            case .authenticatedUnverified:
                // Wait for verification or prompt re-authentication
                DispatchQueue.main.async {
                    self.errorMessage = "Verifying authentication... Please check your network connection"
                }
            case .notReady:
                DispatchQueue.main.async {
                    self.errorMessage = "Privy SDK is still initializing. Please try again."
                }
            }
        }
    }
    
    func sendSMSCode(to phoneNumber: String) {
        guard let privy = privy else {
            self.errorMessage = "Privy SDK not initialized"
            return
        }
        
        // Clear any previous errors
        self.errorMessage = nil
        
        Task {
            do {
                try await privy.sms.sendCode(to: phoneNumber)
                DispatchQueue.main.async {
                    self.errorMessage = nil
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to send SMS code: \(error.localizedDescription)"
                }
            }
        }
    }
    
    func sendEmailCode(to email: String) {
        guard let privy = privy else {
            self.errorMessage = "Privy SDK not initialized"
            return
        }
        
        // Clear any previous errors
        self.errorMessage = nil
        
        Task {
            do {
                try await privy.email.sendCode(to: email)
                DispatchQueue.main.async {
                    self.errorMessage = nil
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to send email code: \(error.localizedDescription)"
                }
            }
        }
    }
    
    func loginWithSMSCode(_ code: String, phoneNumber: String) {
        guard let privy = privy else {
            self.errorMessage = "Privy SDK not initialized"
            return
        }
        
        // Clear any previous errors
        self.errorMessage = nil
        
        Task {
            do {
                let privyUser = try await privy.sms.loginWithCode(code, sentTo: phoneNumber)
                
                // After successful authentication, ensure user has a wallet
                await ensureUserHasWallet(user: privyUser)
                
                DispatchQueue.main.async {
                    self.isConnected = true
                    self.errorMessage = nil
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to authenticate: \(error.localizedDescription)"
                    self.isConnected = false
                }
            }
        }
    }
    
    func loginWithEmailCode(_ code: String, email: String) {
        guard let privy = privy else {
            self.errorMessage = "Privy SDK not initialized"
            return
        }
        
        // Clear any previous errors
        self.errorMessage = nil
        
        Task {
            do {
                let privyUser = try await privy.email.loginWithCode(code, sentTo: email)
                
                // After successful authentication, ensure user has a wallet
                await ensureUserHasWallet(user: privyUser)
                
                DispatchQueue.main.async {
                    self.isConnected = true
                    self.errorMessage = nil
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to authenticate: \(error.localizedDescription)"
                    self.isConnected = false
                }
            }
        }
    }
    
    private func ensureUserHasWallet(user: PrivyUser) async {
        // Check if user has an Ethereum wallet, create one if not
        if user.embeddedEthereumWallets.isEmpty {
            do {
                let ethereumWallet = try await user.createEthereumWallet(allowAdditional: false)
                DispatchQueue.main.async {
                    self.walletAddress = ethereumWallet.address
                }
            } catch {
                // If Ethereum wallet creation fails, try Solana
                if user.embeddedSolanaWallets.isEmpty {
                    do {
                        let solanaWallet = try await user.createSolanaWallet()
                        DispatchQueue.main.async {
                            self.walletAddress = solanaWallet.address
                        }
                    } catch {
                        DispatchQueue.main.async {
                            self.errorMessage = "Failed to create wallet: \(error.localizedDescription)"
                        }
                    }
                }
            }
        } else {
            // User already has a wallet, get the address
            DispatchQueue.main.async {
                if let ethereumWallet = user.embeddedEthereumWallets.first {
                    self.walletAddress = ethereumWallet.address
                } else if let solanaWallet = user.embeddedSolanaWallets.first {
                    self.walletAddress = solanaWallet.address
                }
            }
        }
    }
    
    func disconnectWallet() {
        guard let privy = privy else {
            self.errorMessage = "Privy SDK not initialized"
            return
        }
        
        // Clear any previous errors
        self.errorMessage = nil
        
        // Clear the local authentication state
        DispatchQueue.main.async {
            self.isConnected = false
            self.walletAddress = nil
            self.errorMessage = nil
        }
    }
    
    func getWalletAddress() -> String? {
        return walletAddress
    }
    
    func isWalletConnected() -> Bool {
        return isConnected
    }
}
