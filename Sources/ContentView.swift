import SwiftUI
import UIKit

struct SplitPerson: Identifiable {
    let id = UUID()
    var name: String
    var extraAmount: Double
}

struct ContentView: View {
    @ObservedObject var store: StoreManager
    @State private var billText: String = "84.50"
    @State private var tipPercent: Double = 15
    @State private var people: [SplitPerson] = [
        SplitPerson(name: "You", extraAmount: 0),
        SplitPerson(name: "Alex", extraAmount: 0),
    ]
    @State private var newPersonName: String = ""
    @State private var copiedFeedback = false
    @State private var showPaywall = false

    private var baseBill: Double {
        Double(billText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var totalWithTip: Double {
        baseBill * (1.0 + tipPercent / 100.0)
    }

    private var perPersonBase: Double {
        guard !people.isEmpty else { return 0 }
        let extras = people.reduce(0) { $0 + $1.extraAmount }
        return max(0, (totalWithTip - extras) / Double(people.count))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Bill & Tip") {
                    HStack {
                        Text("$")
                            .font(.title2.bold())
                            .foregroundStyle(.secondary)
                        TextField("0.00", text: $billText)
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .keyboardType(.decimalPad)
                    }

                    VStack(alignment: .leading) {
                        HStack {
                            Text("Tip: \(Int(tipPercent))%")
                            Spacer()
                            Text(String(format: "Total: $%.2f", totalWithTip))
                                .bold()
                                .foregroundStyle(.blue)
                        }
                        Slider(value: $tipPercent, in: 0...30, step: 1)
                    }
                }

                Section("People (\(people.count))") {
                    ForEach($people) { $person in
                        HStack {
                            Text(person.name)
                                .font(.headline)
                            Spacer()
                            Text(String(format: "$%.2f", perPersonBase + person.extraAmount))
                                .font(.headline.bold())
                                .foregroundStyle(.blue)
                        }
                    }
                    .onDelete { offsets in
                        if people.count > 1 {
                            people.remove(atOffsets: offsets)
                        }
                    }

                    HStack {
                        TextField("Add friend name", text: $newPersonName)
                        Button("Add") {
                            if !store.isPro && people.count >= 2 {
                                showPaywall = true
                            } else {
                                let trimmed = newPersonName.trimmingCharacters(in: .whitespaces)
                                people.append(SplitPerson(name: trimmed.isEmpty ? "Friend \(people.count + 1)" : trimmed, extraAmount: 0))
                                newPersonName = ""
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            }
                        }
                    }
                }

                Section {
                    Button {
                        copySummary()
                    } label: {
                        HStack {
                            Spacer()
                            Label(copiedFeedback ? "Copied to Clipboard!" : "Copy Settlement Summary", systemImage: copiedFeedback ? "checkmark.circle.fill" : "doc.on.doc")
                                .font(.headline)
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("SplitSnap")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showPaywall = true
                    } label: {
                        Image(systemName: "crown.fill")
                            .foregroundStyle(.yellow)
                    }
                }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView(store: store)
            }
        }
    }

    private func copySummary() {
        var lines = ["SplitSnap Summary (Total: \(String(format: "$%.2f", totalWithTip)) incl. \(Int(tipPercent))% tip):"]
        for p in people {
            lines.append("• \(p.name): \(String(format: "$%.2f", perPersonBase + p.extraAmount))")
        }
        UIPasteboard.general.string = lines.joined(separator: "\n")
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        copiedFeedback = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            copiedFeedback = false
        }
    }
}
