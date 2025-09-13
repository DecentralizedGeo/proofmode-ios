//
//  LegacyTextFieldAlert.swift
//  Proofmode
//
//  Created by N-Pex on 2025-06-13.
//
// Adapted from: https://stackoverflow.com/questions/56726663/how-to-add-a-textfield-to-alert-in-swiftui

import SwiftUI

extension View {
    @ViewBuilder
    public func textFieldAlert(
        isPresented: Binding<Bool>,
        title: String,
        message: String,
        text: Binding<String>,
        placeholder: String = "",
        action: @escaping (String?) -> Void
    ) -> some View {
        if #available(iOS 16.0, *) {
            self.alert(title,
                isPresented: isPresented,
                actions: {
                    Button("Skip", role: .cancel) {
                        action(nil)
                        text.wrappedValue = "";
                    }
                    Button("OK") {
                        action(text.wrappedValue)
                        text.wrappedValue = "";
                    }.disabled(text.wrappedValue.isEmpty)
                    TextField("", text: text)
                },
                message: {
                    Text(message)
                })
        } else {
            self.modifier(TextFieldAlertModifier(isPresented: isPresented, title: title, message: message, text: text.wrappedValue, placeholder: placeholder, action: action))
        }
    }
}

public struct TextFieldAlertModifier: ViewModifier {

    @State private var alertController: UIAlertController?

    @Binding var isPresented: Bool

    let title: String
    let message: String
    let text: String
    let placeholder: String
    let action: (String?) -> Void

    public func body(content: Content) -> some View {
        content.onChange(of: isPresented) { isPresented in
            if isPresented, alertController == nil {
                show()
//            } else if !isPresented {
//                hide()
            }
        }.onAppear() {
            if isPresented {
                show()
            }
        }
    }

    private func show() -> Void {
        let alertController = makeAlertController()
        self.alertController = alertController
        if let top = UIWindow.getTopViewController() {
            top.present(alertController, animated: true)
        } else {
            isPresented = false
        }
    }

    private func hide(completion: (() -> Void)?) -> Void {
        isPresented = false
        if let alertController = self.alertController {
            self.alertController = nil
            alertController.dismiss(animated: true, completion: completion)
        } else if let completion = completion {
            completion()
        }
    }
    
    private func makeAlertController() -> UIAlertController {
        let controller = UIAlertController(title: title, message: message, preferredStyle: .alert)
        controller.addTextField {
            $0.placeholder = self.placeholder
            $0.text = self.text
        }
        controller.addAction(UIAlertAction(title: "Skip", style: .cancel) { _ in
            hide {
                self.action(nil)
            }
        })
        controller.addAction(UIAlertAction(title: "OK", style: .default) { _ in
            hide {
                self.action(controller.textFields?.first?.text)
            }
        })
        return controller
    }
}

