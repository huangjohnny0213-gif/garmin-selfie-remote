import SwiftUI

struct ContentView: View {
    @ObservedObject var link: GarminLink

    private static let bottomID = "log-bottom"

    var body: some View {
        VStack(spacing: 12) {
            Button("選擇手錶") {
                link.selectDevices()
            }
            .buttonStyle(.borderedProminent)
            .padding(.top)

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(Array(link.logLines.enumerated()), id: \.offset) { _, line in
                            Text(line)
                                .font(.system(.footnote, design: .monospaced))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .textSelection(.enabled)
                        }
                        Color.clear
                            .frame(height: 1)
                            .id(Self.bottomID)
                    }
                    .padding(.horizontal)
                }
                // One-parameter form: the two-parameter onChange needs iOS 17.
                .onChange(of: link.logLines) { _ in
                    withAnimation {
                        proxy.scrollTo(Self.bottomID, anchor: .bottom)
                    }
                }
                .onAppear {
                    proxy.scrollTo(Self.bottomID, anchor: .bottom)
                }
            }
        }
    }
}
