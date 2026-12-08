import Foundation

func decode<T: Decodable>(_ type: T.Type, from json: String, decoder: JSONDecoder = JSONDecoder()) throws -> T {
    try decoder.decode(T.self, from: Data(json.utf8))
}

/// Encodes `value` and returns the resulting JSON object, so tests can check which keys were written.
func encodeToObject(_ value: some Encodable) throws -> [String: Any] {
    let data = try JSONEncoder().encode(value)
    return try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
}

func roundTrip<T: Codable>(_ value: T) throws -> T {
    try JSONDecoder().decode(T.self, from: JSONEncoder().encode(value))
}
