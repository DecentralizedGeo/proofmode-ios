//
//  CameraView.swift
//  Proofmode
//
//  Created by N-Pex on 2023-01-24.
//

import SwiftUI
import CameraManager
import Photos
import LibProofMode
import CoreMotion

open class OrientationFixedCameraManager: CameraManager {
    override open func resetOrientation() {
        super.resetOrientation()
    }
}

extension CaseIterable where Self: Equatable {
    func next() -> Self {
        let all = Self.allCases
        let idx = all.firstIndex(of: self)!
        let next = all.index(after: idx)
        return all[next == all.endIndex ? all.startIndex : next]
    }
}

enum ShutterDelay : Double, CaseIterable {
    case None = 0
    case Three = 3
    case Five = 5
    case Ten = 10
}

struct CameraView: View {
    @ObservedObject var cameraManager: CameraManagerObserver
    @Binding var showCamera: Bool
    var onDone: (() -> Void)
    
    @State var cameraAuthStatus: AVAuthorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
    
    var body: some View {
        ZStack(alignment: .top) {
            if cameraAuthStatus == .authorized {
                CameraManagerView(cameraManager: cameraManager, showCamera: $showCamera)
                CameraOverlayView(cameraManager: cameraManager)
                if cameraManager.showGrid {
                    ZStack {
                        HStack {
                            Spacer()
                            Divider().overlay(.yellow)
                            Spacer()
                            Divider().overlay(.yellow)
                            Spacer()
                        }
                        VStack {
                            Spacer()
                            Divider().overlay(.yellow)
                            Spacer()
                            Divider().overlay(.yellow)
                            Spacer()
                        }
                    }
                }
                
                // Show level
                if cameraManager.useHorizonLevel {
                    HStack {
                        Spacer()
                        ZStack(alignment: .topTrailing) {
                            VStack {
                                Spacer()
                                ZStack {
                                    Divider().overlay(.white)
                                        .shadow(color: .black, radius: 2, x: 1, y: 1)
                                        .rotationEffect(.degrees(Double(-cameraManager.roll - cameraManager.deviceOrientationCompensation)))
                                    Divider().overlay(.yellow)
                                        .shadow(color: .black, radius: 2, x: 1, y: 1)
                                        .rotationEffect(.degrees(Double(-cameraManager.roll - cameraManager.deviceOrientationCompensation)))
                                        .offset(x: 0, y: cameraManager.pitchOffset)
                                }
                                Spacer()
                            }
                            Text("\(cameraManager.rollText)°")
                                .shadow(color: .black, radius: 5, x: 2, y: 2)
                        }
                        .frame(width: 64, height: 64)
                        .rotationEffect(.degrees(Double(cameraManager.deviceOrientationCompensation)))
                    }.allowsHitTesting(false)
                    .padding(EdgeInsets(top: 84, leading: 0, bottom: 0, trailing: 20))
                }
                
                if let text = cameraManager.shutterDelayText {
                    HStack {
                        Spacer()
                        VStack {
                            Spacer()
                            Text(text)
                                .font(Font.system(size: 60))
                                .foregroundColor(.white)
                                .shadow(color: .black, radius: 5, x: 2, y: 2)
                        }
                    }.padding(EdgeInsets(top: 0, leading: 0, bottom: 120, trailing: 20))
                }

            } else {
                GeometryReader { geo in
                    ZStack(alignment: .center) {
                        VStack(alignment: .center, spacing: 6) {
                            Text("You don't have permission to access the camera.").foregroundColor(.white)
                            Button(cameraAuthStatus == .notDetermined ? "Allow" : "Open settings") {
                                if cameraAuthStatus == .notDetermined {
                                    AVCaptureDevice.requestAccess(for: .video) { access in
                                        self.cameraAuthStatus = AVCaptureDevice.authorizationStatus(for: .video)
                                    }
                                } else {
                                    // Open privacy settings
                                    guard let url = URL(string: UIApplication.openSettingsURLString),
                                          UIApplication.shared.canOpenURL(url) else {
                                        assertionFailure("Not able to open App privacy settings")
                                        return
                                    }
                                    UIApplication.shared.open(url, options: [:], completionHandler: nil)
                                }
                            }.tint(.gray)
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    .background(.black)
                }
            }
            VStack {
                HStack(alignment: .center) {
                    if cameraManager.cameraManager.hasFlash(for: cameraManager.cameraManager.cameraDevice) {
                        Button(action: {
                            cameraManager.changeFlashMode()
                        }) {
                            Image(systemName: cameraManager.flashMode == CameraFlashMode.auto ? "bolt.badge.a.fill" : cameraManager.flashMode == CameraFlashMode.on ? "bolt.fill" : "bolt.slash")
                                .tint(.white)
                        }.padding()
                    }
                    
                    Button(action: {
                        cameraManager.toggleQuality()
                    }) {
                        Text(cameraManager.quality)
                            .font(Font.system(size: 14).smallCaps())
                            .foregroundColor(.white)
                    }
                    .frame(width: 32)
                    .padding()
                    
                    Button(action: {
                        cameraManager.showGrid = !cameraManager.showGrid
                    }) {
                        Image(systemName: "grid")
                            .tint(cameraManager.showGrid ? .white : .white.opacity(0.4))
                    }.padding()

                    if cameraManager.canUseHorizonLevel() {
                        Button(action: {
                            cameraManager.useHorizonLevel = !cameraManager.useHorizonLevel
                        }) {
                            Image(systemName: "level")
                                .tint(cameraManager.useHorizonLevel ? .white : .white.opacity(0.4))
                        }.padding()
                    }

                    if cameraManager.cameraManager.cameraOutputMode == .stillImage {
                        Button(action: {
                            cameraManager.changeShutterDelay()
                        }) {
                            if cameraManager.shutterDelay == .None {
                                ZStack {
                                    Image(systemName: "timer")
                                        .tint(.white.opacity(0.4))
                                    Rectangle()
                                        .stroke(Color.clear, lineWidth: 0)
                                        .background(.white.opacity(0.4))
                                        .frame(width: 28, height: 2)
                                        .rotationEffect(.degrees(50.0))
                                }
                            } else {
                                Text("\(String(Int(cameraManager.shutterDelay.rawValue)))s")
                            }
                        }
                        .padding()
                    }

                    Spacer()
                    
                    if cameraManager.isRecording {
                        Text(cameraManager.recordedDisplayTime ?? "").foregroundColor(.white)
                            .padding(20)
                        Spacer()
                    } else {
                        Button(action: {
                            onDone()
                        }) {
                            Image(systemName: "xmark")
                                .tint(.white)
                        }.padding(20)
                    }
                }
                .background(Color.black.opacity(0.2)).tint(Color.white)
                
                if cameraAuthStatus == .authorized {
                    CameraLibraryWarningView()
                }
            }
        }
        .onAppear {
            cameraManager.cameraManager.shouldUseLocationServices = Settings.shared.optionLocation
            if cameraAuthStatus == .notDetermined {
                AVCaptureDevice.requestAccess(for: .video) { authed in
                    self.cameraAuthStatus = AVCaptureDevice.authorizationStatus(for: .video)
                }
            }
        }
        .onDisappear {
            print("Stop motion updates!!")
            cameraManager.useHorizonLevel = false
        }
    }
}

struct CameraView_Previews: PreviewProvider {
    @State static var showCamera: Bool = false
    static var previews: some View {
        CameraView(
            cameraManager: CameraManagerObserver(cameraManager: OrientationFixedCameraManager()),
            showCamera: $showCamera
        )
        {
        }
    }
}

/**
 CameraManager does not handle device orientation changes correctly, in that it resizes itself to the
 parent bounds, but it does so BEFORE the parent is updated. So we subclass UIViewController and
 listen to changes ourselves.
 */
fileprivate class CameraViewController: UIViewController {
    var cameraManager: CameraManager
    
    init( cameraManager : CameraManager ) {
        self.cameraManager = cameraManager
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private var observer: NSKeyValueObservation?

    override func viewDidLoad() {
        super.viewDidLoad()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        NotificationCenter.default.addObserver(self, selector: #selector(orientationChange), name: UIDevice.orientationDidChangeNotification, object: nil)
        UIDevice.current.beginGeneratingDeviceOrientationNotifications()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        UIDevice.current.endGeneratingDeviceOrientationNotifications()
    }
    
    @objc func orientationChange() -> Void {
        DispatchQueue.main.async {
            self.cameraManager.deviceOrientation = UIDevice.current.orientation
            self.cameraManager.resetOrientation()
        }
    }
}

struct CameraManagerView: UIViewControllerRepresentable {
    @ObservedObject var cameraManager: CameraManagerObserver
    @Binding var showCamera: Bool
    
    func makeCoordinator() -> CameraManagerView.Coordinator {
        return Coordinator()
    }
    
    func makeUIViewController(context: UIViewControllerRepresentableContext<CameraManagerView>) -> UIViewController {
        let uiViewController = CameraViewController(cameraManager: cameraManager.cameraManager)
        return uiViewController
    }
    
    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {
        if showCamera {
            if !context.coordinator.installed {
                context.coordinator.installed = true
                cameraManager.cameraManager.addLayerPreviewToView(uiViewController.view, newCameraOutputMode: cameraManager.cameraManager.cameraOutputMode, completion: {
                    cameraManager.cameraManager.resumeCaptureSession()
                })
            }
        } else if context.coordinator.installed {
            context.coordinator.installed = false
            cameraManager.cameraManager.stopCaptureSession()
        }
    }
    
    class Coordinator: NSObject, UINavigationControllerDelegate {
        var installed: Bool = false
    }
}

class CameraManagerObserver: ObservableObject {
    var timer: Timer? = nil
    var motionManager: CMMotionManager = CMMotionManager()
    
    @Published var cameraManager: OrientationFixedCameraManager
    @Published var isRecording: Bool = false {
        didSet {
            if self.isRecording, timer == nil {
                timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true, block: { timer in
                    self.recordedDisplayTime = self.cameraManager.recordedDuration.positionalTime
                })
            } else if !self.isRecording, let timer = timer {
                timer.invalidate()
                self.timer = nil
                self.recordedDisplayTime = nil
            }
        }
    }
    @Published var recordedDisplayTime: String? = nil
    @Published var currentSession: CameraSession = CameraSession()
    @Published var showGrid: Bool = false
    @Published var shutterDelay: ShutterDelay = .None
    @Published var roll: Int = 0
    @Published var yaw: Int = 0
    @Published var pitch: Int = 0
    @Published var shutterTimerStart: Date? = nil

    var shutterTimer: Timer? = nil
    
    var flashMode: CameraFlashMode {
        get {
            return cameraManager.flashMode
        }
    }
    
    init(cameraManager: OrientationFixedCameraManager) {
        self.cameraManager = cameraManager
        cameraManager.showErrorsToUsers = false
        cameraManager.writeFilesToPhoneLibrary = false
        cameraManager.shouldRespondToOrientationChanges = false
        cameraManager.shouldKeepViewAtOrientationChanges = true
    }
    
    public func update() {
        DispatchQueue.main.async {
            self.objectWillChange.send()
        }
    }
    
    public func startNewCaptureSession() {
        self.currentSession = CameraSession()
    }
    
    public func changeFlashMode() {
        let _ = cameraManager.changeFlashMode()
        update()
    }
    
    public func changeShutterDelay() {
        shutterDelay = shutterDelay.next()
        update()
    }
    
    var quality: String {
        get {
            if cameraManager.cameraOutputQuality == .hd4K3840x2160 {
                return "4K"
            } else if cameraManager.cameraOutputQuality == .hd1920x1080 {
                return "HD"
            } else {
                return "HIGH"
            }
        }
    }
    
    public func toggleQuality() {
        if cameraManager.cameraOutputQuality == .hd1920x1080, cameraManager.canSetPreset(preset: .hd4K3840x2160) ?? false {
            cameraManager.cameraOutputQuality = .hd4K3840x2160
        } else if [.high, .photo].contains(cameraManager.cameraOutputQuality), cameraManager.canSetPreset(preset: .hd1920x1080) ?? false {
            cameraManager.cameraOutputQuality = .hd1920x1080
        } else if [.high, .photo].contains(cameraManager.cameraOutputQuality), cameraManager.canSetPreset(preset: .hd4K3840x2160) ?? false {
            cameraManager.cameraOutputQuality = .hd4K3840x2160
        } else {
            cameraManager.cameraOutputQuality = .high
        }
        update()
    }
    
    public func canUseHorizonLevel() -> Bool {
        return motionManager.isDeviceMotionAvailable
    }
        
    var deviceOrientationCompensation: Int {
        if self.cameraManager.deviceOrientation == .landscapeLeft {
            return 90
        } else if self.cameraManager.deviceOrientation == .landscapeRight {
            return -90
        } else if self.cameraManager.deviceOrientation == .portraitUpsideDown {
            return 180
        }
        return 0
    }
    
    var rollText: String {
        get {
            var roll = self.roll
            if self.cameraManager.deviceOrientation == .landscapeLeft {
                roll = (roll + 90) % 360
            } else if self.cameraManager.deviceOrientation == .landscapeRight {
                roll = (roll - 90) % 360
            } else if self.cameraManager.deviceOrientation == .portraitUpsideDown {
                roll = (roll + 180) % 360
            }
            if roll > 180 {
                roll -= 360
            }
            return String(roll)
        }
    }
    
    var pitchOffset: Double {
        get {
            var pitch = (self.pitch + 270) % 360
            if self.cameraManager.deviceOrientation == .landscapeLeft {
                pitch = (-self.yaw % 360)
            } else if self.cameraManager.deviceOrientation == .landscapeRight {
                pitch = (self.yaw) % 360
            } else if self.cameraManager.deviceOrientation == .portraitUpsideDown {
                pitch = (self.pitch + 90) % 360
            }
            if pitch > 180 {
                pitch -= 360
            }
            pitch = min(30, max(-30, pitch))
            return 0.5 * Double(pitch)
        }
    }
    
    private func degrees(radians: Double) -> Double {
        return 180 / Double.pi * radians
    }
    
    var useHorizonLevel: Bool = false {
        didSet {
            if useHorizonLevel {
                motionManager.deviceMotionUpdateInterval = 0.3
                motionManager.startDeviceMotionUpdates(to: OperationQueue.current!) { (data: CMDeviceMotion?, error) in
                    if let data = data {
                        let quat = data.attitude.quaternion
                        self.roll = Int(self.degrees(radians: (atan2(2*(quat.y*quat.w - quat.x*quat.z), 1 - 2*quat.y*quat.y - 2*quat.z*quat.z))))
                        self.pitch = Int(self.degrees(radians: (atan2(2*(quat.x*quat.w + quat.y*quat.z), 1 - 2*quat.x*quat.x - 2*quat.z*quat.z))))
                        self.yaw = Int(self.degrees(radians: (asin(2*quat.x*quat.y + 2*quat.w*quat.z))))
                    }
                }
            } else {
                motionManager.stopDeviceMotionUpdates()
            }
            update()
        }
    }
    
    var shutterDelayText: String? {
        get {
            if let timerStart = shutterTimerStart {
                let elapsed = Date.now.timeIntervalSince(timerStart)
                let left = ceil(max(0, shutterDelay.rawValue - elapsed))
                return String(Int(left))
            }
            return nil
        }
    }
    
    func startShutterTimer(callback: @escaping () -> Void) {
        guard shutterTimer == nil else { return }
        shutterTimer = Timer(timeInterval: 0.1, repeats: true, block: { timer in
            if let timerStart = self.shutterTimerStart {
                let elapsed = Date.now.timeIntervalSince(timerStart)
                if elapsed >= self.shutterDelay.rawValue {
                    self.shutterTimer?.invalidate()
                    self.shutterTimer = nil
                    self.shutterTimerStart = nil
                    callback()
                }
                self.update()
            }
        })
        if let timer = shutterTimer {
            shutterTimerStart = Date.now
            RunLoop.current.add(timer, forMode: .default)
        }
    }
    
    func stopShutterTimer() {
        shutterTimer?.invalidate()
        shutterTimer = nil
        shutterTimerStart = nil
    }
}

struct CameraLibraryWarningView: View {
    
    @State var authState: PHAuthorizationStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    
    /**
     If we were dismissed by the user
     */
    @State var silenced: Bool = false
    
    var body: some View {
        GeometryReader { geoTop in
            if authState == .authorized || authState == .limited || self.silenced {
                ZStack {}
            } else {
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("You don't have permission to write to photo library, captured items will not be saved.").foregroundColor(.white)
                        Button(authState == .notDetermined ? "Allow" : "Open settings") {
                            if authState == .notDetermined {
                                PHPhotoLibrary.requestAuthorization(for: .readWrite) { status in
                                    self.authState = status
                                }
                            } else {
                                // Open privacy settings
                                guard let url = URL(string: UIApplication.openSettingsURLString),
                                      UIApplication.shared.canOpenURL(url) else {
                                    assertionFailure("Not able to open App privacy settings")
                                    return
                                }
                                UIApplication.shared.open(url, options: [:], completionHandler: nil)
                            }
                        }.tint(.gray)
                    }
                    Button(action: {
                        self.silenced = true
                    }) {
                        Image(systemName: "xmark.circle")
                        
                    }.tint(.white)
                }
                .padding(16)
                .frame(width: geoTop.size.width)
                .background(.black.opacity(0.2))
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(Color.white, lineWidth: 1)
                        .padding(8)
                )
            }
        }
    }
}

struct CameraLibraryWarningView_Previews: PreviewProvider {
    static var previews: some View {
        CameraLibraryWarningView()
    }
}


struct CameraOverlayView: View {
    @Environment(\.isPreview) var isPreview
    
    @ObservedObject var cameraManager: CameraManagerObserver
    
    var body: some View {
        VStack {
            Spacer().allowsHitTesting(false)
            HStack(alignment: .center) {
                if self.cameraManager.cameraManager.cameraOutputMode == .stillImage {
                    Button(action: {
                        self.cameraManager.cameraManager.cameraOutputMode = .videoWithMic
                        self.cameraManager.stopShutterTimer()
                        self.cameraManager.update()
                    }) {
                        Image("ic_cam_video")
                            .resizable()
                            .frame(width: 30, height: 30)
                            .tint(.white)
                    }.padding(20)
                    
                } else {
                    Button(action: {
                        self.cameraManager.cameraManager.cameraOutputMode = .stillImage
                        self.cameraManager.update()
                    }) {
                        Image("ic_cam_photo")
                            .resizable()
                            .frame(width: 30, height: 30)
                            .tint(.white)
                    }.padding(20).disabled(self.cameraManager.isRecording)
                }
                Spacer()
                if self.cameraManager.cameraManager.cameraOutputMode == .videoWithMic || self.cameraManager.cameraManager.cameraOutputMode == .videoOnly {
                    if self.cameraManager.isRecording {
                        Button(action: {
                            let uniqueImageId = Date.millisecondsNowAsInt()
                            self.cameraManager.currentSession.addItem(uniqueImageId, type: UTType.video)
                            AudioServicesPlaySystemSound(1114)
                            self.cameraManager.cameraManager.stopVideoRecording { videoURL, error in
                                if let url = videoURL, error == nil {
                                    self.cameraManager.currentSession.setItemUrl(id: uniqueImageId, url: url)
                                }
                            }
                            self.cameraManager.isRecording = false
                            UIApplication.shared.isIdleTimerDisabled = false
                            self.cameraManager.update()
                        }) {
                            ZStack(alignment: .center) {
                                RoundedRectangle(cornerRadius: 30)
                                    .stroke(Color.white, lineWidth: 2)
                                    .frame(width: 60, height: 60)
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(Color.clear, lineWidth: 0)
                                    .background(.red).cornerRadius(4)
                                    .frame(width: 28, height: 28)
                            }
                        }
                        
                    } else {
                        Button(action: {
                            self.cameraManager.cameraManager.startRecordingVideo()
                            self.cameraManager.isRecording = true
                            UIApplication.shared.isIdleTimerDisabled = true
                            self.cameraManager.update()
                            AudioServicesPlaySystemSound(1113)
                        }) {
                            ZStack(alignment: .center) {
                                RoundedRectangle(cornerRadius: 30)
                                    .stroke(Color.white, lineWidth: 2)
                                    .frame(width: 60, height: 60)
                                RoundedRectangle(cornerRadius: 24)
                                    .stroke(Color.clear, lineWidth: 0)
                                    .background(.red).cornerRadius(24)
                                    .frame(width: 48, height: 48)
                            }
                        }.frame(maxWidth: .infinity)
                    }
                } else {
                    // Capture photos
                    Button(action: {
                        if cameraManager.shutterDelay != .None {
                            if cameraManager.shutterTimerStart != nil {
                                // Cancel timer
                                cameraManager.stopShutterTimer()
                            } else {
                                cameraManager.startShutterTimer {
                                    capturePhoto()
                                }
                            }
                        } else {
                            capturePhoto()
                        }
                    }) {
                        ZStack(alignment: .center) {
                            RoundedRectangle(cornerRadius: 30)
                                .stroke(Color.white, lineWidth: 2)
                                .frame(width: 60, height: 60)
                            if cameraManager.shutterTimerStart != nil {
                                // Stop-the-timer button
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(Color.clear, lineWidth: 0)
                                    .background(.white).cornerRadius(4)
                                    .frame(width: 28, height: 28)
                            } else {
                                // Normal take-the-photo button
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(Color.clear, lineWidth: 0)
                                    .background(.white).cornerRadius(20)
                                    .frame(width: 40, height: 40)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                Spacer()
                Button(action: {
                    self.cameraManager.cameraManager.cameraDevice = self.cameraManager.cameraManager.cameraDevice == .front ? .back : .front
                    self.cameraManager.update()
                }) {
                    Image("ic_switch")
                        .resizable()
                        .frame(width: 30, height: 30)
                        .tint(.white)
                }.padding(20).disabled(self.cameraManager.isRecording)
            }
            .frame(width: nil, height: 100)
            .background(Color.black.opacity(0.2))
            .edgesIgnoringSafeArea([])
        }
        .edgesIgnoringSafeArea([])
    }
    
    func capturePhoto() {
        let uniqueImageId = Date.millisecondsNowAsInt()
        self.cameraManager.currentSession.addItem(uniqueImageId, type: UTType.image)
        self.cameraManager.cameraManager.capturePictureWithCompletion { (result:CaptureResult) in
            self.cameraManager.currentSession.setItemData(id: uniqueImageId, captureResult: result)
        }
    }
}

// From https://stackoverflow.com/questions/54662047/converting-cmtime-to-string-is-wrong-value-return
fileprivate extension CMTime {
    var roundedSeconds: TimeInterval {
        return seconds.rounded()
    }
    var hours:  Int { return Int(roundedSeconds / 3600) }
    var minute: Int { return Int(roundedSeconds.truncatingRemainder(dividingBy: 3600) / 60) }
    var second: Int { return Int(roundedSeconds.truncatingRemainder(dividingBy: 60)) }
    var positionalTime: String {
        return hours > 0 ?
        String(format: "%d:%02d:%02d",
               hours, minute, second) :
        String(format: "%02d:%02d",
               minute, second)
    }
}
