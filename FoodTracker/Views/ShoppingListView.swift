import SwiftUI
import SwiftData

struct ShoppingListView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    var showsDismissButton: Bool = false

    @Query(sort: \ShoppingItem.dateAdded, order: .reverse) private var allItems: [ShoppingItem]

    @State private var newItemName: String = ""
    @State private var newItemAmount: String = ""
    @State private var showClearCompletedConfirm = false

    var activeItems: [ShoppingItem] { allItems.filter { !$0.isChecked } }
    var completedItems: [ShoppingItem] { allItems.filter { $0.isChecked } }

    private var shareText: String {
        let lines = activeItems.map { item in
            item.amount.isEmpty ? "• \(item.name)" : "• \(item.name) (\(item.amount))"
        }
        return ([String(localized: "Shopping List")] + lines).joined(separator: "\n")
    }

    var body: some View {
        VStack(spacing: 0) {
            // Quick-add bar
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "plus.circle")
                        .foregroundStyle(.secondary)
                    TextField("Add an item (e.g. Milk)...", text: $newItemName)
                        .submitLabel(.done)
                        .onSubmit { addManualItem() }
                    Divider().frame(height: 20)
                    TextField("Qty", text: $newItemAmount)
                        .frame(width: 64)
                        .multilineTextAlignment(.trailing)
                        .submitLabel(.done)
                        .onSubmit { addManualItem() }
                }
                .padding(12)
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.75)
                )

                Button(action: addManualItem) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(
                            newItemName.trimmingCharacters(in: .whitespaces).isEmpty
                                ? Color.secondary.opacity(0.3)
                                : EditorialPalette.forest
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .disabled(newItemName.trimmingCharacters(in: .whitespaces).isEmpty)
                .accessibilityLabel("Add Item")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.themeBg)

            if allItems.isEmpty {
                ContentUnavailableView(
                    "Your Cart Is Empty",
                    systemImage: "cart",
                    description: Text("Add items manually or export ingredients directly from recipes.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.themeBg)
            } else {
                List {
                    if !activeItems.isEmpty {
                        Section("To Buy (\(activeItems.count))") {
                            ForEach(activeItems) { item in
                                ShoppingRowView(item: item, onToggle: { toggleCheck(for: item) }, onDelete: { deleteItem(item) })
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button(role: .destructive) {
                                            deleteItem(item)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                    }

                    if !completedItems.isEmpty {
                        Section {
                            ForEach(completedItems) { item in
                                ShoppingRowView(item: item, onToggle: { toggleCheck(for: item) }, onDelete: { deleteItem(item) })
                                    .opacity(0.65)
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button(role: .destructive) {
                                            deleteItem(item)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                            }
                        } header: {
                            HStack {
                                Text("Completed (\(completedItems.count))")
                                Spacer()
                                Button("Clear All") {
                                    showClearCompletedConfirm = true
                                }
                                .font(.caption.bold())
                                .foregroundStyle(.red)
                                .textCase(nil)
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(Color.themeBg)
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .background(Color.themeBg.ignoresSafeArea())
        .navigationTitle("Shopping List")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !activeItems.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: shareText) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("Share Shopping List")
                }
            }
            if showsDismissButton {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "Done")) {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .confirmationDialog(
            "Clear Completed Items?",
            isPresented: $showClearCompletedConfirm,
            titleVisibility: .visible
        ) {
            Button("Clear \(completedItems.count) Completed", role: .destructive) {
                clearCompleted()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func saveAndReloadWidgets() {
        try? context.save()
        WidgetReloader.reloadAll()
    }

    private func addManualItem() {
        let text = newItemName.trimmingCharacters(in: .whitespacesAndNewlines)
        let amount = newItemAmount.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        HapticManager.shared.impact(style: .light)
        ShoppingItem.insertDeduplicated(
            items: [(name: text, amount: amount)],
            in: context
        )
        saveAndReloadWidgets()
        newItemName = ""
        newItemAmount = ""
    }

    private func toggleCheck(for item: ShoppingItem) {
        HapticManager.shared.impact(style: .light)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            item.isChecked.toggle()
        }
        saveAndReloadWidgets()
    }

    private func deleteItem(_ item: ShoppingItem) {
        HapticManager.shared.impact(style: .medium)
        withAnimation {
            context.delete(item)
            saveAndReloadWidgets()
        }
    }

    private func clearCompleted() {
        HapticManager.shared.impact(style: .medium)
        withAnimation {
            for item in completedItems {
                context.delete(item)
            }
            saveAndReloadWidgets()
        }
    }
}

struct ShoppingRowView: View {
    @Bindable var item: ShoppingItem
    var onToggle: () -> Void
    var onDelete: (() -> Void)? = nil

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 14) {
                Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(item.isChecked ? EditorialPalette.forest : Color.secondary.opacity(0.45))

                VStack(alignment: .leading, spacing: 3) {
                    Text(item.name)
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundStyle(item.isChecked ? .secondary : .primary)
                        .strikethrough(item.isChecked)

                    HStack(spacing: 8) {
                        if !item.amount.isEmpty {
                            Text(item.amount)
                                .font(.caption.bold())
                                .foregroundStyle(EditorialPalette.forest)
                        }

                        if let recipeName = item.addedFromRecipe {
                            Text("from \(recipeName)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            if let onDelete {
                Button(role: .destructive, action: onDelete) {
                    Label("Delete", systemImage: "trash")
                }
            }
        }
    }
}
