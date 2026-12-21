import SwiftUI
import PhotosUI
import UIKit
import RegimenCore

struct LabelScanView: View {
    var onParsed: (AuditProduct) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pickerItem: PhotosPickerItem?
    @State private var parsed: ParsedLabel?
    @State private var productName = ""
    @State private var brand = ""
    @State private var isWorking = false
    @State private var errorText: String?
    @State private var showCamera = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: RegimenSpace.sectionGap) {
                    Text("Scan Facts Label")
                        .font(RegimenType.title2)
                        .foregroundStyle(RegimenColor.ink)
                    Text("Choose a photo of the Supplement Facts panel. Regimen reads ingredient names and amounts on device.")
                        .font(RegimenType.subhead)
                        .foregroundStyle(RegimenColor.secondaryInk)

                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        HStack(spacing: 8) {
                            if isWorking {
                                ProgressView()
                                    .tint(RegimenColor.canvas)
                            }
                            Text(isWorking ? "Reading label…" : "Choose label photo")
                                .font(RegimenType.headline)
                                .foregroundStyle(RegimenColor.canvas)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: RegimenSpace.ctaHeight)
                        .background(RegimenColor.ink, in: RoundedRectangle(cornerRadius: RegimenSpace.controlRadius, style: .continuous))
                    }
                    .disabled(isWorking)

                    if UIImagePickerController.isSourceTypeAvailable(.camera) {
                        SecondaryCTA(title: "Take label photo") {
                            showCamera = true
                        }
                    }

                    if let errorText {
                        Text(errorText)
                            .font(RegimenType.footnote)
                            .foregroundStyle(RegimenColor.terracotta)
                    }

                    if let parsed {
                        confirmForm(parsed)
                            .transition(.opacity)
                    }
                }
                .padding(RegimenSpace.screenInset)
                .animation(reduceMotion ? nil : RegimenMotion.crossfade, value: parsed != nil)
            }
            .regimenScreenBackground()
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(RegimenColor.ink)
                }
            }
            .onChange(of: pickerItem) { _, item in
                guard let item else { return }
                Task { await read(item) }
            }
            .sheet(isPresented: $showCamera) {
                CameraPicker(onImage: { image in
                    showCamera = false
                    Task { await read(image: image) }
                }, onCancel: {
                    showCamera = false
                })
            }
        }
    }

    @ViewBuilder
    private func confirmForm(_ parsed: ParsedLabel) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            field("Brand", text: $brand)
            field("Product", text: $productName)
            SectionCaption(text: "Parsed ingredients")
            if parsed.nutrients.isEmpty {
                Text("No amounts were recognized. Try a sharper photo, or add the bottle manually.")
                    .font(RegimenType.subhead)
                    .foregroundStyle(RegimenColor.secondaryInk)
            } else {
                ForEach(parsed.nutrients) { nutrient in
                    HStack {
                        Text(nutrient.displayName)
                            .font(RegimenType.body)
                            .foregroundStyle(RegimenColor.ink)
                        Spacer()
                        Text(NutrientNormalizer.format(nutrient.amount, unit: nutrient.unit))
                            .font(RegimenType.body)
                            .foregroundStyle(RegimenColor.secondaryInk)
                            .monospacedDigit()
                    }
                }
            }
            PrimaryCTA(title: "Audit this label") {
                let servings = parsed.servingsPerContainer ?? 30
                let product = AuditProduct(
                    brand: brand,
                    name: productName.isEmpty ? "Scanned label" : productName,
                    schedule: .morning,
                    doseLabel: "1 serving",
                    servingsPerContainer: servings,
                    servingsRemaining: servings,
                    source: .labelScan,
                    nutrients: parsed.nutrients
                )
                onParsed(product)
                dismiss()
            }
        }
        .regimenTile()
    }

    private func field(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(RegimenType.caption)
                .foregroundStyle(RegimenColor.secondaryInk)
            TextField(title, text: text)
                .font(RegimenType.body)
                .padding(10)
                .background(RegimenColor.well, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    @MainActor
    private func read(_ item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data)
            else {
                errorText = "That photo could not be opened."
                return
            }
            await read(image: image)
        } catch {
            errorText = "That photo could not be opened."
        }
    }

    @MainActor
    private func read(image: UIImage) async {
        isWorking = true
        errorText = nil
        defer { isWorking = false }
        do {
            let result = try await LabelOCRService.recognize(image: image)
            parsed = result
            if productName.isEmpty {
                productName = result.productName ?? ""
            }
        } catch {
            errorText = "Label text could not be read. Try another photo."
        }
    }
}

private struct CameraPicker: UIViewControllerRepresentable {
    var onImage: (UIImage) -> Void
    var onCancel: () -> Void = {}

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {
        context.coordinator.onImage = onImage
        context.coordinator.onCancel = onCancel
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onImage: onImage, onCancel: onCancel)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        var onImage: (UIImage) -> Void
        var onCancel: () -> Void

        init(onImage: @escaping (UIImage) -> Void, onCancel: @escaping () -> Void) {
            self.onImage = onImage
            self.onCancel = onCancel
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                onImage(image)
            }
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onCancel()
        }
    }
}
