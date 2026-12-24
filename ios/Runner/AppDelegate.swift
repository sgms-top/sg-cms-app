import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var audioPlayers: [String: AVAudioPlayer] = [:]

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    configureAudioSession()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "net.sgwa.sg_cms/audio",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      let args = call.arguments as? [String: Any]
      let id = args?["id"] as? String ?? "default"

      switch call.method {
      case "activatePlayback":
        self.configureAudioSession()
        result(true)

      case "playFile":
        guard let path = args?["path"] as? String else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing path", details: nil))
          return
        }
        self.configureAudioSession()
        do {
          // Stop any other playing voice note
          for (key, existing) in self.audioPlayers where key != id {
            existing.stop()
          }
          let url = URL(fileURLWithPath: path)
          let player = try AVAudioPlayer(contentsOf: url)
          player.prepareToPlay()
          player.volume = 1.0
          player.play()
          self.audioPlayers[id] = player
          result([
            "durationMs": Int(player.duration * 1000),
            "playing": player.isPlaying,
          ])
        } catch {
          result(FlutterError(
            code: "PLAY_ERROR",
            message: error.localizedDescription,
            details: nil
          ))
        }

      case "pause":
        self.audioPlayers[id]?.pause()
        result(true)

      case "resume":
        self.configureAudioSession()
        self.audioPlayers[id]?.play()
        result(true)

      case "stop":
        self.audioPlayers[id]?.stop()
        self.audioPlayers.removeValue(forKey: id)
        result(true)

      case "status":
        if let p = self.audioPlayers[id] {
          result([
            "playing": p.isPlaying,
            "positionMs": Int(p.currentTime * 1000),
            "durationMs": Int(p.duration * 1000),
          ])
        } else {
          result([
            "playing": false,
            "positionMs": 0,
            "durationMs": 0,
          ])
        }

      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func configureAudioSession() {
    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(
        .playback,
        mode: .default,
        options: [.mixWithOthers]
      )
      try session.setActive(true)
    } catch {
      NSLog("AVAudioSession setup error: \(error.localizedDescription)")
    }
  }
}
