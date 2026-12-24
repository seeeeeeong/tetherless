import Foundation

enum InternetProbe {
    private static let address = URL(string: "https://www.google.com/generate_204")!
    private static let timeout: TimeInterval = 8
    private static let expectedStatus = 204

    @Sendable
    static func succeeds() async -> Bool {
        var request = URLRequest(url: address, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: timeout)
        request.httpMethod = "HEAD"
        guard let (_, response) = try? await URLSession.shared.data(for: request) else { return false }
        return (response as? HTTPURLResponse)?.statusCode == expectedStatus
    }
}
