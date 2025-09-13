//
//  ShareSheetPopup.swift
//  Proofmode
//
//  Created by N-Pex on 2023-03-31.
//

import SwiftUI
import LinkPresentation

extension View {
    @ViewBuilder
    func shareSheetPopup(
        isPresented: Binding<Bool>,
        itemToShare: Binding<ShareItemInfo>
    ) -> some View {
        self.modifier(ShareSheetPopupViewModifier(isPresented: isPresented, itemToShare: itemToShare))
    }
}

struct ShareSheetPopupViewModifier: ViewModifier {
    @Binding var isPresented: Bool
    @Binding var itemToShare: ShareItemInfo
    @State var fileName: String = ""

    @State var systemShareItem: Any? = nil
    @State var systemShareActivityType: ActivityType?
    @State var systemShareDeleteOnDone: Bool = false
    
    @State var assets: [CameraItem] = []
  
    @State var showBundling: Bool = false
    @State var showC2PASign: Bool = false
    @State var showSheet: Bool = false
    
    
    @ViewBuilder
    func body(content: Content) -> some View {
        if isPresented {
            content
                .sheet(isPresented: $showBundling, onDismiss: {
                }, content: {
                    BundleItemsView(fileName: fileName, onBundlingDone: { item, fileName in
                        self.systemShareItem = item
                        self.systemShareActivityType = ActivityTypeShared(items: assets, fileName: fileName)
                        self.systemShareDeleteOnDone = true
                        showBundling = false
                    }, onBundlingFailed: {
                        showBundling = false
                        isPresented = false
                    })
                    .withDetents()
                    .environment(\.selectedAssets, assets)
                })
                .sheet(isPresented: $showSheet, content: {
                    SystemShareSheet(item: self.systemShareItem, activityType: self.systemShareActivityType, deleteFileOnCancel: self.systemShareDeleteOnDone)
                    .withDetents()
                })
                .sheet(isPresented: $showC2PASign, content: {
                    C2PASignItemsView(assets: assets, onSigningDone: { urlSignedZip in
                        self.systemShareItem = urlSignedZip
                        self.systemShareActivityType = nil
                        self.systemShareDeleteOnDone = true
                        self.showC2PASign = false
                    }, onSigningFailed: {
                        self.showC2PASign = false
                        isPresented = false
                    })
                })

                .onAppear() {
                    if !self.showBundling, !self.showSheet, !self.showC2PASign {
                        bundleItems()
                    }
                }
                .onChange(of: showBundling) { updated in
                    if !updated, let _ = self.systemShareItem {
                        showSheet = true
                    }
                }
                .onChange(of: showC2PASign) { updated in
                    if !updated, let _ = self.systemShareItem {
                        showSheet = true
                    }
                }
                .onChange(of: showSheet) { newValue in
                    if !newValue {
                        // When sheet closed, close this view too
                        isPresented = false
                    }
                }
                .onDisappear() {
                    // RESET
                    self.showBundling = false
                    self.showSheet = false
                    self.showC2PASign = false
                    self.systemShareItem = nil
                    self.systemShareActivityType = nil
                    self.systemShareDeleteOnDone = false
                    self.fileName = ""
                }
        } else {
            content
        }
    }
        
    func bundleItems() {
        switch itemToShare {
        case .shareNothing:
            isPresented = false
            return
            
        case .shareMedia(assets: let assets, url: let url):
            self.assets = assets
            if let url = url, url.exists {
                self.systemShareItem = url
                self.systemShareActivityType = ActivityTypeShared(items: assets, fileName: url.lastPathComponent)
                self.systemShareDeleteOnDone = false
                showSheet = true
            } else {
                showBundling = true
            }
        
        case .shareC2PASignedMedia(assets: let assets):
            self.assets = assets
            showC2PASign = true
            
        case .sharePublicKey(let item):
            self.systemShareItem = item
            self.systemShareActivityType = ActivityTypePublicKeyShared(key: item)
            showSheet = true
        }
    }
}


struct SystemShareSheet: UIViewControllerRepresentable {
    @State var item: Any?
    @State var activityType: ActivityType?
    @State var deleteFileOnCancel: Bool
    
    func makeCoordinator() -> SystemShareSheet.Coordinator {
        return Coordinator()
    }
    
    func makeUIViewController(context: UIViewControllerRepresentableContext<SystemShareSheet>) -> UIViewController {
        let controller = UIActivityViewController(activityItems: item != nil ? [item!] : [], applicationActivities: nil)
        controller.excludedActivityTypes = nil
        controller.completionWithItemsHandler = { chosenActivityType, success, returnedItems, error in
            if success, let activityType = activityType {
                // Store the share activity to the log
                let _ = Activities.createActivity(type: activityType, startTime: Date.now)
            }
            else if !success, deleteFileOnCancel, let url = item as? URL, url.exists {
                // Delete the zip file, it was never used
                try? FileManager.default.removeItem(at: url)
            }
        }
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {
    }
    
    class Coordinator: NSObject, UINavigationControllerDelegate {
        var installed: Bool = false
    }
}

fileprivate extension View {
    @ViewBuilder
    func withDetents(fraction: CGFloat = 0.4) -> some View {
        if #available(iOS 16.0, *) {
            self.presentationDetents([.fraction(fraction)])
        } else {
            self
        }
    }
}

public extension UIWindow {
    static func getTopViewController() -> UIViewController? {
        let allScenes = UIApplication.shared.connectedScenes
        let scene = allScenes.first { $0.activationState == .foregroundActive }
        if let windowScene = scene as? UIWindowScene {
            let keyWindow = windowScene.keyWindow
            if var topController = keyWindow?.rootViewController {
                while let presentedViewController = topController.presentedViewController {
                    topController = presentedViewController
                }
                return topController
            }
        }
        return nil
    }
}
