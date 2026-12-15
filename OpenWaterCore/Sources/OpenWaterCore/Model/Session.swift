import Foundation

/// A recorded session: the track plus everything the rider tells us about it.
public struct Session: Sendable, Codable, Identifiable {

    public var id: UUID

    public var sport: Sport
    public var startDate: Date
    public var endDate: Date

    public var track: Track

    /// What the rider calls this session.
    ///
    /// Optional on purpose: most sessions never get one, and a required title
    /// would be a chore at the exact moment somebody is cold and wants to stop
    /// fiddling with their phone. When it is empty the UI falls back to the
    /// spot, then to the sport.
    public var title: String?

    /// Free-text notes.
    public var notes: String

    /// Why the rider went out — "For fun", "Training", "Race". Free text with
    /// suggestions rather than a fixed list, because the useful labels differ
    /// by discipline and nobody's session fits somebody else's taxonomy.
    public var purpose: String?

    /// How it felt, 1 (rough) to 5 (great).
    ///
    /// Worth recording precisely because it is the one thing GPS cannot: two
    /// sessions with identical numbers can be a breakthrough and a miserable
    /// slog, and a season of these next to the speeds is how a rider notices
    /// which conditions actually suit them.
    public var feeling: Int?

    /// Speed this rider counts as flying, m/s. `nil` uses the sport default.
    /// See `SessionAnalyzer.Configuration.foilTakeoffSpeed`.
    public var foilTakeoffSpeed: Double?

    /// Gear used, by identifier into the gear locker.
    public var gearIDs: [UUID]

    /// What the rider was on, named part by part.
    ///
    /// Optional in storage so archives written before it existed still
    /// decode, and nil rather than a struct of empty strings when nothing was
    /// filled in.
    public var equipment: Equipment?

    /// Named spot, if the session was matched to one.
    public var spotID: UUID?
    public var spotName: String?

    /// Significant swell height the rider reckoned, metres.
    ///
    /// Never measured, never inferred — GPS cannot see a wave. It is here
    /// because on a downwinder it is the number that explains the session:
    /// the same wind over knee-high chop and over head-high bumps are two
    /// different days, and a season of these next to the speeds is how a
    /// rider learns which conditions actually suit them.
    public var swellHeight: Double?

    /// Degrees the swell is coming from, 0–360, if the rider called it.
    ///
    /// Deliberately not derived from the wind, because on the days this
    /// matters they disagree: riding a beach on ocean swell, the wind can be
    /// side-shore or straight offshore while the bumps keep marching in from
    /// one quarter. A rider on those days is riding the swell, and the wind
    /// angle says nothing about which way the good runs went.
    ///
    /// Optional in storage, so archives written before it existed still
    /// decode — the synthesised decoder uses `decodeIfPresent` for Optionals
    /// and would throw on a missing key for anything else.
    public var swellDirection: Double?

    /// How fast the water itself was moving, m/s, if the rider called it or
    /// looked it up.
    ///
    /// Nothing here reads it yet — GPS speed is speed over ground, and every
    /// metric in the analysis still lives in that frame. It is recorded
    /// because a knot of current is the difference between a session that
    /// made sense and one that did not: the same rig on the same wind reads
    /// a knot slower on one tack than the other, and a rider who knows the
    /// river was running can see why. Speed through water is the work this
    /// unblocks, not the work this does.
    public var currentSpeed: Double?

    /// Degrees the current was setting *toward*, 0–360.
    ///
    /// Toward, not from — the opposite of the wind convention on purpose,
    /// because it is the convention every chart, every tide table and every
    /// current station uses: a westerly wind blows from the west, a westerly
    /// set carries you to the west. `CurrentsOutlook` states the same rule
    /// for the spot screens, and the two must not drift apart.
    ///
    /// Optional in storage, so archives written before it existed still
    /// decode — the synthesised decoder uses `decodeIfPresent` for Optionals
    /// and would throw on a missing key for anything else.
    public var currentDirectionToward: Double?

    /// Degrees the rider was trying to make good *toward*, 0–360, when that
    /// was not straight into the wind.
    ///
    /// VMG is measured along an axis, and the default axis is the wind's:
    /// upwind is toward where it comes from. On open water that is the
    /// whole story. On a river it is not — the wind at Rufus blows from
    /// 258° and the Columbia runs at 240°, so a rider working up the river
    /// is not trying to go to 258°; that heading is a bank. Measured to the
    /// wind, their beat looks like it wandered. Measured to where they were
    /// actually going, it reads as the beat it was.
    ///
    /// `nil` means the wind, which is the honest default: the number a rider
    /// compares across sessions is dead-upwind VMG, and a course only
    /// replaces it when they say so. Toward, like the current and unlike the
    /// wind, because a destination is a place you go to. Nothing about the
    /// polar or the tacks reads this — those are angles to the wind, and a
    /// course does not change which side the wind was on.
    ///
    /// Optional in storage, so archives written before it existed still
    /// decode.
    public var courseDirection: Double?

    /// Wind for the session — estimated on import, overridable by the rider.
    ///
    /// Prefer `effectiveWind` when reading: the analysis carries its own copy,
    /// and these two can disagree if a session was built without threading this
    /// one through.
    public var wind: Wind?

    /// The model's hour-by-hour account of the session's wind, kept when the
    /// rider looks a past day up.
    ///
    /// Alongside `wind`, never instead of it: the scalar stays the rider's
    /// call and the one number the analysis runs on, and this is the weather
    /// archive's version of events — the record that can say the breeze
    /// swung twenty degrees at four o'clock, which one number never can.
    /// Optional in storage so archives written before it existed still
    /// decode.
    public var windTimeline: WindTimeline?

    /// Local filenames of attached photos, relative to the session's media
    /// directory. Never absolute paths: those break the moment the container
    /// identifier changes between launches.
    public var photoNames: [String]

    /// Device that recorded it, for the diagnostics screen.
    public var deviceModel: String?
    public var appVersion: String?

    /// Whether `deviceModel` is a watch: the one device whose altimeter is on
    /// a wrist in the wind. See `JumpDetector.altimeterOnWrist`.
    public var recordedOnWrist: Bool { Self.isWrist(deviceModel: deviceModel) }

    /// `WKInterfaceDevice.model` says "Apple Watch"; `UIDevice.model` says
    /// "iPhone" or "iPad". An import from another app says nothing, and
    /// carries no altimeter to be wrong about.
    public static func isWrist(deviceModel: String?) -> Bool {
        deviceModel?.localizedCaseInsensitiveContains("watch") ?? false
    }

    /// Which ingest filter built `track`, so a rebuild uses the same one.
    ///
    /// An imported file is built leniently — a GPX carries whatever accuracy
    /// its writer chose, if any — and used to be rebuilt against the sport's
    /// tighter gate on the next engine bump, moving distance and run counts
    /// for a reason that had nothing to do with the analysis change. Optional
    /// in storage so older archives decode; nil means the sport's own.
    public var trackFilter: TrackFilter?

    public enum TrackFilter: String, Sendable, Codable {
        case sport, lenient
    }

    /// The options every rebuild of this session's track must use.
    public var trackBuilderOptions: TrackBuilder.Options {
        trackFilter == .lenient ? .lenient : .forSport(sport)
    }

    /// The clock the session was recorded on — "Pacific/Honolulu" — so a
    /// dawn session in Maui still reads 06:30 when it is opened in New York.
    /// Stamped at recording; nil for imports and for archives written before
    /// it existed, which show on the phone's clock as they always have.
    public var timeZone: String?

    /// `timeZone` as a zone, or the phone's when none was recorded.
    public var zone: TimeZone {
        timeZone.flatMap(TimeZone.init(identifier:)) ?? .current
    }

    /// Battery level at start and end, 0–1. Recording this is what lets the app
    /// tell a rider honestly why their track ends where it does.
    public var startBattery: Double?
    public var endBattery: Double?

    /// What went wrong while recording, in the recorder's own words.
    ///
    /// A watch session with no heart rate used to be explained on the phone
    /// as "the watch was not given permission" — a guess, and on a measured
    /// rider's phone a wrong one: every Health switch was on and three
    /// recordings still carried no beat. The recorder knew why at the time.
    /// `HKWorkoutSession` failing to start, `beginCollection` refusing, the
    /// session failing mid-run — each was caught and written to a log nobody
    /// reads. Now they are written here, and the phone says what the watch
    /// saw. Nil when nothing was reported, which is not the same as nothing
    /// going wrong; empty is the case where the workout ran and Health still
    /// sent nothing, and that is reported too.
    public var recordingIssues: [String]?

    /// Every time the clock was stopped while recording, and by whom.
    ///
    /// The fixes from a pause are kept — see `RecordedPause` — and the pause
    /// arrives on the session as a cut in `trim`, so the paused time is out of
    /// the numbers but never out of the archive. This list is the provenance:
    /// the debrief can say "paused twice by the rider, 71 minutes" and point
    /// at Trim, and a cut the rider later deletes is still explained here.
    /// Nil on sessions recorded before pauses were kept, and on sessions that
    /// were never paused.
    public var pauses: [RecordedPause]?

    /// Which part of the recording counts as the session.
    ///
    /// Recording never stops for a break — see `SessionTrim`. The boundaries are
    /// moved afterwards instead, and stored rather than applied destructively.
    public var trim: SessionTrim = .none

    /// Every fix as recorded, before the trim.
    ///
    /// Only populated once a trim is in force. Without one the track already
    /// *is* the whole recording, and keeping a second copy would double the
    /// archive for nothing.
    public var untrimmedPoints: [TrackPoint]?

    /// Every fix that was recorded, trim or no trim.
    ///
    /// This is what a trim is recomputed from, which is what makes trimming
    /// reversible: nothing is ever deleted.
    public var rawPoints: [TrackPoint] { untrimmedPoints ?? track.points }

    /// Cached analysis. Recomputed when `analysisVersion` no longer matches the
    /// current engine.
    public var summary: SessionSummary?

    public var duration: TimeInterval { endDate.timeIntervalSince(startDate) }

    /// The wind in force for this session.
    ///
    /// A session carries wind in two places — its own field, which is the
    /// rider's input, and the analysis, which is what the numbers were actually
    /// computed against. They should agree, but a session built without
    /// threading the first one through will have it nil while the summary knows
    /// perfectly well what the wind was. Reading through here means callers
    /// cannot accidentally see "no wind" on a session that plainly has one.
    public var effectiveWind: Wind? { wind ?? summary?.wind }

    /// The flying threshold in force for this session.
    public var effectiveFoilTakeoffSpeed: Double {
        foilTakeoffSpeed ?? sport.thresholds.foilTakeoffSpeed
    }

    /// What to show as this session's name.
    ///
    /// Falls back through title → spot → sport, so there is always something
    /// sensible to display and no screen has to invent its own rule.
    public var displayTitle: String {
        if let title, !title.trimmingCharacters(in: .whitespaces).isEmpty { return title }
        if let spotName, !spotName.trimmingCharacters(in: .whitespaces).isEmpty { return spotName }
        return sport.displayName
    }

    /// A secondary line for the same places — the spot when a title is set,
    /// otherwise the sport, and nothing when that would just repeat the title.
    public var displaySubtitle: String? {
        let name = displayTitle
        if let spotName, !spotName.isEmpty, spotName != name { return spotName }
        if sport.displayName != name { return sport.displayName }
        return nil
    }

    public init(
        id: UUID = UUID(),
        sport: Sport,
        startDate: Date,
        endDate: Date,
        track: Track,
        title: String? = nil,
        notes: String = "",
        gearIDs: [UUID] = [],
        spotID: UUID? = nil,
        spotName: String? = nil,
        wind: Wind? = nil,
        windTimeline: WindTimeline? = nil,
        photoNames: [String] = [],
        deviceModel: String? = nil,
        appVersion: String? = nil,
        startBattery: Double? = nil,
        endBattery: Double? = nil,
        recordingIssues: [String]? = nil,
        pauses: [RecordedPause]? = nil,
        trim: SessionTrim = .none,
        untrimmedPoints: [TrackPoint]? = nil,
        purpose: String? = nil,
        feeling: Int? = nil,
        foilTakeoffSpeed: Double? = nil,
        swellHeight: Double? = nil,
        swellDirection: Double? = nil,
        currentSpeed: Double? = nil,
        currentDirectionToward: Double? = nil,
        courseDirection: Double? = nil,
        equipment: Equipment? = nil,
        trackFilter: TrackFilter? = nil,
        timeZone: String? = nil,
        summary: SessionSummary? = nil
    ) {
        self.id = id
        self.sport = sport
        self.startDate = startDate
        self.endDate = endDate
        self.track = track
        self.title = title
        self.notes = notes
        self.gearIDs = gearIDs
        self.spotID = spotID
        self.spotName = spotName
        self.wind = wind
        self.windTimeline = windTimeline
        self.photoNames = photoNames
        self.deviceModel = deviceModel
        self.appVersion = appVersion
        self.startBattery = startBattery
        self.endBattery = endBattery
        self.recordingIssues = recordingIssues
        self.pauses = pauses
        self.trim = trim
        self.untrimmedPoints = untrimmedPoints
        self.purpose = purpose
        self.feeling = feeling
        self.foilTakeoffSpeed = foilTakeoffSpeed
        self.swellHeight = swellHeight
        self.swellDirection = swellDirection
        self.currentSpeed = currentSpeed
        self.currentDirectionToward = currentDirectionToward
        self.courseDirection = courseDirection
        self.equipment = equipment
        self.trackFilter = trackFilter
        self.timeZone = timeZone
        self.summary = summary
    }
}

/// Everything computed from a track, cached so the session list is instant.
///
/// Stamped with `analysisVersion`: when a detector changes, existing summaries
/// become stale rather than silently wrong, and the app can offer to recompute.
/// A number a rider screenshotted last season should always be traceable to the
/// code that produced it.
public struct SessionSummary: Hashable, Sendable, Codable {

    /// Bumped whenever any analyzer's behaviour changes.
    /// 2: constant course channels (Waterspeed's all-zero placeholder) are
    /// ignored and courses derived from positions, which un-flattens the
    /// polar and every wind angle on affected imports.
    /// 3: alpha takes the best segment of *at most* its cap (the community
    /// rule) instead of exactly the cap; Alpha 1 km added; polar carries
    /// per-tack mean headings and the both-tacks beat/run VMG.
    /// 4: the beat/run carry their leg count and working angle.
    /// Bump this whenever *any* detector's behaviour changes, not only when a
    /// field is added.
    ///
    /// `upToDateSession` trusts this number: a stored summary whose version
    /// matches is returned untouched, so a detection change without a bump is
    /// invisible on every session a rider already has. That has now happened
    /// three times in one day — the glide floor, the pump threshold, and the
    /// smoothness bar — each time looking like the fix had not worked.
    /// 13: flights joined across gaps too short to be a fall, with the gaps
    /// kept on `Flight.dips` so the mask, `stayedOnFoil` and time on foil
    /// still answer per-moment questions; the jump free-fall bar measured
    /// against the session's own quiet instead of a fixed number.
    /// 14: a leg breaks where the rider stopped, not only where they were
    /// driven back up the road — so a downwinder with a swim in the middle of
    /// it is the two runs the rider counts.
    /// 15: seconds below the moving floor count in total rather than in a
    /// row, because a swimmer bobbing in ocean swell spikes the GPS over the
    /// bar every few seconds — an ocean downwinder with eight swims in it
    /// read as two runs instead of nine. With that, a leg never splits
    /// inside a joined flight, and a leg that never flew is not a leg.
    /// 21: the receiver's height is refused for jumps only once the water is
    /// actually moving (noise over a quarter metre a second), not the moment
    /// its noise clears the floor — a flat-water wing session with ten jumps
    /// in it and no altimeter had been reading zero. In between, a rise
    /// needs the whole landing: the slam and the speed it cost.
    /// 22: airtime allows for the wing or kite carrying the rider
    /// (`jumpLiftFraction`), so a wing jump is no longer timed as a stone.
    /// 23: the altimeter on a watch is not read for jumps — a wrist is in
    /// the wind, and two sessions carrying it read 104 and 42 jumps on
    /// afternoons with none (`JumpDetector.altimeterOnWrist`); elsewhere it
    /// is refused when it moves further between fixes than any sea moves a
    /// board (`maximumBarometerSwing`). The receiver's refusal comes down
    /// to 0.21 m, the second of those sessions having confirmed two rises
    /// at 0.24.
    /// 24: a session carrying the 10 Hz motion stream has its jumps timed
    /// from it — the push off the water, then the float — and no height
    /// channel is asked (`JumpDetector.flights`). A wrist session filmed
    /// with about ten jumps had read none; it reads twelve, and the two
    /// afternoons with none still read none.
    public static let currentVersion = 24

    public let analysisVersion: Int

    // MARK: Basics

    public let duration: TimeInterval
    public let movingTime: TimeInterval
    public let distance: Double
    public let maxSpeed: Double
    public let averageSpeed: Double
    /// Average over moving time only — the number that is not dragged down by
    /// sitting on the beach with the recorder running.
    public let averageMovingSpeed: Double

    public let quality: TrackQuality
    public let speedSource: SpeedSource

    // MARK: Categories

    /// Results for every configured speed category, in display order.
    public let speedResults: [SpeedResult]

    // MARK: Structure

    public let runs: [Run]
    public let maneuvers: [Maneuver]
    public let maneuverSummary: ManeuverSummary
    public let flights: [Flight]
    public let foil: FoilSummary
    public let jumps: [Jump]
    public let jumpSummary: JumpSummary
    public let downwind: DownwindSummary

    /// Per-sample ride state, and the drawable segments derived from it.
    /// These are what make an overlapping track legible on a map.
    public let states: [RideState]
    public let segments: [StateSegment]

    public let fallSummary: FallSummary

    /// The session unrolled into lanes — the readable alternative to the map.
    public let ribbon: SessionRibbon

    /// Whether this was a downwind run, a crossing, or an afternoon of laps —
    /// and, for a shuttle day, each run of it separately.
    ///
    /// Stored optional and read non-optional, and that is not a style choice.
    /// Swift's synthesised decoder does **not** fall back to a property's
    /// default when a key is absent — it throws — so adding a non-optional
    /// field to this struct makes every archive a rider already has
    /// undecodable. That shipped once: sessions written by earlier builds
    /// failed to decode, the failure was swallowed by a `try?`, and every
    /// session sat on "Loading session…" for ever. Anything added here from
    /// now on is optional in storage.
    private let storedShape: SessionShape?

    public var shape: SessionShape { storedShape ?? .empty }

    // MARK: Wind

    public let wind: Wind?
    public let polar: PolarAnalysis?

    // MARK: Physiology

    public let averageHeartRate: Double?
    public let maxHeartRate: Double?
    public let activeEnergyKilojoules: Double?

    public init(
        analysisVersion: Int = SessionSummary.currentVersion,
        duration: TimeInterval,
        movingTime: TimeInterval,
        distance: Double,
        maxSpeed: Double,
        averageSpeed: Double,
        averageMovingSpeed: Double,
        quality: TrackQuality,
        speedSource: SpeedSource,
        speedResults: [SpeedResult],
        runs: [Run],
        maneuvers: [Maneuver],
        maneuverSummary: ManeuverSummary,
        flights: [Flight],
        foil: FoilSummary,
        jumps: [Jump],
        jumpSummary: JumpSummary,
        downwind: DownwindSummary,
        states: [RideState] = [],
        segments: [StateSegment] = [],
        fallSummary: FallSummary = .none,
        ribbon: SessionRibbon = SessionRibbon(
            lanes: [], connectors: [], maxLaneDistance: 0, maxLaneDuration: 0, maxSpeed: 0
        ),
        shape: SessionShape = .empty,
        wind: Wind?,
        polar: PolarAnalysis?,
        averageHeartRate: Double? = nil,
        maxHeartRate: Double? = nil,
        activeEnergyKilojoules: Double? = nil
    ) {
        self.analysisVersion = analysisVersion
        self.duration = duration
        self.movingTime = movingTime
        self.distance = distance
        self.maxSpeed = maxSpeed
        self.averageSpeed = averageSpeed
        self.averageMovingSpeed = averageMovingSpeed
        self.quality = quality
        self.speedSource = speedSource
        self.speedResults = speedResults
        self.runs = runs
        self.maneuvers = maneuvers
        self.maneuverSummary = maneuverSummary
        self.flights = flights
        self.foil = foil
        self.jumps = jumps
        self.jumpSummary = jumpSummary
        self.downwind = downwind
        self.states = states
        self.segments = segments
        self.fallSummary = fallSummary
        self.ribbon = ribbon
        self.storedShape = shape
        self.wind = wind
        self.polar = polar
        self.averageHeartRate = averageHeartRate
        self.maxHeartRate = maxHeartRate
        self.activeEnergyKilojoules = activeEnergyKilojoules
    }

    /// Whether this summary was produced by the current engine.
    public var isCurrent: Bool { analysisVersion == Self.currentVersion }

    /// Look up one category's result.
    public func result(for category: SpeedCategory) -> SpeedResult? {
        speedResults.first { $0.category == category }
    }

    /// The best run of the session by average speed.
    public var bestRun: Run? {
        runs.max { $0.averageSpeed < $1.averageSpeed }
    }
}

extension Session {

    /// The watch's account of an altimeter that recorded nothing.
    ///
    /// Issues are sentences rather than codes, and every one the recorder
    /// writes about the barometer names it — "altimeter" or "barometer".
    /// Kept apart because the screens that print issues each print them as
    /// the reason for one missing thing: a heart-rate card that printed
    /// every issue blamed a missing heartbeat on Motion & Fitness.
    public var altimeterIssues: [String] {
        (recordingIssues ?? []).filter(Self.isAltimeterIssue)
    }

    /// Everything else the recorder said.
    public var otherRecordingIssues: [String] {
        (recordingIssues ?? []).filter { !Self.isAltimeterIssue($0) }
    }

    /// Whether the altimeter was refused for want of Motion & Fitness — the
    /// one altimeter fault with a switch to go and turn on.
    public var altimeterWasRefused: Bool {
        altimeterIssues.contains {
            $0.contains("Motion & Fitness access is") || $0.contains("altimeter refused")
        }
    }

    static func isAltimeterIssue(_ text: String) -> Bool {
        let lower = text.lowercased()
        return lower.contains("altimeter") || lower.contains("barometer")
    }
}

