import SwiftUI
import RegimenCore

struct SearchByNameView: View {
    var onPick: (AuditProduct, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var query = ""
    @State private var hits: [SearchHit] = []
    @State private var isSearching = false
    @State private var pickingID: Int?
    @State private var errorText: String?
    @State private var searchTask: Task<Void, Never>?
    @State private var didSearch = false

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                TextField("Search NIH DSLD", text: $query)
                    .font(RegimenType.body)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(RegimenColor.well, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .onChange(of: query) { _, newValue in
                        scheduleSearch(newValue)
                    }

                ZStack(alignment: .topLeading) {
                    if isSearching {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Searching on-market labels…")
                                .font(RegimenType.footnote)
                                .foregroundStyle(RegimenColor.secondaryInk)
                        }
                        .transition(.opacity)
                    } else if let errorText {
                        InlineNotice(text: errorText)
                            .transition(.opacity)
                    } else if didSearch && hits.isEmpty && trimmedQuery.count >= 2 {
                        EmptyStackNote(
                            title: "No matching labels",
                            detail: "No on-market NIH DSLD labels matched that name. Try another spelling, or add the bottle manually."
                        )
                        .transition(.opacity)
                    } else {
                        resultsList
                            .transition(.opacity)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .animation(reduceMotion ? nil : RegimenMotion.crossfade, value: isSearching)
                .animation(reduceMotion ? nil : RegimenMotion.crossfade, value: hits.map(\.id))
            }
            .padding(RegimenSpace.screenInset)
            .regimenScreenBackground()
            .navigationTitle("Search by Name")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(RegimenColor.ink)
                }
            }
        }
    }

    private var resultsList: some View {
        ScrollView {
            LazyVStack(spacing: RegimenSpace.tileGap) {
                ForEach(hits) { hit in
                    Button {
                        Task { await pick(hit) }
                    } label: {
                        HStack(alignment: .center, spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(hit.name)
                                    .font(RegimenType.headline)
                                    .foregroundStyle(RegimenColor.ink)
                                Text(hit.brand)
                                    .font(RegimenType.footnote)
                                    .foregroundStyle(RegimenColor.secondaryInk)
                            }
                            Spacer()
                            if pickingID == hit.id {
                                ProgressView()
                            }
                        }
                        .regimenTile()
                    }
                    .buttonStyle(RegimenPressStyle())
                    .disabled(pickingID != nil)
                }
            }
        }
    }

    private func scheduleSearch(_ text: String) {
        searchTask?.cancel()
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else {
            hits = []
            didSearch = false
            isSearching = false
            errorText = nil
            return
        }
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 280_000_000)
            guard !Task.isCancelled else { return }
            await runSearch(trimmed)
        }
    }

    @MainActor
    private func runSearch(_ text: String) async {
        isSearching = true
        errorText = nil
        defer { isSearching = false }
        do {
            hits = try await DSLDClient().search(query: text, onMarketOnly: true, size: 20)
            didSearch = true
        } catch {
            errorText = "Could not reach NIH DSLD. Try again, or add the bottle manually."
            hits = []
            didSearch = true
        }
    }

    @MainActor
    private func pick(_ hit: SearchHit) async {
        guard pickingID == nil else { return }
        pickingID = hit.id
        defer { pickingID = nil }
        do {
            let product = try await DSLDClient().label(id: hit.id)
            onPick(product, "NIH DSLD Verified")
            dismiss()
        } catch {
            errorText = "That label could not be loaded."
        }
    }
}
