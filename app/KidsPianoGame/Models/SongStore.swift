import Foundation
import Observation

/// 曲の保存場所。アプリの書類フォルダに JSON で保存する
@Observable @MainActor
final class SongStore {
    var songs: [Song] = []

    private let url: URL = FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("songs.json")

    init() {
        load()
    }

    func load() {
        if let data = try? Data(contentsOf: url),
           let saved = try? JSONDecoder().decode([Song].self, from: data),
           !saved.isEmpty {
            songs = saved
        } else {
            songs = SampleSongs.all
            save()
        }
    }

    func save() {
        guard let data = try? JSONEncoder().encode(songs) else { return }
        try? data.write(to: url, options: .atomic)
    }

    func add(_ song: Song) {
        songs.append(song)
        save()
    }

    func delete(_ song: Song) {
        songs.removeAll { $0.id == song.id }
        save()
    }
}
