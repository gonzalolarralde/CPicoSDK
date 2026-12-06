"""Build the real board dependency rules with tiny host Swift/C targets in place of the Pico SDK."""
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[2]
swift = sys.argv[1:] or ["swift"]
manifest = json.loads(subprocess.check_output(swift + ["package", "dump-package"], cwd=root))
combinations = json.loads((root / "env.json").read_text())["combinations"]
traits = sorted(trait["name"] for trait in manifest["traits"] if trait["name"] != "default")
board_names = {"_CPicoSDK_" + name for name in combinations}
gate_names = {target["name"] for target in manifest["targets"]
              if target["name"].startswith("_CPicoSDKGate_")}
names = board_names | gate_names | {"CPicoSDK", "CShims"}


def write(directory, relative_path, text):
    path = directory / relative_path
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)


def dependencies(target):
    result = []
    for dependency in target["dependencies"]:
        name, condition = dependency["target"][:2]
        if name not in names:
            continue
        suffix = ""
        if condition:
            assert len(condition["traits"]) == 1, (target["name"], dependency)
            suffix = ", condition: .when(traits: " + json.dumps(condition["traits"]) + ")"
        result.append(".target(name: " + json.dumps(name) + suffix + ")")
    return ", ".join(result)


with tempfile.TemporaryDirectory(prefix="cpicosdk-board-graph-") as directory:
    fixture = Path(directory)
    sdk = fixture / "CPicoSDK"
    targets = [f'.target(name: "{target["name"]}", dependencies: [{dependencies(target)}])'
               for target in manifest["targets"] if target["name"] in names]
    write(sdk, "Package.swift", f"""// swift-tools-version: 6.2
import PackageDescription
let package = Package(name: "CPicoSDK",
    products: [.library(name: "CPicoSDK", targets: ["CPicoSDK"])],
    traits: {json.dumps(traits)}, targets: [{", ".join(targets)}])
""")
    for name in gate_names:
        shutil.copytree(root / "Sources" / name, sdk / "Sources" / name)
    write(sdk, "Sources/CShims/include/CShims.h", "int shim_probe(void);\n")
    write(sdk, "Sources/CShims/shim.c",
          "#include <board_probe.h>\nint shim_probe(void) { return board_probe(); }\n")
    sdk_swift = ["import CShims", "#if !CPUMetrics", '#error("Additive trait is missing")', "#endif"]
    for index, (board, config) in enumerate(sorted(combinations.items()), 1):
        name = "_CPicoSDK_" + board
        header = "int board_probe(void);\n"
        write(sdk, f"Sources/{name}/include/{name}.h", header)
        write(sdk, f"Sources/{name}/include/board_probe.h", header)
        write(sdk, f"Sources/{name}/board.c", f"int board_probe(void) {{ return {index}; }}\n")
        directive = "#if" if index == 1 else "#elseif"
        sdk_swift.extend([f'{directive} {" && ".join(config["traits"])}', f"import {name}"])
    sdk_swift += ["#else", '#error("No board selected")', "#endif",
                  "public func probe() -> Int { Int(board_probe() + shim_probe()) }"]
    write(sdk, "Sources/CPicoSDK/probe.swift", "\n".join(sdk_swift) + "\n")

    for index, (board, config) in enumerate(sorted(combinations.items()), 1):
        enabled = config["traits"] + ["CPUMetrics"]
        if not any(trait.startswith("Platform_") for trait in enabled):
            enabled += ["Platform_RP2350"]
        app = fixture / board
        write(app, "Package.swift", f"""// swift-tools-version: 6.2
import PackageDescription
let package = Package(name: "Probe",
    dependencies: [.package(path: "../CPicoSDK", traits: {json.dumps(enabled)})],
    targets: [.executableTarget(name: "Probe",
        dependencies: [.product(name: "CPicoSDK", package: "CPicoSDK")])])
""")
        write(app, "Sources/Probe/main.swift", "import CPicoSDK\nprint(probe())\n")
        command = swift + ["build", "--package-path", str(app), "--build-system", "native", "-j", "4"]
        subprocess.run(command, check=True)
        built = {obj.parent.name.removesuffix(".build") for obj in (app / ".build").rglob("board.c.o")}
        assert built == {"_CPicoSDK_" + board}, (board, built)
        result = subprocess.check_output([app / ".build/debug/Probe"], text=True).strip()
        assert result == str(index * 2), (board, result)
        print(f"{board}: only the matching board compiled and linked to both Swift and C", flush=True)
