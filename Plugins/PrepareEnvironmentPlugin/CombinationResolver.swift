import Foundation
import PackagePlugin

extension PrepareEnvironmentPlugin {
    func resolveSelectedCombination(
        givenEnvVars: [String: String],
        packageEnv: Env,
        context: PackagePlugin.PluginContext
    ) async -> String {
        let override = givenEnvVars["BOARD"]
        if let override, packageEnv.combinations[override] == nil {
            let available = packageEnv.combinations.keys.sorted().joined(separator: ", ")
            fatalError("[CPicoSDK] Unknown BOARD '\(override)'. Available combinations: \(available)")
        }

        guard let dependencyTraits = await self.resolveCPicoSDKDependencyTraits(context: context) else {
            if let override {
                print("[CPicoSDK] Using provided BOARD as combination: \(override)")
                return override
            }
            return self.resolveDefaultCombination(packageEnv: packageEnv)
        }

        let selectors = Set(dependencyTraits.filter { $0.hasPrefix("Board_") }).sorted()
        guard selectors.count == 1, let selector = selectors.first else {
            if selectors.isEmpty {
                fatalError("[CPicoSDK] Select one Board_* trait on the CPicoSDK dependency (for example, Board_pico2). It replaces the Variant_* and Radio_* selection traits.")
            }
            fatalError("[CPicoSDK] Multiple board traits selected: \(selectors.joined(separator: ", ")). Select exactly one Board_* trait.")
        }

        let combination = String(selector.dropFirst("Board_".count))
        guard packageEnv.combinations[combination] != nil else {
            let available = packageEnv.combinations.keys.sorted().joined(separator: ", ")
            fatalError("[CPicoSDK] Unknown board trait '\(selector)'. Available combinations: \(available)")
        }
        if let override, override != combination {
            fatalError("[CPicoSDK] BOARD=\(override) does not match dependency trait \(selector). Use the same board for the SDK build and the Swift targets.")
        }

        print("[CPicoSDK] Selected CPicoSDK combination from dependency trait: \(combination)")
        return combination
    }

    private func resolveDefaultCombination(packageEnv: Env) -> String {
        guard let defaultCombination = packageEnv.vars["BOARD"] else {
            fatalError("[CPicoSDK] Could not find CPicoSDK dependency traits and env.json does not define a default BOARD. Set BOARD=<combination> to override.")
        }

        guard packageEnv.combinations[defaultCombination] != nil else {
            let available = packageEnv.combinations.keys.sorted().joined(separator: ", ")
            fatalError("[CPicoSDK] Default BOARD '\(defaultCombination)' is not a known combination. Available combinations: \(available)")
        }

        print("[CPicoSDK] ⚠️ \u{001B}[33mWARNING: Could not find CPicoSDK dependency traits. Falling back to default env.json BOARD: \(defaultCombination).\u{001B}[0m")
        return defaultCombination
    }

    private func resolveCPicoSDKDependencyTraits(context: PackagePlugin.PluginContext) async -> [String]? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        let scratchPath = context.pluginWorkDirectoryURL
            .appending(path: "dump-package-build")
            .relativePath
        process.arguments = [
            "swift",
            "package",
            "--scratch-path",
            scratchPath,
            "dump-package",
        ]
        process.currentDirectoryURL = context.package.directoryURL
        process.environment = ProcessInfo.processInfo.environment

        let status: Int32
        let outputData: Data?
        let errorData: Data?
        do {
            (status, outputData, errorData) = try await process.asyncRun(captureStdout: true, captureStderr: true)
        } catch {
            fatalError("[CPicoSDK] Failed to run 'swift package dump-package': \(error)")
        }

        guard status == 0, let outputData else {
            let stderr = errorData.flatMap { String(data: $0, encoding: .utf8) } ?? ""
            fatalError("[CPicoSDK] 'swift package dump-package' failed: \(stderr)")
        }

        do {
            let json = try JSONSerialization.jsonObject(with: outputData)
            guard
                let root = json as? [String: Any],
                let dependencies = root["dependencies"] as? [[String: Any]]
            else {
                fatalError("[CPicoSDK] Unexpected 'swift package dump-package' output.")
            }

            for dependency in dependencies {
                if let traits = self.cpicoSDKTraits(fromDumpDependency: dependency) {
                    return traits
                }
            }
        } catch {
            fatalError("[CPicoSDK] Failed to parse 'swift package dump-package' output: \(error)")
        }

        return nil
    }

    private func cpicoSDKTraits(fromDumpDependency dependency: [String: Any]) -> [String]? {
        for value in dependency.values {
            guard let packageReferences = value as? [[String: Any]] else { continue }

            for packageReference in packageReferences {
                guard self.isCPicoSDKPackageReference(packageReference) else { continue }

                guard let traitObjects = packageReference["traits"] as? [[String: Any]] else {
                    return []
                }

                return traitObjects.compactMap { $0["name"] as? String }
            }
        }

        return nil
    }

    private func isCPicoSDKPackageReference(_ packageReference: [String: Any]) -> Bool {
        for key in ["identity", "nameForTargetDependencyResolutionOnly"] {
            if let name = packageReference[key] as? String, name.lowercased() == "cpicosdk" {
                return true
            }
        }

        for key in ["path", "url"] {
            guard let value = packageReference[key] as? String else { continue }

            let normalized = value
                .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
                .lowercased()

            if normalized.hasSuffix("/cpicosdk") || normalized == "cpicosdk" {
                return true
            }
        }

        return false
    }
}
