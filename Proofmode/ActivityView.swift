//
//  ActivityView.swift
//  Proofmode
//
//  Created by N-Pex on 2023-02-24.
//

import SwiftUI
import Photos
import LibProofMode
import CoreData

private let assetsGutterSize = CGFloat(10)
private let assetsCornerRadius = CGFloat(20)
private let assetsBackground = Color.black.opacity(0.1)

class ThumbnailManager {
    let imageManager = PHCachingImageManager()
    
    var pendingRequests: [String: PHImageRequestID] = [:]
    
    func load(item: CameraItem, id: String, size: CGSize, loaded: @escaping (UIImage?) -> Void) {
        if let asset = item.asset {
            pendingRequests[id] = imageManager.requestImage(for: asset, targetSize: size, contentMode: .aspectFill, options: nil) { image, properties in
                self.pendingRequests.removeValue(forKey: id)
                if let image = image {
                    loaded(image)
                }
            }
        } else if let url = item.mediaUrl {
            if EnvironmentValues.gIsPreview {
                let names = ["img_home-on", "img_home-off", "ill_tut01", "ill_tut02", "ill_tut03", "ill_tut04"]
                let randomIndex = Int.random(in: 0..<names.count)
                loaded(UIImage(named: names[randomIndex]))
                return
            }
            let fileCoordinator = NSFileCoordinator()
            var error: NSError? = nil
            fileCoordinator.coordinate(readingItemAt: url, error: &error) { dataUrl in
                if let data = try? Data(contentsOf: dataUrl), let image = UIImage(data: data) {
                    loaded(image)
                } else {
                    loaded(nil)
                }
            }
        } else if let imageData = item.data, let image = UIImage(data: imageData) {
            loaded(image)
        }
    }
    
    func unload(item: CameraItem, id: String) -> Void {
        if let openRequest = pendingRequests[id] {
            imageManager.cancelImageRequest(openRequest)
            pendingRequests.removeValue(forKey: id)
        }
    }
}

enum CapturedAssetRow {
    case oneItem(asset: CameraItem)
    case twoItems(assets: ArraySlice<CameraItem>)
    case threeItems(assets: ArraySlice<CameraItem>)
    case fourItems(assets: ArraySlice<CameraItem>)
}

public enum SelectionVisualization {
    case none, border, checkmark
}

/**
 Where to show a  "file type indicator". For "bottomRight" we show a small icon in the bottom right corner. For "none" no indicator is shown. Default "none".
 */
public enum FileTypeIndicator {
    case none, bottomRight
}

struct AssetViewScaleModifier: ViewModifier {
    @State var contain: Bool = false
    func body(content: Content) -> some View {
        if self.contain {
            content.scaledToFit()
        } else {
            content.scaledToFill()
        }
    }
}

struct AssetView: View {
    @Environment(\.onAssetTapped) var onAssetTapped: ((CameraItem) -> Void)?
    @Environment(\.onAssetLongTapped) var onAssetLongTapped: ((CameraItem) -> Void)?
    @Environment(\.selectedAssets) var selectedAssets: [CameraItem]
    @Environment(\.thumbnailManager) var thumbnailManager: ThumbnailManager
    
    @ObservedObject var asset: CameraItem
    
    var uniqueViewId = UUID().uuidString
    
    @State var thumbnail: UIImage? = nil
    @State var corners: UIRectCorner = .allCorners
    @State var cornerRadius: CGFloat = assetsCornerRadius
    @State var contain: Bool = false
    @State var selectionVisualization: SelectionVisualization = .border
    @State var fileTypeIndicator: FileTypeIndicator = .none
    
    func isSaving() -> Bool {
        switch asset.state {
        case .saving: return true
        default: return false
        }
    }
    
    func loadThumbnail(_ gr: GeometryProxy) -> UIImage? {
        if let thumbnail = thumbnail {
            return thumbnail
        }
        if !isSaving() {
            thumbnailManager.load(item: asset, id: uniqueViewId, size: gr.size) { image in
                DispatchQueue.main.async {
                    thumbnail = image
                }
         }
        }
        return nil
    }
    
    var body: some View {
        let isSelected = selectedAssets.contains(where: { a in
            a.uniqueIdentifier == self.asset.uniqueIdentifier
        })
        GeometryReader { gr in
            ZStack(alignment: .center) {
                if let thumbnail = loadThumbnail(gr) {
                    Image(uiImage: thumbnail)
                        .resizable()
                        .modifier(AssetViewScaleModifier(contain: contain))
                        .if (selectionVisualization == .checkmark && isSelected) { view in
                            view.overlay(alignment: .bottomTrailing) {
                                Image("ic_selected_blue")
                                    .padding(8)
                            }
                        }
                        .position(x: gr.frame(in: .local).midX, y: gr.frame(in: .local).midY)
                        .frame(width: gr.size.width, height: gr.size.height)
                        .clipped()
                        .cornerRadius(cornerRadius, corners: self.corners)
                } else {
                    ZStack(alignment: .center) {
                        if !isSaving() {
                            ProgressView()
                        }
                    }
                    .frame(width: gr.size.width, height: gr.size.height)
                    .background(.gray)
                    .cornerRadius(cornerRadius, corners: self.corners)
                    .clipped()
                }
                
                switch fileTypeIndicator {
                case .none:
                    EmptyView()
                case .bottomRight:
                    if asset.asset?.mediaType == .video {
                        ZStack(alignment: .bottomTrailing) {
                            Color.clear
                            Image(systemName: "play.circle.fill")
                                .resizable()
                                .renderingMode(.template)
                                .foregroundColor(.white)
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 20, height: 20)
                        }
                        .padding(20)
                        .frame(width: gr.size.width, height: gr.size.height)
                    }
                }
                
                if asset.isGeneratingProof || isSaving() {
                    ZStack(alignment: .bottomTrailing) {
                        Color.clear
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .padding(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 8))
                    }
                }
                //Text(asset.uniqueIdentifier).foregroundColor(.white).disabled(true)
            }
            .clipped()
            .contentShape(Path(CGRect(x: 0, y: 0, width: gr.size.width, height: gr.size.height))) // See https://stackoverflow.com/questions/69979219/swiftui-tap-gesture-selecting-wrong-item
            .onTapGesture {
                onAssetTapped?(asset)
            }
            .onLongPressGesture {
                onAssetLongTapped?(asset)
            }
            .overlay(alignment: .center) {
                RoundedCorner(radius: cornerRadius - 4, corners: self.corners)
                    .stroke(selectionVisualization == .border && isSelected ? .blue : .clear, lineWidth: 4)
                    .frame(width: max(0, gr.size.width - 4), height: max(0, gr.size.height - 4))
            }
//            .onAppear {
//                if thumbnail == nil, !isSaving() {
//                    thumbnailManager.load(item: asset, id: uniqueViewId, size: gr.size) { image in
//                        thumbnail = image
//                    }
//                }
//            }
//            .onDisappear {
//                thumbnailManager.unload(item: asset, id: uniqueViewId)
//                self.thumbnail = nil
//            }
//            .task(id: asset.data) {
//                if thumbnail == nil {
//                    thumbnailManager.load(item: asset, id: uniqueViewId, size: gr.size) { image in
//                        thumbnail = image
//                    }
//                }
//            }
//            .onChange(of: isSaving()) { newValue in
//                if thumbnail == nil, !newValue {
//                    thumbnailManager.load(item: asset, id: uniqueViewId, size: gr.size) { image in
//                        thumbnail = image
//                    }
//                }
//            }
        }
    }
}


struct OneItemAssetRowView: View {
    @State var asset: CameraItem
    var proxy:GeometryProxy
    
    var body: some View {
        AssetView(asset: asset, fileTypeIndicator: .bottomRight)
            .frame(width: proxy.size.width, height: (9 * proxy.size.width) / 16)
            .id(asset.id)
    }
}

struct TwoItemsAssetRowView: View {
    let assets: ArraySlice<CameraItem>
    var proxy:GeometryProxy
    var columnWidth: CGFloat {
        get {
            return (proxy.size.width - assetsGutterSize) / 2
        }
    }
    var columnHeight: CGFloat {
        get {
            return columnWidth
        }
    }
    
    var body: some View {
        LazyHStack(spacing: assetsGutterSize) {
            AssetView(asset: assets[assets.startIndex], fileTypeIndicator: .bottomRight)
                .frame(width: columnWidth, height: columnHeight)
                .id(assets[assets.startIndex].id)

            AssetView(asset: assets[assets.startIndex + 1], fileTypeIndicator: .bottomRight)
                .frame(width: columnWidth, height: columnHeight)
                .id(assets[assets.startIndex + 1].id)

        }
        .frame(width: proxy.size.width, height: columnHeight)
    }
}

struct ThreeItemsAssetRowView: View {
    let assets: ArraySlice<CameraItem>
    
    var proxy:GeometryProxy
    var column1: CGFloat {
        get {
            return proxy.size.width - column2Width - assetsGutterSize
        }
    }
    var column2Width: CGFloat {
        get {
            return (proxy.size.width - 2 * assetsGutterSize) / 3
        }
    }
    var column2Height: CGFloat {
        get {
            return 2 * column2Width + assetsGutterSize
        }
    }
    
    var body: some View {
        LazyHStack(spacing: assetsGutterSize) {
            AssetView(asset: assets[assets.startIndex], fileTypeIndicator: .bottomRight)
                .frame(width: column1, height: column2Height)
                .id(assets[assets.startIndex].id)

            
            VStack() {
                AssetView(asset: assets[assets.startIndex + 1], fileTypeIndicator: .bottomRight)
                    .frame(height: column2Width)
                    .id(assets[assets.startIndex + 1].id)

                AssetView(asset: assets[assets.startIndex + 2], fileTypeIndicator: .bottomRight)
                    .frame(height: column2Width)
                    .id(assets[assets.startIndex + 2].id)
            }
            .frame(width: column2Width)
        }
        .frame(width: proxy.size.width, height: column2Height)
    }
}

struct FourItemsAssetRowView: View {
    @State var assets: ArraySlice<CameraItem>
    var proxy:GeometryProxy
    var columnWidth: CGFloat {
        get {
            return (proxy.size.width - 2 * assetsGutterSize) / 3
        }
    }
    var columnHeight: CGFloat {
        get {
            return columnWidth
        }
    }
    
    var body: some View {
        HStack(spacing: assetsGutterSize) {
            AssetView(asset: assets[assets.startIndex], fileTypeIndicator: .bottomRight)
                .frame(width: columnWidth, height: columnHeight)
                .id(assets[assets.startIndex].id)

            VStack() {
                AssetView(asset: assets[assets.startIndex + 1], corners: [.topLeft, .topRight], fileTypeIndicator: .bottomRight)
                    .frame(height: (columnHeight - assetsGutterSize) / 2)
                    .id(assets[assets.startIndex + 1].id)

                AssetView(asset: assets[assets.startIndex + 2], corners: [.bottomLeft, .bottomRight], fileTypeIndicator: .bottomRight)
                    .frame(height: (columnHeight - assetsGutterSize) / 2)
                    .id(assets[assets.startIndex + 2].id)
            }
            .frame(width: columnWidth, height: columnHeight)
            
            AssetView(asset: assets[assets.startIndex + 3], fileTypeIndicator: .bottomRight)
                .frame(width: columnWidth, height: columnHeight)
                .id(assets[assets.startIndex + 3].id)
        }
        .frame(width: proxy.size.width, height: columnHeight)
    }
}

struct MediaCapturedOrImportedActivityView: View {
    @Environment(\.thumbnailManager) var thumbnailManager: ThumbnailManager

    @State var proxy:GeometryProxy
    @State var activity: Activity
    @State var capturedItems: Bool = true
    @State var items: [CameraItem]
    @State var layoutedRows: [CapturedAssetRow]
    
    init(proxy: GeometryProxy, activity: Activity, capturedItems: Bool) {
        self.proxy = proxy
        self.activity = activity
        self.capturedItems = capturedItems
        
        var items = activity.allLinkedItems
        self.items = items
        let filteredItems = Array(items).withDeletedItemsRemoved()
        
        var rows: [CapturedAssetRow] = []
        var index = 0;
        while (index < filteredItems.count) {
            if filteredItems.count - index >= 7 {
                rows.append(.threeItems(assets: filteredItems[index...index+2]))
                rows.append(.fourItems(assets: filteredItems[(index+3)...(index+6)]))
                index += 7
            } else if filteredItems.count - index >= 3 {
                rows.append(.threeItems(assets: filteredItems[index...index+2]))
                index += 3
            } else if filteredItems.count - index >= 2 {
                rows.append(.twoItems(assets: filteredItems[index...index+1]))
                index += 2
            } else {
                rows.append(.oneItem(asset: filteredItems[0]))
                index += 1
            }
        }
        self.layoutedRows = rows
    }
    
    var body: some View {
        VStack(spacing: 0) {
            Text(capturedItems ? "You captured \(items.count) items" : "You imported \(items.count) items")
                .font(.custom(Font.bodyFont, size: 15))
                .fontWeight(.regular)
                .foregroundColor(Color("colorDarkGray"))
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0))
            
            if let deletedItemsString = items.deletedItemsString() {
                Text(deletedItemsString)
                    .font(.custom(Font.bodyFont, size: 12))
                    .fontWeight(.regular)
                    .foregroundColor(Color("colorDarkGray"))
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0))
            }

            VStack(spacing: assetsGutterSize) {
                let rows = layoutedRows
                ForEach((0..<rows.count), id: \.self) { index in
                    switch rows[index] {
                    case .oneItem(let asset):
                        OneItemAssetRowView(asset: asset, proxy: proxy)
                    case .twoItems(let assets):
                        TwoItemsAssetRowView(assets: assets, proxy: proxy)
                    case .threeItems(let assets):
                        ThreeItemsAssetRowView(assets: assets, proxy: proxy)
                    case .fourItems(let assets):
                        FourItemsAssetRowView(assets: assets, proxy: proxy)
                    }
                }
            }
        }
    }
}

struct MediaSharedActivityView: View {
    @State var proxy:GeometryProxy
    @State var items: [CameraItem]
    @State var fileName: String
    
    var body: some View {
        VStack(spacing: 0) {
            Text("You shared \(items.count) items")
                .font(.custom(Font.bodyFont, size: 15))
                .fontWeight(.regular)
                .foregroundColor(Color("colorDarkGray"))
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0))
            
            if let deletedItemsString = items.deletedItemsString() {
                Text(deletedItemsString)
                    .font(.custom(Font.bodyFont, size: 12))
                    .fontWeight(.regular)
                    .foregroundColor(Color("colorDarkGray"))
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0))
            }
            
            let itemSize = CGFloat(60)
            let gutterSize = CGFloat(8)
            let nColumns = floor(proxy.size.width / (itemSize + gutterSize))
            let columns = Array(repeating: GridItem(.fixed(itemSize)), count: Int(nColumns))
            LazyVGrid(columns: columns, spacing: gutterSize) {
                ForEach(items.withDeletedItemsRemoved()) { item in
                    AssetView(asset: item, cornerRadius: itemSize / 2)
                        .frame(width: itemSize, height: itemSize)
                        .id(item.id)
                }
            }.padding(EdgeInsets(top: 8, leading: 0, bottom: 0, trailing: 0))
//            Text("File: \(fileName)")
//                .font(.custom(Font.bodyFont, size: 12))
//                .fontWeight(.regular)
//                .foregroundColor(Color("colorDarkGray"))
//                .multilineTextAlignment(.leading)
//                .frame(maxWidth: .infinity, alignment: .leading)
//                .padding(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0))

        }
        .onDisappear {
        }
        
    }
}

struct PublicKeySharedActivityView: View {
    @State var proxy:GeometryProxy
    @State var publicKey: String
    
    var body: some View {
        VStack(spacing: 0) {
            Text("You shared your public key")
                .font(.custom(Font.bodyFont, size: 15))
                .fontWeight(.regular)
                .foregroundColor(Color("colorDarkGray"))
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0))
        }
    }
}


struct ActivityView: View {
    @State var activity: Activity
    @State var proxy:GeometryProxy
            
    @ViewBuilder var body: some View {
        if activity.activityType == ActivityTypeEnum.captured.rawValue {
            MediaCapturedOrImportedActivityView(proxy: proxy, activity: activity, capturedItems: true)
        } else if activity.activityType == ActivityTypeEnum.imported.rawValue {
            MediaCapturedOrImportedActivityView(proxy: proxy, activity: activity, capturedItems: false)
        } else if let shared = activity.type as? ActivityTypeShared {
            MediaSharedActivityView(proxy: proxy, items: shared.items.reversed(), fileName: shared.fileName)
        } else if let publicKeyShared = activity.type as? ActivityTypePublicKeyShared {
            PublicKeySharedActivityView(proxy: proxy, publicKey: publicKeyShared.key)
        } else {
            EmptyView()
        }
    }
}

struct ActivitiesView_Previews: PreviewProvider {
    static var previews: some View {
        ActivitiesView()
            .previewLayout(.sizeThatFits)
    }
}

struct ActivityDateView<MenuView: View>: View {
    var date: Date?
    var menu: MenuView?
    
    var body: some View {
        HStack(alignment: .center) {
            Text(date?.displayFormatted() ?? "")
                .font(Font.body)
                .fontWeight(.bold)
                .foregroundColor(Color("colorDarkGray"))
                .multilineTextAlignment(.leading)
            Spacer()
            if (menu != nil) {
                menu
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(EdgeInsets(top: 24, leading: 0, bottom: 0, trailing: 0))
        .background(.white.opacity(0.6))
    }
}

struct ActivitiesView : View {
    @Environment(\.onShareItem) var onShareItem
    @Environment(\.onSharePublicKey) var onSharePublicKey
    @Environment(\.onBundleItems) var onBundleItems
    @Environment(\.onAssetLongTapped) var onAssetLongTapped
    @Environment(\.selectedAssets) var selectedAssets: [CameraItem]
    @Environment(\.onC2PAShareItems) var onC2PAShareItems
    
    @StateObject var activitiesContainer: Activities = Activities.shared

    @State var scrollToTop: Bool = false
    @State var selectionMode: Bool = false
    @State var showShareOptions: Bool = false
    @State var showC2PAWarning: Bool = false
    @State var onCameraButton: (() -> Void)?
    
    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { geometry in
                ScrollViewReader { scrollView in
                    ScrollView(.vertical, showsIndicators: false) {
                        Spacer().id("topMarker").frame(height: 1)
                        
                            HStack(alignment: .center) {
                                Text("Proof Log")
                                    .font(Font.largeTitle)
                                    .fontWeight(.bold)
                                    .foregroundColor(Color("colorDarkGray"))
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                                    Button(action: {
                                        self.onCameraButton?()
                                    }) {
                                        Image("ic_cam_photo")
                                            .resizable()
                                            .frame(width: 32, height: 32)
                                            .foregroundColor(Color.black)
                                            .clipped()
                                    }
                                }
                            }.frame(height: 50)
                        
                        let activities = activitiesContainer.activitiesGroupedForDisplay
                        if !activitiesContainer.loaded {
                            ZStack(alignment: .center) {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle())
                            }.frame(height: max(100, geometry.size.height - 50))
                        } else if activities.count == 0 {
                            // Nothing yet, show intro view!
                            self.emptyActivitiesView(proxy: geometry)
                        } else {
                            LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                                ForEach(activities, id: \.id) { item in
                                    Section(header: ActivityDateView(date: item.startTime,
                                                                     menu: activityMenu(activity: item)))
                                    {
                                        if #available(iOS 17.0, *) {
                                            ActivityView(activity: item, proxy: geometry).geometryGroup()
                                        } else {
                                            ActivityView(activity: item, proxy: geometry)
                                        }
                                    }
                                    .onTapGesture {
                                    }
                                }
                            }
                        }
                    }
                    .onChange(of: scrollToTop) { newValue in
                        if newValue {
                            scrollView.scrollTo("topMarker", anchor: .top)
                            self.scrollToTop = false
                        }
                    }

                }
            }
            
            if selectionMode {
                HStack(alignment: .center) {
                    Text("Selected \(selectedAssets.count) items")
                        .font(Font.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(Color("colorDarkGray"))
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Spacer()
                    Button(action: {
                        showShareOptions = true
                    }) {
                        Image(systemName: "square.and.arrow.up")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 24, height: 24)
                            .foregroundColor(Color.black)
                            .clipped()
                            .padding(EdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8))
                    }
                    .confirmationDialog("", isPresented: $showShareOptions, titleVisibility: .hidden) {
                        Button("Share Proof Zip") {
                            withAnimation {
                                self.onBundleItems?(selectedAssets)
                            }
                        }
                        
//                        Button("Add Content Credentials") {
//                            self.showC2PAWarning = true
//                        }
                    }
                    .confirmationDialog("Share with ProofSign cloud service to add Content Credentials (C2PA) to this photo?", isPresented: $showC2PAWarning, titleVisibility: .visible) {
                        Button("OK") {
                            withAnimation {
                                self.onC2PAShareItems?(selectedAssets)
                            }
                        }
                        
                        Button("Cancel", role: .cancel) {
                        }
                    }

                    
                    Button(action: {
                        let items = Array(self.selectedAssets)
                        items.forEach { item in
                            // Deselect all
                            onAssetLongTapped?(item)
                        }
                    }) {
                        Image(systemName: "arrow.uturn.backward")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 24, height: 24)
                            .foregroundColor(Color.black)
                            .clipped()
                    }
                }.frame(height: 50)
            }
            

        }
        .padding()
        .onChange(of: selectedAssets) { selection in
            self.selectionMode = (selection.count > 0)
        }
        .onChange(of: Activities.shared.lastUpdated) { _ in
            self.scrollToTop = true
        }
    }
    
    private func emptyActivitiesView(proxy: GeometryProxy) -> some View {
        return ZStack(alignment: .center) {
            Text("Nothing here yet. Start capturing photos and videos!")
        }.frame(width: proxy.size.width, height: proxy.size.height)
    }
    
    @ViewBuilder private func activityMenu(activity: Activity) -> (some View)? {
        let items =  activity.allLinkedItems
        if  items.count > 0 {
            let itemCount = items.withDeletedItemsRemoved().count
            if itemCount > 0 {
                Menu {
                    Button("Share these \(itemCount) items", action: {
                        self.onBundleItems?(items)
                    })
                } label: {
                    Label("Options", systemImage: "ellipsis").foregroundColor(.gray).labelStyle(.iconOnly).frame(width: 26, height: 32).padding(EdgeInsets(top: 6, leading: 6, bottom: 6, trailing: 0)).contentShape(Rectangle())
                }
            }
        } else if let shared = activity.type as? ActivityTypeShared {
            let url = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent(shared.fileName)
            if url.exists {
                Menu {
                    Button("Re-share", action: {
                        self.onShareItem?(url, shared.items)
                    })
                } label: {
                    Label("Options", systemImage: "ellipsis").foregroundColor(.gray).labelStyle(.iconOnly).frame(width: 26, height: 32).padding(EdgeInsets(top: 6, leading: 6, bottom: 6, trailing: 0)).contentShape(Rectangle())
                }
            }
        } else if let publicKeyShared = activity.type as? ActivityTypePublicKeyShared {
            Menu {
                Button("Re-share", action: {
                    self.onSharePublicKey?(publicKeyShared.key)
                })
            } label: {
                Label("Options", systemImage: "ellipsis").foregroundColor(.gray).labelStyle(.iconOnly).frame(width: 26, height: 32).padding(EdgeInsets(top: 6, leading: 6, bottom: 6, trailing: 0)).contentShape(Rectangle())
            }
        }
    }
}

public extension URL {
    var exists: Bool {
        (try? checkResourceIsReachable()) ?? false
    }
}

extension PHAsset: Identifiable {
    public var id: String {
        get {
            return self.localIdentifier
        }
    }
}

// From here: https://stackoverflow.com/questions/56760335/round-specific-corners-swiftui
//
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape( RoundedCorner(radius: radius, corners: corners) )
    }
}

struct RoundedCorner: Shape {
    
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}

extension [CameraItem] {
    func deletedItemsString() -> String? {
        let countDeleted = self.reduce(0) { partialResult, item in
            if case .deleted = item.state {
                return partialResult + 1
            }
            if item.isDeleted {
                return partialResult + 1
            }
            return partialResult
        }
        if countDeleted > 0 {
            return String(localized: "\(countDeleted) items have been deleted or are not accessible")
        }
        return nil
    }
    
    func withDeletedItemsRemoved() -> [CameraItem] {
        return self.filter({ item in
            if case .deleted(_) = item.state { return false }
            else { return !item.isDeleted }
        })
    }
}
