import SwiftUI
import Observation

/// アプリ全体で使う音まわりの道具
@Observable @MainActor
final class AppServices {
    let audio: AudioEngine
    let voice: FairyVoice

    init(audio: AudioEngine, voice: FairyVoice) {
        self.audio = audio
        self.voice = voice
    }
}

/// 画面の行き先
enum Route: Equatable {
    case menu
    case songs
    case practice(Song)
    case closet
    case record
}

@main
struct KidsPianoGameApp: App {
    @State private var services: AppServices
    @State private var hub: InputHub
    @State private var store = SongStore()

    init() {
        let audio = AudioEngine()
        _services = State(initialValue: AppServices(audio: audio, voice: FairyVoice()))
        _hub = State(initialValue: InputHub(audio: audio))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(services)
                .environment(hub)
                .environment(store)
                .statusBarHidden()
                .persistentSystemOverlays(.hidden)
        }
    }
}

struct RootView: View {
    @State private var route: Route = .menu

    var body: some View {
        ZStack {
            switch route {
            case .menu:
                MenuView(route: $route)
            case .songs:
                SongPickerView(route: $route)
            case .practice(let song):
                PracticeView(song: song, route: $route)
            case .closet:
                ClosetView(route: $route)
            case .record:
                RecordView(route: $route)
            }
        }
        .transition(.opacity)
        .animation(.easeInOut(duration: 0.3), value: route)
    }
}
