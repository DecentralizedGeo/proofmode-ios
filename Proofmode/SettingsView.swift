//
//  SettingsView.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-17.
//

import SwiftUI
import AppTrackingTransparency
import CoreLocation
import AuthenticationServices
import PrivySDK

struct SettingsView: View {
    @EnvironmentObject var settings: Settings
    @StateObject private var privyManager = PrivyManager.shared
    
    @State private var showOptionLocationDeniedAlert: Bool = false
    @State private var showOptionPhoneDeniedAlert: Bool = false
    @State private var showWeb3WalletSheet: Bool = false
    
    @State private var optionLocation: Bool = UserDefaults.PREF_OPTION_LOCATION_DEFAULT
    @State private var optionPhone: Bool = UserDefaults.PREF_OPTION_PHONE_DEFAULT
    @State private var optionCredentials: Bool = UserDefaults.PREF_OPTION_CREDENTIALS_DEFAULT
    @State private var optionWeb3Wallet: Bool = UserDefaults.PREF_OPTION_WEB3_WALLET_DEFAULT

    @State private var accountPickerDelegate: AccountPickerDelegate? = nil
    
    var body: some View {
        GeometryReader { geometry in
            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Strengthen your media’s verifiability by adding data to your proof.")
                        .font(.custom(Font.titleFont, size: 21))
                        .fontWeight(.bold)
                        .foregroundColor(Color("colorDarkGray"))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding()
                    
                    Text("Tap the icons to add or remove.")
                        .font(.custom(Font.titleFont, size: 13))
                        .fontWeight(.regular)
                        .foregroundColor(.black)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding()
                    
                    HStack {
                        SettingsTileView(imageName: "ic_notary", title: "Notary", content: "Registration with a third party that your media exists", isSelected: self.$settings.optionNotary)
                            .frame(width: geometry.size.width / 2, height: 200)
                        SettingsTileView(imageName: "ic_location-pin", title: "Location", content: "GPS coordinates when media is taken", isSelected: self.$optionLocation)
                            .frame(width: geometry.size.width / 2, height: 200)
                    }
                    
                    HStack {
                        SettingsTileView(imageName: "ic_phone", title: "Phone", content: "Identification number of your phone", isSelected: self.$optionPhone)
                            .frame(width: geometry.size.width / 2, height: 200)
                        SettingsTileView(imageName: "ic_network", title: "Network", content: "Name of the network(s) you’re connected to", isSelected: self.$settings.optionNetwork)
                            .frame(width: geometry.size.width / 2, height: 200)
                    }
                    
                    HStack {
                        SettingsTileView(imageName: "ic_user", title: "Credentials", content: "Add Content Credentials (C2PA) to photos and videos", isSelected: self.$optionCredentials)
                            .frame(width: geometry.size.width / 2, height: 200)
                        SettingsTileView(imageName: "ic_flag", title: "Block AI", content: "Flag to not be used for machine learning training", isSelected: self.$settings.optionBlockAI)
                            .allowsHitTesting(self.settings.optionCredentials) // Not .disabled, that'll make the icon gray
                            .frame(width: geometry.size.width / 2, height: 200)
                    }

                    HStack {
                        Web3WalletTileView(
                            imageName: "ic_wallet", 
                            title: "Web3 Wallet", 
                            content: privyManager.isConnected ? "Connected: \(privyManager.walletAddress?.prefix(10) ?? "")..." : "Connect Web3 Wallet",
                            isSelected: self.$settings.optionWeb3Wallet,
                            isConnected: privyManager.isConnected,
                            onTap: {
                                // Always show the authentication/wallet sheet
                                showWeb3WalletSheet = true
                            }
                        )
                        .frame(width: geometry.size.width / 2, height: 200)
                        Spacer()
                            .frame(width: geometry.size.width / 2, height: 200)
                    }

                    Spacer()
                        .frame(height: 50)
                }
            }
            .frame(width: geometry.size.width)
            .frame(minHeight: geometry.size.height)
        }
        .navigationBarTitle("Choose your settings", displayMode: .inline)
        .onAppear {
            self.optionLocation = settings.optionLocation
            self.optionPhone = settings.optionPhone
            self.optionCredentials = settings.optionCredentials
            self.optionWeb3Wallet = settings.optionWeb3Wallet
        }
        .onChange(of: optionLocation) { newValue in
            if newValue {
                let cll = CLLocationManager()
                let authStatus = cll.authorizationStatus
                if authStatus == .denied {
                    showOptionLocationDeniedAlert = true
                    self.optionLocation = false
                    return
                }
            }
            if newValue != settings.optionLocation {
                settings.optionLocation = newValue
            }
        }
        .onChange(of: optionPhone) { newValue in
            if newValue {
                let authStatus = ATTrackingManager.trackingAuthorizationStatus
                if authStatus == .denied {
                    showOptionPhoneDeniedAlert = true
                    self.optionPhone = false
                    return
                }
            }
            if newValue != settings.optionPhone {
                settings.optionPhone = newValue
            }
        }
        .onChange(of: optionCredentials) { newValue in
            settings.optionCredentials = newValue
            if newValue {
                selectAccountForCR()
            } else {
                forgetAccountForCR()
                settings.optionBlockAI = UserDefaults.PREF_OPTION_AI_DEFAULT
            }
        }
        .onChange(of: optionWeb3Wallet) { newValue in
            // Sync the setting with the actual connection state
            settings.optionWeb3Wallet = newValue
        }
        .onChange(of: privyManager.isConnected) { isConnected in
            // Update the settings boolean when the actual connection state changes
            if isConnected != settings.optionWeb3Wallet {
                settings.optionWeb3Wallet = isConnected
                self.optionWeb3Wallet = isConnected
            }
        }
        .sheet(isPresented: $showWeb3WalletSheet) {
            Web3WalletDetailView(privyManager: privyManager)
        }
        .alert(
            "Location access needed",
            isPresented: self.$showOptionLocationDeniedAlert
        ) {
            Button("Cancel") {
                self.optionLocation = false
            }
            Button("Open settings") {
                // Open privacy settings
                guard let url = URL(string: UIApplication.openSettingsURLString),
                      UIApplication.shared.canOpenURL(url) else {
                    assertionFailure("Not able to open App privacy settings")
                    return
                }
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
        } message: {
            Text("To enable this feature you need to allow location access to the app in system settings.")
        }
        .alert(
            "Phone identifier access needed",
            isPresented: self.$showOptionPhoneDeniedAlert
        ) {
            Button("Cancel") {
                self.optionPhone = false
            }
            Button("Open settings") {
                // Open privacy settings
                guard let url = URL(string: UIApplication.openSettingsURLString),
                      UIApplication.shared.canOpenURL(url) else {
                    assertionFailure("Not able to open App privacy settings")
                    return
                }
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
        } message: {
            Text("To enable this feature you need to allow app tracking access to the app in system settings.")
        }
    }
    
    private func selectAccountForCR() {
        let provider = ASAuthorizationAppleIDProvider()
        if Settings.shared.credentialsPrimary != nil {
            // Already set!
            return
        }
        if accountPickerDelegate == nil {
            accountPickerDelegate = AccountPickerDelegate(parent: self)
        }
        let request = provider.createRequest()
        request.requestedScopes = [.fullName, .email]
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = accountPickerDelegate
        controller.performRequests()
    }
    
    private func forgetAccountForCR() {
        Settings.shared.credentialsPrimary = nil
    }
}

class AccountPickerDelegate: NSObject, ASAuthorizationControllerDelegate {
    var parent: SettingsView?
    init(parent: SettingsView) {
        self.parent = parent
    }
    
    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        switch authorization.credential {
        case let appleIDCredential as ASAuthorizationAppleIDCredential:
            let userIdentifier = appleIDCredential.user
            let name = appleIDCredential.fullName
            let email = appleIDCredential.email
            var namePart = ""
            if let name = name {
                namePart = name.formatted()
            }
            let emailPart = email != nil ? (namePart.count > 0 ? " (\(email!)" : email!) : ""
            let _ = KeyChain.shared.set(val: userIdentifier, account: "userId")
            Settings.shared.credentialsPrimary = namePart + emailPart

        default:
            break
        }
    }
    
    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        Settings.shared.credentialsPrimary = nil
    }
}

struct SettingsTileView: View {
    var imageName: String
    var title: String
    var content: String
    @Binding var isSelected: Bool
    
    var body: some View {
        VStack(alignment: .center, spacing: 10) {
            Button(action: {
                self.isSelected.toggle()
            }) {
                ZStack {
                    Circle().stroke(isSelected ? Color("colorPrimary") : Color.gray, lineWidth: isSelected ? 2 : 0.65)
                        .frame(width: 39, height: 39)
                    Image(imageName)
                        .resizable()
                        .frame(width: 20, height: 20, alignment: .center)
                        .accentColor(isSelected ? Color("colorPrimary") : Color.gray)
                    if isSelected {
                        Image("ic_selected")
                            .resizable()
                            .frame(width: 11, height: 11, alignment: .center)
                            .offset(x: 17, y: 14)
                            .accentColor(Color("colorPrimary"))
                    }
                }
            }
            Text(title)
                .font(Font.system(size: 13).smallCaps())
                .fontWeight(.regular)
                .foregroundColor(.black)
                .multilineTextAlignment(.center)
                .lineLimit(nil)
            
            Text(content)
                .font(Font.system(size: 13))
                .fontWeight(.regular)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineLimit(nil)
        }.padding()
    }
}

struct Web3WalletTileView: View {
    var imageName: String
    var title: String
    var content: String
    @Binding var isSelected: Bool
    var isConnected: Bool
    var onTap: () -> Void
    
    var body: some View {
        VStack(alignment: .center, spacing: 10) {
            Button(action: onTap) {
                ZStack {
                    Circle().stroke(isSelected ? Color("colorPrimary") : Color.gray, lineWidth: isSelected ? 2 : 0.65)
                        .frame(width: 39, height: 39)
                    Image(imageName)
                        .resizable()
                        .frame(width: 20, height: 20, alignment: .center)
                        .accentColor(isSelected ? Color("colorPrimary") : Color.gray)
                    if isSelected {
                        Image("ic_selected")
                            .resizable()
                            .frame(width: 11, height: 11, alignment: .center)
                            .offset(x: 17, y: 14)
                            .accentColor(Color("colorPrimary"))
                    }
                }
            }
            Text(title)
                .font(Font.system(size: 13).smallCaps())
                .fontWeight(.regular)
                .foregroundColor(.black)
                .multilineTextAlignment(.center)
                .lineLimit(nil)
            
            Text(content)
                .font(Font.system(size: 13))
                .fontWeight(.regular)
                .foregroundColor(isConnected ? Color("colorPrimary") : .gray)
                .multilineTextAlignment(.center)
                .lineLimit(nil)
        }.padding()
    }
}

struct Web3WalletDetailView: View {
    @ObservedObject var privyManager: PrivyManager
    @Environment(\.presentationMode) var presentationMode
    @State private var authMethod: AuthMethod = .sms
    @State private var phoneNumber: String = ""
    @State private var email: String = ""
    @State private var otpCode: String = ""
    @State private var showOTPInput: Bool = false
    @State private var isLoading: Bool = false
    
    enum AuthMethod: String, CaseIterable {
        case sms = "SMS"
        case email = "Email"
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Image("ic_wallet")
                    .resizable()
                    .frame(width: 60, height: 60)
                    .foregroundColor(Color("colorPrimary"))
                
                Text("Web3 Wallet")
                    .font(.title2)
                    .fontWeight(.bold)
                
                if privyManager.isConnected {
                    VStack(spacing: 10) {
                        Text("Connected")
                            .font(.headline)
                            .foregroundColor(Color("colorPrimary"))
                        
                        if let address = privyManager.walletAddress {
                            Text("Address:")
                                .font(.subheadline)
                                .foregroundColor(.gray)
                            
                            Text(address)
                                .font(.system(.body, design: .monospaced))
                                .padding()
                                .background(Color.gray.opacity(0.1))
                                .cornerRadius(8)
                        }
                        
                        Button("Disconnect Wallet") {
                            privyManager.disconnectWallet()
                            presentationMode.wrappedValue.dismiss()
                        }
                        .foregroundColor(.red)
                        .padding()
                    }
                } else {
                    VStack(spacing: 15) {
                        Text("Connect your Web3 wallet")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                        
                        if !showOTPInput {
                            // Authentication method picker
                            Picker("Authentication Method", selection: $authMethod) {
                                ForEach(AuthMethod.allCases, id: \.self) { method in
                                    Text(method.rawValue).tag(method)
                                }
                            }
                            .pickerStyle(SegmentedPickerStyle())
                            .padding(.horizontal)
                            
                            // Input fields based on selected method
                            if authMethod == .sms {
                                VStack(spacing: 10) {
                                    TextField("Enter your phone number", text: $phoneNumber)
                                        .textFieldStyle(RoundedBorderTextFieldStyle())
                                        .keyboardType(.phonePad)
                                        .textContentType(.telephoneNumber)
                                    
                                    Button(action: sendSMSCode) {
                                        if isLoading {
                                            ProgressView()
                                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                                .scaleEffect(0.8)
                                        } else {
                                            Text("Send SMS Code")
                                        }
                                    }
                                    .disabled(phoneNumber.isEmpty || isLoading)
                                    .padding()
                                    .frame(maxWidth: .infinity)
                                    .background(phoneNumber.isEmpty ? Color.gray : Color("colorPrimary"))
                                    .foregroundColor(.white)
                                    .cornerRadius(8)
                                }
                            } else {
                                VStack(spacing: 10) {
                                    TextField("Enter your email address", text: $email)
                                        .textFieldStyle(RoundedBorderTextFieldStyle())
                                        .keyboardType(.emailAddress)
                                        .textContentType(.emailAddress)
                                        .autocapitalization(.none)
                                    
                                    Button(action: sendEmailCode) {
                                        if isLoading {
                                            ProgressView()
                                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                                .scaleEffect(0.8)
                                        } else {
                                            Text("Send Email Code")
                                        }
                                    }
                                    .disabled(email.isEmpty || isLoading)
                                    .padding()
                                    .frame(maxWidth: .infinity)
                                    .background(email.isEmpty ? Color.gray : Color("colorPrimary"))
                                    .foregroundColor(.white)
                                    .cornerRadius(8)
                                }
                            }
                        } else {
                            // OTP input
                            VStack(spacing: 10) {
                                Text("Enter the verification code sent to \(authMethod == .sms ? phoneNumber : email)")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                                    .multilineTextAlignment(.center)
                                
                                TextField("Enter verification code", text: $otpCode)
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                                    .keyboardType(.numberPad)
                                    .textContentType(.oneTimeCode)
                                
                                HStack(spacing: 10) {
                                    Button("Back") {
                                        showOTPInput = false
                                        otpCode = ""
                                    }
                                    .padding()
                                    .frame(maxWidth: .infinity)
                                    .background(Color.gray)
                                    .foregroundColor(.white)
                                    .cornerRadius(8)
                                    
                                    Button(action: verifyOTPCode) {
                                        if isLoading {
                                            ProgressView()
                                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                                .scaleEffect(0.8)
                                        } else {
                                            Text("Verify")
                                        }
                                    }
                                    .disabled(otpCode.isEmpty || isLoading)
                                    .padding()
                                    .frame(maxWidth: .infinity)
                                    .background(otpCode.isEmpty ? Color.gray : Color("colorPrimary"))
                                    .foregroundColor(.white)
                                    .cornerRadius(8)
                                }
                            }
                        }
                    }
                }
                
                if let errorMessage = privyManager.errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .padding()
                        .multilineTextAlignment(.center)
                        .font(.caption)
                }
                
                Spacer()
            }
            .padding()
            .navigationTitle("Web3 Wallet")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(trailing: Button("Done") {
                presentationMode.wrappedValue.dismiss()
            })
        }
    }
    
    private func sendSMSCode() {
        guard !phoneNumber.isEmpty else { return }
        
        isLoading = true
        PrivyManager.shared.sendSMSCode(to: phoneNumber)
        
        // Wait a moment then show OTP input
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            isLoading = false
            if PrivyManager.shared.errorMessage == nil {
                showOTPInput = true
            }
        }
    }
    
    private func sendEmailCode() {
        guard !email.isEmpty else { return }
        
        isLoading = true
        PrivyManager.shared.sendEmailCode(to: email)
        
        // Wait a moment then show OTP input
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            isLoading = false
            if PrivyManager.shared.errorMessage == nil {
                showOTPInput = true
            }
        }
    }
    
    private func verifyOTPCode() {
        guard !otpCode.isEmpty else { return }
        
        isLoading = true
        
        if authMethod == .sms {
            PrivyManager.shared.loginWithSMSCode(otpCode, phoneNumber: phoneNumber)
        } else {
            PrivyManager.shared.loginWithEmailCode(otpCode, email: email)
        }
        
        // Check result after a moment
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            isLoading = false
            if PrivyManager.shared.isConnected {
                presentationMode.wrappedValue.dismiss()
            }
        }
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
    }
}
