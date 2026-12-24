//
//  RecordingsListView.swift
//  whisperFree
//

import SwiftUI

/// Lists all recordings grouped by day, newest at the top (newest day first,
/// newest recording first within each day).
///
/// Built on `ScrollView` + `LazyVStack` rather than `List`, because `List`
/// currently crashes inside SwiftUI on this macOS build.
struct RecordingsListView: View {
    let recordings: [AudioRecorder.Recording]

    private static let topID = "recordings-top"

    private struct DaySection {
        let day: Date
        let recordings: [AudioRecorder.Recording]
    }

    /// Groups by calendar day; days and the recordings within them are both
    /// ordered newest first.
    private var sections: [DaySection] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: recordings) { calendar.startOfDay(for: $0.date) }
        return grouped.keys.sorted(by: >).map { day in
            DaySection(day: day, recordings: (grouped[day] ?? []).sorted { $0.date > $1.date })
        }
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: .sectionHeaders) {
                    // Invisible marker at the very top to scroll back to.
                    Color.clear
                        .frame(height: 0)
                        .id(Self.topID)

                    ForEach(sections, id: \.day) { section in
                        Section {
                            ForEach(section.recordings) { recording in
                                RecordingRow(recording: recording)
                                    .id(recording.id)
                                Divider()
                                    .padding(.leading, 40)
                            }
                        } header: {
                            SectionHeader(day: section.day, count: section.recordings.count)
                        }
                    }
                }
            }
            // Newest recordings are at the top: jump back up when a new one
            // is added so it's always visible.
            .onChange(of: recordings.first?.id) {
                withAnimation { proxy.scrollTo(Self.topID, anchor: .top) }
            }
        }
    }
}

private struct SectionHeader: View {
    let day: Date
    let count: Int

    var body: some View {
        HStack {
            Text(day, format: .dateTime.weekday(.wide).day().month(.wide).year())
                .font(.subheadline.bold())
            Spacer()
            Text("^[\(count) recording](inflect: true)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background(.bar)
    }
}

private struct RecordingRow: View {
    let recording: AudioRecorder.Recording

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "waveform")
                .foregroundStyle(.tint)
                .frame(width: 16)
            Text(recording.date, format: .dateTime.hour().minute().second())
            Spacer()
            Text(Duration.seconds(recording.duration), format: .time(pattern: .minuteSecond))
                .monospacedDigit()
                .foregroundStyle(.secondary)
            Button("Show in Finder", systemImage: "folder") {
                showInFinder()
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .help("Show in Finder")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .contextMenu {
            Button("Show in Finder") { showInFinder() }
        }
    }

    private func showInFinder() {
        NSWorkspace.shared.activateFileViewerSelecting([recording.url])
    }
}

#Preview {
    let now = Date.now
    RecordingsListView(recordings: [
        .init(url: URL(filePath: "/tmp/a.wav"), date: now.addingTimeInterval(-86_400 - 600), duration: 4.2),
        .init(url: URL(filePath: "/tmp/b.wav"), date: now.addingTimeInterval(-86_400), duration: 12),
        .init(url: URL(filePath: "/tmp/c.wav"), date: now.addingTimeInterval(-60), duration: 2.5),
        .init(url: URL(filePath: "/tmp/d.wav"), date: now, duration: 65),
    ])
    .frame(width: 420, height: 360)
}
