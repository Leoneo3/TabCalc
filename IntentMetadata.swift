// Build the widget's App Intents resource when using standalone Command Line Tools.
// Keep the parameter names, types and module in sync with PressKey in Widget.swift.
import Foundation

let directory = URL(fileURLWithPath:CommandLine.arguments[1],isDirectory:true)
let module = "TabWidget"
let action = "PressKey"
let typeName = "\(module.utf8.count)\(module)\(action.utf8.count)\(action)V"
let symbols = try String(contentsOfFile:CommandLine.arguments[2], encoding:.utf8)
guard symbols.contains("$s" + typeName) else { fatalError("Missing widget intent type") }
func label(_ key:String) -> [String:Any] { ["alternatives":[],"key":key] }
func parameter(_ name:String,_ title:String) -> [String:Any] {
    ["name":name,"title":label(title),"isOptional":false,"isInput":false,
     "valueType":["primitive":["wrapper":["typeIdentifier":0]]],
     "capabilities":0,"dynamicOptionsSupport":0,"inputConnectionBehavior":0,
     "resolvableInputTypes":[],"typeSpecificMetadata":[]]
}
let metadata:[String:Any] = [
    "identifier":action,"title":label("按鍵"),"fullyQualifiedTypeName":module+"."+action,
    "mangledTypeName":typeName,"mangledTypeNameV2":typeName,
    "mangledTypeNameByBundleIdentifier":[:],"mangledTypeNameByBundleIdentifierV2":[:],
    "parameters":[parameter("key","按鍵"),parameter("kind","小工具")],
    "openAppWhenRun":false,"supportedModes":1,"presentationStyle":0,
    "outputFlags":0,"authenticationPolicy":0,"isAuthPolExplicit":false,
    "isDiscoverable":false,"visibilityMetadata":["assistantOnly":false,"isDiscoverable":false],
    "availabilityAnnotations":["LNPlatformNameWildcard":["introducedVersion":"*"]],
    "systemProtocols":[],"systemProtocolMetadata":[],"systemProtocolMetadataV2":[],
    "effectiveBundleIdentifiers":[],"typeSpecificMetadata":[],"requiredCapabilities":[],
    "assistantDefinedSchemas":[],"assistantDefinedSchemaTraits":[]
]
let manifest:[String:Any] = [
    "actions":[action:metadata],"entities":[:],"queries":[:],"enums":[],
    "autoShortcuts":[],"assistantEntities":[],"assistantIntentNegativePhrases":[],
    "assistantIntents":[],"negativePhrases":[],"shortcutTileColor":14,
    "generator":["name":"TabCalc","version":"1.1.1"],"version":1
]
try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
func write(_ object:[String:Any],_ filename:String) throws {
    try JSONSerialization.data(withJSONObject:object,options:.sortedKeys)
        .write(to:directory.appendingPathComponent(filename),options:.atomic)
}
try write(manifest,"extract.actionsdata")
try write(["version":"3.0","toolsVersion":"1.1.1"],"version.json")
