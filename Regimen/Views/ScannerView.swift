import SwiftUI
import SwiftData
import UIKit
import RegimenCore
#if canImport(VisionKit)
import VisionKit
#endif

struct ScannerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(StackController.self) private var stack

    @State private var statusText = "Point at any supplement barcode"
    @State private var isLookingUp = false
    @State private var verdictRoute: VerdictRoute?
    @State private var showSearch = false
    @State private var showLabelScan = false
    @State private var showManual = false
    @State private var lookupNote: String?
    @State private var pendingVerdict: VerdictRoute?

    var body: some View {
        ZStack {
            RegimenColor.scannerCanvas.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                Spacer()
                viewfinder
                Text(statusText)
                    .font(RegimenType.subhead)
                    .foregroundStyle(Color.white.opacity(0.78))
                    .padding(.top, 18)
                if let lookupNote {
                    Text(lookupNote)
                        .font(RegimenType.footnote)
                        .foregroundStyle(RegimenColor.ochre)
                        .padding(.top, 6)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
                Spacer()
                fallbackTray
            }
        }
        .sheet(item: $verdictRoute) { route in
            VerdictSheetView(route: route)
                .presentationDragIndicator(.visible)
                .presentationDetents([.large])
        }
        .sheet(isPresented: $showSearch, onDismiss: presentPendingVerdict) {
            SearchByNameView { product, note in
                queueVerdict(product: product, note: note)
            }
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showLabelScan, onDismiss: presentPendingVerdict) {
            LabelScanView { product in
                queueVerdict(product: product, note: "Label Scan")
            }
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showManual, onDismiss: presentPendingVerdict) {
            ManualAddView(startsInAudit: true) { product in
                queueVerdict(product: product, note: "Manual entry")
            }
            .presentationDragIndicator(.visible)
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.12), in: Circle())
            }
            .accessibilityLabel("Close scanner")
            Spacer()
            Text("Scan to Audit")
                .font(RegimenType.headline)
                .foregroundStyle(.white)
            Spacer()
            Color.clear.frame(width: 36, height: 36)
        }
        .padding(.horizontal, RegimenSpace.screenInset)
        .padding(.top, 8)
    }

    @ViewBuilder
    private var viewfinder: some View {
        ZStack {
            #if canImport(VisionKit)
            if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
                BarcodeScannerRepresentable { code in
                    Task { await handleBarcode(code) }
                }
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            } else {
                DemoViewfinder()
            }
            #else
            DemoViewfinder()
            #endif

            ScannerBrackets()
                .stroke(Color.white.opacity(0.9), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .padding(28)

            if isLookingUp {
                ProgressView()
                    .tint(.white)
            }
        }
        .frame(height: 340)
        .padding(.horizontal, 28)
    }

    private var fallbackTray: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("NO BARCODE, OR NOT FOUND?")
                .font(RegimenType.caption)
                .tracking(0.6)
                .foregroundStyle(Color.white.opacity(0.55))
                .padding(.horizontal, 4)

            fallbackRow(icon: "magnifyingglass", title: "Search by Name") { showSearch = true }
            fallbackRow(icon: "doc.text.viewfinder", title: "Scan Facts Label") { showLabelScan = true }
            fallbackRow(icon: "square.and.pencil", title: "Add Manually") { showManual = true }

            Button("Demo Scan: Ro Testosterone Support") {
                presentVerdict(product: SeedCatalog.romanTestosteroneSupport(), note: "NIH DSLD Verified")
            }
            .font(RegimenType.headline)
            .foregroundStyle(RegimenColor.ink)
            .frame(maxWidth: .infinity)
            .frame(height: RegimenSpace.ctaHeight)
            .background(RegimenColor.canvas, in: RoundedRectangle(cornerRadius: RegimenSpace.controlRadius, style: .continuous))
            .buttonStyle(RegimenPressStyle())
            .padding(.top, 6)
        }
        .padding(16)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.bottom, 18)
    }

    private func fallbackRow(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 22)
                Text(title)
                    .font(RegimenType.body)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.45))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(RegimenPressStyle())
    }

    private func presentVerdict(product: AuditProduct, note: String) {
        let verdict = StackAuditEngine.audit(candidate: product, stack: stack.auditProducts(in: context))
        verdictRoute = VerdictRoute(product: product, verdict: verdict, sourceNote: note)
    }

    private func queueVerdict(product: AuditProduct, note: String) {
        let verdict = StackAuditEngine.audit(candidate: product, stack: stack.auditProducts(in: context))
        pendingVerdict = VerdictRoute(product: product, verdict: verdict, sourceNote: note)
    }

    private func presentPendingVerdict() {
        guard let pendingVerdict else { return }
        self.pendingVerdict = nil
        verdictRoute = pendingVerdict
    }

    @MainActor
    private func handleBarcode(_ code: String) async {
        guard !isLookingUp else { return }
        isLookingUp = true
        statusText = "Looking up \(code)"
        lookupNote = nil
        defer { isLookingUp = false }

        do {
            let result = try await BarcodeLookupService().lookup(barcode: code)
            if result.product.nutrients.isEmpty {
                lookupNote = result.note
                statusText = "Name found. Scan the facts label for dosages."
                showLabelScan = true
            } else {
                statusText = "Point at any supplement barcode"
                presentVerdict(product: result.product, note: result.note)
            }
        } catch LookupFailure.notFound, LookupFailure.invalidBarcode {
            statusText = "No barcode match"
            lookupNote = "Search by name, scan the facts label, or add it manually."
        } catch {
            statusText = "Lookup failed"
            lookupNote = "Check the network, then try search or a label scan."
        }
    }
}

struct VerdictRoute: Identifiable, Hashable {
    var id: String { product.id + sourceNote }
    var product: AuditProduct
    var verdict: AuditVerdict
    var sourceNote: String
}

private struct DemoViewfinder: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scanY: CGFloat = -70

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.white.opacity(0.06))
            VStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.white.opacity(0.12))
                    .frame(width: 92, height: 120)
                Text("Daily\nOmega-3")
                    .font(RegimenType.caption)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.white.opacity(0.7))
                HStack(spacing: 2) {
                    ForEach(0..<18, id: \.self) { index in
                        Rectangle()
                            .fill(Color.white.opacity(index.isMultiple(of: 3) ? 0.85 : 0.45))
                            .frame(width: index.isMultiple(of: 2) ? 2 : 3, height: 28)
                    }
                }
            }
            Rectangle()
                .fill(RegimenColor.ochre.opacity(0.85))
                .frame(height: 2)
                .offset(y: reduceMotion ? 0 : scanY)
                .onAppear {
                    guard !reduceMotion else {
                        scanY = 0
                        return
                    }
                    withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                        scanY = 70
                    }
                }
        }
    }
}

private struct ScannerBrackets: Shape {
    func path(in rect: CGRect) -> Path {
        let length: CGFloat = 28
        var path = Path()
        // top left
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + length))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + length, y: rect.minY))
        // top right
        path.move(to: CGPoint(x: rect.maxX - length, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + length))
        // bottom left
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY - length))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + length, y: rect.maxY))
        // bottom right
        path.move(to: CGPoint(x: rect.maxX - length, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - length))
        return path
    }
}

#if canImport(VisionKit)
struct BarcodeScannerRepresentable: UIViewControllerRepresentable {
    var onCode: (String) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.ean13, .ean8, .upce, .code128])],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {
        context.coordinator.onCode = onCode
        if !uiViewController.isScanning {
            try? uiViewController.startScanning()
        }
    }

    static func dismantleUIViewController(_ uiViewController: DataScannerViewController, coordinator: Coordinator) {
        uiViewController.stopScanning()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onCode: onCode)
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var onCode: (String) -> Void
        private var lastCode: String?

        init(onCode: @escaping (String) -> Void) {
            self.onCode = onCode
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didTapOn item: RecognizedItem) {
            handle(item)
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            if let first = addedItems.first {
                handle(first)
            }
        }

        private func handle(_ item: RecognizedItem) {
            guard case .barcode(let barcode) = item, let value = barcode.payloadStringValue else { return }
            guard value != lastCode else { return }
            lastCode = value
            onCode(value)
        }
    }
}
#endif
