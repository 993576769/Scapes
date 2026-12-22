import CryptoKit
import Foundation

func require(_ condition: Bool, _ message: String) {
    guard condition else {
        FileHandle.standardError.write(Data("Appcast verification failed: \(message)\n".utf8))
        exit(1)
    }
}

let info = try Data(contentsOf: URL(fileURLWithPath: "Resources/Info.plist"))
let plist = try PropertyListSerialization.propertyList(from: info, format: nil) as! [String: Any]
let version = plist["CFBundleShortVersionString"] as! String
let archive = "Scapes-v\(version)-macOS-universal.zip"
let key = try Curve25519.Signing.PublicKey(rawRepresentation: Data(base64Encoded: plist["SUPublicEDKey"] as! String)!)
let feed = try Data(contentsOf: URL(fileURLWithPath: ".build/appcast.xml"))
let xml = try XMLDocument(data: feed)
func value(_ path: String) throws -> String {
    let nodes = try xml.nodes(forXPath: path)
    require(nodes.count == 1, "expected a single \(path)")
    return nodes[0].stringValue ?? ""
}

let channel = "/rss/channel"
let item = channel + "/item"
let identifier = try value(channel + "/sparkle:bundleIdentifier")
let build = try value(item + "/sparkle:version")
let displayVersion = try value(item + "/sparkle:shortVersionString")
let url = try value(item + "/enclosure/@url")
let signature = try value(item + "/enclosure/@sparkle:edSignature")
let length = try value(item + "/enclosure/@length")
require(identifier == plist["CFBundleIdentifier"] as? String, "bundle identifier")
require(build == plist["CFBundleVersion"] as? String && displayVersion == version, "version")
require(url == "https://github.com/993576769/Scapes/releases/download/v\(version)/\(archive)", "download URL")
let data = try Data(contentsOf: URL(fileURLWithPath: ".build/" + archive))
require(Int(length) == data.count, "archive size")
require(key.isValidSignature(Data(base64Encoded: signature) ?? Data(), for: data), "archive signature")

// Sparkle 2.11 appends a signature comment to the signed XML bytes.
let marker = Data("<!-- sparkle-signatures:".utf8)
guard let trailer = feed.range(of: marker, options: .backwards) else {
    require(false, "missing signed feed trailer")
    exit(1)
}
let lines = String(decoding: feed[trailer.upperBound...], as: UTF8.self).split(separator: "\n")
let signed = feed.prefix(upTo: trailer.lowerBound)
require(lines.count == 3 && lines[1] == "length: \(signed.count)" && lines[2] == "-->", "feed size")
let feedSignature = Data(base64Encoded: String(lines[0].dropFirst("edSignature: ".count))) ?? Data()
require(key.isValidSignature(feedSignature, for: signed), "feed signature")
print("Verified Sparkle feed and archive for \(version) (\(build)).")
