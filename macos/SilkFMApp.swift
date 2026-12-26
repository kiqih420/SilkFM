import SwiftUI
import AVFoundation
import CoreImage.CIFilterBuiltins
import AppKit
import MediaPlayer

// MARK: - Models

struct ApiResponse<T: Decodable>: Decodable {
    let ok: Bool
    let data: T?
    let error: String?
}

struct UserProfile: Decodable, Equatable {
    let isLoggedIn: Bool
    let userId: Int64
    let nickname: String
    let avatarUrl: String
    let isVip: Bool

    static let empty = UserProfile(isLoggedIn: false, userId: 0, nickname: "", avatarUrl: "", isVip: false)

    func sizedAvatar(_ size: Int = 100) -> URL? {
        guard !avatarUrl.isEmpty else { return nil }
        return URL(string: "\(avatarUrl)?param=\(size)y\(size)")
    }
}

struct TrackItem: Decodable, Identifiable, Equatable {
    let id: Int64
    let name: String
    let artists: String
    let album: String
    let coverUrl: String
    let durationMs: Int64

    func sizedCover(_ size: Int = 200) -> URL? {
        guard !coverUrl.isEmpty else { return nil }
        return URL(string: "\(coverUrl)?param=\(size)y\(size)")
    }
}

struct PlaylistItem: Decodable, Identifiable, Equatable {
    let id: Int64
    let name: String
    let coverUrl: String
    let trackCount: Int64
    let creatorName: String
    let isSubscribed: Bool

    func sizedCover(_ size: Int = 260) -> URL? {
        guard !coverUrl.isEmpty else { return nil }
        return URL(string: "\(coverUrl)?param=\(size)y\(size)")
    }
}

struct LyricLine: Decodable, Identifiable, Equatable {
    var id: Int64 { timeMs }
    let timeMs: Int64
    let text: String
    let trans: String
}

struct QrSession: Decodable {
    let unikey: String
    let qrUrl: String
}

struct QrStatus: Decodable {
    let code: Int64
    let user: UserProfile?
}

struct SongUrlData: Decodable {
    let url: String
}

// MARK: - Themes (SilkFM 4 Signature Palettes)

enum AppTheme: String, CaseIterable, Identifiable {
    case redWhite = "雅致红白"
    case warmPaper = "暖纸素白"
    case graphite = "石墨深灰"
    case pureBlack = "纯粹极黑"

    var id: String { rawValue }

    var isDark: Bool {
        self == .graphite || self == .pureBlack
    }

    var colorScheme: ColorScheme {
        isDark ? .dark : .light
    }

    var accent: Color {
        switch self {
        case .redWhite, .graphite, .pureBlack:
            return Color(red: 1.0, green: 0.216, blue: 0.373) // #FF375F
        case .warmPaper:
            return Color(red: 0.88, green: 0.27, blue: 0.34)
        }
    }

    var swatchColor: Color {
        switch self {
        case .redWhite: return Color(red: 0.96, green: 0.95, blue: 0.96)
        case .warmPaper: return Color(red: 0.94, green: 0.90, blue: 0.84)
        case .graphite: return Color(red: 0.16, green: 0.17, blue: 0.20)
        case .pureBlack: return Color(red: 0.06, green: 0.06, blue: 0.07)
        }
    }

    var bgTop: Color {
        switch self {
        case .redWhite: return Color(red: 0.955, green: 0.946, blue: 0.952)
        case .warmPaper: return Color(red: 0.953, green: 0.933, blue: 0.898)
        case .graphite: return Color(red: 0.125, green: 0.133, blue: 0.155)
        case .pureBlack: return Color(red: 0.055, green: 0.055, blue: 0.065)
        }
    }

    var bgBottom: Color {
        switch self {
        case .redWhite: return Color(red: 0.918, green: 0.922, blue: 0.935)
        case .warmPaper: return Color(red: 0.922, green: 0.898, blue: 0.858)
        case .graphite: return Color(red: 0.095, green: 0.10, blue: 0.118)
        case .pureBlack: return Color(red: 0.035, green: 0.035, blue: 0.042)
        }
    }

    var cardBg: Color {
        switch self {
        case .redWhite: return Color.white.opacity(0.90)
        case .warmPaper: return Color(red: 0.992, green: 0.982, blue: 0.962).opacity(0.92)
        case .graphite: return Color(red: 0.175, green: 0.182, blue: 0.21).opacity(0.88)
        case .pureBlack: return Color(red: 0.11, green: 0.11, blue: 0.125).opacity(0.92)
        }
    }

    var cardBorder: Color {
        isDark ? Color.white.opacity(0.09) : Color.white.opacity(0.95)
    }

    var subtleFill: Color {
        isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.055)
    }

    var hoverFill: Color {
        isDark ? Color.white.opacity(0.14) : Color.black.opacity(0.08)
    }

    var hoverBorder: Color {
        isDark ? Color.white.opacity(0.18) : Color.black.opacity(0.09)
    }

    var textPrimary: Color {
        switch self {
        case .redWhite: return Color(red: 0.11, green: 0.11, blue: 0.13)
        case .warmPaper: return Color(red: 0.17, green: 0.15, blue: 0.13)
        case .graphite, .pureBlack: return Color(red: 0.95, green: 0.95, blue: 0.97)
        }
    }

    var textSecondary: Color {
        switch self {
        case .redWhite: return Color(red: 0.42, green: 0.43, blue: 0.47)
        case .warmPaper: return Color(red: 0.46, green: 0.43, blue: 0.39)
        case .graphite, .pureBlack: return Color(red: 0.62, green: 0.63, blue: 0.68)
        }
    }

    var textMuted: Color {
        switch self {
        case .redWhite: return Color(red: 0.56, green: 0.57, blue: 0.61)
        case .warmPaper: return Color(red: 0.58, green: 0.55, blue: 0.50)
        case .graphite, .pureBlack: return Color(red: 0.48, green: 0.49, blue: 0.54)
        }
    }

    var pillTint: Color {
        switch self {
        case .redWhite: return Color.white.opacity(0.78)
        case .warmPaper: return Color(red: 0.99, green: 0.975, blue: 0.95).opacity(0.82)
        case .graphite: return Color(red: 0.18, green: 0.19, blue: 0.22).opacity(0.82)
        case .pureBlack: return Color(red: 0.12, green: 0.12, blue: 0.14).opacity(0.86)
        }
    }
}

// MARK: - Rust Bridge

struct CoreError: Error, CustomStringConvertible {
    let message: String
    var description: String { message }
}

enum RustCore {
    private static func call<T: Decodable>(_ ptr: UnsafeMutablePointer<CChar>?) -> Result<T, CoreError> {
        guard let ptr = ptr else { return .failure(CoreError(message: "空响应")) }
        defer { pt_free_string(ptr) }
        let str = String(cString: ptr)
        guard let data = str.data(using: .utf8) else { return .failure(CoreError(message: "编码错误")) }
        do {
            let decoded = try JSONDecoder().decode(ApiResponse<T>.self, from: data)
            if decoded.ok, let val = decoded.data {
                return .success(val)
            }
            return .failure(CoreError(message: decoded.error ?? "请求失败"))
        } catch {
            return .failure(CoreError(message: "解析失败: \(error.localizedDescription)"))
        }
    }

    static func refreshProfile() -> Result<UserProfile, CoreError> { call(pt_refresh_profile()) }
    static func createQr() -> Result<QrSession, CoreError> { call(pt_create_qr()) }
    static func checkQr(_ key: String) -> Result<QrStatus, CoreError> { key.withCString { call(pt_check_qr($0)) } }
    static func loginCookie(_ raw: String) -> Result<UserProfile, CoreError> { raw.withCString { call(pt_login_cookie($0)) } }
    static func logout() { let p = pt_logout(); pt_free_string(p) }
    static func personalFm() -> Result<[TrackItem], CoreError> { call(pt_personal_fm()) }
    static func search(_ kw: String) -> Result<[TrackItem], CoreError> { kw.withCString { call(pt_search($0)) } }
    static func songUrl(_ id: Int64) -> Result<SongUrlData, CoreError> { call(pt_song_url(id)) }
    static func lyrics(_ id: Int64) -> Result<[LyricLine], CoreError> { call(pt_lyrics(id)) }
    static func likedIds(_ uid: Int64) -> Result<[Int64], CoreError> { call(pt_liked_ids(uid)) }
    static func likedTracks(_ uid: Int64) -> Result<[TrackItem], CoreError> { call(pt_liked_tracks(uid)) }
    static func userPlaylists(_ uid: Int64) -> Result<[PlaylistItem], CoreError> { call(pt_user_playlists(uid)) }
    static func playlistTracks(_ pid: Int64) -> Result<[TrackItem], CoreError> { call(pt_playlist_tracks(pid)) }
    static func toggleLike(_ id: Int64, like: Bool) -> Result<Bool, CoreError> { call(pt_toggle_like(id, like)) }
}

// MARK: - Store

enum AppTab: String, CaseIterable, Identifiable {
    case fm = "漫游"
    case liked = "喜欢"
    case search = "搜索"

    var id: String { rawValue }
    var icon: String {
        switch self {
        case .fm: return "infinity"
        case .liked: return "heart.fill"
        case .search: return "magnifyingglass"
        }
    }
}

@MainActor
final class PlayerStore: ObservableObject {
    @Published var tab: AppTab = .fm
    @Published var theme: AppTheme = {
        if let saved = UserDefaults.standard.string(forKey: "silkfm_theme"),
           let t = AppTheme(rawValue: saved) {
            return t
        }
        return .redWhite
    }() {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: "silkfm_theme") }
    }

    @Published var showLyricsOverlay = false
    @Published var coverFocus = false
    @Published var user: UserProfile = .empty
    @Published var likedIds: Set<Int64> = []
    @Published var likedTracks: [TrackItem] = []
    @Published var likedLoading = false
    @Published var userPlaylists: [PlaylistItem] = []
    @Published var selectedPlaylist: PlaylistItem?
    @Published var selectedPlaylistTracks: [TrackItem] = []
    @Published var selectedPlaylistLoading = false

    @Published var fmTracks: [TrackItem] = []
    @Published var fmLoading = false

    @Published var searchQuery = ""
    @Published var searchResults: [TrackItem] = []
    @Published var searchLoading = false

    @Published var queue: [TrackItem] = []
    @Published var isFmQueue = false
    @Published var currentTrack: TrackItem?
    @Published var lyrics: [LyricLine] = []
    @Published var showTrans = true

    @Published var isPlaying = false
    @Published var currentTime: Double = 0
    @Published var duration: Double = 1
    @Published var volume: Double = 0.78 {
        didSet { player?.volume = Float(volume) }
    }

    @Published var toast: String?
    @Published var showLogin = false

    private var player: AVPlayer?
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var isScrubbing = false

    init() {
        setupRemoteCommands()
        bootstrap()
    }

    private func setupRemoteCommands() {
        let rc = MPRemoteCommandCenter.shared()
        rc.playCommand.isEnabled = true
        rc.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                if let self = self, !self.isPlaying { self.togglePlay() }
            }
            return .success
        }
        rc.pauseCommand.isEnabled = true
        rc.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                if let self = self, self.isPlaying { self.togglePlay() }
            }
            return .success
        }
        rc.togglePlayPauseCommand.isEnabled = true
        rc.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.togglePlay() }
            return .success
        }
        rc.nextTrackCommand.isEnabled = true
        rc.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.playOffset(1) }
            return .success
        }
        rc.previousTrackCommand.isEnabled = true
        rc.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.playOffset(-1) }
            return .success
        }
    }

    private func updateNowPlaying() {
        guard let track = currentTrack else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: track.name,
            MPMediaItemPropertyArtist: track.artists,
            MPMediaItemPropertyAlbumTitle: track.album,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
        ]
    }

    func bootstrap() {
        fmLoading = true
        DispatchQueue.global(qos: .userInitiated).async {
            if case .success(let profile) = RustCore.refreshProfile() {
                Task { @MainActor in self.user = profile }
                if profile.isLoggedIn {
                    if case .success(let ids) = RustCore.likedIds(profile.userId) {
                        Task { @MainActor in self.likedIds = Set(ids) }
                    }
                    if case .success(let tracks) = RustCore.likedTracks(profile.userId) {
                        Task { @MainActor in self.likedTracks = tracks }
                    }
                    if case .success(let pls) = RustCore.userPlaylists(profile.userId) {
                        Task { @MainActor in self.userPlaylists = pls }
                    }
                }
            }
            let fmRes = RustCore.personalFm()
            Task { @MainActor in
                self.fmLoading = false
                if case .success(let fm) = fmRes {
                    self.fmTracks = fm
                }
            }
        }
    }

    func showToastMessage(_ msg: String) {
        toast = msg
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { [weak self] in
            if self?.toast == msg { self?.toast = nil }
        }
    }

    func refreshFm() {
        fmLoading = true
        DispatchQueue.global(qos: .userInitiated).async {
            let res = RustCore.personalFm()
            Task { @MainActor in
                self.fmLoading = false
                switch res {
                case .success(let list):
                    self.fmTracks = list
                case .failure(let err):
                    self.showToastMessage(err.description)
                }
            }
        }
    }

    func refreshLikedTracks() {
        guard user.isLoggedIn else { return }
        likedLoading = true
        let uid = user.userId
        DispatchQueue.global(qos: .userInitiated).async {
            let res = RustCore.likedTracks(uid)
            let plRes = RustCore.userPlaylists(uid)
            Task { @MainActor in
                self.likedLoading = false
                if case .success(let pls) = plRes {
                    self.userPlaylists = pls
                }
                switch res {
                case .success(let list):
                    self.likedTracks = list
                case .failure(let err):
                    self.showToastMessage(err.description)
                }
            }
        }
    }

    func openPlaylist(_ pl: PlaylistItem) {
        selectedPlaylist = pl
        selectedPlaylistTracks = []
        selectedPlaylistLoading = true
        let pid = pl.id
        DispatchQueue.global(qos: .userInitiated).async {
            let res = RustCore.playlistTracks(pid)
            Task { @MainActor in
                guard self.selectedPlaylist?.id == pid else { return }
                self.selectedPlaylistLoading = false
                switch res {
                case .success(let list):
                    self.selectedPlaylistTracks = list
                case .failure(let err):
                    self.showToastMessage(err.description)
                }
            }
        }
    }

    func doSearch() {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        tab = .search
        showLyricsOverlay = false
        coverFocus = false
        searchLoading = true
        DispatchQueue.global(qos: .userInitiated).async {
            let res = RustCore.search(q)
            Task { @MainActor in
                self.searchLoading = false
                switch res {
                case .success(let list):
                    self.searchResults = list
                case .failure(let err):
                    self.showToastMessage(err.description)
                }
            }
        }
    }

    func playTrack(_ track: TrackItem, in nextQueue: [TrackItem]? = nil, fromFm: Bool? = nil) {
        if let q = nextQueue { queue = q }
        if let fm = fromFm { isFmQueue = fm }
        player?.pause()
        isPlaying = false
        currentTrack = track
        currentTime = 0
        duration = max(Double(track.durationMs) / 1000.0, 1.0)
        lyrics = []

        DispatchQueue.global(qos: .userInitiated).async {
            let urlRes = RustCore.songUrl(track.id)
            let lrcRes = RustCore.lyrics(track.id)
            Task { @MainActor in
                guard self.currentTrack?.id == track.id else { return }
                if case .success(let lines) = lrcRes {
                    self.lyrics = lines
                }
                switch urlRes {
                case .success(let data):
                    if let url = URL(string: data.url) {
                        self.startStream(url: url)
                    } else {
                        self.showToastMessage("音频地址无效")
                    }
                case .failure(let err):
                    self.player?.pause()
                    self.isPlaying = false
                    self.updateNowPlaying()
                    self.showToastMessage(err.description)
                }
            }
        }
    }

    private func startStream(url: URL) {
        if let obs = timeObserver, let p = player { p.removeTimeObserver(obs) }
        if let end = endObserver { NotificationCenter.default.removeObserver(end) }

        let item = AVPlayerItem(url: url)
        let p = AVPlayer(playerItem: item)
        p.volume = Float(volume)
        player = p

        timeObserver = p.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.25, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            let sec = time.seconds
            let dur = item.duration.seconds
            Task { @MainActor in
                guard let self = self, !self.isScrubbing else { return }
                self.currentTime = sec
                if dur.isFinite && dur > 0 {
                    self.duration = dur
                }
            }
        }

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.playOffset(1) }
        }

        p.play()
        isPlaying = true
        updateNowPlaying()
    }

    func togglePlay() {
        guard let p = player, currentTrack != nil else {
            if let first = fmTracks.first { playTrack(first, in: fmTracks, fromFm: true) }
            return
        }
        if isPlaying {
            p.pause()
            isPlaying = false
        } else {
            p.play()
            isPlaying = true
        }
        updateNowPlaying()
    }

    func beginScrub() { isScrubbing = true }
    func endScrub(_ sec: Double) {
        currentTime = sec
        player?.seek(to: CMTime(seconds: sec, preferredTimescale: 600))
        isScrubbing = false
        updateNowPlaying()
    }

    func seek(to sec: Double) {
        currentTime = sec
        player?.seek(to: CMTime(seconds: sec, preferredTimescale: 600))
        updateNowPlaying()
    }

    func playOffset(_ delta: Int) {
        guard let cur = currentTrack, !queue.isEmpty else {
            if let first = fmTracks.first { playTrack(first, in: fmTracks, fromFm: true) }
            return
        }
        let idx = queue.firstIndex(where: { $0.id == cur.id }) ?? 0
        let rawNext = idx + delta
        if delta > 0 && rawNext >= queue.count && isFmQueue {
            fmLoading = true
            DispatchQueue.global(qos: .userInitiated).async {
                let res = RustCore.personalFm()
                Task { @MainActor in
                    self.fmLoading = false
                    switch res {
                    case .success(let list) where !list.isEmpty:
                        self.fmTracks = list
                        self.playTrack(list[0], in: list, fromFm: true)
                    case .success:
                        self.showToastMessage("暂无更多漫游曲目")
                    case .failure(let err):
                        self.showToastMessage(err.description)
                    }
                }
            }
            return
        }
        let next = (rawNext + queue.count) % queue.count
        playTrack(queue[next])
    }

    func toggleLike(_ id: Int64) {
        guard user.isLoggedIn else {
            showLogin = true
            return
        }
        let next = !likedIds.contains(id)
        if next { likedIds.insert(id) } else { likedIds.remove(id) }
        DispatchQueue.global(qos: .utility).async {
            _ = RustCore.toggleLike(id, like: next)
        }
    }

    func onLoginSuccess(_ profile: UserProfile) {
        user = profile
        showLogin = false
        showToastMessage("欢迎回来，\(profile.nickname)")
        DispatchQueue.global(qos: .userInitiated).async {
            if case .success(let ids) = RustCore.likedIds(profile.userId) {
                Task { @MainActor in self.likedIds = Set(ids) }
            }
            if case .success(let tracks) = RustCore.likedTracks(profile.userId) {
                Task { @MainActor in self.likedTracks = tracks }
            }
            if case .success(let pls) = RustCore.userPlaylists(profile.userId) {
                Task { @MainActor in self.userPlaylists = pls }
            }
            if case .success(let fm) = RustCore.personalFm() {
                Task { @MainActor in self.fmTracks = fm }
            }
        }
    }

    func logout() {
        RustCore.logout()
        user = .empty
        likedIds.removeAll()
        likedTracks.removeAll()
        userPlaylists.removeAll()
        selectedPlaylist = nil
        selectedPlaylistTracks.removeAll()
        showLogin = false
        showToastMessage("已退出登录")
    }
}

func formatTime(_ sec: Double) -> String {
    guard sec.isFinite && sec > 0 else { return "00:00" }
    let s = Int(sec)
    return String(format: "%02d:%02d", s / 60, s % 60)
}

func greetingText() -> String {
    let h = Calendar.current.component(.hour, from: Date())
    if h < 6 { return "夜深了" }
    if h < 11 { return "早上好" }
    if h < 13 { return "中午好" }
    if h < 18 { return "下午好" }
    return "晚上好"
}

func dateCaptionText() -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "zh_CN")
    f.dateFormat = "M月d日 EEEE"
    return f.string(from: Date())
}

// MARK: - SlimSlider

struct SlimSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    var fillColor: Color
    var trackColor: Color
    var knobColor: Color
    var onEditingChanged: (Bool) -> Void = { _ in }

    @State private var isHovering = false
    @State private var isDragging = false

    private var ratio: Double {
        let span = max(range.upperBound - range.lowerBound, 0.0001)
        return min(max((value - range.lowerBound) / span, 0), 1)
    }

    var body: some View {
        GeometryReader { geo in
            let w = max(geo.size.width, 1)
            let active = isHovering || isDragging
            let h: CGFloat = active ? 5.0 : 3.5

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(trackColor)
                    .frame(height: h)

                Capsule()
                    .fill(fillColor)
                    .frame(width: max(0, w * ratio), height: h)

                if active {
                    Circle()
                        .fill(knobColor)
                        .frame(width: 11, height: 11)
                        .shadow(color: .black.opacity(0.22), radius: 3, y: 1)
                        .offset(x: max(0, min(w - 11, w * ratio - 5.5)))
                }
            }
            .frame(height: 16)
            .contentShape(Rectangle())
            .onHover { isHovering = $0 }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { g in
                        if !isDragging {
                            isDragging = true
                            onEditingChanged(true)
                        }
                        let pct = min(max(Double(g.location.x / w), 0), 1)
                        value = range.lowerBound + pct * (range.upperBound - range.lowerBound)
                    }
                    .onEnded { g in
                        let pct = min(max(Double(g.location.x / w), 0), 1)
                        value = range.lowerBound + pct * (range.upperBound - range.lowerBound)
                        isDragging = false
                        onEditingChanged(false)
                    }
            )
            .animation(.easeOut(duration: 0.14), value: active)
        }
        .frame(height: 16)
    }
}

// MARK: - Main View

struct ContentView: View {
    @ObservedObject var store: PlayerStore
    @Namespace private var tabNS
    @State private var hoveredTab: AppTab?

    private var theme: AppTheme { store.theme }
    private var isImmersive: Bool { store.showLyricsOverlay && store.currentTrack != nil }

    var body: some View {
        ZStack {
            // Background
            if isImmersive, let track = store.currentTrack {
                AmbientBackground(url: track.sizedCover(160), dark: true)
            } else {
                ZStack {
                    LinearGradient(
                        colors: [theme.bgTop, theme.bgBottom],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    if let url = store.currentTrack?.sizedCover(120) {
                        AmbientBackground(url: url, dark: theme.isDark)
                            .opacity(theme.isDark ? 0.22 : 0.14)
                    }
                }
                .ignoresSafeArea()
            }

            VStack(spacing: 0) {
                topBar
                    .padding(.top, 10)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)

                Group {
                    if isImmersive, let track = store.currentTrack {
                        if store.coverFocus {
                            CoverFocusView(track: track, store: store)
                        } else {
                            lyricsView(track: track)
                        }
                    } else {
                        switch store.tab {
                        case .fm: fmView
                        case .liked: likedView
                        case .search: searchView
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !isImmersive {
                    playerBar
                        .padding(.horizontal, 28)
                        .padding(.bottom, 16)
                        .padding(.top, 8)
                }
            }

            if let msg = store.toast {
                VStack {
                    Text(msg)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.black.opacity(0.82)))
                        .padding(.top, 46)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .animation(.spring(response: 0.28), value: store.toast)
            }
        }
        .frame(minWidth: 820, minHeight: 580)
        .preferredColorScheme(isImmersive ? .dark : theme.colorScheme)
        .focusEffectDisabled()
        .touchBar {
            TouchBarContent(store: store)
        }
        .sheet(isPresented: $store.showLogin) {
            LoginSheet(store: store)
                .preferredColorScheme(theme.colorScheme)
        }
    }

    // MARK: Top Bar
    private var topBar: some View {
        HStack(spacing: 12) {
            Spacer().frame(width: 68) // macOS traffic lights

            if isImmersive {
                Button {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        if store.coverFocus {
                            store.coverFocus = false
                        } else {
                            store.showLyricsOverlay = false
                        }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text(store.coverFocus ? "返回歌词" : "收起歌词")
                            .font(.system(size: 12.5, weight: .medium))
                    }
                    .foregroundStyle(.white.opacity(0.88))
                    .padding(.horizontal, 12)
                    .frame(height: 28)
                    .background(Capsule().fill(Color.white.opacity(0.14)))
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .help(store.coverFocus ? "返回双语歌词视图" : "收起歌词页，返回主界面")

                if !store.coverFocus {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { store.showTrans.toggle() }
                    } label: {
                        Text(store.showTrans ? "译文 · 开" : "译文 · 关")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(.white.opacity(store.showTrans ? 0.94 : 0.56))
                            .padding(.horizontal, 12)
                            .frame(height: 28)
                            .background(Capsule().fill(Color.white.opacity(store.showTrans ? 0.2 : 0.08)))
                    }
                    .buttonStyle(.plain)
                    .focusEffectDisabled()
                    .help("切换歌词译文显示")
                }
            } else {
                HStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(LinearGradient(colors: [Color(red: 1.0, green: 0.34, blue: 0.44), theme.accent], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 26, height: 26)
                        .overlay(Image(systemName: "music.note").font(.system(size: 13, weight: .bold)).foregroundStyle(.white))
                        .shadow(color: theme.accent.opacity(0.28), radius: 6, y: 3)
                    Text("SilkFM")
                        .font(.system(size: 15.5, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                }
            }

            Spacer()

            if !isImmersive {
                // Segmented capsule with smooth matchedGeometryEffect slide + contrasting hover
                HStack(spacing: 3) {
                    ForEach(AppTab.allCases) { item in
                        let active = store.tab == item
                        let hovered = hoveredTab == item && !active
                        Button {
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                                store.tab = item
                            }
                            if item == .liked && store.user.isLoggedIn && (store.likedTracks.isEmpty || store.userPlaylists.isEmpty) {
                                store.refreshLikedTracks()
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: item.icon)
                                    .font(.system(size: 11, weight: .semibold))
                                Text(item.rawValue)
                                    .font(.system(size: 12.5, weight: .semibold))
                            }
                            .foregroundStyle(
                                active
                                    ? theme.accent
                                    : (hovered ? theme.textPrimary : theme.textSecondary)
                            )
                            .padding(.horizontal, 15)
                            .frame(height: 28)
                            .background {
                                if active {
                                    Capsule()
                                        .fill(theme.cardBg)
                                        .overlay(Capsule().strokeBorder(theme.cardBorder, lineWidth: 1))
                                        .shadow(color: .black.opacity(theme.isDark ? 0.32 : 0.08), radius: 5, y: 1.5)
                                        .matchedGeometryEffect(id: "activeTabPill", in: tabNS)
                                } else if hovered {
                                    Capsule()
                                        .fill(theme.hoverFill)
                                        .overlay(Capsule().strokeBorder(theme.hoverBorder, lineWidth: 0.8))
                                }
                            }
                            .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .focusEffectDisabled()
                        .onHover { inside in
                            withAnimation(.easeOut(duration: 0.14)) {
                                hoveredTab = inside ? item : (hoveredTab == item ? nil : hoveredTab)
                            }
                        }
                        .help(item == .fm ? "切换到私人漫游" : (item == .liked ? "切换到我喜欢的音乐与歌单" : "搜索网易云音乐"))
                    }
                }
                .padding(3)
                .background(Capsule().fill(theme.subtleFill))

                Spacer()

                // Theme Switcher Menu (4 SilkFM palettes)
                Menu {
                    ForEach(AppTheme.allCases) { t in
                        Button {
                            withAnimation(.easeInOut(duration: 0.22)) {
                                store.theme = t
                            }
                        } label: {
                            HStack {
                                Text(t.rawValue)
                                if store.theme == t {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(theme.swatchColor)
                            .frame(width: 12, height: 12)
                            .overlay(Circle().stroke(theme.textSecondary.opacity(0.45), lineWidth: 1))
                        Image(systemName: "paintpalette")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(theme.textPrimary)
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 30)
                    .background(
                        Capsule()
                            .fill(theme.cardBg)
                            .overlay(Capsule().strokeBorder(theme.cardBorder, lineWidth: 1))
                            .shadow(color: .black.opacity(theme.isDark ? 0.2 : 0.04), radius: 5, y: 2)
                    )
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .focusEffectDisabled()
                .help("切换外观配色（当前：\(theme.rawValue)）")

                // Account pill
                Button { store.showLogin = true } label: {
                    HStack(spacing: 6) {
                        if store.user.isLoggedIn, let avatarURL = store.user.sizedAvatar(80) {
                            AsyncImage(url: avatarURL) { img in
                                img.resizable().aspectRatio(contentMode: .fill)
                            } placeholder: {
                                Circle().fill(theme.subtleFill)
                            }
                            .frame(width: 22, height: 22)
                            .clipShape(Circle())
                            .overlay(Circle().strokeBorder(theme.cardBorder, lineWidth: 0.8))
                        } else {
                            Image(systemName: "person.crop.circle.fill")
                                .font(.system(size: 16))
                                .foregroundStyle(store.user.isLoggedIn ? theme.accent : theme.textSecondary)
                        }
                        Text(store.user.isLoggedIn ? store.user.nickname : "登录")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(theme.textPrimary)
                            .lineLimit(1)
                        if store.user.isVip {
                            Text("VIP")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(Color(red: 0.96, green: 0.84, blue: 0.64))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(Capsule().fill(Color.black.opacity(0.82)))
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 30)
                    .background(
                        Capsule()
                            .fill(theme.cardBg)
                            .overlay(Capsule().strokeBorder(theme.cardBorder, lineWidth: 1))
                            .shadow(color: .black.opacity(theme.isDark ? 0.2 : 0.04), radius: 5, y: 2)
                    )
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .help(store.user.isLoggedIn ? "管理账号 / 退出登录" : "点击登录网易云音乐")
            }
        }
    }

    // MARK: Rich FM View (Greeting + Hero Card + Cover Strip + Full Track List)
    private var fmView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(dateCaptionText())
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(theme.textSecondary)
                    Text("\(greetingText())，\(store.user.isLoggedIn ? store.user.nickname : "欢迎回来")")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                }
                .padding(.horizontal, 4)

                // SilkFM Hero Card
                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(theme.cardBg)
                        .shadow(color: .black.opacity(theme.isDark ? 0.28 : 0.055), radius: 18, y: 6)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(theme.cardBorder, lineWidth: 1)
                        )

                    Text("FM")
                        .font(.system(size: 112, weight: .black, design: .rounded))
                        .foregroundStyle(theme.textPrimary.opacity(0.04))
                        .offset(x: -16, y: 2)
                        .allowsHitTesting(false)

                    HStack(spacing: 18) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("私人雷达 · 随心漫游")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(theme.accent)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(theme.accent.opacity(0.13)))

                            Text("歌曲漫游")
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .foregroundStyle(theme.textPrimary)

                            Text(
                                store.fmTracks.isEmpty
                                    ? "正在为你挑选网易云好歌..."
                                    : "\(store.fmTracks.prefix(3).map { $0.artists.components(separatedBy: " / ").first ?? "" }.joined(separator: "、")) 等 \(store.fmTracks.count) 首"
                            )
                            .font(.system(size: 12))
                            .foregroundStyle(theme.textSecondary)
                            .lineLimit(1)

                            Spacer().frame(height: 4)

                            HStack(spacing: 8) {
                                Button {
                                    if let first = store.fmTracks.first {
                                        store.playTrack(first, in: store.fmTracks, fromFm: true)
                                    } else {
                                        store.refreshFm()
                                    }
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: "play.fill").font(.system(size: 11))
                                        Text("播放").font(.system(size: 12.5, weight: .semibold))
                                    }
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 16)
                                    .frame(height: 32)
                                    .background(Capsule().fill(theme.accent))
                                    .shadow(color: theme.accent.opacity(0.3), radius: 8, y: 3)
                                }
                                .buttonStyle(.plain)
                                .focusEffectDisabled()

                                Button { store.refreshFm() } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "arrow.clockwise").font(.system(size: 11))
                                        Text(store.fmLoading ? "刷新中" : "换一批").font(.system(size: 12, weight: .medium))
                                    }
                                    .foregroundStyle(theme.textPrimary)
                                    .padding(.horizontal, 12)
                                    .frame(height: 32)
                                    .background(Capsule().fill(theme.subtleFill))
                                }
                                .buttonStyle(.plain)
                                .focusEffectDisabled()
                            }
                        }
                        .frame(width: 225, alignment: .leading)

                        // 3-track preview
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(Array(store.fmTracks.prefix(3).enumerated()), id: \.element.id) { idx, t in
                                Button {
                                    store.playTrack(t, in: store.fmTracks, fromFm: true)
                                } label: {
                                    HStack(spacing: 8) {
                                        Text(String(format: "%02d", idx + 1))
                                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(theme.textSecondary)
                                        Text(t.name)
                                            .font(.system(size: 12.5, weight: .semibold))
                                            .foregroundStyle(theme.textPrimary)
                                            .lineLimit(1)
                                        Text("- \(t.artists)")
                                            .font(.system(size: 12))
                                            .foregroundStyle(theme.textSecondary)
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .buttonStyle(.plain)
                                .focusEffectDisabled()
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        // Overlapping tilted covers
                        ZStack {
                            if let backUrl = store.fmTracks.dropFirst().first?.sizedCover(220) {
                                AsyncImage(url: backUrl) { img in
                                    img.resizable().aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    RoundedRectangle(cornerRadius: 14).fill(theme.subtleFill)
                                }
                                .frame(width: 88, height: 88)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .rotationEffect(.degrees(-8))
                                .offset(x: -28, y: 3)
                                .shadow(color: .black.opacity(0.18), radius: 10, y: 5)
                            }
                            if let frontUrl = (store.fmTracks.first ?? store.currentTrack)?.sizedCover(260) {
                                AsyncImage(url: frontUrl) { img in
                                    img.resizable().aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    RoundedRectangle(cornerRadius: 15).fill(theme.subtleFill)
                                }
                                .frame(width: 104, height: 104)
                                .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                                .shadow(color: .black.opacity(0.22), radius: 14, y: 7)
                            }
                        }
                        .frame(width: 136, height: 112)
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 18)
                }
                .frame(height: 156)

                // Horizontal cover cards row (fills page visually like SilkFM!)
                if store.fmTracks.count >= 4 {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("精选推荐")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.textPrimary)
                            .padding(.horizontal, 4)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(store.fmTracks.prefix(8)) { t in
                                    CoverQuickCard(track: t, theme: theme, isPlaying: store.currentTrack?.id == t.id) {
                                        store.playTrack(t, in: store.fmTracks, fromFm: true)
                                    }
                                }
                            }
                            .padding(.horizontal, 2)
                            .padding(.vertical, 2)
                        }
                    }
                }

                // Full track list
                VStack(alignment: .leading, spacing: 10) {
                    Text("漫游队列")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                        .padding(.horizontal, 4)

                    TrackListCard(
                        tracks: store.fmTracks,
                        emptyText: store.fmLoading ? "正在拉取漫游曲目..." : "点击「换一批」获取歌曲",
                        isFmList: true,
                        scrollable: false,
                        store: store
                    )
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
    }

    // MARK: Liked Songs & User Playlists View
    private var likedView: some View {
        Group {
            if !store.user.isLoggedIn {
                VStack(spacing: 14) {
                    Spacer()
                    Image(systemName: "heart.circle.fill")
                        .font(.system(size: 54))
                        .foregroundStyle(theme.accent)
                    Text("登录网易云查看「我喜欢的音乐」与歌单")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(theme.textPrimary)
                    Text("支持手机扫码登录与 Cookie 登录，本地自动保存会话")
                        .font(.system(size: 12.5))
                        .foregroundStyle(theme.textSecondary)
                    Button { store.showLogin = true } label: {
                        Text("立即登录")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 24)
                            .frame(height: 36)
                            .background(Capsule().fill(theme.accent))
                            .shadow(color: theme.accent.opacity(0.3), radius: 8, y: 3)
                    }
                    .buttonStyle(.plain)
                    .focusEffectDisabled()
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let pl = store.selectedPlaylist {
                // Viewing a specific playlist
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 18) {
                        AsyncImage(url: pl.sizedCover(260)) { img in
                            img.resizable().aspectRatio(contentMode: .fill)
                        } placeholder: {
                            RoundedRectangle(cornerRadius: 16).fill(theme.subtleFill)
                        }
                        .frame(width: 96, height: 96)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: .black.opacity(0.18), radius: 12, y: 5)

                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Button {
                                    withAnimation(.easeInOut(duration: 0.18)) {
                                        store.selectedPlaylist = nil
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "chevron.left").font(.system(size: 11, weight: .semibold))
                                        Text("返回").font(.system(size: 11.5, weight: .medium))
                                    }
                                    .foregroundStyle(theme.textPrimary)
                                    .padding(.horizontal, 10)
                                    .frame(height: 24)
                                    .background(Capsule().fill(theme.subtleFill))
                                }
                                .buttonStyle(.plain)
                                .focusEffectDisabled()
                                .help("返回我喜欢的音乐与歌单")

                                Text(pl.isSubscribed ? "收藏的歌单" : "创建的歌单")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(theme.accent)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2.5)
                                    .background(Capsule().fill(theme.accent.opacity(0.13)))
                            }

                            Text(pl.name)
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundStyle(theme.textPrimary)
                                .lineLimit(1)
                            Text("\(pl.creatorName) · 共 \(store.selectedPlaylistTracks.isEmpty ? pl.trackCount : Int64(store.selectedPlaylistTracks.count)) 首")
                                .font(.system(size: 12))
                                .foregroundStyle(theme.textSecondary)

                            Button {
                                if let first = store.selectedPlaylistTracks.first {
                                    store.playTrack(first, in: store.selectedPlaylistTracks, fromFm: false)
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "play.fill").font(.system(size: 11))
                                    Text("播放全部").font(.system(size: 12.5, weight: .semibold))
                                }
                                .foregroundStyle(.white)
                                .padding(.horizontal, 16)
                                .frame(height: 30)
                                .background(Capsule().fill(theme.accent))
                            }
                            .buttonStyle(.plain)
                            .focusEffectDisabled()
                        }
                        Spacer()
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(theme.cardBg)
                            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(theme.cardBorder, lineWidth: 1))
                            .shadow(color: .black.opacity(theme.isDark ? 0.25 : 0.045), radius: 14, y: 4)
                    )
                    .padding(.horizontal, 20)

                    TrackListCard(
                        tracks: store.selectedPlaylistTracks,
                        emptyText: store.selectedPlaylistLoading ? "正在加载歌单曲目..." : "歌单为空",
                        isFmList: false,
                        scrollable: true,
                        store: store
                    )
                    .padding(.horizontal, 20)
                }
            } else {
                // Root of Liked: Favorite Header + Playlists Shelf + Liked Tracks
                let otherPlaylists = Array(store.userPlaylists.dropFirst())
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        HStack(spacing: 18) {
                            ZStack {
                                if let url = store.likedTracks.first?.sizedCover(260) {
                                    AsyncImage(url: url) { img in
                                        img.resizable().aspectRatio(contentMode: .fill)
                                    } placeholder: {
                                        RoundedRectangle(cornerRadius: 16).fill(theme.accent.opacity(0.2))
                                    }
                                    .frame(width: 96, height: 96)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .fill(Color.black.opacity(0.22))
                                    )
                                } else {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(LinearGradient(colors: [Color(red: 1.0, green: 0.36, blue: 0.46), theme.accent], startPoint: .topLeading, endPoint: .bottomTrailing))
                                        .frame(width: 96, height: 96)
                                }
                                Image(systemName: "heart.fill")
                                    .font(.system(size: 32))
                                    .foregroundStyle(.white)
                                    .shadow(color: .black.opacity(0.25), radius: 6, y: 2)
                            }
                            .shadow(color: .black.opacity(0.16), radius: 12, y: 5)

                            VStack(alignment: .leading, spacing: 6) {
                                Text("\(store.user.nickname) 喜欢的音乐")
                                    .font(.system(size: 22, weight: .bold, design: .rounded))
                                    .foregroundStyle(theme.textPrimary)
                                Text("共 \(store.likedTracks.count) 首红心歌曲 · \(otherPlaylists.count) 个歌单")
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(theme.textSecondary)
                                HStack(spacing: 8) {
                                    Button {
                                        if let first = store.likedTracks.first {
                                            store.playTrack(first, in: store.likedTracks, fromFm: false)
                                        }
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: "play.fill").font(.system(size: 11))
                                            Text("播放全部").font(.system(size: 12.5, weight: .semibold))
                                        }
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 16)
                                        .frame(height: 32)
                                        .background(Capsule().fill(theme.accent))
                                    }
                                    .buttonStyle(.plain)
                                    .focusEffectDisabled()

                                    Button { store.refreshLikedTracks() } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: "arrow.clockwise").font(.system(size: 11))
                                            Text(store.likedLoading ? "同步中" : "刷新").font(.system(size: 12, weight: .medium))
                                        }
                                        .foregroundStyle(theme.textPrimary)
                                        .padding(.horizontal, 12)
                                        .frame(height: 32)
                                        .background(Capsule().fill(theme.subtleFill))
                                    }
                                    .buttonStyle(.plain)
                                    .focusEffectDisabled()
                                }
                            }
                            Spacer()
                        }
                        .padding(18)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(theme.cardBg)
                                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(theme.cardBorder, lineWidth: 1))
                                .shadow(color: .black.opacity(theme.isDark ? 0.25 : 0.045), radius: 14, y: 4)
                        )

                        // Playlists Shelf (created + subscribed)
                        if !otherPlaylists.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("我的歌单与收藏 (\(otherPlaylists.count))")
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundStyle(theme.textPrimary)
                                    .padding(.horizontal, 4)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 14) {
                                        ForEach(otherPlaylists) { pl in
                                            PlaylistShelfCard(playlist: pl, theme: theme) {
                                                withAnimation(.easeInOut(duration: 0.18)) {
                                                    store.openPlaylist(pl)
                                                }
                                            }
                                        }
                                    }
                                    .padding(.horizontal, 2)
                                    .padding(.vertical, 2)
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Text("红心歌曲")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(theme.textPrimary)
                                .padding(.horizontal, 4)

                            TrackListCard(
                                tracks: store.likedTracks,
                                emptyText: store.likedLoading ? "正在同步红心歌曲..." : "暂无红心歌曲",
                                isFmList: false,
                                scrollable: false,
                                store: store
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                }
            }
        }
    }

    // MARK: Search View
    private var searchView: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 13.5))
                        .foregroundStyle(theme.textSecondary)
                    TextField("搜索歌名、歌手或专辑...", text: $store.searchQuery)
                        .textFieldStyle(.plain)
                        .font(.system(size: 13.5))
                        .foregroundStyle(theme.textPrimary)
                        .onSubmit { store.doSearch() }
                    if !store.searchQuery.isEmpty {
                        Button { store.searchQuery = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(theme.textMuted)
                        }
                        .buttonStyle(.plain)
                        .focusEffectDisabled()
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 38)
                .background(
                    Capsule()
                        .fill(theme.cardBg)
                        .overlay(Capsule().strokeBorder(theme.cardBorder, lineWidth: 1))
                        .shadow(color: .black.opacity(theme.isDark ? 0.2 : 0.045), radius: 10, y: 2)
                )

                Button { store.doSearch() } label: {
                    Text(store.searchLoading ? "搜索中" : "搜索")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .frame(height: 38)
                        .background(Capsule().fill(theme.accent))
                        .shadow(color: theme.accent.opacity(0.28), radius: 8, y: 3)
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
            }
            .padding(.horizontal, 20)

            TrackListCard(
                tracks: store.searchResults,
                emptyText: store.searchLoading ? "搜索中..." : "输入关键词搜索网易云曲库",
                isFmList: false,
                scrollable: true,
                store: store
            )
            .padding(.horizontal, 20)
        }
    }

    // MARK: Immersive Lyrics View (controls neatly under album cover)
    private func lyricsView(track: TrackItem) -> some View {
        HStack(spacing: 48) {
            VStack(spacing: 16) {
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        store.coverFocus = true
                    }
                } label: {
                    AsyncImage(url: track.sizedCover(600)) { img in
                        img.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Color.white.opacity(0.08))
                    }
                    .frame(width: 264, height: 264)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(color: .black.opacity(0.45), radius: 30, y: 16)
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .help("点击进入纯享封面模式")

                VStack(spacing: 4) {
                    Text(track.name)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                    Text(track.artists + (track.album.isEmpty ? "" : " — \(track.album)"))
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.62))
                        .multilineTextAlignment(.center)
                        .lineLimit(1)
                }
                .frame(maxWidth: 272)

                // SilkFM-style minimal controls directly below album cover
                VStack(spacing: 12) {
                    VStack(spacing: 4) {
                        SlimSlider(
                            value: Binding(
                                get: { min(store.currentTime, store.duration) },
                                set: { store.currentTime = $0 }
                            ),
                            range: 0...max(store.duration, 1),
                            fillColor: .white,
                            trackColor: Color.white.opacity(0.22),
                            knobColor: .white,
                            onEditingChanged: { editing in
                                if editing { store.beginScrub() }
                                else { store.endScrub(store.currentTime) }
                            }
                        )
                        HStack {
                            Text(formatTime(store.currentTime))
                                .font(.system(size: 10).monospacedDigit())
                                .foregroundStyle(.white.opacity(0.56))
                            Spacer()
                            Text("极高音质")
                                .font(.system(size: 9, weight: .medium))
                                .foregroundStyle(.white.opacity(0.75))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 1.5)
                                .background(Capsule().fill(Color.white.opacity(0.14)))
                            Spacer()
                            Text(formatTime(store.duration))
                                .font(.system(size: 10).monospacedDigit())
                                .foregroundStyle(.white.opacity(0.56))
                        }
                    }

                    HStack {
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                store.coverFocus = true
                            }
                        } label: {
                            Image(systemName: "square.fill.on.square")
                                .font(.system(size: 13))
                                .foregroundStyle(.white.opacity(0.64))
                        }
                        .buttonStyle(.plain)
                        .focusEffectDisabled()
                        .help("纯享封面模式")

                        Spacer()

                        HStack(spacing: 24) {
                            Button { store.playOffset(-1) } label: {
                                Image(systemName: "backward.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(.white.opacity(0.92))
                            }
                            .buttonStyle(.plain)
                            .focusEffectDisabled()
                            .help("上一首 (⌘←)")

                            Button { store.togglePlay() } label: {
                                Image(systemName: store.isPlaying ? "pause.fill" : "play.fill")
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                            .buttonStyle(.plain)
                            .focusEffectDisabled()
                            .help(store.isPlaying ? "暂停 (Space)" : "播放 (Space)")

                            Button { store.playOffset(1) } label: {
                                Image(systemName: "forward.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(.white.opacity(0.92))
                            }
                            .buttonStyle(.plain)
                            .focusEffectDisabled()
                            .help("下一首 (⌘→)")
                        }

                        Spacer()

                        let liked = store.likedIds.contains(track.id)
                        Button { store.toggleLike(track.id) } label: {
                            Image(systemName: liked ? "heart.fill" : "heart")
                                .font(.system(size: 14))
                                .foregroundStyle(liked ? theme.accent : .white.opacity(0.68))
                        }
                        .buttonStyle(.plain)
                        .focusEffectDisabled()
                        .help(liked ? "取消喜欢" : "添加到我喜欢的音乐")
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "speaker.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.5))
                        SlimSlider(
                            value: $store.volume,
                            range: 0...1,
                            fillColor: .white.opacity(0.88),
                            trackColor: Color.white.opacity(0.2),
                            knobColor: .white
                        )
                        Image(systemName: "speaker.wave.3.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }
                .frame(width: 264)
            }
            .frame(maxWidth: 300)

            LyricsScrollList(store: store)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 48)
        .padding(.bottom, 24)
    }

    // MARK: SilkFM Floating Pill Player Bar
    private var playerBar: some View {
        let fgPrimary: Color = isImmersive ? .white : theme.textPrimary
        let fgSecondary: Color = isImmersive ? .white.opacity(0.62) : theme.textSecondary
        let trackBg: Color = isImmersive ? Color.white.opacity(0.22) : (theme.isDark ? Color.white.opacity(0.16) : Color.black.opacity(0.11))

        return HStack(spacing: 14) {
            HStack(spacing: 8) {
                Button { store.playOffset(-1) } label: {
                    Image(systemName: "backward.end.fill")
                        .font(.system(size: 12.5))
                        .foregroundStyle(fgPrimary.opacity(0.85))
                        .frame(width: 26, height: 26)
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .help("上一首 (⌘←)")

                Button { store.togglePlay() } label: {
                    Image(systemName: store.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(fgPrimary)
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .help(store.isPlaying ? "暂停 (Space)" : "播放 (Space)")

                Button { store.playOffset(1) } label: {
                    Image(systemName: "forward.end.fill")
                        .font(.system(size: 12.5))
                        .foregroundStyle(fgPrimary.opacity(0.85))
                        .frame(width: 26, height: 26)
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .help("下一首 (⌘→)")
            }

            // Mini cover -> toggle immersive lyrics
            Button {
                if store.currentTrack != nil {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        store.coverFocus = false
                        store.showLyricsOverlay.toggle()
                    }
                }
            } label: {
                AsyncImage(url: store.currentTrack?.sizedCover(120)) { img in
                    img.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(isImmersive ? Color.white.opacity(0.14) : theme.subtleFill)
                        .overlay(Image(systemName: "music.note").font(.system(size: 13)).foregroundStyle(fgSecondary))
                }
                .frame(width: 40, height: 40)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .shadow(color: .black.opacity(0.14), radius: 5, y: 2)
            }
            .buttonStyle(.plain)
            .focusEffectDisabled()
            .help("点击进入沉浸式歌词页")

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(store.currentTrack?.name ?? "SilkFM")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(fgPrimary)
                        .lineLimit(1)
                    Text(store.currentTrack?.artists ?? "选一首歌开始听")
                        .font(.system(size: 11))
                        .foregroundStyle(fgSecondary)
                        .lineLimit(1)
                }
                .onTapGesture {
                    if store.currentTrack != nil {
                        withAnimation(.easeInOut(duration: 0.22)) {
                            store.coverFocus = false
                            store.showLyricsOverlay.toggle()
                        }
                    }
                }

                HStack(spacing: 8) {
                    Text(formatTime(store.currentTime))
                        .font(.system(size: 10).monospacedDigit())
                        .foregroundStyle(fgSecondary)
                    SlimSlider(
                        value: Binding(
                            get: { min(store.currentTime, store.duration) },
                            set: { store.currentTime = $0 }
                        ),
                        range: 0...max(store.duration, 1),
                        fillColor: isImmersive ? .white : theme.accent,
                        trackColor: trackBg,
                        knobColor: isImmersive ? .white : theme.accent,
                        onEditingChanged: { editing in
                            if editing { store.beginScrub() }
                            else { store.endScrub(store.currentTime) }
                        }
                    )
                    Text(formatTime(store.duration))
                        .font(.system(size: 10).monospacedDigit())
                        .foregroundStyle(fgSecondary)
                }
            }

            HStack(spacing: 6) {
                Button {
                    store.volume = store.volume > 0.01 ? 0 : 0.78
                } label: {
                    Image(systemName: store.volume > 0.01 ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(fgSecondary)
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .help(store.volume > 0.01 ? "静音" : "取消静音")
                SlimSlider(
                    value: $store.volume,
                    range: 0...1,
                    fillColor: isImmersive ? .white.opacity(0.88) : theme.accent,
                    trackColor: trackBg,
                    knobColor: isImmersive ? .white : theme.accent
                )
                .frame(width: 68)
            }

            if let cur = store.currentTrack {
                let liked = store.likedIds.contains(cur.id)
                Button { store.toggleLike(cur.id) } label: {
                    Image(systemName: liked ? "heart.fill" : "heart")
                        .font(.system(size: 14))
                        .foregroundStyle(liked ? theme.accent : fgSecondary)
                        .frame(width: 26, height: 26)
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .help(liked ? "取消喜欢" : "添加到我喜欢的音乐")
            }
        }
        .padding(.horizontal, 18)
        .frame(maxWidth: 720)
        .frame(height: 58)
        .background(
            ZStack {
                Capsule().fill(.ultraThinMaterial)
                Capsule().fill(isImmersive ? Color.black.opacity(0.24) : theme.pillTint)
            }
            .shadow(color: .black.opacity(isImmersive || theme.isDark ? 0.34 : 0.12), radius: 22, y: 9)
        )
        .overlay(
            Capsule()
                .strokeBorder(
                    isImmersive ? Color.white.opacity(0.22) : (theme.isDark ? Color.white.opacity(0.12) : Color.white.opacity(0.95)),
                    lineWidth: 1
                )
        )
    }
}

// MARK: - Cover Quick Card (for rich FM page)

struct CoverQuickCard: View {
    let track: TrackItem
    let theme: AppTheme
    let isPlaying: Bool
    let onTap: () -> Void
    @State private var hovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ZStack(alignment: .bottomTrailing) {
                AsyncImage(url: track.sizedCover(260)) { img in
                    img.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(theme.subtleFill)
                }
                .frame(width: 124, height: 124)
                .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                .shadow(color: .black.opacity(theme.isDark ? 0.3 : 0.10), radius: 10, y: 4)

                Circle()
                    .fill(Color.white.opacity(0.94))
                    .frame(width: 30, height: 30)
                    .overlay(
                        Image(systemName: isPlaying ? "waveform" : "play.fill")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(theme.accent)
                            .offset(x: isPlaying ? 0 : 1)
                    )
                    .shadow(color: .black.opacity(0.18), radius: 6, y: 2)
                    .padding(8)
                    .opacity(hovered || isPlaying ? 1 : 0)
                    .scaleEffect(hovered || isPlaying ? 1 : 0.85)
                    .animation(.easeOut(duration: 0.16), value: hovered)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(track.name)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(isPlaying ? theme.accent : theme.textPrimary)
                    .lineLimit(1)
                Text(track.artists)
                    .font(.system(size: 11))
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(1)
            }
            .frame(width: 124, alignment: .leading)
        }
        .contentShape(Rectangle())
        .onHover { hovered = $0 }
        .onTapGesture(perform: onTap)
    }
}

// MARK: - Cover Focus View

struct CoverFocusView: View {
    let track: TrackItem
    @ObservedObject var store: PlayerStore

    var body: some View {
        VStack(spacing: 22) {
            Spacer()

            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    store.coverFocus = false
                }
            } label: {
                AsyncImage(url: track.sizedCover(640)) { img in
                    img.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Color.white.opacity(0.1))
                }
                .frame(width: 292, height: 292)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: .black.opacity(0.48), radius: 34, y: 18)
            }
            .buttonStyle(.plain)
            .focusEffectDisabled()
            .help("点击返回双语歌词")

            VStack(spacing: 5) {
                Text(track.name)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(track.artists + (track.album.isEmpty ? "" : "   \(track.album)"))
                    .font(.system(size: 12.5))
                    .foregroundStyle(.white.opacity(0.65))
            }

            VStack(spacing: 14) {
                VStack(spacing: 5) {
                    SlimSlider(
                        value: Binding(
                            get: { min(store.currentTime, store.duration) },
                            set: { store.currentTime = $0 }
                        ),
                        range: 0...max(store.duration, 1),
                        fillColor: .white,
                        trackColor: Color.white.opacity(0.22),
                        knobColor: .white,
                        onEditingChanged: { editing in
                            if editing { store.beginScrub() }
                            else { store.endScrub(store.currentTime) }
                        }
                    )
                    HStack {
                        Text(formatTime(store.currentTime))
                            .font(.system(size: 10.5).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.58))
                        Spacer()
                        Text("极高音质")
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.78))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.white.opacity(0.14)))
                        Spacer()
                        Text(formatTime(store.duration))
                            .font(.system(size: 10.5).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.58))
                    }
                }

                HStack {
                    Button { store.coverFocus = false } label: {
                        Image(systemName: "quote.bubble")
                            .font(.system(size: 14))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    .buttonStyle(.plain)
                    .focusEffectDisabled()
                    .help("返回双语歌词")

                    Spacer()

                    HStack(spacing: 30) {
                        Button { store.playOffset(-1) } label: {
                            Image(systemName: "backward.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                        .focusEffectDisabled()
                        .help("上一首 (⌘←)")

                        Button { store.togglePlay() } label: {
                            Image(systemName: store.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 26, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                        .focusEffectDisabled()
                        .help(store.isPlaying ? "暂停 (Space)" : "播放 (Space)")

                        Button { store.playOffset(1) } label: {
                            Image(systemName: "forward.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                        .focusEffectDisabled()
                        .help("下一首 (⌘→)")
                    }

                    Spacer()

                    let liked = store.likedIds.contains(track.id)
                    Button { store.toggleLike(track.id) } label: {
                        Image(systemName: liked ? "heart.fill" : "heart")
                            .font(.system(size: 15))
                            .foregroundStyle(liked ? store.theme.accent : .white.opacity(0.7))
                    }
                    .buttonStyle(.plain)
                    .focusEffectDisabled()
                    .help(liked ? "取消喜欢" : "添加到我喜欢的音乐")
                }

                HStack(spacing: 10) {
                    Image(systemName: "speaker.fill")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.52))
                    SlimSlider(
                        value: $store.volume,
                        range: 0...1,
                        fillColor: .white.opacity(0.9),
                        trackColor: Color.white.opacity(0.2),
                        knobColor: .white
                    )
                    Image(systemName: "speaker.wave.3.fill")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.52))
                }
            }
            .frame(width: 340)

            Spacer()
        }
    }
}

// MARK: - Track List

struct TrackListCard: View {
    let tracks: [TrackItem]
    let emptyText: String
    let isFmList: Bool
    let scrollable: Bool
    @ObservedObject var store: PlayerStore
    @State private var hoveredId: Int64?

    private var theme: AppTheme { store.theme }

    var body: some View {
        Group {
            if tracks.isEmpty {
                VStack {
                    Spacer(minLength: 48)
                    Text(emptyText)
                        .font(.system(size: 13.5))
                        .foregroundStyle(theme.textSecondary)
                    Spacer(minLength: 48)
                }
                .frame(maxWidth: .infinity)
            } else if scrollable {
                ScrollView {
                    rowsContent
                }
            } else {
                rowsContent
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(theme.cardBg)
                .shadow(color: .black.opacity(theme.isDark ? 0.24 : 0.045), radius: 14, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(theme.cardBorder, lineWidth: 1)
        )
    }

    private var rowsContent: some View {
        LazyVStack(spacing: 2) {
            ForEach(Array(tracks.enumerated()), id: \.element.id) { idx, track in
                TrackRowView(
                    idx: idx,
                    track: track,
                    theme: theme,
                    isCur: store.currentTrack?.id == track.id,
                    isHover: hoveredId == track.id,
                    liked: store.likedIds.contains(track.id),
                    onLike: { store.toggleLike(track.id) },
                    onTap: { store.playTrack(track, in: tracks, fromFm: isFmList) }
                )
                .onHover { inside in hoveredId = inside ? track.id : nil }
            }
        }
        .padding(10)
    }
}

struct TrackRowView: View {
    let idx: Int
    let track: TrackItem
    let theme: AppTheme
    let isCur: Bool
    let isHover: Bool
    let liked: Bool
    let onLike: () -> Void
    let onTap: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if isCur {
                    Image(systemName: "waveform")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(theme.accent)
                } else {
                    Text(String(format: "%02d", idx + 1))
                        .font(.system(size: 11.5).monospacedDigit())
                        .foregroundStyle(theme.textMuted)
                }
            }
            .frame(width: 24)

            AsyncImage(url: track.sizedCover(100)) { img in
                img.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(theme.subtleFill)
            }
            .frame(width: 40, height: 40)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(track.name)
                    .font(.system(size: 13.5, weight: isCur ? .semibold : .medium))
                    .foregroundStyle(isCur ? theme.accent : theme.textPrimary)
                    .lineLimit(1)
                Text(track.artists + (track.album.isEmpty ? "" : " · \(track.album)"))
                    .font(.system(size: 11.5))
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(1)
            }

            Spacer()

            Button(action: onLike) {
                Image(systemName: liked ? "heart.fill" : "heart")
                    .font(.system(size: 13))
                    .foregroundStyle(liked ? theme.accent : theme.textMuted.opacity(isHover ? 0.9 : 0.0))
            }
            .buttonStyle(.plain)
            .focusEffectDisabled()

            Text(formatTime(Double(track.durationMs) / 1000.0))
                .font(.system(size: 11.5).monospacedDigit())
                .foregroundStyle(theme.textMuted)
                .frame(width: 42, alignment: .trailing)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(isCur ? theme.accent.opacity(0.10) : (isHover ? theme.hoverFill : .clear))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(isCur ? theme.accent.opacity(0.24) : (isHover ? theme.hoverBorder : .clear), lineWidth: 1)
        )
        .animation(.easeOut(duration: 0.12), value: isHover)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}

struct PlaylistShelfCard: View {
    let playlist: PlaylistItem
    let theme: AppTheme
    let onTap: () -> Void
    @State private var hovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ZStack(alignment: .topTrailing) {
                AsyncImage(url: playlist.sizedCover(260)) { img in
                    img.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(theme.subtleFill)
                }
                .frame(width: 118, height: 118)
                .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .strokeBorder(hovered ? theme.accent.opacity(0.65) : theme.cardBorder, lineWidth: hovered ? 1.5 : 0.8)
                )
                .shadow(color: .black.opacity(theme.isDark ? 0.34 : 0.11), radius: hovered ? 12 : 8, y: hovered ? 6 : 4)

                Text("\(playlist.trackCount)首")
                    .font(.system(size: 10, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(Capsule().fill(Color.black.opacity(0.55)))
                    .padding(7)
            }
            .scaleEffect(hovered ? 1.03 : 1.0)
            .animation(.easeOut(duration: 0.15), value: hovered)

            VStack(alignment: .leading, spacing: 2) {
                Text(playlist.name)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(hovered ? theme.accent : theme.textPrimary)
                    .lineLimit(1)
                Text(playlist.isSubscribed ? "收藏 · \(playlist.creatorName)" : "自建歌单")
                    .font(.system(size: 10.5))
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(1)
            }
            .frame(width: 118, alignment: .leading)
        }
        .contentShape(Rectangle())
        .onHover { hovered = $0 }
        .onTapGesture(perform: onTap)
        .help("打开歌单：\(playlist.name)")
    }
}

struct LyricsScrollList: View {
    @ObservedObject var store: PlayerStore
    @State private var hoveredIdx: Int?

    private var activeIndex: Int {
        let ms = Int64(store.currentTime * 1000) + 150
        return store.lyrics.lastIndex(where: { $0.timeMs <= ms }) ?? 0
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                if store.lyrics.isEmpty {
                    Text("暂无歌词，静心聆听")
                        .font(.system(size: 16))
                        .foregroundStyle(.white.opacity(0.55))
                        .padding(.top, 150)
                } else {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        Spacer().frame(height: 130)
                        ForEach(Array(store.lyrics.enumerated()), id: \.offset) { idx, line in
                            let active = idx == activeIndex
                            let hovered = hoveredIdx == idx
                            let dist = abs(idx - activeIndex)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(line.text)
                                    .font(.system(size: active ? 22 : 16, weight: active ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(.white.opacity(active ? 1.0 : (hovered ? 0.72 : max(0.24, 0.56 - Double(dist) * 0.12))))
                                if store.showTrans && !line.trans.isEmpty {
                                    Text(line.trans)
                                        .font(.system(size: active ? 13.5 : 12))
                                        .foregroundStyle(.white.opacity(active ? 0.76 : 0.3))
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(hovered && !active ? Color.white.opacity(0.18) : .clear)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(hovered && !active ? Color.white.opacity(0.22) : .clear, lineWidth: 0.8)
                            )
                            .animation(.easeOut(duration: 0.14), value: hovered)
                            .id(idx)
                            .contentShape(Rectangle())
                            .onHover { hoveredIdx = $0 ? idx : nil }
                            .onTapGesture {
                                store.seek(to: Double(line.timeMs) / 1000.0)
                            }
                        }
                        Spacer().frame(height: 150)
                    }
                }
            }
            .onChange(of: activeIndex) { _, newIdx in
                withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                    proxy.scrollTo(newIdx, anchor: .center)
                }
            }
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.0),
                        .init(color: .black, location: 0.15),
                        .init(color: .black, location: 0.85),
                        .init(color: .clear, location: 1.0),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
    }
}

struct AmbientBackground: View {
    let url: URL?
    let dark: Bool

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if dark {
                    LinearGradient(
                        colors: [Color(red: 0.14, green: 0.11, blue: 0.15), Color(red: 0.06, green: 0.07, blue: 0.1)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
                AsyncImage(url: url) { img in
                    img.resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: geo.size.width + 100, height: geo.size.height + 100)
                        .blur(radius: 72)
                        .saturation(dark ? 1.4 : 1.15)
                        .brightness(dark ? -0.24 : 0.05)
                } placeholder: {
                    EmptyView()
                }
                if dark {
                    Color.black.opacity(0.24)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .ignoresSafeArea()
    }
}

// MARK: - Login Sheet

struct LoginSheet: View {
    @ObservedObject var store: PlayerStore
    @State private var mode = 0
    @State private var unikey = ""
    @State private var qrUrl = ""
    @State private var qrStatus = "正在生成二维码..."
    @State private var cookieText = ""
    @State private var errorMsg = ""
    @State private var pollTimer: Timer?

    var body: some View {
        VStack(spacing: 16) {
            if store.user.isLoggedIn {
                Text("当前账号").font(.system(size: 17, weight: .bold))
                if let avatarURL = store.user.sizedAvatar(200) {
                    AsyncImage(url: avatarURL) { img in
                        img.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Circle().fill(store.theme.subtleFill)
                    }
                    .frame(width: 72, height: 72)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.14), radius: 8, y: 3)
                } else {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 54))
                        .foregroundStyle(store.theme.accent)
                }
                Text(store.user.nickname).font(.system(size: 16, weight: .semibold))
                Text("ID: \(store.user.userId)\(store.user.isVip ? " · VIP" : "")")
                    .font(.system(size: 12))
                    .foregroundStyle(store.theme.textSecondary)
                Button("退出登录") { store.logout() }
                    .buttonStyle(.borderedProminent)
                    .tint(store.theme.accent)
            } else {
                Text("登录网易云音乐").font(.system(size: 17, weight: .bold))
                Picker("", selection: $mode) {
                    Text("扫码登录").tag(0)
                    Text("Cookie 登录").tag(1)
                }
                .pickerStyle(.segmented)
                .frame(width: 220)

                if mode == 0 {
                    if let img = makeQrImage(from: qrUrl) {
                        Image(nsImage: img)
                            .interpolation(.none)
                            .resizable()
                            .frame(width: 176, height: 176)
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 16).fill(.white))
                            .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
                    } else {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(store.theme.subtleFill)
                            .frame(width: 196, height: 196)
                            .overlay(ProgressView())
                    }
                    Text(qrStatus).font(.system(size: 12.5)).foregroundStyle(store.theme.textSecondary)
                    Button("刷新二维码") { loadQr() }
                        .buttonStyle(.borderless)
                        .foregroundStyle(store.theme.accent)
                } else {
                    TextEditor(text: $cookieText)
                        .font(.system(size: 11.5, design: .monospaced))
                        .frame(height: 110)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.gray.opacity(0.25)))
                    if !errorMsg.isEmpty {
                        Text(errorMsg).font(.system(size: 12)).foregroundStyle(store.theme.accent)
                    }
                    Button("使用 Cookie 登录") { submitCookie() }
                        .buttonStyle(.borderedProminent)
                        .tint(store.theme.accent)
                }
            }
            Button("关闭") { store.showLogin = false }
                .buttonStyle(.plain)
                .foregroundStyle(store.theme.textSecondary)
                .font(.system(size: 12.5))
        }
        .padding(24)
        .frame(width: 340)
        .onAppear {
            if !store.user.isLoggedIn && mode == 0 { loadQr() }
        }
        .onChange(of: mode) { _, newMode in
            if newMode == 0 && !store.user.isLoggedIn {
                if qrUrl.isEmpty { loadQr() }
                else { startPolling() }
            } else {
                pollTimer?.invalidate()
            }
        }
        .onDisappear { pollTimer?.invalidate() }
    }

    private func loadQr() {
        pollTimer?.invalidate()
        qrUrl = ""
        qrStatus = "正在生成二维码..."
        DispatchQueue.global(qos: .userInitiated).async {
            let res = RustCore.createQr()
            Task { @MainActor in
                switch res {
                case .success(let s):
                    self.unikey = s.unikey
                    self.qrUrl = s.qrUrl
                    self.qrStatus = "请使用网易云音乐 App 扫码"
                    self.startPolling()
                case .failure(let e):
                    self.qrStatus = e.description
                }
            }
        }
    }

    private func startPolling() {
        pollTimer?.invalidate()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { _ in
            let k = unikey
            guard !k.isEmpty else { return }
            DispatchQueue.global(qos: .utility).async {
                if case .success(let st) = RustCore.checkQr(k) {
                    Task { @MainActor in
                        switch st.code {
                        case 800:
                            self.qrStatus = "二维码已过期，请刷新"
                            self.pollTimer?.invalidate()
                        case 801:
                            self.qrStatus = "等待扫码..."
                        case 802:
                            self.qrStatus = "已扫码，请在手机确认"
                        case 803:
                            self.pollTimer?.invalidate()
                            if let u = st.user { self.store.onLoginSuccess(u) }
                        default: break
                        }
                    }
                }
            }
        }
    }

    private func submitCookie() {
        errorMsg = ""
        let raw = cookieText
        DispatchQueue.global(qos: .userInitiated).async {
            let res = RustCore.loginCookie(raw)
            Task { @MainActor in
                switch res {
                case .success(let u): self.store.onLoginSuccess(u)
                case .failure(let e): self.errorMsg = e.description
                }
            }
        }
    }

    private func makeQrImage(from text: String) -> NSImage? {
        guard !text.isEmpty else { return nil }
        let filter = CIFilter.qrCodeGenerator()
        filter.setValue(Data(text.utf8), forKey: "inputMessage")
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(by: CGAffineTransform(scaleX: 8, y: 8))
        let rep = NSCIImageRep(ciImage: scaled)
        let img = NSImage(size: rep.size)
        img.addRepresentation(rep)
        return img
    }
}

// MARK: - MacBook Pro Touch Bar

struct TouchBarContent: View {
    @ObservedObject var store: PlayerStore

    private var activeLyricText: String {
        guard !store.lyrics.isEmpty else {
            return store.currentTrack.map { "\($0.name) · \($0.artists)" } ?? "SilkFM"
        }
        let ms = Int64(store.currentTime * 1000) + 150
        if let line = store.lyrics.last(where: { $0.timeMs <= ms }) {
            return line.text
        }
        return store.currentTrack?.name ?? "SilkFM"
    }

    var body: some View {
        HStack(spacing: 10) {
            Button { store.playOffset(-1) } label: {
                Image(systemName: "backward.fill")
            }

            Button { store.togglePlay() } label: {
                Image(systemName: store.isPlaying ? "pause.fill" : "play.fill")
            }

            Button { store.playOffset(1) } label: {
                Image(systemName: "forward.fill")
            }

            if let cur = store.currentTrack {
                let liked = store.likedIds.contains(cur.id)
                Button { store.toggleLike(cur.id) } label: {
                    Image(systemName: liked ? "heart.fill" : "heart")
                        .foregroundStyle(liked ? store.theme.accent : .white)
                }
            }

            Button {
                if store.currentTrack != nil {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        store.coverFocus = false
                        store.showLyricsOverlay.toggle()
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "music.note")
                        .foregroundStyle(store.theme.accent)
                    Text(activeLyricText)
                        .font(.system(size: 13, weight: .medium))
                        .lineLimit(1)
                        .frame(maxWidth: 260, alignment: .leading)
                }
            }
        }
    }
}

// MARK: - App Entry

@main
struct SilkFMApp: App {
    @StateObject private var store = PlayerStore()
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        WindowGroup(id: "main") {
            ContentView(store: store)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 900, height: 640)
        .commands {
            CommandMenu("播放") {
                Button(store.isPlaying ? "暂停" : "播放") {
                    store.togglePlay()
                }
                .keyboardShortcut(.space, modifiers: [])
                Button("上一首") { store.playOffset(-1) }
                    .keyboardShortcut(.leftArrow, modifiers: [.command])
                Button("下一首") { store.playOffset(1) }
                    .keyboardShortcut(.rightArrow, modifiers: [.command])
            }
        }

        MenuBarExtra("SilkFM", systemImage: "music.note") {
            if let track = store.currentTrack {
                Text("\(track.name) — \(track.artists)")
                    .lineLimit(1)
                Divider()
            } else {
                Text("未在播放")
                Divider()
            }
            Button(store.isPlaying ? "暂停" : "播放") {
                store.togglePlay()
            }
            .keyboardShortcut("p", modifiers: [.command])
            Button("上一首") { store.playOffset(-1) }
            Button("下一首") { store.playOffset(1) }
            Divider()
            Button("显示主窗口") {
                NSApplication.shared.activate(ignoringOtherApps: true)
                let visible = NSApplication.shared.windows.first(where: { $0.canBecomeMain })
                if let w = visible {
                    w.makeKeyAndOrderFront(nil)
                } else {
                    openWindow(id: "main")
                }
            }
            Button("退出 SilkFM") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q", modifiers: [.command])
        }
    }
}
